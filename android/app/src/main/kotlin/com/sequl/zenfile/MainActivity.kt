package com.sequl.zenfile

import android.content.pm.PackageManager
import android.content.pm.ApplicationInfo
import android.content.pm.PackageInstaller
import android.content.pm.ResolveInfo
import android.content.pm.ShortcutInfo
import android.content.pm.ShortcutManager
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.os.Environment
import android.os.StatFs
import android.util.Log
import android.net.Uri
import android.provider.OpenableColumns
import android.provider.MediaStore
import android.webkit.MimeTypeMap
import android.graphics.BitmapFactory
import android.provider.DocumentsContract
import android.graphics.drawable.Icon
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.os.Handler
import android.os.Looper
import android.media.MediaScannerConnection
import android.os.SystemClock
import android.view.MotionEvent
import android.view.KeyEvent
import com.ryanheise.audioservice.AudioServiceFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import rikka.shizuku.Shizuku
import java.io.BufferedReader
import java.io.File
import java.io.FileOutputStream
import java.io.InputStreamReader
import java.io.RandomAccessFile
import java.io.ByteArrayOutputStream
import java.io.BufferedOutputStream
import java.util.zip.ZipEntry
import java.util.zip.ZipOutputStream
import java.util.concurrent.Executors
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.ContentResolver
import android.content.IntentFilter
import androidx.core.app.NotificationCompat
import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.drawable.BitmapDrawable
import android.graphics.pdf.PdfRenderer
import android.graphics.Color
import android.os.ParcelFileDescriptor
import android.app.usage.StorageStatsManager
import android.app.AppOpsManager
import android.os.storage.StorageManager
import android.os.Process

import android.media.MediaMetadataRetriever
import androidx.core.content.FileProvider
import java.util.zip.ZipFile
import android.media.audiofx.Equalizer
import android.media.audiofx.Visualizer
import android.media.AudioFormat
import android.media.AudioRecord
import android.media.MediaRecorder
import kotlin.math.ln
import kotlin.math.sqrt
class MainActivity : AudioServiceFragmentActivity() {
    private val CHANNEL = "com.sequl.zenfile/root_shizuku"
    private val STORAGE_CHANNEL = "com.sequl.zenfile/storage"
    private var storageEventChannel: MethodChannel? = null
    private val SHIZUKU_REQUEST_CODE = 10001
    private val executor = Executors.newCachedThreadPool()

    /**
     * 缩略图解码专用线程池（**固定 3 线程**）。
     *
     * ## 为什么不能共用 [executor]
     *
     * [executor] 是 `newCachedThreadPool()` —— **无上限**。而缩略图解码是
     * **全分辨率**操作（单次 8~33MB 位图，见 [decodeThumbnailBytes]）：
     * 几十个视频同时要缩略图 ⇒ 几十个全分辨率解码并发 ⇒ 原生堆几百 MB ⇒
     * Android 回调 `onTrimMemory` ⇒ Dart 侧清空三个缓存 ⇒ **所有缩略图重新
     * 解码** ⇒ 再来一轮。这是「打开就卡、越用越卡、怎么都查不出原因」的
     * 正反馈闭环之一。
     *
     * 固定 3 线程把并发钉死；超出的请求只是排在队列里（Runnable 很轻），
     * 不会变成几十个占着 1MB 栈的线程。
     */
    private val thumbnailExecutor = Executors.newFixedThreadPool(3)

    /** 缩略图目标边长（px）。与 Dart 侧分类页瓦片尺寸一致。 */
    private val thumbMaxSize = 300
    private var pendingPermissionResult: MethodChannel.Result? = null
    private var safPermissionResult: MethodChannel.Result? = null
    private val SAF_REQUEST_CODE = 10002
    private var equalizer: Equalizer? = null

    // 音频频谱可视化：挂在**本应用自己的音频会话**上的 Visualizer（见下方
    // audio_visualizer 通道注释），fft 回调经 EventChannel 推给 Dart。
    private var visualizer: Visualizer? = null
    private var visualizerEventSink: EventChannel.EventSink? = null

    // Visualizer 当前挂的会话号（0 = 全局输出混音回退）与 fft 帧计数
    // （restart 自愈 / 诊断日志用）。
    private var vizAttachedId = 0
    private var vizFrameCount = 0
    private val VIZ_TAG = "ZenFileViz"

    // 最近一次 attach 失败的异常（经 result.error 带回 Dart 落盘——云电脑环境
    // 没有 adb，logcat 不可取，文件日志是唯一诊断通道）。
    private var vizLastError: String? = null

    // 系统文件选择器（ACTION_GET_CONTENT / ACTION_PICK）桥接：第三方 App 调起选文件时，
    // 由它把 Dart 侧选中的文件转成 document URI 回传。实现见 SystemFilePickerBridge.kt。
    // ⚠️ 它现在是**进程级单例（object）**，不再按 Activity 实例持有状态 —— 本 Activity
    // 用的是 audio_service 的缓存引擎，后台被调起时 Activity 会被销毁重建而 Dart
    // 不会重启，状态必须跨实例共享（详见 SystemFilePickerBridge.kt 文件头）。

    private val ACTION_CANCEL_OPERATION = "com.sequl.zenfile.ACTION_CANCEL_OPERATION"
    private var notificationsChannel: MethodChannel? = null

    // ── 传输期高性能 Wi-Fi 锁 ──────────────────────────────────────────────
    // Android 在屏幕熄灭/判定 Wi-Fi 空闲时让无线电进入省电模式（Power Save），
    // 满速传输吞吐下降 20-40%，表现为「前半段跑满带宽、锁屏后略降」。持有
    // WIFI_MODE_FULL_HIGH_PERF 锁期间省电模式被禁用。不用 API 29+ 的
    // WIFI_MODE_FULL_LOW_LATENCY：它要求屏幕亮着才生效，与锁屏后台传输冲突。
    // 引用计数在 Dart 侧（WifiLockService），原生只按调用 acquire/release。
    private var transferWifiLock: android.net.wifi.WifiManager.WifiLock? = null

    // 原生 PDF 分页渲染（android.graphics.pdf.PdfRenderer）：大 PDF 若用 Syncfusion 在 UI
    // isolate 同步解析会占死主线程 → ANR 闪退。改用原生 PdfRenderer 在后台线程（executor）
    // 分页渲染成图片，Flutter 侧只负责展示，主线程始终空闲 → 不再 ANR。
    private val PDF_RENDERER_CHANNEL = "com.sequl.zenfile/pdf_renderer"
    private var pdfRendererChannel: MethodChannel? = null

    private fun openPdfDescriptor(path: String): ParcelFileDescriptor {
        return if (path.startsWith("content://")) {
            val uri = Uri.parse(path)
            contentResolver.openFileDescriptor(uri, "r")
                ?: throw Exception("cannot open content uri: $path")
        } else {
            ParcelFileDescriptor.open(File(path), ParcelFileDescriptor.MODE_READ_ONLY)
        }
    }

    private val cancelReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            if (intent?.action == ACTION_CANCEL_OPERATION) {
                notificationsChannel?.invokeMethod("cancelOperationFromNotification", null)
            }
        }
    }

    // 存储卷热插拔监听（U 盘/SD 卡插入/拔出时通知 Dart 端刷新）
    private val storageReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            when (intent?.action) {
                Intent.ACTION_MEDIA_MOUNTED,
                Intent.ACTION_MEDIA_UNMOUNTED,
                Intent.ACTION_MEDIA_REMOVED,
                Intent.ACTION_MEDIA_EJECT -> {
                    storageEventChannel?.invokeMethod("onStorageVolumesChanged", null)
                }
            }
        }
    }

    // ===== 图标钉住（快捷方式 / 1×1 小组件）结果回传 =====
    // requestPinShortcut / requestPinAppWidget 都是**异步**的：系统只有在用户点了
    // 「添加」之后才会发出 successCallback。旧实现传 null 回调后立刻 result.success(true)，
    // 于是用户取消、或启动器根本不支持钉图时也会提示「已添加到主屏幕」。
    // 这里改为「等回调 + 超时兜底」，把真实结果回传 Dart：
    //   added / cancelled / unsupported / error
    private val ACTION_ICON_PIN_SHORTCUT = "com.sequl.zenfile.ACTION_ICON_PIN_SHORTCUT"
    private val ACTION_ICON_PIN_WIDGET = "com.sequl.zenfile.ACTION_ICON_PIN_WIDGET"
    private val ICON_PIN_TIMEOUT_MS = 9000L
    private val mainHandler = Handler(Looper.getMainLooper())
    private var pendingShortcutResult: MethodChannel.Result? = null
    private var pendingWidgetResult: MethodChannel.Result? = null
    private var shortcutTimeout: Runnable? = null
    private var widgetTimeout: Runnable? = null

    private val iconPinReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            when (intent?.action) {
                ACTION_ICON_PIN_SHORTCUT -> finishIconPin(shortcut = true, value = "added")
                ACTION_ICON_PIN_WIDGET -> finishIconPin(shortcut = false, value = "added")
            }
        }
    }

    // ===== 原生主线程看门狗（2026-11-28 新增，诊断用） =====
    //
    // ## 为什么必须有它
    //
    // Dart 侧探针测到的「主线程阻塞 1724ms」只能说明 **Android 主线程**被整段
    // 占住（Dart UI isolate 默认就跑在主线程上，主线程一卡，vsync 迟到、触摸与
    // IME 按键全部排队 ⇒ 用户看到「要点两次」），却**说不出是谁占的**：
    // 是 Dart 代码、是第三方插件（photo_manager / on_audio_query 的 MediaStore 查询）、
    // 还是我们自己的原生代码。
    //
    // 本看门狗从**后台线程**每 200ms 往主线程 Looper 投一个空任务，测量它的
    // **执行延迟**；一旦超过阈值就抓取**主线程当时的调用栈**并落盘。
    // ⇒ 下一份日志里能直接看到「卡在哪个栈帧」，一次定位，不用再猜。
    //
    // ## 为什么不会自己变成噪声源
    //
    // * 探针线程只做「post + await」，不碰主线程的数据；
    // * 阈值 400ms、同一阻塞最多每 2 秒报一次；
    // * 落盘在**探针线程**做（后台线程），不会反过来阻塞主线程；
    // * 栈信息只取前 15 帧，够定位又不至于把日志撑爆。
    private fun startMainThreadWatchdog() {
        val mainThread = Looper.getMainLooper().thread
        val watchdog = Thread({
            var lastReportAt = 0L
            var running = true
            while (running && !Thread.currentThread().isInterrupted) {
                val latch = java.util.concurrent.CountDownLatch(1)
                val postedAt = SystemClock.uptimeMillis()
                mainHandler.post { latch.countDown() }
                // ⚠️ **必须在阻塞进行中抓栈**（2026-11-28 修正）。
                //
                // 上一版是「等阻塞结束后再抓」，结果只拿到
                // `MessageQueue.nativePollOnce`（主线程**空闲待命**）这种毫无
                // 信息量的栈 —— 白抓。正确做法：投完任务后只等 300ms，
                // 若任务**还没执行**，说明主线程此刻仍被占着 ⇒ 立刻抓栈。
                var fired = false
                try {
                    fired = latch.await(300, java.util.concurrent.TimeUnit.MILLISECONDS)
                } catch (e: InterruptedException) {
                    running = false
                }
                if (!running) break
                if (!fired) {
                    val now = SystemClock.uptimeMillis()
                    if (now - lastReportAt > 2000) {
                        lastReportAt = now
                        val delay = now - postedAt
                        appendDiagnosticLog(
                            "[native] 主线程阻塞 ${delay}ms（采样于阻塞中）" +
                                " 主线程: ${stackOf(mainThread)}" +
                                " | Dart线程: ${dartThreadStack()}"
                        )
                    }
                }
                // 等它真正跑完（最多 2s），否则会把「投递本身」误算成阻塞。
                try {
                    latch.await(2, java.util.concurrent.TimeUnit.SECONDS)
                } catch (e: InterruptedException) {
                    running = false
                }
                try {
                    Thread.sleep(200)
                } catch (e: InterruptedException) {
                    running = false
                }
            }
        }, "ZenFileMainThreadWatchdog")
        watchdog.isDaemon = true
        watchdog.start()
    }

    /// 抓某个线程当前的调用栈（前 15 帧）。
    private fun stackOf(thread: Thread): String {
        val stack = try {
            thread.stackTrace
        } catch (t: Throwable) {
            emptyArray<StackTraceElement>()
        }
        return stack.take(15).joinToString(" <- ") { f ->
            "${f.className}.${f.methodName}(${f.fileName ?: "?"}:${f.lineNumber})"
        }
    }

    /// 抓 **Dart isolate 所在线程**的调用栈。
    ///
    /// Flutter 的 Dart UI isolate 跑在名为 `flutter` 的独立线程上（**不是**
    /// Android 主线程）⇒ 卡住 Dart 时，Android 主线程的栈是「空闲待命」，
    /// 真正的原因在 Dart 线程上。Dart 卡在同步 IO 时，这段栈会直接显示
    /// `java.io.*` / `dart:*` 的具体调用点。
    private fun dartThreadStack(): String {
        return try {
            val t = Thread.getAllStackTraces().keys.firstOrNull {
                it.name.contains("flutter", ignoreCase = true) &&
                    it != Thread.currentThread()
            } ?: return "(未找到 flutter 线程)"
            stackOf(t)
        } catch (t: Throwable) {
            "(抓取失败: ${t.message})"
        }
    }

    /// 把一行诊断追加到与 Dart 侧同一个日志文件（用户只需取一个文件）。
    private fun appendDiagnosticLog(line: String) {
        Log.w("ZenFileWatchdog", line)
        try {
            val dir = File("/storage/emulated/0/ZenFile")
            if (!dir.exists()) dir.mkdirs()
            val f = File(dir, "webdav_debug.log")
            val ts = java.text.SimpleDateFormat(
                "yyyy-MM-dd'T'HH:mm:ss.SSS",
                java.util.Locale.US
            ).format(java.util.Date())
            f.appendText("[$ts] $line\n")
        } catch (t: Throwable) {
            Log.w("ZenFileWatchdog", "append failed: ${t.message}")
        }
    }

    // ===== 触摸事件取证（2026-11-28 新增） =====
    //
    // ## 为什么必须加
    //
    // 用户实测（华为畅享 e20）确认：「没反应」的点击**连按下的视觉反馈都没有**，
    // 软键盘里的字符也**根本没进输入框**，且当时界面完全空闲。
    // ⇒ 事件在**到达 Flutter 之前**就没了。
    //
    // 本层日志能一刀切开两种可能：
    // * 这里**有**记录、Flutter 侧**没有** ⇒ 事件进了窗口却没进引擎/框架；
    // * 这里**也没有**记录 ⇒ 事件连 App 的窗口都没进来（被系统层/其它窗口吃掉）。
    //
    // ⚠️ **绝不能在 dispatchTouchEvent 里直接写文件** —— 那是主线程，
    //    同步写 FUSE 外部存储会**自己制造卡顿**（这正是第七轮修掉的坑）。
    //    所以这里只往内存队列里塞字符串，由独立的写盘线程批量落盘。
    // 2026-12-17 触摸/按键取证停用（SMB 与输入问题均已闭环，[touch]/[back-key]
    // 持续落盘 webdav_debug.log 属纯噪音）。需要取证时改回 true 并重装即可。
    private val touchDiagEnabled = false

    private val touchLogQueue = java.util.concurrent.ConcurrentLinkedQueue<String>()

    private fun startTouchLogger() {
        val writer = Thread({
            while (!Thread.currentThread().isInterrupted) {
                try {
                    val sb = StringBuilder()
                    var n = 0
                    while (n < 200) {
                        val line = touchLogQueue.poll() ?: break
                        sb.append(line)
                        n++
                    }
                    if (sb.isNotEmpty()) {
                        val dir = File("/storage/emulated/0/ZenFile")
                        if (!dir.exists()) dir.mkdirs()
                        val f = File(dir, "webdav_debug.log")
                        f.appendText(sb.toString())
                    }
                    Thread.sleep(150)
                } catch (e: InterruptedException) {
                    return@Thread
                } catch (t: Throwable) {
                    // 诊断绝不能影响主流程
                }
            }
        }, "ZenFileTouchLogger")
        writer.isDaemon = true
        writer.start()
    }

    /// 记录每一个进入 **App 窗口** 的触摸事件。
    ///
    /// 关键点：这是 Activity 层的 `dispatchTouchEvent`，**在** View 树之前被调用
    /// ⇒ 「这里有没有记录」= 「触摸有没有到达本 App 的窗口」。
    /// 软键盘自己占一个窗口，它的按键**不会**出现在这里（那是正常的）。
    override fun dispatchTouchEvent(ev: MotionEvent): Boolean {
        val action = ev.actionMasked
        try {
            if (touchDiagEnabled && action != MotionEvent.ACTION_MOVE) {
                val name = when (action) {
                    MotionEvent.ACTION_DOWN -> "DOWN"
                    MotionEvent.ACTION_UP -> "UP"
                    MotionEvent.ACTION_CANCEL -> "CANCEL"
                    MotionEvent.ACTION_POINTER_DOWN -> "PTR_DOWN"
                    MotionEvent.ACTION_POINTER_UP -> "PTR_UP"
                    else -> "a$action"
                }
                touchLogQueue.add(
                    "[touch] $name x=${ev.x.toInt()} y=${ev.y.toInt()} " +
                        "eventTime=${ev.eventTime} downTime=${ev.downTime} " +
                        "wall=${System.currentTimeMillis()} " +
                        "pointers=${ev.pointerCount} " +
                        "tool=${ev.getToolType(ev.actionIndex)} " +
                        "source=${ev.source} buttons=${ev.buttonState}\n"
                )
            }
        } catch (t: Throwable) {
            // 诊断绝不能影响主流程
        }
        val handled = super.dispatchTouchEvent(ev)
        if (touchDiagEnabled && (action == MotionEvent.ACTION_DOWN || action == MotionEvent.ACTION_UP ||
            action == MotionEvent.ACTION_CANCEL
        )) {
            touchLogQueue.add(
                "[touch] dispatch结果 action=$action handled=$handled " +
                    "wall=${System.currentTimeMillis()}\n"
            )
        }
        return handled
    }

    override fun dispatchKeyEvent(event: KeyEvent): Boolean {
        if (touchDiagEnabled && (event.keyCode == KeyEvent.KEYCODE_BACK ||
            event.keyCode == KeyEvent.KEYCODE_ESCAPE
        )) {
            val action = when (event.action) {
                KeyEvent.ACTION_DOWN -> "DOWN"
                KeyEvent.ACTION_UP -> "UP"
                else -> "a${event.action}"
            }
            touchLogQueue.add(
                "[back-key] $action key=${event.keyCode} " +
                    "eventTime=${event.eventTime} downTime=${event.downTime} " +
                    "wall=${System.currentTimeMillis()} repeat=${event.repeatCount}\n"
            )
        }
        return super.dispatchKeyEvent(event)
    }

    @Deprecated("Deprecated in Java")
    override fun onBackPressed() {
        if (touchDiagEnabled) {
            touchLogQueue.add(
                "[back] onBackPressed wall=${System.currentTimeMillis()} " +
                    "uptime=${SystemClock.uptimeMillis()}\n" +
                    Thread.currentThread().stackTrace.take(12).joinToString("\n") + "\n"
            )
        }
        super.onBackPressed()
    }

    /// 结束一次钉图请求并回传结果；重复调用只会生效一次。
    private fun finishIconPin(shortcut: Boolean, value: String) {
        if (shortcut) {
            shortcutTimeout?.let { mainHandler.removeCallbacks(it) }
            shortcutTimeout = null
            val pending = pendingShortcutResult
            pendingShortcutResult = null
            pending?.success(value)
        } else {
            widgetTimeout?.let { mainHandler.removeCallbacks(it) }
            widgetTimeout = null
            val pending = pendingWidgetResult
            pendingWidgetResult = null
            pending?.success(value)
        }
    }

    /// 钉图回调用的 PendingIntent（API 31+ 必须显式声明可变性）。
    private fun iconPinCallback(action: String, requestCode: Int): PendingIntent {
        val flags = PendingIntent.FLAG_UPDATE_CURRENT or
            (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) PendingIntent.FLAG_IMMUTABLE else 0)
        return PendingIntent.getBroadcast(
            this,
            requestCode,
            Intent(action).setPackage(packageName),
            flags
        )
    }

    private val onRequestPermissionResultListener = Shizuku.OnRequestPermissionResultListener { requestCode, grantResult ->
        if (requestCode == SHIZUKU_REQUEST_CODE) {
            val granted = grantResult == PackageManager.PERMISSION_GRANTED
            pendingPermissionResult?.success(granted)
            pendingPermissionResult = null
        }
    }

    /**
     * MainActivity 是 singleTask：ZenFile 已在后台运行时，第三方 App 再次调起选文件
     * **不会**走 onCreate，只会回调到这里。必须重新判定并主动推送给 Dart 侧，
     * 否则用户看到的只是被带到前台的 ZenFile 首页，选文件界面根本不会出现。
     */
    // ⚠️ 参数必须声明为非空 `Intent`：Java 侧是 platform type，写成可空 `Intent?`
    // 会导致「overrides nothing」编译失败（真机构建已实测过一次）。
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        SystemFilePickerBridge.onLaunchIntent(this, intent, notifyDart = true)
        RemoteShortcutBridge.onLaunchIntent(intent, notifyDart = true)
        // 分享目标（SEND / VIEW）：后台复用时主动推给 Dart，见 ShareIntentBridge.kt。
        ShareIntentBridge.onLaunchIntent(intent, notifyDart = true)
    }

    /**
     * 每次回到前台都登记当前 Activity 实例。
     * - 缓存引擎（audio_service）下 Activity 会被销毁重建，setResult/finish 必须打到最新实例；
     * - 是否要进入选文件界面由 Dart 侧在 resumed 时补查 getPickerInfo 决定（见
     *   lib/main.dart 的 _refreshPickerInfoOnResume），这里不重复判定。
     */
    override fun onResume() {
        super.onResume()
        SystemFilePickerBridge.attach(this)
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        // 崩溃取证必须在 super.onCreate() **之前**：那一步会创建 FlutterEngine、
        // 加载 libflutter.so / libmpv.so，正是「启动即崩」的主要发生地。
        // v3.7.7：这里只同步安装未捕获异常兜底；读系统退出记录 / trace 落盘已移到
        // 后台线程，避免 ANR 被杀后重启时再拖长冷启动主线程（见 CrashForensics）。
        CrashForensics.captureOnStartup(this)
        // 系统文件选择器入口：必须在 super.onCreate() **之前**读取 intent —— Dart 侧
        // 启动后会异步查询该状态（getPickerInfo），晚于 onCreate 返回。
        SystemFilePickerBridge.onLaunchIntent(this, intent)
        // 分享目标入口：同样在 super 之前记下原始 URI（Dart 权限就绪后补查）。
        ShareIntentBridge.onLaunchIntent(intent, notifyDart = false)
        // Bugly 异常上报：越早初始化，引擎加载阶段的崩溃越可能被捕获。
        // APP_ID 未填时内部直接跳过（见 BuglyBridge.kt）。
        BuglyBridge.init(this)
        super.onCreate(savedInstanceState)
        // 原生主线程看门狗：与 Dart 侧探针互为印证（Dart 只能看到「堵住了」，
        // 这里能直接看到「堵在哪个栈帧」）。详见 [startMainThreadWatchdog]。
        startMainThreadWatchdog()
        // 触摸事件取证：只入队，落盘由独立线程做（绝不在主线程写文件）。
        // 2026-12-17 停用（touchDiagEnabled=false）：[touch] 日志持续落盘已无必要。
        if (touchDiagEnabled) {
            startTouchLogger()
            touchLogQueue.add(
                "[input] 原生输入取证启动 device=${Build.MANUFACTURER}/${Build.MODEL} " +
                    "sdk=${Build.VERSION.SDK_INT} wall=${System.currentTimeMillis()}\n"
            )
        }
        try {
            Shizuku.addBinderReceivedListenerSticky {
                // Binder ready
            }
            Shizuku.addRequestPermissionResultListener(onRequestPermissionResultListener)
        } catch (e: Exception) {
            e.printStackTrace()
        }

        try {
            val filter = IntentFilter(ACTION_CANCEL_OPERATION)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                registerReceiver(cancelReceiver, filter, Context.RECEIVER_NOT_EXPORTED)
            } else {
                registerReceiver(cancelReceiver, filter)
            }
        } catch (e: Exception) {
            e.printStackTrace()
        }

        // 注册存储卷热插拔监听
        try {
            val storageFilter = IntentFilter().apply {
                addAction(Intent.ACTION_MEDIA_MOUNTED)
                addAction(Intent.ACTION_MEDIA_UNMOUNTED)
                addAction(Intent.ACTION_MEDIA_REMOVED)
                addAction(Intent.ACTION_MEDIA_EJECT)
                addDataScheme("file")
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                registerReceiver(storageReceiver, storageFilter, Context.RECEIVER_NOT_EXPORTED)
            } else {
                registerReceiver(storageReceiver, storageFilter)
            }
        } catch (e: Exception) {
            e.printStackTrace()
        }

        // 注册图标钉住结果接收器（快捷方式 / 小组件的 successCallback 会广播到这里）
        try {
            val pinFilter = IntentFilter().apply {
                addAction(ACTION_ICON_PIN_SHORTCUT)
                addAction(ACTION_ICON_PIN_WIDGET)
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                registerReceiver(iconPinReceiver, pinFilter, Context.RECEIVER_NOT_EXPORTED)
            } else {
                registerReceiver(iconPinReceiver, pinFilter)
            }
        } catch (e: Exception) {
            e.printStackTrace()
        }

        // 启动修复：按用户保存的图标偏好恢复对应启动别名，保证「重启后仍保持所选图标」。
        // 背景：旧版本启用 design_* 备用图标时会把 MainActivityDefault 设为 DISABLED，
        // 组件启用状态跨应用更新持久化；此处统一重置为「仅目标别名启用、其余禁用」，
        // 既修复旧用户升级后丢失桌面图标的问题，也确保新选的备用图标在进程重建后不失效。
        //
        // v3.7.7 冷启动减负：整段移到低优先级后台线程，且只写「状态确实不符」的别名。
        // 原实现每次冷启动都在主线程对 18+ 个别名做同步 setComponentEnabledSetting，
        // 每次都要跨 Binder 让 PackageManager 持久化并广播包状态；在上次进程因 ANR
        // 被杀、系统还在写 trace 的高负载重启里，这段同步工作会明显延长冷启动，叠加
        // 多个 ContentProvider 初始化后可能触发 timeout publishing content providers。
        // 组件启用状态本身是持久化的，正常启动下状态本就正确 ⇒ 绝大多数启动零 Binder 写。
        Thread(Runnable {
            try {
                android.os.Process.setThreadPriority(
                    android.os.Process.THREAD_PRIORITY_BACKGROUND)
            } catch (_: Throwable) {
            }
            try {
                val pm = packageManager
                val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
                val saved = try { prefs.getString("flutter.active_app_icon", "default") } catch (e: Exception) { "default" }
                val aliasMap = mapOf(
                    "classic2" to "com.sequl.zenfile.MainActivityClassic2",
                    "classic3" to "com.sequl.zenfile.MainActivityClassic3",
                    "classic4" to "com.sequl.zenfile.MainActivityClassic4",
                    "cyberpunk" to "com.sequl.zenfile.MainActivityCyberpunk",
                    "glassmorphism" to "com.sequl.zenfile.MainActivityGlassmorphism",
                    "3d_gradient" to "com.sequl.zenfile.MainActivity3DGradient",
                    "glossy_blue" to "com.sequl.zenfile.MainActivityGlossyBlue",
                    "paper_gray" to "com.sequl.zenfile.MainActivityPaperGray",
                    "metal_frost" to "com.sequl.zenfile.MainActivityMetalFrost",
                    "blue_folder" to "com.sequl.zenfile.MainActivityBlueFolder",
                    "blue_folder_white" to "com.sequl.zenfile.MainActivityBlueFolderWhite",
                    "blue_folder_gradient" to "com.sequl.zenfile.MainActivityBlueFolderGradient",
                    "deep_blue_gold" to "com.sequl.zenfile.MainActivityDeepBlueGold",
                    "sunset_zf" to "com.sequl.zenfile.MainActivitySunsetZf",
                    // 深蓝鎏金已升级为默认图标（application icon + MainActivityDefault），
                    // 不再作为备选 alias；原默认图标改为备选（MainActivityOriginal）。
                    "original" to "com.sequl.zenfile.MainActivityOriginal",
                    "m3_expressive" to "com.sequl.zenfile.MainActivityM3Expressive",
                    "minimal_flat" to "com.sequl.zenfile.MainActivityMinimalFlat",
                    "neumorphism" to "com.sequl.zenfile.MainActivityNeumorphism",
                )
                val target = aliasMap[saved] ?: "com.sequl.zenfile.MainActivityDefault"
                // ⚠️ 2026-09-27 事故：新增 4 个备选图标时这里漏同步，切新图标后 saved 在
                // aliasMap 查不到 ⇒ target 回落 default ⇒ 每次启动把 default 重新 ENABLED，
                // 而新 alias 又不在禁用列表里 ⇒ 桌面出现「新图标 + 默认图标」两个入口。
                // allAliases 直接复用 legacyIconAliases()（与 changeAppIcon 同一真源）。
                val allAliases = legacyIconAliases()
                for (alias in allAliases) {
                    val componentName = android.content.ComponentName(this@MainActivity, alias)
                    val desired = if (alias == target) {
                        PackageManager.COMPONENT_ENABLED_STATE_ENABLED
                    } else {
                        PackageManager.COMPONENT_ENABLED_STATE_DISABLED
                    }
                    // 已是目标状态就跳过：避免每次启动都做一次无意义的 Binder 写。
                    if (pm.getComponentEnabledSetting(componentName) == desired) continue
                    pm.setComponentEnabledSetting(componentName, desired, PackageManager.DONT_KILL_APP)
                }
            } catch (e: Exception) {
                e.printStackTrace()
            }
        }, "zenfile-icon-restore").apply {
            isDaemon = true
            priority = Thread.MIN_PRIORITY
            start()
        }
    }

    override fun onDestroy() {
        try {
            Shizuku.removeRequestPermissionResultListener(onRequestPermissionResultListener)
        } catch (e: Exception) {
            e.printStackTrace()
        }
        try {
            unregisterReceiver(cancelReceiver)
        } catch (e: Exception) {
            e.printStackTrace()
        }
        try {
            unregisterReceiver(storageReceiver)
        } catch (e: Exception) {
            e.printStackTrace()
        }
        try {
            unregisterReceiver(iconPinReceiver)
            // 活动销毁时未等到回调 → 视为取消，避免 Dart 侧永久挂起
            finishIconPin(shortcut = true, value = "cancelled")
            finishIconPin(shortcut = false, value = "cancelled")
        } catch (e: Exception) {
            e.printStackTrace()
        }
        try {
            DesktopLyricService.unregister()
        } catch (e: Exception) {
            e.printStackTrace()
        }
        releaseImageReaderSurfaceProducers()
        super.onDestroy()
    }

    // Flutter does not release these before detaching JNI; queued ImageReader callbacks then crash.
    private fun releaseImageReaderSurfaceProducers() {
        try {
            val engine = flutterEngine ?: return
            val renderer = engine.renderer
            val field = renderer.javaClass.getDeclaredField("imageReaderProducers")
            field.isAccessible = true
            val producers = field.get(renderer) as? List<*> ?: return
            val release = producers.firstOrNull()?.javaClass?.getMethod("release") ?: return
            release.isAccessible = true
            producers.toList().forEach { producer -> release.invoke(producer) }
        } catch (e: ReflectiveOperationException) {
            Log.w("MainActivity", "Unable to release ImageReader surface producers", e)
        } catch (e: SecurityException) {
            Log.w("MainActivity", "Unable to release ImageReader surface producers", e)
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == SAF_REQUEST_CODE) {
            val result = safPermissionResult
            safPermissionResult = null
            if (resultCode == RESULT_OK && data != null) {
                val treeUri = data.data
                if (treeUri != null) {
                    try {
                        val takeFlags = Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION
                        contentResolver.takePersistableUriPermission(treeUri, takeFlags)
                        
                        var name = "SAF Drive"
                        val docUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, DocumentsContract.getTreeDocumentId(treeUri))
                        contentResolver.query(docUri, null, null, null, null)?.use { cursor ->
                            val nameIndex = cursor.getColumnIndex(DocumentsContract.Document.COLUMN_DISPLAY_NAME)
                            if (nameIndex != -1 && cursor.moveToFirst()) {
                                name = cursor.getString(nameIndex)
                            }
                        }

                        result?.success(mapOf(
                            "uri" to treeUri.toString(),
                            "name" to name
                        ))
                    } catch (e: Exception) {
                        result?.error("PERMISSION_ERROR", e.message, null)
                    }
                } else {
                    result?.success(null)
                }
            } else {
                result?.success(null)
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // 读取系统当前字体（含系统主题字体）路径，供「跟随系统字体」选项用 FontLoader 注册。
        SystemFontBridge.register(flutterEngine.dartExecutor.binaryMessenger, this)
        storageEventChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, STORAGE_CHANNEL)
        SystemFilePickerBridge.registerChannel(flutterEngine.dartExecutor.binaryMessenger)
        ShareIntentBridge.registerChannel(flutterEngine.dartExecutor.binaryMessenger)
        RemoteShortcutBridge.registerChannel(this, flutterEngine.dartExecutor.binaryMessenger)
        RemoteShortcutBridge.onLaunchIntent(intent, notifyDart = false)
        BuglyBridge.registerChannel(flutterEngine.dartExecutor.binaryMessenger)
        // HEIC/HEIF 安全解码（issue #61）：绕开 engine 的 AndroidImageGenerator，
        // 否则 Java 解码异常会让 engine 在 FML_CHECK 处直接 SIGABRT。
        HeifDecoderBridge.registerChannel(flutterEngine.dartExecutor.binaryMessenger)
        // 系统媒体扫描：App 直接 File I/O 写入公共目录的新文件（复制/剪切、
        // 裁剪保存、解压产物）不会自动进 MediaStore，相册是否显示取决于后续
        // 有没有别的触发扫描的机会。写盘完成后由 Dart 侧调 scanFile 主动索引
        // （与 ES 文件管理器等行为一致）。
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.sequl.zenfile/media_scanner").setMethodCallHandler { call, result ->
            if (call.method == "scan") {
                val paths = call.argument<List<String>>("paths") ?: emptyList()
                if (paths.isNotEmpty()) {
                    MediaScannerConnection.scanFile(this, paths.toTypedArray(), null, null)
                }
                result.success(null)
            } else {
                result.notImplemented()
            }
        }
        pdfRendererChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, PDF_RENDERER_CHANNEL)
        pdfRendererChannel?.setMethodCallHandler { call, rawResult ->
            val result = rawResult.replyOnce()
            when (call.method) {
                "pageCount" -> {
                    val path = call.argument<String>("path")
                    if (path.isNullOrEmpty()) { result.success(0); return@setMethodCallHandler }
                    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.LOLLIPOP) { result.success(0); return@setMethodCallHandler }
                    executor.execute {
                        var renderer: PdfRenderer? = null
                        try {
                            val pfd = openPdfDescriptor(path)
                            renderer = PdfRenderer(pfd)
                            val count = renderer.pageCount
                            runOnUiThread { result.success(count) }
                        } catch (e: Exception) {
                            runOnUiThread { result.success(0) }
                        } finally {
                            try { renderer?.close() } catch (_: Exception) {}
                        }
                    }
                }
                "renderPage" -> {
                    val path = call.argument<String>("path")
                    val index = call.argument<Int>("index") ?: 0
                    val widthPx = call.argument<Int>("width") ?: 1080
                    if (path.isNullOrEmpty()) { result.error("bad_args", "path empty", null); return@setMethodCallHandler }
                    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.LOLLIPOP) { result.error("unsupported", "PdfRenderer requires API 21+", null); return@setMethodCallHandler }
                    executor.execute {
                        var renderer: PdfRenderer? = null
                        try {
                            val pfd = openPdfDescriptor(path)
                            renderer = PdfRenderer(pfd)
                            val pageCount = renderer.pageCount
                            if (index < 0 || index >= pageCount) {
                                runOnUiThread { result.error("bad_index", "index $index out of range [0,$pageCount)", null) }
                                return@execute
                            }
                            val page = renderer.openPage(index)
                            try {
                                val maxW = 2000
                                val maxH = 4000
                                var bw = if (widthPx > 0) widthPx else 1080
                                if (bw > maxW) bw = maxW
                                var scale = bw.toFloat() / page.width.toFloat()
                                var h = (page.height * scale).toInt()
                                if (h > maxH) {
                                    h = maxH
                                    scale = h.toFloat() / page.height.toFloat()
                                    bw = (page.width * scale).toInt()
                                }
                                if (bw < 1) bw = 1
                                if (h < 1) h = 1
                                val bitmap = Bitmap.createBitmap(bw, h, Bitmap.Config.ARGB_8888)
                                bitmap.eraseColor(Color.WHITE)
                                page.render(bitmap, null, null, PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY)
                                val outDir = File(cacheDir, "zenfile_pdf")
                                if (!outDir.exists()) outDir.mkdirs()
                                val safeName = (path.hashCode().toString()) + "_" + index + ".png"
                                val outFile = File(outDir, safeName)
                                FileOutputStream(outFile).use { fos -> bitmap.compress(Bitmap.CompressFormat.PNG, 100, fos) }
                                bitmap.recycle()
                                runOnUiThread { result.success(outFile.absolutePath) }
                            } finally {
                                page.close()
                            }
                        } catch (e: Exception) {
                            runOnUiThread { result.error("render_failed", e.message ?: e.toString(), null) }
                        } finally {
                            try { renderer?.close() } catch (_: Exception) {}
                        }
                    }
                }
                else -> result.notImplemented()
            }
        }
        NativeTransferHelper.register(this, flutterEngine)
        // 原生分享通道：ClipData 双保险修复 vivo 智慧小窗转发后目标应用授权丢失
        // （iQOO 小窗分享 QQ 选好友失败/黑屏，见 ShareHelper.kt 头注释）。
        ShareHelper.register(this, flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, rawResult ->
            val result = rawResult.replyOnce()
            when (call.method) {
                "checkStatus" -> {
                    executor.execute {
                        val isRootAvailable = checkRootAvailable()
                        var isShizukuAvailable = false
                        var shizukuPermissionGranted = false

                        try {
                            if (!Shizuku.pingBinder()) {
                                try {
                                    rikka.shizuku.ShizukuProvider.requestBinderForNonProviderProcess(this)
                                } catch (e: Throwable) {}
                            }
                            isShizukuAvailable = Shizuku.pingBinder()
                            if (isShizukuAvailable) {
                                shizukuPermissionGranted = Shizuku.checkSelfPermission() == PackageManager.PERMISSION_GRANTED
                            }
                        } catch (e: Throwable) {
                            // Shizuku not installed or unavailable
                        }

                        val res = mapOf(
                            "isRootAvailable" to isRootAvailable,
                            "isShizukuAvailable" to isShizukuAvailable,
                            "shizukuPermissionGranted" to shizukuPermissionGranted
                        )
                        runOnUiThread { result.success(res) }
                    }
                }
                "getStorageSpace" -> {
                    val pathArg = call.argument<String>("path")
                    executor.execute {
                        try {
                            val path = pathArg ?: Environment.getExternalStorageDirectory().path
                            val stat = StatFs(path)
                            val blockSize = stat.blockSizeLong
                            val totalBlocks = stat.blockCountLong
                            val availableBlocks = stat.availableBlocksLong

                            val totalBytes = totalBlocks * blockSize
                            val availableBytes = availableBlocks * blockSize
                            val usedBytes = totalBytes - availableBytes

                            val res = mapOf(
                                "totalBytes" to totalBytes,
                                "availableBytes" to availableBytes,
                                "usedBytes" to usedBytes
                            )
                            runOnUiThread { result.success(res) }
                        } catch (e: Exception) {
                            runOnUiThread { result.error("STORAGE_ERROR", e.message, null) }
                        }
                    }
                }
                "requestShizukuPermission" -> {
                    try {
                        if (!Shizuku.pingBinder()) {
                            try {
                                rikka.shizuku.ShizukuProvider.requestBinderForNonProviderProcess(this)
                            } catch (e: Throwable) {}
                        }
                        if (Shizuku.pingBinder()) {
                            if (Shizuku.checkSelfPermission() == PackageManager.PERMISSION_GRANTED) {
                                result.success(true)
                            } else {
                                pendingPermissionResult = result
                                Shizuku.requestPermission(SHIZUKU_REQUEST_CODE)
                            }
                        } else {
                            pendingPermissionResult = result
                            Shizuku.requestPermission(SHIZUKU_REQUEST_CODE)
                        }
                    } catch (e: Throwable) {
                        e.printStackTrace()
                        result.success(false)
                    }
                }
                "runCommand" -> {
                    val command = call.argument<String>("command") ?: ""
                    val useRoot = call.argument<Boolean>("useRoot") ?: false
                    val fallbackSu = call.argument<Boolean>("fallbackSu") ?: false

                    executor.execute {
                        try {
                            val output = runShellCommand(command, useRoot, fallbackSu)
                            runOnUiThread { result.success(output) }
                        } catch (e: Exception) {
                            runOnUiThread { result.error("EXEC_ERROR", e.message, null) }
                        }
                    }
                }
                // 通过反射访问 StorageManager 内部 API 获取存储卷信息
                // 绕过部分 ROM 对 Android/data 的 FUSE 限制
                "getStorageVolumes" -> {
                    executor.execute {
                        try {
                            val sm = applicationContext.getSystemService(Context.STORAGE_SERVICE)
                            val methods = arrayListOf<Map<String, Any>>()

                            // Android 10+ (API 29+)
                            try {
                                val getVolumesMethod = sm::class.java.getMethod("getStorageVolumes")
                                val volumes = getVolumesMethod.invoke(sm) as List<*>
                                for (vol in volumes) {
                                    val volAny = vol as Any
                                    val volMap = mutableMapOf<String, Any>()
                                    // 获取卷的标识信息
                                    try {
                                        val getTypeMethod = volAny::class.java.getMethod("getType")
                                        volMap["type"] = getTypeMethod.invoke(volAny)
                                    } catch (e: Exception) {}
                                    try {
                                        val isEmulatedMethod = volAny::class.java.getMethod("isEmulated")
                                        volMap["isEmulated"] = isEmulatedMethod.invoke(volAny)
                                    } catch (e: Exception) {}
                                    try {
                                        val isMountedMethod = volAny::class.java.getMethod("isMounted")
                                        volMap["isMounted"] = isMountedMethod.invoke(volAny)
                                    } catch (e: Exception) {}
                                    try {
                                        val descriptionMethod = volAny::class.java.getMethod("getDescription")
                                        volMap["description"] = descriptionMethod.invoke(volAny)
                                    } catch (e: Exception) {}
                                    // 获取卷的路径
                                    try {
                                        val getDirectoryMethod = volAny::class.java.getMethod("getDirectory")
                                        val dir = getDirectoryMethod.invoke(volAny) as File?
                                        if (dir != null) {
                                            volMap["path"] = dir.path
                                        }
                                    } catch (e: Exception) {}
                                    try {
                                        val getIdMethod = volAny::class.java.getMethod("getId")
                                        volMap["id"] = getIdMethod.invoke(volAny)
                                    } catch (e: Exception) {}
                                    methods.add(volMap)
                                }
                            } catch (e: Exception) {
                                // getStorageVolumes not available, try legacy methods
                            }

                            // Android 8-9 (API 26-28)
                            if (methods.isEmpty()) {
                                try {
                                    val getVolumeListMethod = sm::class.java.getMethod("getVolumeList")
                                    val volumes = getVolumeListMethod.invoke(sm) as List<*>
                                    for (vol in volumes) {
                                        val volAny = vol as Any
                                        val volMap = mutableMapOf<String, Any>()
                                        try {
                                            val getStateMethod = volAny::class.java.getMethod("getState")
                                            volMap["state"] = getStateMethod.invoke(volAny)
                                        } catch (e: Exception) {}
                                        try {
                                            val getFullPathMethod = volAny::class.java.getMethod("getFullPath")
                                            volMap["path"] = getFullPathMethod.invoke(volAny)
                                        } catch (e: Exception) {}
                                        methods.add(volMap)
                                    }
                                } catch (e: Exception) {}
                            }

                            // Android 7- (API < 26)
                            if (methods.isEmpty()) {
                                try {
                                    val getExternalStorageDirectoryMethod = Environment::class.java.getMethod("getExternalStorageDirectory")
                                    val dir = getExternalStorageDirectoryMethod.invoke(null) as File
                                    methods.add(mapOf("path" to dir.path, "isEmulated" to true))
                                } catch (e: Exception) {}
                            }

                            runOnUiThread { result.success(methods) }
                        } catch (e: Exception) {
                            e.printStackTrace()
                            runOnUiThread { result.error("STORAGE_ERROR", e.message, null) }
                        }
                    }
                }
                // 直接用 Java File API 访问原始路径（绕开 shell，在 app 进程内执行）
                "listRawPath" -> {
                    val rawPathArg = call.argument<String>("path") ?: ""
                    executor.execute {
                        try {
                            val file = File(rawPathArg)
                            val entries = file.list() ?: arrayOf<String>()
                            val listResult = mutableListOf<Map<String, Any>>()
                            for (name in entries) {
                                val child = File(file, name)
                                listResult.add(mapOf(
                                    "name" to name,
                                    "isDirectory" to child.isDirectory,
                                    "length" to child.length(),
                                    "lastModified" to child.lastModified()
                                ))
                            }
                            runOnUiThread { result.success(listResult) }
                        } catch (e: Exception) {
                            e.printStackTrace()
                            runOnUiThread { result.error("RAW_PATH_ERROR", e.message, null) }
                        }
                    }
                }
                                "getFileCreationTime" -> {
                    val pathArg = call.argument<String>("path") ?: ""
                    executor.execute {
                        try {
                            var createdMillis = 0L
                            if (pathArg.isNotEmpty()) {
                                val uri = MediaStore.Files.getContentUri("external")
                                val projection = arrayOf(MediaStore.MediaColumns.DATE_ADDED)
                                val selection = "${MediaStore.MediaColumns.DATA} = ?"
                                val selectionArgs = arrayOf(pathArg)
                                applicationContext.contentResolver
                                    .query(uri, projection, selection, selectionArgs, null)
                                    ?.use { cursor ->
                                        if (cursor.moveToFirst()) {
                                            val idx = cursor.getColumnIndex(MediaStore.MediaColumns.DATE_ADDED)
                                            if (idx >= 0) {
                                                val secs = cursor.getLong(idx)
                                                if (secs > 0L) createdMillis = secs * 1000L
                                            }
                                        }
                                    }
                            }
                            runOnUiThread { result.success(createdMillis) }
                        } catch (e: Exception) {
                            e.printStackTrace()
                            runOnUiThread { result.success(0L) }
                        }
                    }
                }

                "resolveContentUri" -> {
                    val uriString = call.argument<String>("uri") ?: ""
                    executor.execute {
                        try {
                            val uri = Uri.parse(uriString)
                            val contentResolver = applicationContext.contentResolver

                            var fileName = "temp_file"
                            var mimeType = contentResolver.getType(uri) ?: ""

                            contentResolver.query(uri, null, null, null, null)?.use { cursor ->
                                val nameIndex = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                                if (nameIndex != -1 && cursor.moveToFirst()) {
                                    fileName = cursor.getString(nameIndex)
                                }
                            }

                            if (mimeType.isEmpty()) {
                                val ext = MimeTypeMap.getFileExtensionFromUrl(uriString)
                                if (ext != null) {
                                    mimeType = MimeTypeMap.getSingleton().getMimeTypeFromExtension(ext) ?: ""
                                }
                            }

                            // 优先解析文件原始真实路径，避免复制到应用私有缓存（占用额外空间、且“打开所在位置”会错乱）。
                            // 三条解析路径：
                            //  ① DocumentsContract：外部存储文档 URI（其它文件管理器分享的
                            //     content://com.android.externalstorage.documents/...）可从
                            //     document id 精确反解出 /storage/emulated/0/... 路径，
                            //     MediaStore 的 DATA 列对这类 provider 常返回 null；
                            //  ② MediaStore DATA 列：媒体库 URI 的经典路径；
                            //  ③ FileProvider 启发式重建：QQ/微信等私有 provider 的 URI
                            //     （content://<pkg>.fileprovider/<root>/<相对路径>）两条都
                            //     不命中，按「URI 相对路径 + provider 包名」拼出候选真实路径
                            //     逐一验证存在性 —— 真机实测（2026-12-15）：QQ 传的
                            //     .apk.1 经此解析回
                            //     /storage/emulated/0/Android/data/com.tencent.mobileqq/
                            //     Tencent/QQfile_recv/原名，与 NP/ES 行为一致。
                            // 解析结果可读 ⇒ 直接用；不可读但路径明确（典型：Android/data，
                            // MANAGE_EXTERNAL_STORAGE 也过不了 FUSE）⇒ 标记 restricted，
                            // 由 Dart 决定「定位」走受限目录通道、「打开」才按需复制；
                            // 解析不到（WhatsApp 等私有 provider）⇒ 复制进 cache。
                            var realPath: String? = null
                            try {
                                realPath = resolveExternalStorageDocument(uri)
                                if (realPath == null) {
                                    val proj = arrayOf(MediaStore.MediaColumns.DATA)
                                    contentResolver.query(uri, proj, null, null, null)?.use { cursor ->
                                        if (cursor.moveToFirst()) {
                                            val dataIndex = cursor.getColumnIndex(MediaStore.MediaColumns.DATA)
                                            if (dataIndex != -1) {
                                                val p = cursor.getString(dataIndex)
                                                if (!p.isNullOrEmpty() && File(p).exists()) {
                                                    realPath = p
                                                }
                                            }
                                        }
                                    }
                                }
                                if (realPath == null) {
                                    realPath = reconstructPathFromFileProvider(uri, fileName)
                                }
                            } catch (e: Exception) {
                                realPath = null
                            }

                            if (realPath != null) {
                                val readable = File(realPath!!).canRead()
                                val res = mapOf(
                                    "success" to true,
                                    "path" to realPath!!,
                                    "isCache" to false,
                                    "restricted" to !readable,
                                    "fileName" to fileName,
                                    "mimeType" to mimeType
                                )
                                runOnUiThread { result.success(res) }
                            } else {
                                val tempFile = copyContentUriToCache(uri, fileName)
                                    ?: run {
                                        runOnUiThread {
                                            result.error("RESOLVE_ERROR", "Unable to open input stream", null)
                                        }
                                        return@execute
                                    }
                                val res = mapOf(
                                    "success" to true,
                                    "path" to tempFile.absolutePath,
                                    "isCache" to true,
                                    "restricted" to false,
                                    "fileName" to fileName,
                                    "mimeType" to mimeType
                                )
                                runOnUiThread { result.success(res) }
                            }
                        } catch (se: SecurityException) {
                            // 分享方未授予读取权限：无需尝试复制，直接提示用户
                            runOnUiThread { result.error("NO_PERMISSION", se.message, null) }
                        } catch (e: Exception) {
                            e.printStackTrace()
                            runOnUiThread { result.error("RESOLVE_ERROR", e.message, null) }
                        }
                    }
                }

                // 受限目录（Android/data 等）下用户选择「打开」时的按需复制：
                // resolveContentUri 对 restricted 路径不落盘，只有真正要打开内容时才复制。
                "copyContentUriToCache" -> {
                    val uriString = call.argument<String>("uri") ?: ""
                    executor.execute {
                        try {
                            val uri = Uri.parse(uriString)
                            val contentResolver = applicationContext.contentResolver
                            var fileName = "temp_file"
                            contentResolver.query(uri, null, null, null, null)?.use { cursor ->
                                val nameIndex = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                                if (nameIndex != -1 && cursor.moveToFirst()) {
                                    fileName = cursor.getString(nameIndex)
                                }
                            }
                            val tempFile = copyContentUriToCache(uri, fileName)
                                ?: run {
                                    runOnUiThread {
                                        result.error("RESOLVE_ERROR", "Unable to open input stream", null)
                                    }
                                    return@execute
                                }
                            val res = mapOf(
                                "success" to true,
                                "path" to tempFile.absolutePath
                            )
                            runOnUiThread { result.success(res) }
                        } catch (se: SecurityException) {
                            runOnUiThread { result.error("NO_PERMISSION", se.message, null) }
                        } catch (e: Exception) {
                            e.printStackTrace()
                            runOnUiThread { result.error("RESOLVE_ERROR", e.message, null) }
                        }
                    }
                }
                "writeContentUri" -> {
                    val uriString = call.argument<String>("uri") ?: ""
                    val content = call.argument<String>("content") ?: ""
                    executor.execute {
                        try {
                            val uri = Uri.parse(uriString)
                            val contentResolver = applicationContext.contentResolver
                            
                            contentResolver.openOutputStream(uri, "w")?.use { outputStream ->
                                outputStream.write(content.toByteArray(Charsets.UTF_8))
                            }

                            runOnUiThread { result.success(true) }
                        } catch (e: Exception) {
                            e.printStackTrace()
                            runOnUiThread { result.error("WRITE_ERROR", e.message, null) }
                        }
                    }
                }
                "getInstalledApps" -> {
                    val includeSystem = call.argument<Boolean>("includeSystem") ?: false
                    executor.execute {
                        try {
                            val apps = getInstalledApps(includeSystem)
                            runOnUiThread { result.success(apps) }
                        } catch (e: Exception) {
                            runOnUiThread { result.error("APP_LIST_ERROR", e.message, null) }
                        }
                    }
                }
                "getAppIcon" -> {
                    val packageName = call.argument<String>("packageName") ?: ""
                    executor.execute {
                        try {
                            val bytes = getAppIcon(packageName)
                            runOnUiThread { result.success(bytes) }
                        } catch (e: Exception) {
                            runOnUiThread { result.error("ICON_ERROR", e.message, null) }
                        }
                    }
                }
                "getApkIcon" -> {
                    val apkPath = call.argument<String>("apkPath") ?: ""
                    executor.execute {
                        try {
                            val bytes = getApkIcon(apkPath)
                            runOnUiThread { result.success(bytes) }
                        } catch (e: Exception) {
                            runOnUiThread { result.error("ICON_ERROR", e.message, null) }
                        }
                    }
                }
                "launchApp" -> {
                    val packageName = call.argument<String>("packageName") ?: ""
                    executor.execute {
                        try {
                            val pm = packageManager
                            val intent = pm.getLaunchIntentForPackage(packageName)
                            if (intent != null) {
                                startActivity(intent)
                                runOnUiThread { result.success(true) }
                            } else {
                                runOnUiThread { result.error("LAUNCH_ERROR", "Launch intent not found", null) }
                            }
                        } catch (e: Exception) {
                            runOnUiThread { result.error("LAUNCH_ERROR", e.message, null) }
                        }
                    }
                }
                "openAppDetails" -> {
                    val packageName = call.argument<String>("packageName") ?: ""
                    executor.execute {
                        try {
                            val intent = Intent(android.provider.Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                                data = Uri.parse("package:$packageName")
                                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            startActivity(intent)
                            runOnUiThread { result.success(true) }
                        } catch (e: Exception) {
                            runOnUiThread { result.error("DETAILS_ERROR", e.message, null) }
                        }
                    }
                }
                "uninstallApp" -> {
                    val packageName = call.argument<String>("packageName") ?: ""
                    executor.execute {
                        try {
                            val intent = Intent(Intent.ACTION_DELETE).apply {
                                data = Uri.parse("package:$packageName")
                                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            startActivity(intent)
                            runOnUiThread { result.success(true) }
                        } catch (e: Exception) {
                            runOnUiThread { result.error("UNINSTALL_ERROR", e.message, null) }
                        }
                    }
                }
                "installSplitApks" -> {
                    val apkPaths = call.argument<List<String>>("apkPaths") ?: emptyList()
                    installSplitApks(apkPaths, result)
                }
                "installApk" -> {
                    val apkPath = call.argument<String>("apkPath") ?: ""
                    try {
                        val file = java.io.File(apkPath)
                        if (!file.exists()) {
                            result.error("FILE_NOT_FOUND", "APK file not found: $apkPath", null)
                            return@setMethodCallHandler
                        }
                        val uri = androidx.core.content.FileProvider.getUriForFile(
                            this,
                            "${packageName}.fileprovider",
                            file
                        )
                        val intent = android.content.Intent(android.content.Intent.ACTION_VIEW).apply {
                            setDataAndType(uri, "application/vnd.android.package-archive")
                            addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK)
                            addFlags(android.content.Intent.FLAG_GRANT_READ_URI_PERMISSION)
                        }
                        // 优先指定系统包安装器，避免多安装器设备弹出"打开方式"选择器
                        val resolveInfos = packageManager.queryIntentActivities(intent, 0)
                        val systemInstaller = resolveInfos.firstOrNull {
                            it.activityInfo.packageName in setOf(
                                "com.android.packageinstaller",
                                "com.google.android.packageinstaller"
                            )
                        }
                        if (systemInstaller != null) {
                            intent.setPackage(systemInstaller.activityInfo.packageName)
                        }
                        startActivity(intent)
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("INSTALL_ERROR", e.message, null)
                    }
                }
                "checkUsageStatsPermission" -> {
                    val granted = isUsageStatsPermissionGranted()
                    result.success(granted)
                }
                "requestUsageStatsPermission" -> {
                    try {
                        val intent = Intent(android.provider.Settings.ACTION_USAGE_ACCESS_SETTINGS).apply {
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        startActivity(intent)
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("PERMISSION_ERROR", e.message, null)
                    }
                }
                "changeAppIcon" -> {
                    val iconAlias = call.argument<String>("alias") ?: "com.sequl.zenfile.MainActivityDefault"
                    executor.execute {
                        try {
                            // 候选别名 = 硬编码兜底名单 ∪ 动态枚举到的本包 activity-alias。
                            // ⚠️ 历史事故（2026-09-27）：新增 4 个备选图标时只改了 Dart 映射与
                            //    AndroidManifest，漏了这份名单 ⇒ 切到新图标时循环里没有任何一项
                            //    命中目标，于是**全部 alias 被 DISABLED**（含 MainActivityDefault）
                            //    ⇒ 应用再无任何桌面入口，点图标只能进「应用详情」页，只能重装。
                            //    动态枚举让 AndroidManifest 成为唯一真源，以后新增图标不必改这里。
                            val candidates = LinkedHashSet<String>(legacyIconAliases())
                            candidates.addAll(declaredLauncherAliases())

                            // 目标 alias 未声明 ⇒ 直接失败，**绝不执行 disable**：
                            // 宁可这一次切换无效，也不能把启动入口全关掉。
                            if (!candidates.contains(iconAlias)) {
                                runOnUiThread {
                                    result.error(
                                        "ICON_ERROR",
                                        "alias not declared: $iconAlias",
                                        null
                                    )
                                }
                                return@execute
                            }

                            // 顺序：先把目标打开，再关掉其余的。这样即使中途异常或进程被杀，
                            // 应用也一定还有可用的桌面入口。
                            packageManager.setComponentEnabledSetting(
                                ComponentName(packageName, iconAlias),
                                PackageManager.COMPONENT_ENABLED_STATE_ENABLED,
                                PackageManager.DONT_KILL_APP
                            )
                            for (alias in candidates) {
                                if (alias == iconAlias) continue
                                try {
                                    packageManager.setComponentEnabledSetting(
                                        ComponentName(packageName, alias),
                                        PackageManager.COMPONENT_ENABLED_STATE_DISABLED,
                                        PackageManager.DONT_KILL_APP
                                    )
                                } catch (e: Exception) {
                                    // 单个组件失败不影响其余，更不会影响已经打开的入口。
                                    e.printStackTrace()
                                }
                            }

                            // —— 回读核验（防御部分 ROM 的 PackageManager 异步滞后/竞态）——
                            // 目标必须处于 ENABLED，其余候选（含 MainActivityDefault）必须处于
                            // DISABLED。不一致说明本轮设置没有全部落盘，自动重试一轮；
                            // 重试后仍不一致 ⇒ 报错回滚（Dart 侧恢复旧图标），避免桌面出现
                            // 「新图标 + 旧图标」并存的状态。
                            fun iconEnabled(a: String): Boolean =
                                packageManager.getComponentEnabledSetting(
                                    ComponentName(packageName, a)
                                ) == PackageManager.COMPONENT_ENABLED_STATE_ENABLED

                            fun othersDisabled(): Boolean {
                                for (alias in candidates) {
                                    if (alias == iconAlias) continue
                                    if (packageManager.getComponentEnabledSetting(
                                            ComponentName(packageName, alias)
                                        ) != PackageManager.COMPONENT_ENABLED_STATE_DISABLED
                                    ) {
                                        return false
                                    }
                                }
                                return true
                            }

                            var verified = iconEnabled(iconAlias) && othersDisabled()
                            if (!verified) {
                                // 重试一轮：目标 ENABLED、其余 DISABLED（与首次相同顺序）。
                                packageManager.setComponentEnabledSetting(
                                    ComponentName(packageName, iconAlias),
                                    PackageManager.COMPONENT_ENABLED_STATE_ENABLED,
                                    PackageManager.DONT_KILL_APP
                                )
                                for (alias in candidates) {
                                    if (alias == iconAlias) continue
                                    try {
                                        packageManager.setComponentEnabledSetting(
                                            ComponentName(packageName, alias),
                                            PackageManager.COMPONENT_ENABLED_STATE_DISABLED,
                                            PackageManager.DONT_KILL_APP
                                        )
                                    } catch (e: Exception) {
                                        e.printStackTrace()
                                    }
                                }
                                verified = iconEnabled(iconAlias) && othersDisabled()
                            }
                            if (!verified) {
                                runOnUiThread {
                                    result.error(
                                        "ICON_ERROR",
                                        "icon state verification failed after retry",
                                        null
                                    )
                                }
                                return@execute
                            }

                            runOnUiThread { result.success(true) }
                        } catch (e: Exception) {
                            runOnUiThread { result.error("ICON_ERROR", e.message, null) }
                        }
                    }
                }
                "isVpnActive" -> {
                    try {
                        val cm = getSystemService(android.content.Context.CONNECTIVITY_SERVICE) as android.net.ConnectivityManager
                        var active = false
                        if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.M) {
                            val networks = cm.allNetworks
                            for (net in networks) {
                                val caps = cm.getNetworkCapabilities(net)
                                if (caps != null && caps.hasTransport(android.net.NetworkCapabilities.TRANSPORT_VPN)) {
                                    active = true
                                    break
                                }
                            }
                        }
                        result.success(active)
                    } catch (e: Exception) {
                        result.success(false)
                    }
                }
                "generateMediaThumbnail" -> {
                    val filePath = call.argument<String>("filePath") ?: ""
                    val isVideo = call.argument<Boolean>("isVideo") ?: false
                    // ⚠️ 走**专用**的固定线程池，而不是共享的 newCachedThreadPool：
                    //
                    // 缩略图解码是全分辨率操作（见 [decodeThumbnailBytes]），单次可产生
                    // 8~33MB 的位图。共享池是无上限的 newCachedThreadPool，几十个视频
                    // 同时要缩略图就会并发几十个全分辨率解码 ⇒ 原生堆几百 MB ⇒
                    // Android 回调 onTrimMemory ⇒ Dart 侧清空三个缓存 ⇒ 所有缩略图
                    // **重新解码** ⇒ 再来一轮（正反馈死循环，也是「始终排查不出原因」
                    // 的根源之一）。
                    //
                    // 固定 3 线程把并发钉死；排队的任务只是 Runnable，不占线程栈。
                    thumbnailExecutor.execute {
                        try {
                            val bytes = decodeThumbnailBytes(filePath, isVideo)
                            runOnUiThread { result.success(bytes) }
                        } catch (e: Exception) {
                            e.printStackTrace()
                            runOnUiThread { result.success(null) }
                        }
                    }
                }
                "addHomeScreenShortcut" -> {
                    // 把用户「导入的图片」作为桌面快捷方式图标钉到桌面。
                    // 返回字符串（added / cancelled / unsupported / error），方便 Dart 区分
                    // 「用户取消」与「启动器不支持」，不再像旧实现那样无条件谎报成功。
                    val pathArg = call.argument<String>("path")
                    executor.execute {
                        val iconFile = if (!pathArg.isNullOrEmpty()) {
                            File(pathArg)
                        } else {
                            File(applicationContext.filesDir, "custom_icons/custom_app_icon.png")
                        }
                        // 注意：不用 result.error，异常也回传字符串，Dart 侧只需处理一种类型
                        if (!iconFile.exists()) {
                            runOnUiThread { result.success("error") }
                            return@execute
                        }
                        val bitmap = IconImageLoader.loadSquare(iconFile, 432)
                        if (bitmap == null) {
                            runOnUiThread { result.success("error") }
                            return@execute
                        }

                        runOnUiThread {
                            try {
                                if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
                                    // Android 8.0 以下没有 ShortcutManager；旧的
                                    // INSTALL_SHORTCUT 广播在 8.0+ 已被 Launcher 移除接收器，
                                    // 这里如实上报不支持，不再伪造成功。
                                    result.success("unsupported")
                                    return@runOnUiThread
                                }
                                val shortcutManager = getSystemService(Context.SHORTCUT_SERVICE) as? ShortcutManager
                                if (shortcutManager == null || !shortcutManager.isRequestPinShortcutSupported) {
                                    result.success("unsupported")
                                    return@runOnUiThread
                                }
                                if (pendingShortcutResult != null) {
                                    // 上一次请求还没收尾，先结束它，避免 Dart 侧永久挂起
                                    finishIconPin(shortcut = true, value = "cancelled")
                                }

                                // 换图后同步刷新已添加的 1×1 小组件
                                ZenFileIconWidgetProvider.refreshAll(this@MainActivity)

                                val launchIntent = Intent(this@MainActivity, MainActivity::class.java).apply {
                                    action = Intent.ACTION_MAIN
                                    flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
                                }
                                // API 26+ 用自适应位图，避免启动器把普通位图当成「老旧图标」
                                // 再加一层白色底板并缩小；失败则回退普通位图。
                                val icon = try {
                                    Icon.createWithAdaptiveBitmap(bitmap)
                                } catch (e: Exception) {
                                    Icon.createWithBitmap(bitmap)
                                }
                                val shortcutInfo = ShortcutInfo.Builder(this@MainActivity, "zenfile_custom_shortcut")
                                    .setShortLabel("ZenFile")
                                    .setLongLabel("ZenFile")
                                    .setIcon(icon)
                                    .setIntent(launchIntent)
                                    .build()

                                pendingShortcutResult = result
                                // successCallback：只有用户真的点了「添加」才会收到广播
                                shortcutManager.requestPinShortcut(
                                    shortcutInfo,
                                    iconPinCallback(ACTION_ICON_PIN_SHORTCUT, 1001).intentSender
                                )

                                // 超时兜底：用户取消 / 启动器无响应时如实上报 cancelled
                                val timeout = Runnable { finishIconPin(shortcut = true, value = "cancelled") }
                                shortcutTimeout = timeout
                                mainHandler.postDelayed(timeout, ICON_PIN_TIMEOUT_MS)
                            } catch (e: Exception) {
                                if (pendingShortcutResult != null) {
                                    finishIconPin(shortcut = true, value = "error")
                                } else {
                                    result.success("error")
                                }
                            }
                        }
                    }
                }
                "requestPinIconWidget" -> {
                    // 把「导入的图片」作为 1×1 启动小组件钉到桌面。
                    // 小组件由启动器自己绘制，因此不受「主图标必须是编译期资源」的限制，
                    // 且 AppWidget 在所有启动器上都可用（Shortcut 在部分 ROM 上会被禁）。
                    runOnUiThread {
                        try {
                            val widgetManager = AppWidgetManager.getInstance(this@MainActivity)
                            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O ||
                                !widgetManager.isRequestPinAppWidgetSupported
                            ) {
                                result.success("unsupported")
                                return@runOnUiThread
                            }
                            if (pendingWidgetResult != null) {
                                finishIconPin(shortcut = false, value = "cancelled")
                            }

                            // 先用最新图片刷新已存在的小组件，再请求钉新的
                            ZenFileIconWidgetProvider.refreshAll(this@MainActivity)

                            val provider = ComponentName(this@MainActivity, ZenFileIconWidgetProvider::class.java)
                            pendingWidgetResult = result
                            widgetManager.requestPinAppWidget(
                                provider,
                                null,
                                iconPinCallback(ACTION_ICON_PIN_WIDGET, 1002)
                            )

                            val timeout = Runnable { finishIconPin(shortcut = false, value = "cancelled") }
                            widgetTimeout = timeout
                            mainHandler.postDelayed(timeout, ICON_PIN_TIMEOUT_MS)
                        } catch (e: Exception) {
                            if (pendingWidgetResult != null) {
                                finishIconPin(shortcut = false, value = "error")
                            } else {
                                result.success("error")
                            }
                        }
                    }
                }
                "openWithChooser" -> {
                    val path = call.argument<String>("path") ?: ""
                    val mimeType = call.argument<String>("mimeType") ?: ""
                    // 选择器标题由 Dart 侧按「应用内语言」传入（应用语言只作用于 Flutter 层，
                    // 原生拿不到）。为空则交给系统使用其自带的本地化标题。
                    val chooserTitle = call.argument<String>("title")
                    // 非空 = 「始终」记住的默认应用：显式按包名直开（不弹任何选择器）。
                    // 为什么不交给系统解析器记默认：裸 ACTION_VIEW 在视频/音频/图片上普遍
                    // 被系统**预置的默认应用**直接接管，用户根本没机会选第三方应用（2026-11-04）。
                    val targetPackage = call.argument<String>("packageName")
                    // 媒体真实文件名：本地反代 URL 形如 /stream.mp3，不带真实名字，
                    // 外部播放器会拿 URL 路径当标题（用户截图：.168.100.1:5244/dav/%）。
                    // VLC 官方认 "title"，Android 标准 extra 是 EXTRA_TITLE，两者都设。
                    val mediaTitle = call.argument<String>("mediaTitle")
                    executor.execute {
                        try {
                            val intent = Intent(Intent.ACTION_VIEW)
                            val uri: Uri
                            if (path.startsWith("http://") || path.startsWith("https://")) {
                                // HTTP(S) URL — 用于远程流式播放（VLC 等播放器可直接流式播放）
                                uri = Uri.parse(path)
                                // VLC 等播放器的「网络流」Activity 的 intent-filter 声明了
                                // CATEGORY_BROWSABLE；不带它时部分版本匹配不到网络流入口，
                                // 表现为视频能播、音频流（audio/* + http）直接失败。
                                // 该 category 只影响 http(s) URL，本地文件/content 链路不变。
                                intent.addCategory(Intent.CATEGORY_BROWSABLE)
                            } else if (path.startsWith("content://")) {
                                uri = Uri.parse(path)
                            } else {
                                // 本地文件路径 — 通过 FileProvider 转换为 content:// URI
                                val file = File(path)
                                if (!file.exists()) {
                                    runOnUiThread { result.error("FILE_NOT_FOUND", "File not found: $path", null) }
                                    return@execute
                                }
                                val authority = "${packageName}.fileprovider"
                                uri = FileProvider.getUriForFile(this@MainActivity, authority, file)
                                intent.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                            }

                            if (mimeType.isNotEmpty()) {
                                intent.setDataAndType(uri, mimeType)
                            } else {
                                intent.data = uri
                            }
                            if (!mediaTitle.isNullOrEmpty()) {
                                intent.putExtra(Intent.EXTRA_TITLE, mediaTitle)
                                intent.putExtra("title", mediaTitle)
                            }
                            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)

                            if (!targetPackage.isNullOrEmpty()) {
                                // 记住的默认应用：直开。应用已卸载等异常由下方 catch 返回错误，
                                // Dart 侧会回退到系统选择器。
                                intent.setPackage(targetPackage)
                                startActivity(intent)
                            } else {
                                // 使用 Intent.createChooser 强制弹出系统选择器
                                // 即使已设默认应用也会弹出，让用户从所有可用应用中选择
                                val chooser = Intent.createChooser(intent, chooserTitle).apply {
                                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                                }
                                startActivity(chooser)
                            }
                            runOnUiThread { result.success(true) }
                        } catch (e: Exception) {
                            e.printStackTrace()
                            runOnUiThread { result.error("CHOOSER_ERROR", e.message, null) }
                        }
                    }
                }
                "getOpenWithApps" -> {
                    // 查询可打开给定 MIME 的外部应用（供「始终+外部」的应用内选择列表）。
                    // 应用本身已声明 QUERY_ALL_PACKAGES，Android 11+ 也能查到完整列表。
                    //
                    // issue #33 反馈：只按 mimeType 查询会漏掉 intent-filter 里
                    // 声明了 data scheme（content/file）的应用（如 NextPlayer）——
                    // queryIntentActivities 匹配时 intent 无 scheme 则带 scheme 的
                    // filter 不命中。此处做三次查询（仅 type / file:// / content://）
                    // 后按包名合并去重，覆盖全部声明方式。
                    val mimeType = call.argument<String>("mimeType") ?: ""
                    val filePath = call.argument<String>("path") ?: ""
                    executor.execute {
                        try {
                            val pm = packageManager
                            val baseType = mimeType.ifEmpty { "*/*" }
                            val queries = mutableListOf<Intent>()
                            queries.add(Intent(Intent.ACTION_VIEW).apply { type = baseType })
                            if (filePath.isNotEmpty()) {
                                queries.add(
                                    Intent(Intent.ACTION_VIEW).setDataAndType(
                                        Uri.fromFile(java.io.File(filePath)), baseType)
                                )
                                queries.add(
                                    Intent(Intent.ACTION_VIEW).setDataAndType(
                                        Uri.parse("content://zenfile.query" + filePath), baseType)
                                )
                            }
                            val infos = LinkedHashMap<String, ResolveInfo>()
                            for (q in queries) {
                                try {
                                    for (ri in pm.queryIntentActivities(q, 0)) {
                                        infos.putIfAbsent(ri.activityInfo.packageName, ri)
                                    }
                                } catch (_: Exception) {
                                }
                            }
                            val apps = ArrayList<Map<String, Any>>()
                            // 同一包名只保留一个（上面三次查询已按包名合并去重）
                            for (ri in infos.values) {
                                val pkg = ri.activityInfo.packageName
                                // 跳过本应用：列表第一项由下方固定插入（弹窗默认勾选）
                                if (pkg == packageName) continue
                                val label = try {
                                    ri.loadLabel(pm)?.toString()
                                } catch (_: Exception) { null } ?: pkg
                                val isSystem = (ri.activityInfo.applicationInfo.flags
                                        and ApplicationInfo.FLAG_SYSTEM) != 0
                                // 应用图标渲染成 96px PNG：Dart 侧列表要显示真实图标
                                // （参考 ES 文件管理器「选择」弹窗样式）
                                val iconBytes = try {
                                    val drawable = ri.loadIcon(pm)
                                    val size = 96
                                    val bmp = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
                                    val canvas = Canvas(bmp)
                                    drawable.setBounds(0, 0, size, size)
                                    drawable.draw(canvas)
                                    val bos = ByteArrayOutputStream()
                                    bmp.compress(Bitmap.CompressFormat.PNG, 100, bos)
                                    bmp.recycle()
                                    bos.toByteArray()
                                } catch (_: Exception) {
                                    null
                                }
                                apps.add(
                                    mapOf(
                                        "packageName" to pkg,
                                        "label" to label,
                                        "isSystem" to isSystem,
                                        "isSelf" to false,
                                        "icon" to (iconBytes ?: ByteArray(0)),
                                    )
                                )
                            }
                            // 第三方在前、系统应用在后，组内按标签排序，常用选择更靠上
                            apps.sortWith(
                                compareBy(
                                    { if (it["isSystem"] as Boolean) 1 else 0 },
                                    { (it["label"] as String).lowercase() },
                                )
                            )
                            // 本应用固定为第一项（弹窗默认勾选），带真实应用图标。
                            // ⚠️ 必须在排序之后插入，否则会被排到第三方应用中间。
                            val selfIcon = try {
                                val drawable = pm.getApplicationIcon(packageName)
                                val size = 96
                                val bmp = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
                                val canvas = Canvas(bmp)
                                drawable.setBounds(0, 0, size, size)
                                drawable.draw(canvas)
                                val bos = ByteArrayOutputStream()
                                bmp.compress(Bitmap.CompressFormat.PNG, 100, bos)
                                bmp.recycle()
                                bos.toByteArray()
                            } catch (_: Exception) {
                                ByteArray(0)
                            }
                            val selfLabel = try {
                                pm.getApplicationLabel(applicationInfo).toString()
                            } catch (_: Exception) {
                                "ZenFile"
                            }
                            apps.add(
                                0,
                                mapOf(
                                    "packageName" to packageName,
                                    "label" to selfLabel,
                                    "isSystem" to false,
                                    "isSelf" to true,
                                    "icon" to selfIcon,
                                )
                            )
                            runOnUiThread { result.success(apps) }
                        } catch (e: Exception) {
                            e.printStackTrace()
                            runOnUiThread { result.error("QUERY_ERROR", e.message, null) }
                        }
                    }
                }
                "openDirectory" -> {
                    val path = call.argument<String>("path") ?: ""
                    try {
                        val intent = Intent(Intent.ACTION_VIEW)
                        val uri = Uri.parse(path)
                        intent.setDataAndType(uri, "resource/folder")
                        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        startActivity(intent)
                        result.success(true)
                    } catch (e: Exception) {
                        // Fallback: try with DocumentsContract MIME type
                        try {
                            val intent = Intent(Intent.ACTION_VIEW)
                            val uri = Uri.parse(path)
                            intent.setDataAndType(uri, DocumentsContract.Document.MIME_TYPE_DIR)
                            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            startActivity(intent)
                            result.success(true)
                        } catch (e2: Exception) {
                            result.error("OPEN_DIR_FAILED", "Failed to open directory: ${e2.message}", null)
                        }
                    }
                }
                "copyFile" -> {
                    val source = call.argument<String>("source") ?: ""
                    val dest = call.argument<String>("dest") ?: ""
                    executor.execute {
                        try {
                            val sourceFile = File(source)
                            val destFile = File(dest)
                            if (!destFile.parentFile?.exists()!!) {
                                destFile.parentFile?.mkdirs()
                            }
                            // 使用 cp 命令复制，比 Java I/O 更快更可靠
                            val process = ProcessBuilder("cp", source, dest).start()
                            // 用兼容实现替代 waitFor(long, TimeUnit)：后者是 API 26 方法，
                            // 在 API 25 设备上抛 NoSuchMethodError 导致线程池线程崩溃。
                            val completed = waitForProcessCompat(process, 10 * 60 * 1000L)
                            if (completed && process.exitValue() == 0) {
                                runOnUiThread { result.success(true) }
                            } else {
                                process.destroyForcibly()
                                // 降级到 Java I/O
                                try {
                                    sourceFile.inputStream().use { input ->
                                        destFile.outputStream().use { output ->
                                            input.copyTo(output, 65536)
                                        }
                                    }
                                    runOnUiThread { result.success(true) }
                                } catch (e2: Exception) {
                                    e2.printStackTrace()
                                    runOnUiThread { result.error("COPY_FAILED", e2.message, null) }
                                }
                            }
                        } catch (e: Exception) {
                            e.printStackTrace()
                            runOnUiThread { result.error("COPY_FAILED", e.message, null) }
                        }
                    }
                }
                "createZip" -> {
                    val basePath = call.argument<String>("basePath") ?: ""
                    val splitPaths = call.argument<ArrayList<String>>("splitPaths") ?: ArrayList()
                    val destPath = call.argument<String>("destPath") ?: ""
                    executor.execute {
                        try {
                            val destFile = File(destPath)
                            if (!destFile.parentFile?.exists()!!) {
                                destFile.parentFile?.mkdirs()
                            }
                            val fos = FileOutputStream(destFile)
                            val zos = ZipOutputStream(BufferedOutputStream(fos))
                            val buffer = ByteArray(65536)
                            
                            val baseFile = File(basePath)
                            if (baseFile.exists()) {
                                val entry = ZipEntry("base.apk")
                                zos.putNextEntry(entry)
                                baseFile.inputStream().use { input ->
                                    var len: Int
                                    while (input.read(buffer).also { len = it } != -1) {
                                        zos.write(buffer, 0, len)
                                    }
                                }
                                zos.closeEntry()
                            }
                            
                            for (splitPath in splitPaths) {
                                val splitFile = File(splitPath)
                                if (splitFile.exists()) {
                                    val entry = ZipEntry(splitFile.name)
                                    zos.putNextEntry(entry)
                                    splitFile.inputStream().use { input ->
                                        var len: Int
                                        while (input.read(buffer).also { len = it } != -1) {
                                            zos.write(buffer, 0, len)
                                        }
                                    }
                                    zos.closeEntry()
                                }
                            }
                            
                            zos.close()
                            fos.close()
                            runOnUiThread { result.success(true) }
                        } catch (e: Exception) {
                            e.printStackTrace()
                            runOnUiThread { result.error("ZIP_FAILED", e.message, null) }
                        }
                    }
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.sequl.zenfile/saf").setMethodCallHandler { call, rawResult ->
            val result = rawResult.replyOnce()
            when (call.method) {
                "requestSafDirectory" -> {
                    safPermissionResult = result
                    try {
                        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE)
                        startActivityForResult(intent, SAF_REQUEST_CODE)
                    } catch (e: Exception) {
                        safPermissionResult = null
                        result.error("ACTIVITY_NOT_FOUND", "No application found to handle folder selection: ${e.message}", null)
                    }
                }
                // 请求 SAF 权限并定位到指定路径（如 Android/data）
                // 通过 EXTRA_INITIAL_URI 让系统文件选择器直接定位到目标目录
                "requestSafWithInitialUri" -> {
                    safPermissionResult = result
                    try {
                        val initialDocId = call.argument<String>("initialDocId") ?: "primary:Android/data"
                        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE)
                        // 设置初始 URI，让系统文件选择器打开时直接定位到 Android/data
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            val initialUri = DocumentsContract.buildDocumentUri(
                                "com.android.externalstorage.documents",
                                initialDocId
                            )
                            intent.putExtra(DocumentsContract.EXTRA_INITIAL_URI, initialUri)
                        }
                        startActivityForResult(intent, SAF_REQUEST_CODE)
                    } catch (e: Exception) {
                        safPermissionResult = null
                        result.error("ACTIVITY_NOT_FOUND", "No application found to handle folder selection: ${e.message}", null)
                    }
                }
                "listDirectory" -> {
                    val rootUriStr = call.argument<String>("rootUri") ?: ""
                    val pathUriStr = call.argument<String>("pathUri") ?: ""
                    executor.execute {
                        try {
                            val rootUri = Uri.parse(rootUriStr)
                            val targetDocId = if (pathUriStr.isNotEmpty()) {
                                DocumentsContract.getDocumentId(Uri.parse(pathUriStr))
                            } else {
                                DocumentsContract.getTreeDocumentId(rootUri)
                            }
                            
                            val childrenUri = DocumentsContract.buildChildDocumentsUriUsingTree(rootUri, targetDocId)
                            val resultList = mutableListOf<Map<String, Any>>()
                            
                            contentResolver.query(childrenUri, null, null, null, null)?.use { cursor ->
                                val idIndex = cursor.getColumnIndex(DocumentsContract.Document.COLUMN_DOCUMENT_ID)
                                val nameIndex = cursor.getColumnIndex(DocumentsContract.Document.COLUMN_DISPLAY_NAME)
                                val mimeIndex = cursor.getColumnIndex(DocumentsContract.Document.COLUMN_MIME_TYPE)
                                val sizeIndex = cursor.getColumnIndex(DocumentsContract.Document.COLUMN_SIZE)
                                val dateIndex = cursor.getColumnIndex(DocumentsContract.Document.COLUMN_LAST_MODIFIED)
                                
                                while (cursor.moveToNext()) {
                                    val childDocId = if (idIndex != -1) cursor.getString(idIndex) else ""
                                    val childName = if (nameIndex != -1) cursor.getString(nameIndex) else "unnamed"
                                    val mimeType = if (mimeIndex != -1) cursor.getString(mimeIndex) else ""
                                    val size = if (sizeIndex != -1) cursor.getLong(sizeIndex) else 0L
                                    val modified = if (dateIndex != -1) cursor.getLong(dateIndex) else 0L
                                    
                                    val childUri = DocumentsContract.buildDocumentUriUsingTree(rootUri, childDocId)
                                    val isDir = mimeType == DocumentsContract.Document.MIME_TYPE_DIR
                                    
                                    resultList.add(mapOf(
                                        "name" to childName,
                                        "path" to childUri.toString(),
                                        "isDirectory" to isDir,
                                        "size" to size,
                                        "modified" to modified
                                    ))
                                }
                            }
                            runOnUiThread { result.success(resultList) }
                        } catch (e: Exception) {
                            e.printStackTrace()
                            runOnUiThread { result.error("LIST_ERROR", e.message, null) }
                        }
                    }
                }
                "createDirectory" -> {
                    val rootUriStr = call.argument<String>("rootUri") ?: ""
                    val parentUriStr = call.argument<String>("parentUri") ?: ""
                    val name = call.argument<String>("name") ?: "New Folder"
                    executor.execute {
                        try {
                            val rootUri = Uri.parse(rootUriStr)
                            val parentDocId = if (parentUriStr.isNotEmpty()) {
                                DocumentsContract.getDocumentId(Uri.parse(parentUriStr))
                            } else {
                                DocumentsContract.getTreeDocumentId(rootUri)
                            }
                            val parentUri = DocumentsContract.buildDocumentUriUsingTree(rootUri, parentDocId)
                            val newUri = DocumentsContract.createDocument(
                                contentResolver,
                                parentUri,
                                DocumentsContract.Document.MIME_TYPE_DIR,
                                name
                            )
                            runOnUiThread { result.success(newUri?.toString()) }
                        } catch (e: Exception) {
                            runOnUiThread { result.error("CREATE_ERROR", e.message, null) }
                        }
                    }
                }
                "createDocumentFile" -> {
                    // 在 SAF 已授权树内创建空文件（等同于 touch），用于其它应用
                    // Android/{data,obb} 下纯 Shizuku(shell uid 2000) 经 FUSE 无写权限的场景。
                    val rootUriStr = call.argument<String>("rootUri") ?: ""
                    val parentUriStr = call.argument<String>("parentUri") ?: ""
                    val name = call.argument<String>("name") ?: "file"
                    val mimeType = call.argument<String>("mimeType") ?: "application/octet-stream"
                    executor.execute {
                        try {
                            val rootUri = Uri.parse(rootUriStr)
                            val parentDocId = if (parentUriStr.isNotEmpty()) {
                                DocumentsContract.getDocumentId(Uri.parse(parentUriStr))
                            } else {
                                DocumentsContract.getTreeDocumentId(rootUri)
                            }
                            val parentUri = DocumentsContract.buildDocumentUriUsingTree(rootUri, parentDocId)
                            val newUri = DocumentsContract.createDocument(
                                contentResolver,
                                parentUri,
                                mimeType,
                                name
                            )
                            runOnUiThread { result.success(newUri?.toString()) }
                        } catch (e: Exception) {
                            runOnUiThread { result.error("CREATE_ERROR", e.message, null) }
                        }
                    }
                }
                "delete" -> {
                    val rootUriStr = call.argument<String>("rootUri") ?: ""
                    val uriStr = call.argument<String>("uri") ?: ""
                    executor.execute {
                        try {
                            val rootUri = Uri.parse(rootUriStr)
                            val docId = DocumentsContract.getDocumentId(Uri.parse(uriStr))
                            val docUri = DocumentsContract.buildDocumentUriUsingTree(rootUri, docId)
                            val deleted = DocumentsContract.deleteDocument(contentResolver, docUri)
                            runOnUiThread { result.success(deleted) }
                        } catch (e: Exception) {
                            runOnUiThread { result.error("DELETE_ERROR", e.message, null) }
                        }
                    }
                }
                "downloadFile" -> {
                    val rootUriStr = call.argument<String>("rootUri") ?: ""
                    val uriStr = call.argument<String>("uri") ?: ""
                    val localPath = call.argument<String>("localPath") ?: ""
                    executor.execute {
                        try {
                            val rootUri = Uri.parse(rootUriStr)
                            val docId = DocumentsContract.getDocumentId(Uri.parse(uriStr))
                            val docUri = DocumentsContract.buildDocumentUriUsingTree(rootUri, docId)
                            
                            val file = File(localPath)
                            file.parentFile?.mkdirs()
                            
                            contentResolver.openInputStream(docUri)?.use { inputStream ->
                                FileOutputStream(file).use { outputStream ->
                                    inputStream.copyTo(outputStream)
                                }
                            }
                            runOnUiThread { result.success(true) }
                        } catch (e: Exception) {
                            runOnUiThread { result.error("DOWNLOAD_ERROR", e.message, null) }
                        }
                    }
                }
                "downloadSaf" -> {
                    val rootUriStr = call.argument<String>("rootUri") ?: ""
                    val uriStr = call.argument<String>("uri") ?: ""
                    val localPath = call.argument<String>("localPath") ?: ""
                    executor.execute {
                        try {
                            val rootUri = Uri.parse(rootUriStr)
                            val docId = DocumentsContract.getDocumentId(Uri.parse(uriStr))
                            val docUri = DocumentsContract.buildDocumentUriUsingTree(rootUri, docId)
                            val localFile = File(localPath)
                            // 递归下载：文件直接 copy 字节，目录递归其子项（任意深度）。
                            // 用于纯 Shizuku 下压缩位于其它应用 Android/{data,obb} 内的源文件
                            // —— dart:io 读不到内容，必须走 ContentResolver。
                            fun recurse(cr: ContentResolver, baseUri: Uri, nodeDocId: String, outFile: File) {
                                val nodeUri = DocumentsContract.buildDocumentUriUsingTree(baseUri, nodeDocId)
                                val cursor = cr.query(nodeUri, arrayOf(
                                    DocumentsContract.Document.COLUMN_MIME_TYPE,
                                    DocumentsContract.Document.COLUMN_DISPLAY_NAME
                                ), null, null, null)
                                cursor?.use { c ->
                                    if (c.moveToFirst()) {
                                        val mime = c.getString(0) ?: ""
                                        val name = c.getString(1) ?: outFile.name
                                        if (DocumentsContract.Document.MIME_TYPE_DIR == mime) {
                                            outFile.mkdirs()
                                            val childrenUri = DocumentsContract.buildChildDocumentsUriUsingTree(baseUri, nodeDocId)
                                            val childCursor = cr.query(childrenUri, arrayOf(DocumentsContract.Document.COLUMN_DOCUMENT_ID), null, null, null)
                                            childCursor?.use { cc ->
                                                while (cc.moveToNext()) {
                                                    val childDocId = cc.getString(0)
                                                    var childName = childDocId
                                                    val childUri = DocumentsContract.buildDocumentUriUsingTree(baseUri, childDocId)
                                                    val nameCursor = cr.query(childUri, arrayOf(DocumentsContract.Document.COLUMN_DISPLAY_NAME), null, null, null)
                                                    nameCursor?.use { nc -> if (nc.moveToFirst()) childName = nc.getString(0) ?: childDocId }
                                                    recurse(cr, baseUri, childDocId, File(outFile, childName))
                                                }
                                            }
                                        } else {
                                            outFile.parentFile?.mkdirs()
                                            cr.openInputStream(nodeUri)?.use { input ->
                                                FileOutputStream(outFile).use { output -> input.copyTo(output) }
                                            }
                                        }
                                    }
                                }
                            }
                            recurse(contentResolver, rootUri, docId, localFile)
                            runOnUiThread { result.success(true) }
                        } catch (e: Exception) {
                            e.printStackTrace()
                            runOnUiThread { result.error("DOWNLOAD_ERROR", e.message, null) }
                        }
                    }
                }
                "uploadFile" -> {
                    val rootUriStr = call.argument<String>("rootUri") ?: ""
                    val parentUriStr = call.argument<String>("parentUri") ?: ""
                    val localPath = call.argument<String>("localPath") ?: ""
                    val fileName = call.argument<String>("fileName") ?: "file"
                    executor.execute {
                        try {
                            val rootUri = Uri.parse(rootUriStr)
                            val parentDocId = if (parentUriStr.isNotEmpty()) {
                                DocumentsContract.getDocumentId(Uri.parse(parentUriStr))
                            } else {
                                DocumentsContract.getTreeDocumentId(rootUri)
                            }
                            val parentUri = DocumentsContract.buildDocumentUriUsingTree(rootUri, parentDocId)
                            
                            val ext = fileName.substringAfterLast(".", "")
                            val mimeType = if (ext.isNotEmpty()) {
                                MimeTypeMap.getSingleton().getMimeTypeFromExtension(ext.lowercase()) ?: "application/octet-stream"
                            } else {
                                "application/octet-stream"
                            }
                            
                            val docUri = DocumentsContract.createDocument(
                                contentResolver,
                                parentUri,
                                mimeType,
                                fileName
                            )
                            
                            if (docUri != null) {
                                val file = File(localPath)
                                contentResolver.openOutputStream(docUri)?.use { outputStream ->
                                    file.inputStream().use { inputStream ->
                                        inputStream.copyTo(outputStream)
                                    }
                                }
                                runOnUiThread { result.success(true) }
                            } else {
                                runOnUiThread { result.error("UPLOAD_ERROR", "Failed to create document in tree", null) }
                            }
                        } catch (e: Exception) {
                            runOnUiThread { result.error("UPLOAD_ERROR", e.message, null) }
                        }
                    }
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.sequl.zenfile/gesture_exclusion").setMethodCallHandler { call, rawResult ->
            val result = rawResult.replyOnce()
            if (call.method == "setSystemGestureExclusionRects") {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    val rectsArg = call.argument<List<Map<String, Int>>>("rects")
                    val exclusionRects = mutableListOf<android.graphics.Rect>()
                    if (rectsArg != null) {
                        for (r in rectsArg) {
                            val left = r["left"] ?: 0
                            val top = r["top"] ?: 0
                            val right = r["right"] ?: 0
                            val bottom = r["bottom"] ?: 0
                            exclusionRects.add(android.graphics.Rect(left, top, right, bottom))
                        }
                    }
                    runOnUiThread {
                        try {
                            window.decorView.systemGestureExclusionRects = exclusionRects
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("ERROR", e.message, null)
                        }
                    }
                } else {
                    result.success(false)
                }
            } else {
                result.notImplemented()
            }
        }

        val ftpServiceChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.sequl.zenfile/ftp_service")
        FtpForegroundService.timeoutChannel = ftpServiceChannel
        ftpServiceChannel.setMethodCallHandler { call, rawResult ->
            val result = rawResult.replyOnce()
            when (call.method) {
                "startFtpService" -> {
                    val ip = call.argument<String>("ip") ?: "127.0.0.1"
                    val port = call.argument<Int>("port") ?: 9999
                    val title = call.argument<String>("title") ?: "ZenFile FTP Server"
                    val contentText = call.argument<String>("contentText") ?: "Running at ftp://$ip:$port"
                    try {
                        val intent = Intent(this, FtpForegroundService::class.java).apply {
                            putExtra("ip", ip)
                            putExtra("port", port)
                            putExtra("title", title)
                            putExtra("contentText", contentText)
                        }
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            startForegroundService(intent)
                        } else {
                            startService(intent)
                        }
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("START_FAILED", e.message, null)
                    }
                }
                "stopFtpService" -> {
                    try {
                        val intent = Intent(this, FtpForegroundService::class.java)
                        stopService(intent)
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("STOP_FAILED", e.message, null)
                    }
                }
                else -> result.notImplemented()
            }
        }

        // 原地加密目录实时监听（新文件自动加密）：Dart 下发监听表，
        // 原生 FileObserver 事件经 CryptWatchForegroundService.eventChannel 回传 Dart。
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.sequl.zenfile/crypt_watch").apply {
            CryptWatchForegroundService.eventChannel = this
            setMethodCallHandler { call, rawResult ->
            val result = rawResult.replyOnce()
                when (call.method) {
                    "start" -> {
                        val paths = call.argument<List<String>>("paths") ?: emptyList()
                        // ⚠️ 2026-10-03 修复：此前漏传 pendingPaths ⇒ Service 端
                        // getStringArrayExtra("pendingPaths") 恒为 null ⇒ pending 监听
                        // 从未注册 ⇒ 相机重建的同名明文目录（merge 后被删再重建）运行中
                        // 永远无人监听，只有重启时的 catch-up 兜底才会合并。
                        val pendingPaths =
                            call.argument<List<String>>("pendingPaths") ?: emptyList()
                        val title = call.argument<String>("title") ?: "ZenFile 自动加密"
                        val contentText = call.argument<String>("contentText") ?: "正在保护已加密目录"
                        try {
                            val intent = Intent(this@MainActivity, CryptWatchForegroundService::class.java).apply {
                                putExtra("action", "start")
                                putExtra("paths", paths.toTypedArray())
                                putExtra("pendingPaths", pendingPaths.toTypedArray())
                                putExtra("title", title)
                                putExtra("contentText", contentText)
                            }
                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                                startForegroundService(intent)
                            } else {
                                startService(intent)
                            }
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("START_FAILED", e.message, null)
                        }
                    }
                    "stop" -> {
                        try {
                            val intent = Intent(this@MainActivity, CryptWatchForegroundService::class.java).apply {
                                putExtra("action", "stop")
                            }
                            startService(intent)
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("STOP_FAILED", e.message, null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
        }

        val webSharingChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.sequl.zenfile/web_sharing_service")
        WebSharingForegroundService.timeoutChannel = webSharingChannel
        webSharingChannel.setMethodCallHandler { call, rawResult ->
            val result = rawResult.replyOnce()
            when (call.method) {
                "startWebSharingService" -> {
                    val url = call.argument<String>("url") ?: "http://127.0.0.1:8080"
                    val isInternet = call.argument<Boolean>("isInternet") ?: false
                    val title = call.argument<String>("title") ?: if (isInternet) "ZenFile Internet Web Share" else "ZenFile Local Web Share"
                    val contentText = call.argument<String>("contentText") ?: "Running at $url"
                    try {
                        val intent = Intent(this, WebSharingForegroundService::class.java).apply {
                            putExtra("url", url)
                            putExtra("isInternet", isInternet)
                            putExtra("title", title)
                            putExtra("contentText", contentText)
                        }
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            startForegroundService(intent)
                        } else {
                            startService(intent)
                        }
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("START_FAILED", e.message, null)
                    }
                }
                "stopWebSharingService" -> {
                    try {
                        val intent = Intent(this, WebSharingForegroundService::class.java)
                        stopService(intent)
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("STOP_FAILED", e.message, null)
                    }
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.sequl.zenfile/permissions").setMethodCallHandler { call, rawResult ->
            val result = rawResult.replyOnce()
            when (call.method) {
                "openManageExternalStorageSettings" -> {
                    try {
                        // 直接跳转到本应用的所有文件访问权限详情页
                        // 使用 ACTION_MANAGE_APP_ALL_FILES_ACCESS_PERMISSION + package URI，
                        // 而不是 ACTION_MANAGE_ALL_FILES_ACCESS_PERMISSION（后者显示所有应用列表）
                        val intent = Intent(
                            android.provider.Settings.ACTION_MANAGE_APP_ALL_FILES_ACCESS_PERMISSION,
                            Uri.parse("package:${packageName}")
                        ).apply {
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        startActivity(intent)
                        result.success(true)
                    } catch (e: Exception) {
                        // 备用方案1：打开所有应用列表页面
                        try {
                            val intent = Intent(android.provider.Settings.ACTION_MANAGE_ALL_FILES_ACCESS_PERMISSION).apply {
                                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            startActivity(intent)
                            result.success(true)
                        } catch (e2: Exception) {
                            // 备用方案2：打开应用详情设置页
                            try {
                                val intent = Intent(android.provider.Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                                    data = Uri.parse("package:${packageName}")
                                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                                }
                                startActivity(intent)
                                result.success(true)
                            } catch (ex: Exception) {
                                result.error("OPEN_SETTINGS_FAILED", ex.message, null)
                            }
                        }
                    }
                }
                "isManageExternalStorageGranted" -> {
                    // 使用原生 Android API 直接检查权限，绕过 permission_handler 的缓存问题
                    val granted = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                        android.os.Environment.isExternalStorageManager()
                    } else {
                        // Android 10 及以下不需要 MANAGE_EXTERNAL_STORAGE
                        true
                    }
                    result.success(granted)
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.sequl.zenfile/smb").setMethodCallHandler { call, rawResult ->
            val result = rawResult.replyOnce()
            val smb = SmbService.instance
            executor.execute {
                try {
                    when (call.method) {
                        "connect" -> {
                            val host = call.argument<String>("host") ?: ""
                            val port = call.argument<Int>("port") ?: 445
                            val username = call.argument<String>("username") ?: ""
                            val password = call.argument<String>("password") ?: ""
                            val domain = call.argument<String>("domain") ?: ""
                            // 逐连接 SOCKS5 代理（访问虚拟内网里的 SMB 服务器）
                            val proxyHost = call.argument<String>("proxyHost")
                            val proxyPort = call.argument<Int>("proxyPort")
                            val proxyUsername = call.argument<String>("proxyUsername")
                            val proxyPassword = call.argument<String>("proxyPassword")
                            val sessionId = smb.connect(
                                host, port, username, password, domain,
                                proxyHost = proxyHost, proxyPort = proxyPort,
                                proxyUsername = proxyUsername, proxyPassword = proxyPassword,
                            )
                            runOnUiThread { result.success(sessionId) }
                        }
                        "listDirectory" -> {
                            val sessionId = call.argument<String>("sessionId") ?: ""
                            val path = call.argument<String>("path") ?: "/"
                            val forceRefresh = call.argument<Boolean>("forceRefresh") ?: false
                            val items = smb.listDirectory(sessionId, path, forceRefresh)
                            runOnUiThread { result.success(items) }
                        }
                        "createDirectory" -> {
                            val sessionId = call.argument<String>("sessionId") ?: ""
                            val path = call.argument<String>("path") ?: ""
                            val res = smb.createDirectory(sessionId, path)
                            runOnUiThread { result.success(res) }
                        }
                        // 共享枚举取证（issue #55）：根目录为空时 Dart 侧取这段
                        // 文本落盘 + 反馈附件上传。只读内存，不触发枚举。
                        "getShareEnumDiag" -> {
                            val sessionId = call.argument<String>("sessionId") ?: ""
                            val diag = smb.shareEnumDiag(sessionId)
                            runOnUiThread { result.success(diag) }
                        }
                        "createFile" -> {
                            val sessionId = call.argument<String>("sessionId") ?: ""
                            val path = call.argument<String>("path") ?: ""
                            val res = smb.createFile(sessionId, path)
                            runOnUiThread { result.success(res) }
                        }
                        "delete" -> {
                            val sessionId = call.argument<String>("sessionId") ?: ""
                            val path = call.argument<String>("path") ?: ""
                            val isDir = call.argument<Boolean>("isDir") ?: false
                            val res = smb.delete(sessionId, path, isDir)
                            runOnUiThread { result.success(res) }
                        }
                        "rename" -> {
                            val sessionId = call.argument<String>("sessionId") ?: ""
                            val oldPath = call.argument<String>("oldPath") ?: ""
                            val newPath = call.argument<String>("newPath") ?: ""
                            val res = smb.rename(sessionId, oldPath, newPath)
                            runOnUiThread { result.success(res) }
                        }
                        "downloadFile" -> {
                            val sessionId = call.argument<String>("sessionId") ?: ""
                            val remotePath = call.argument<String>("remotePath") ?: ""
                            val localPath = call.argument<String>("localPath") ?: ""
                            val pipelined = call.argument<Boolean>("pipelined") ?: true
                            val res = smb.downloadFile(sessionId, remotePath, localPath, pipelined)
                            runOnUiThread { result.success(res) }
                        }
                        "downloadRange" -> {
                            val sessionId = call.argument<String>("sessionId") ?: ""
                            val remotePath = call.argument<String>("remotePath") ?: ""
                            val localPath = call.argument<String>("localPath") ?: ""
                            val startByte = (call.argument<Number>("startByte") ?: 0).toLong()
                            val length = (call.argument<Number>("length") ?: 0).toLong()
                            val res = smb.downloadRange(sessionId, remotePath, localPath, startByte, length)
                            runOnUiThread { result.success(res) }
                        }
                        "uploadFile" -> {
                            val sessionId = call.argument<String>("sessionId") ?: ""
                            val localPath = call.argument<String>("localPath") ?: ""
                            val remotePath = call.argument<String>("remotePath") ?: ""
                            val res = smb.uploadFile(sessionId, localPath, remotePath)
                            runOnUiThread { result.success(res) }
                        }
                        "getFileSize" -> {
                            val sessionId = call.argument<String>("sessionId") ?: ""
                            val remotePath = call.argument<String>("remotePath") ?: ""
                            val size = smb.getFileSize(sessionId, remotePath)
                            runOnUiThread { result.success(size) }
                        }
                        "cancelTransfer" -> {
                            val sessionId = call.argument<String>("sessionId") ?: ""
                            smb.cancelTransfer(sessionId)
                            runOnUiThread { result.success(true) }
                        }
                        "resetCancel" -> {
                            val sessionId = call.argument<String>("sessionId") ?: ""
                            smb.resetCancel(sessionId)
                            runOnUiThread { result.success(true) }
                        }
                        "getTransferProgress" -> {
                            val sessionId = call.argument<String>("sessionId") ?: ""
                            val p = smb.getTransferProgress(sessionId)
                            runOnUiThread { result.success(p) }
                        }
                        "isAlive" -> {
                            // 会话存活探测：应用切到后台后 Dart 侧不能只信自己的「已连接」标记，
                            // 这里读 smbj Connection 的真实状态（SmbService.isAlive）。
                            val sessionId = call.argument<String>("sessionId") ?: ""
                            val alive = smb.isAlive(sessionId)
                            runOnUiThread { result.success(alive) }
                        }
                        "disconnect" -> {
                            val sessionId = call.argument<String>("sessionId") ?: ""
                            val res = smb.disconnect(sessionId)
                            runOnUiThread { result.success(res) }
                        }
                        else -> runOnUiThread { result.notImplemented() }
                    }
                } catch (e: Throwable) {
                    e.printStackTrace()
                    // ⚠️ Dart 侧的会话失效判定（isRemoteConnectionLostError）靠**错误
                    // 消息文本**匹配关键词（"connection reset" / "Socket timeout" 等）。
                    // SmbService 各处用自定义 Exception 包装 smbj 异常，底层错误只留在
                    // cause 链里 —— 只回传 e.message 会把关键证据全部丢掉，快速失败类
                    // 断连（RST/网络切换）在 Dart 侧匹配不到任何 marker，自动重建分支
                    // 永远不触发，远程页面表现为「冻结」只能重启应用（2026-10-03 排查
                    // 结论：云电脑 SMB 直连 vs 路由器子网代理的差异正是命中此坑）。
                    // 这里把整条 cause 链的消息拍平进 message 一并回传。
                    val sb = StringBuilder(e.message ?: e.toString())
                    var curCause = e.cause
                    while (curCause != null) {
                        val m = curCause.message
                        if (!m.isNullOrBlank() && sb.indexOf(m) < 0) sb.append(" <- ").append(m)
                        curCause = curCause.cause
                    }
                    runOnUiThread { result.error("SMB_ERROR", sb.toString(), null) }
                }
            }
        }

        // 原生 SSH/SFTP 通道（JSch，硬件加速加解密）
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.sequl.zenfile/sftpNative").setMethodCallHandler { call, rawResult ->
            val result = rawResult.replyOnce()
            val ssh = SshSftpService.instance
            // 注入私有目录供 TOFU known_hosts 使用（首次记录主机指纹，之后防 MITM）
            if (ssh.appFilesDir == null) {
                ssh.appFilesDir = applicationContext.filesDir
            }
            executor.execute {
                try {
                    when (call.method) {
                        "connect" -> {
                            val host = call.argument<String>("host") ?: ""
                            val port = call.argument<Int>("port") ?: 22
                            val username = call.argument<String>("username") ?: ""
                            val password = call.argument<String>("password") ?: ""
                            val sshKeyPath = call.argument<String>("sshKeyPath")
                            val sshKeyPassword = call.argument<String>("sshKeyPassword")
                            // 逐连接 SOCKS5 代理（访问虚拟内网里的 SFTP 服务器）。
                            val proxyHost = call.argument<String>("proxyHost")
                            val proxyPort = call.argument<Int>("proxyPort")
                            val proxyUsername = call.argument<String>("proxyUsername")
                            val proxyPassword = call.argument<String>("proxyPassword")
                            val id = ssh.connect(
                                host, port, username, password, sshKeyPath, sshKeyPassword,
                                proxyHost = proxyHost, proxyPort = proxyPort,
                                proxyUsername = proxyUsername, proxyPassword = proxyPassword,
                            )
                            runOnUiThread { result.success(id) }
                        }
                        "listDirectory" -> {
                            val id = call.argument<String>("sessionId") ?: ""
                            val path = call.argument<String>("path") ?: "/"
                            val forceRefresh = call.argument<Boolean>("forceRefresh") ?: false
                            val items = ssh.listDirectory(id, path, forceRefresh)
                            runOnUiThread { result.success(items) }
                        }
                        "createDirectory" -> {
                            val id = call.argument<String>("sessionId") ?: ""
                            val path = call.argument<String>("path") ?: ""
                            ssh.createDirectory(id, path)
                            runOnUiThread { result.success(true) }
                        }
                        "createFile" -> {
                            val id = call.argument<String>("sessionId") ?: ""
                            val path = call.argument<String>("path") ?: ""
                            ssh.createFile(id, path)
                            runOnUiThread { result.success(true) }
                        }
                        "delete" -> {
                            val id = call.argument<String>("sessionId") ?: ""
                            val path = call.argument<String>("path") ?: ""
                            val isDir = call.argument<Boolean>("isDir") ?: false
                            ssh.delete(id, path, isDir)
                            runOnUiThread { result.success(true) }
                        }
                        "rename" -> {
                            val id = call.argument<String>("sessionId") ?: ""
                            val oldPath = call.argument<String>("oldPath") ?: ""
                            val newPath = call.argument<String>("newPath") ?: ""
                            ssh.rename(id, oldPath, newPath)
                            runOnUiThread { result.success(true) }
                        }
                        "downloadFile" -> {
                            val id = call.argument<String>("sessionId") ?: ""
                            val remotePath = call.argument<String>("remotePath") ?: ""
                            val localPath = call.argument<String>("localPath") ?: ""
                            val ok = ssh.downloadFile(id, remotePath, localPath)
                            runOnUiThread { result.success(ok) }
                        }
                        "downloadRange" -> {
                            val id = call.argument<String>("sessionId") ?: ""
                            val remotePath = call.argument<String>("remotePath") ?: ""
                            val localPath = call.argument<String>("localPath") ?: ""
                            val startByte = (call.argument<Number>("startByte") ?: 0).toLong()
                            val length = (call.argument<Number>("length") ?: 0).toLong()
                            ssh.downloadRange(id, remotePath, localPath, startByte, length)
                            runOnUiThread { result.success(true) }
                        }
                        "uploadFile" -> {
                            val id = call.argument<String>("sessionId") ?: ""
                            val localPath = call.argument<String>("localPath") ?: ""
                            val remotePath = call.argument<String>("remotePath") ?: ""
                            val ok = ssh.uploadFile(id, localPath, remotePath)
                            runOnUiThread { result.success(ok) }
                        }
                        "isAlive" -> {
                            // 会话存活探测：应用切到后台后 Dart 侧不能只信自己的「已连接」标记，
                            // 这里读 JSch Session 的真实状态（SshSftpService.isAlive）。
                            val sessionId = call.argument<String>("sessionId") ?: ""
                            val alive = ssh.isAlive(sessionId)
                            runOnUiThread { result.success(alive) }
                        }
                        "getFileSize" -> {
                            val id = call.argument<String>("sessionId") ?: ""
                            val remotePath = call.argument<String>("remotePath") ?: ""
                            val size = ssh.getFileSize(id, remotePath)
                            runOnUiThread { result.success(size) }
                        }
                        "getProgress" -> {
                            val id = call.argument<String>("sessionId") ?: ""
                            val p = ssh.getProgress(id)
                            runOnUiThread { result.success(p) }
                        }
                        "cancelTransfer" -> {
                            val id = call.argument<String>("sessionId") ?: ""
                            ssh.cancelTransfer(id)
                            runOnUiThread { result.success(true) }
                        }
                        "resetCancel" -> {
                            val id = call.argument<String>("sessionId") ?: ""
                            ssh.resetCancel(id)
                            runOnUiThread { result.success(true) }
                        }
                        "disconnect" -> {
                            val id = call.argument<String>("sessionId") ?: ""
                            ssh.disconnect(id)
                            runOnUiThread { result.success(true) }
                        }
                        else -> runOnUiThread { result.notImplemented() }
                    }
                } catch (e: Throwable) {
                    e.printStackTrace()
                    runOnUiThread { result.error("SSH_ERROR", e.message ?: e.toString(), null) }
                }
            }
        }

        // 桌面歌词悬浮窗服务
        DesktopLyricService.register(this, flutterEngine.dartExecutor.binaryMessenger)

        // 快传 WiFi Direct (P2P) 原生封装：设备发现/连接/GO IP
        QuickTransferP2pPlugin.register(this, flutterEngine.dartExecutor.binaryMessenger)

        // 全屏视频 edge-to-edge：让视频画面延伸到系统手势导航区，消除左侧固定黑边。
        // 普通页面仍由 Flutter SafeArea 处理避让；仅视频全屏时启用。
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.sequl.zenfile/edge_to_edge").setMethodCallHandler { call, rawResult ->
            val result = rawResult.replyOnce()
            try {
                val window = window
                if (call.method == "enable") {
                    // 关键：允许窗口延伸进刘海/挖孔区域。默认 default 模式在横屏下
                    // 会强制 letterbox（摄像头整条侧边留黑），且黑边画在窗口外，
                    // FLAG_LAYOUT_NO_LIMITS / setDecorFitsSystemWindows 均无法覆盖，
                    // 必须显式设置 cutout mode 才能铺满全屏。
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                        val attrs = window.attributes
                        attrs.layoutInDisplayCutoutMode =
                            android.view.WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
                        window.attributes = attrs
                    }
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                        // Android 11+：WindowInsetsController 控制 behavior
                        window.setDecorFitsSystemWindows(false)
                        val controller = window.insetsController
                        if (controller != null) {
                            controller.systemBarsBehavior =
                                android.view.WindowInsetsController.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
                        }
                    } else {
                        @Suppress("DEPRECATION")
                        val flags = (
                            android.view.WindowManager.LayoutParams.FLAG_LAYOUT_NO_LIMITS
                                or android.view.WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN
                                or android.view.WindowManager.LayoutParams.FLAG_TRANSLUCENT_NAVIGATION
                            )
                        @Suppress("DEPRECATION")
                        window.addFlags(flags)
                    }
                    result.success(true)
                } else if (call.method == "disable") {
                    // 退出全屏：恢复默认 cutout 避让（交还系统处理）。
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                        val attrs = window.attributes
                        attrs.layoutInDisplayCutoutMode =
                            android.view.WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_DEFAULT
                        window.attributes = attrs
                    }
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                        window.setDecorFitsSystemWindows(true)
                    } else {
                        @Suppress("DEPRECATION")
                        window.clearFlags(
                            android.view.WindowManager.LayoutParams.FLAG_LAYOUT_NO_LIMITS
                                or android.view.WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN
                                or android.view.WindowManager.LayoutParams.FLAG_TRANSLUCENT_NAVIGATION,
                        )
                    }
                    result.success(true)
                } else {
                    result.notImplemented()
                }
            } catch (e: Exception) {
                result.error("EDGE_TO_EDGE_ERROR", e.message, null)
            }
        }

        notificationsChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.sequl.zenfile/notifications")
        // 分贝仪：AudioRecord 实时采集麦克风音量
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.sequl.zenfile/decibel_meter").setMethodCallHandler { call, rawResult ->
            val result = rawResult.replyOnce()
            when (call.method) {
                "start" -> {
                    startDecibelMeter()
                    result.success(null)
                }
                "stop" -> {
                    stopDecibelMeter()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
        notificationsChannel?.setMethodCallHandler { call, rawResult ->
            val result = rawResult.replyOnce()
            val notificationManager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            val channelId = "zenfile_archive_channel"
            val channelName = "ZenFile Archive Operations"

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val channel = NotificationChannel(channelId, channelName, NotificationManager.IMPORTANCE_LOW).apply {
                    description = "Shows progress of file compression and extraction"
                }
                notificationManager.createNotificationChannel(channel)
            }

            when (call.method) {
                "showProgressNotification" -> {
                    val id = call.argument<Int>("id") ?: 100
                    val title = call.argument<String>("title") ?: "Processing..."
                    val message = call.argument<String>("message") ?: ""
                    val progress = call.argument<Int>("progress") ?: 0
                    val max = call.argument<Int>("max") ?: 100
                    val indeterminate = call.argument<Boolean>("indeterminate") ?: false
                    // 通知动作按钮文案由 Dart 侧按应用内语言传入（原生无 locale 变体资源）
                    val openLabel = call.argument<String>("openLabel") ?: "Open"
                    val cancelLabel = call.argument<String>("cancelLabel") ?: "Cancel"

                    var iconId = applicationContext.resources.getIdentifier("ic_launcher", "mipmap", packageName)
                    if (iconId == 0) {
                        iconId = android.R.drawable.ic_dialog_info
                    }

                    val cancelIntent = Intent(ACTION_CANCEL_OPERATION).apply {
                        setPackage(packageName)
                    }
                    val cancelPendingIntent = PendingIntent.getBroadcast(
                        this@MainActivity,
                        id,
                        cancelIntent,
                        PendingIntent.FLAG_UPDATE_CURRENT or if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0
                    )

                    val openIntent = Intent(this@MainActivity, MainActivity::class.java).apply {
                        flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
                    }
                    val openPendingIntent = PendingIntent.getActivity(
                        this@MainActivity,
                        0,
                        openIntent,
                        PendingIntent.FLAG_UPDATE_CURRENT or if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0
                    )

                    val builder = NotificationCompat.Builder(this@MainActivity, channelId)
                        .setContentTitle(title)
                        .setContentText(message)
                        .setSmallIcon(iconId)
                        .setOngoing(progress < max)
                        .setAutoCancel(progress >= max)
                        .setContentIntent(openPendingIntent)

                    if (progress < max) {
                        builder.addAction(android.R.drawable.ic_menu_view, openLabel, openPendingIntent)
                        builder.addAction(android.R.drawable.ic_menu_close_clear_cancel, cancelLabel, cancelPendingIntent)
                    }

                    if (indeterminate) {
                        builder.setProgress(0, 0, true)
                    } else {
                        builder.setProgress(max, progress, false)
                    }

                    notificationManager.notify(id, builder.build())
                    result.success(true)
                }
                "acquireWifiLock" -> {
                    if (transferWifiLock == null) {
                        try {
                            val wm = applicationContext.getSystemService(Context.WIFI_SERVICE) as android.net.wifi.WifiManager
                            @Suppress("DEPRECATION")
                            val lock = wm.createWifiLock(
                                android.net.wifi.WifiManager.WIFI_MODE_FULL_HIGH_PERF,
                                "ZenFile:transfer"
                            )
                            lock.setReferenceCounted(false)
                            lock.acquire()
                            transferWifiLock = lock
                        } catch (e: Exception) {
                            Log.w("MainActivity", "acquireWifiLock failed: ${e.message}")
                            transferWifiLock = null
                        }
                    }
                    result.success(transferWifiLock != null)
                }
                "releaseWifiLock" -> {
                    try { transferWifiLock?.release() } catch (_: Exception) {}
                    transferWifiLock = null
                    result.success(true)
                }
                "cancelNotification" -> {
                    val id = call.argument<Int>("id") ?: 100
                    notificationManager.cancel(id)
                    result.success(true)
                }
                "checkAudioChannelStatus" -> {
                    // 检查 audio_service 的通知渠道是否被禁用
                    // 返回 Map: {"enabled": bool, "importance": int, "exists": bool}
                    // 注意：必须使用 audio_service 实际创建的渠道 id（与 main.dart
                    // AudioServiceConfig.androidNotificationChannelId 以及 fork 内
                    // createChannel 创建的渠道保持一致），旧 id "com.sequl.zenfile.audio"
                    // 已被 fork 主动删除，检查它会恒定返回 exists=false 并误报"通知被屏蔽"。
                    val audioChannelId = "com.sequl.zenfile.audio.v2"
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        val channel = notificationManager.getNotificationChannel(audioChannelId)
                        if (channel == null) {
                            // 渠道不存在，audio_service 可能尚未创建
                            result.success(mapOf("exists" to false, "enabled" to false, "importance" to -1))
                        } else {
                            val importance = channel.importance
                            val enabled = importance != NotificationManager.IMPORTANCE_NONE
                            result.success(mapOf("exists" to true, "enabled" to enabled, "importance" to importance))
                        }
                    } else {
                        // Android < 8.0 没有通知渠道概念，总是返回启用
                        result.success(mapOf("exists" to true, "enabled" to true, "importance" to 3))
                    }
                }
                else -> result.notImplemented()
            }
        }

        // 媒体/文件索引通道：直接查询系统 MediaStore.Files（全量文件索引表），
        // 用于文档/压缩包/安装包/下载等分类，避免全盘递归扫描导致大存储卡顿。
        // 参考主流文件管理器：其分类即由 ProtocolTypeMediaStore 协议经
        // MediaStore.Files 按 media_type 查询得到，故在大存储下不卡、分类永远完整。
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.sequl.zenfile/media_store").setMethodCallHandler { call, rawResult ->
            val result = rawResult.replyOnce()
            when (call.method) {
                "queryFiles" -> {
                    executor.execute {
                        try {
                            val extensions = call.argument<List<Any>>("extensions")
                                ?.mapNotNull { it?.toString()?.lowercase() }
                                ?: emptyList()
                            val pathContains = call.argument<String>("pathContains")?.lowercase()
                            val files = queryMediaStoreFiles(extensions, pathContains)
                            runOnUiThread { result.success(files) }
                        } catch (e: Exception) {
                            e.printStackTrace()
                            runOnUiThread { result.error("MEDIASTORE_ERROR", e.message, null) }
                        }
                    }
                }
                else -> result.notImplemented()
            }
        }

        // 电池优化与唤醒锁通道：后台播放时防止系统休眠/杀进程
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.sequl.zenfile/power_manager").setMethodCallHandler { call, rawResult ->
            val result = rawResult.replyOnce()
            when (call.method) {
                "isIgnoringBatteryOptimizations" -> {
                    try {
                        val pm = getSystemService(Context.POWER_SERVICE) as android.os.PowerManager
                        val pkg = packageName
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                            result.success(pm.isIgnoringBatteryOptimizations(pkg))
                        } else {
                            result.success(true)
                        }
                    } catch (e: Exception) {
                        result.success(false)
                    }
                }
                "requestIgnoreBatteryOptimizations" -> {
                    try {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                            val intent = Intent(android.provider.Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS).apply {
                                data = android.net.Uri.parse("package:$packageName")
                            }
                            startActivity(intent)
                            result.success(true)
                        } else {
                            result.success(false)
                        }
                    } catch (e: Exception) {
                        result.error("ERROR", e.message, null)
                    }
                }
                "acquireWakeLock" -> {
                    try {
                        val pm = getSystemService(Context.POWER_SERVICE) as android.os.PowerManager
                        val wakeLock = pm.newWakeLock(android.os.PowerManager.PARTIAL_WAKE_LOCK, "ZenFile:AudioPlayback")
                        wakeLock.setReferenceCounted(false)
                        wakeLock.acquire()
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("ERROR", e.message, null)
                    }
                }
                "releaseWakeLock" -> {
                    // WakeLock 在 acquire 时未保存引用，audio_service 内部已管理前台服务
                    // 此方法仅作兼容占位
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }

        // APK 编辑器通道：读取/修改 APK 的 AndroidManifest.xml
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.sequl.zenfile/apk_editor").setMethodCallHandler { call, rawResult ->
            val result = rawResult.replyOnce()
            when (call.method) {
                "readManifest" -> {
                    executor.execute {
                        try {
                            val apkPath = call.argument<String>("apkPath") ?: ""
                            val pm = applicationContext.packageManager
                            val pkgInfo = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                                pm.getPackageArchiveInfo(apkPath, PackageManager.PackageInfoFlags.of(0))
                            } else {
                                @Suppress("DEPRECATION")
                                pm.getPackageArchiveInfo(apkPath, 0)
                            }
                            if (pkgInfo == null) {
                                runOnUiThread { result.success(null) }
                                return@execute
                            }
                            val ai = pkgInfo.applicationInfo
                            val map = mutableMapOf<String, Any?>()
                            map["packageName"] = pkgInfo.packageName
                            if (ai != null) {
                                map["minSdkVersion"] = ai.minSdkVersion
                                map["targetSdkVersion"] = ai.targetSdkVersion
                            }
                            map["versionCode"] = pkgInfo.versionCode
                            map["versionName"] = pkgInfo.versionName ?: ""
                            map["permissions"] = pkgInfo.requestedPermissions?.toList() ?: emptyList<String>()
                            map["isSplitApk"] = ai?.splitSourceDirs?.isNotEmpty() == true
                            runOnUiThread { result.success(map) }
                        } catch (e: Exception) {
                            runOnUiThread { result.error("ERROR", e.message, null) }
                        }
                    }
                }
                "isApkEditorSupported" -> {
                    result.success(true)
                }
                // 批量判定安装包文件的安装状态（供文件浏览器 / 分类页在安装包
                // 图标下方显示「已安装 / 未安装」标识）。返回值：path -> 1已安装 / 0未安装 / -1无法判定。
                // 严格口径（包名 + 版本号 + 架构）与全部实现见 InstallStatusResolver.kt。
                "getInstallStatus" -> {
                    executor.execute {
                        try {
                            val paths = call.argument<List<String>>("paths") ?: emptyList()
                            val pm = applicationContext.packageManager
                            val out = InstallStatusResolver.resolveAll(pm, paths)
                            runOnUiThread { result.success(out) }
                        } catch (e: Exception) {
                            runOnUiThread { result.error("ERROR", e.message, null) }
                        }
                    }
                }
                "editApk" -> {
                    executor.execute {
                        try {
                            val sourceApk = call.argument<String>("sourceApk") ?: ""
                            val outputPath = call.argument<String>("outputPath") ?: ""
                            val minSdk = call.argument<Int>("minSdkVersion")
                            val targetSdk = call.argument<Int>("targetSdkVersion")
                            val versionCode = call.argument<Int>("versionCode")
                            val versionName = call.argument<String>("versionName")

                            // 复制 APK 到输出路径
                            File(sourceApk).copyTo(File(outputPath), overwrite = true)

                            // 使用 aapt 修改 manifest（需要 root 或系统权限）
                            // 简化版：仅修改 minSdk/targetSdk 通过重新打包
                            val modified = modifyApkManifest(
                                outputPath,
                                minSdkVersion = minSdk,
                                targetSdkVersion = targetSdk,
                                versionCode = versionCode,
                                versionName = versionName
                            )
                            if (modified) {
                                runOnUiThread { result.success(outputPath) }
                            } else {
                                runOnUiThread { result.error("EDIT_FAILED", "无法修改 APK manifest", null) }
                            }
                        } catch (e: Exception) {
                            runOnUiThread { result.error("ERROR", e.message, null) }
                        }
                    }
                }
                else -> result.notImplemented()
            }
        }

        // 音频均衡器通道：使用 Android 原生 Equalizer API
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.sequl.zenfile/audio_equalizer").setMethodCallHandler { call, rawResult ->
            val result = rawResult.replyOnce()
            when (call.method) {
                "isEqualizerAvailable" -> {
                    result.success(true)
                }
                "initEqualizer" -> {
                    try {
                        val audioSessionId = call.argument<Int>("audioSessionId") ?: 0
                        equalizer?.release()
                        // 若 audioSessionId <= 0（media_kit 不暴露 session），尝试用输出混音会话（sessionId=0）
                        val sid = if (audioSessionId > 0) audioSessionId else 0
                        equalizer = Equalizer(0, sid)
                        equalizer?.enabled = true
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("ERROR", e.message, null)
                    }
                }
                "openSystemEqualizer" -> {
                    try {
                        val intent = Intent(android.media.audiofx.AudioEffect.ACTION_DISPLAY_AUDIO_EFFECT_CONTROL_PANEL)
                        intent.putExtra(android.media.audiofx.AudioEffect.EXTRA_PACKAGE_NAME, packageName)
                        intent.putExtra(android.media.audiofx.AudioEffect.EXTRA_CONTENT_TYPE, android.media.audiofx.AudioEffect.CONTENT_TYPE_MUSIC)
                        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        val resolved = intent.resolveActivity(packageManager)
                        if (resolved != null) {
                            startActivity(intent)
                            result.success(true)
                        } else {
                            result.success(false)
                        }
                    } catch (e: Exception) {
                        result.error("ERROR", e.message, null)
                    }
                }
                "releaseEqualizer" -> {
                    try {
                        equalizer?.enabled = false
                        equalizer?.release()
                        equalizer = null
                        result.success(true)
                    } catch (e: Exception) {
                        result.success(false)
                    }
                }
                "applyPreset" -> {
                    try {
                        val eq = equalizer
                        if (eq == null) {
                            result.success(false)
                            return@setMethodCallHandler
                        }
                        val gains = call.argument<List<Number>>("gains")
                        if (gains != null) {
                            val bandCount = eq.numberOfBands.toInt()
                            for (i in 0 until minOf(bandCount, gains.size)) {
                                val gainMB = (gains[i].toInt() * 100).toShort() // dB → millibell
                                eq.setBandLevel(i.toShort(), gainMB)
                            }
                            result.success(true)
                        } else {
                            result.success(false)
                        }
                    } catch (e: Exception) {
                        result.error("ERROR", e.message, null)
                    }
                }
                "setCustomGains" -> {
                    try {
                        val eq = equalizer
                        if (eq == null) {
                            result.success(false)
                            return@setMethodCallHandler
                        }
                        val gains = call.argument<List<Number>>("gains")
                        if (gains != null) {
                            val bandCount = eq.numberOfBands.toInt()
                            for (i in 0 until minOf(bandCount, gains.size)) {
                                val gainMB = (gains[i].toInt() * 100).toShort()
                                eq.setBandLevel(i.toShort(), gainMB)
                            }
                            result.success(true)
                        } else {
                            result.success(false)
                        }
                    } catch (e: Exception) {
                        result.error("ERROR", e.message, null)
                    }
                }
                "getBandCount" -> {
                    try {
                        val eq = equalizer
                        result.success(eq?.numberOfBands?.toInt() ?: 5)
                    } catch (e: Exception) {
                        result.success(5)
                    }
                }
                "getBandFrequencies" -> {
                    try {
                        val eq = equalizer
                        if (eq != null) {
                            val freqs = mutableListOf<Int>()
                            for (i in 0 until eq.numberOfBands) {
                                freqs.add(eq.getCenterFreq(i.toShort()) / 1000) // Hz
                            }
                            result.success(freqs)
                        } else {
                            result.success(listOf(60, 230, 910, 3600, 14000))
                        }
                    } catch (e: Exception) {
                        result.success(listOf(60, 230, 910, 3600, 14000))
                    }
                }
                else -> result.notImplemented()
            }
        }

        // 音频频谱可视化通道：android.media.audiofx.Visualizer 挂在**本应用自己的
        // 音频会话**上取【波形】（onWaveFormDataCapture：captureSize 字节 8bit
        // 无符号、128 = 静音中心；Dart 侧自算 FFT 得到频谱——getFft 的字节格式
        // 在部分机型上无法解出正常谱形，故弃用）。会话号由 mpv 的
        // audiotrack-session-id 固定并广播（见 audio_session 通道与 MpvAoMode
        // 文档），Visualizer 挂到同一个会话即读到**本应用正在播的声音**，因此：
        // * 无需 RECORD_AUDIO 的语义（不监听设备上其它声音）；
        // * ⚠️ 必须拒绝 sessionId<=0：那会挂到全局输出混音（AudioSessionId 0），
        //   是需要录音权限与用户授权的另一条路径，绝不静默降级到它。
        // 挂不上 / 会话无效时返回 error，Dart 侧回落到现有伪波形动画。
        // 诊断：logcat 过滤 `ZenFileViz`（start/attach/首帧/每 100 帧采样）。
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, "com.sequl.zenfile/audio_visualizer_events")
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    visualizerEventSink = events
                }

                override fun onCancel(arguments: Any?) {
                    visualizerEventSink = null
                }
            })

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.sequl.zenfile/audio_visualizer").setMethodCallHandler { call, rawResult ->
            val result = rawResult.replyOnce()
            when (call.method) {
                "start" -> {
                    val sid = call.argument<Int>("audioSessionId") ?: 0
                    if (sid <= 0) {
                        Log.d(VIZ_TAG, "start rejected: sid<=0")
                        result.error("invalid_session", "audioSessionId<=0", null)
                        return@setMethodCallHandler
                    }
                    Log.d(VIZ_TAG, "start sid=$sid")
                    try {
                        visualizer?.release()
                    } catch (_: Exception) {
                    }
                    visualizer = null
                    // 首选：挂在**本应用自己的会话**上（只读到我们自己出的声）。
                    var viz = createVisualizer(sid)
                    var usedOutputMix = false
                    var ownFailed = false
                    var mixFailed = false
                    var micGranted = false
                    if (viz == null) {
                        ownFailed = true
                        // 真机实测（2026-10-29，日志 sid=23153 ao=auto 播放中重试 6 次全败）：
                        // 部分机型的 Visualizer 引擎无法初始化在
                        // generateAudioSessionId() 保留的会话上（error -3 NO_INIT），
                        // 且与「轨道是否已建立」无关。⇒ 回退挂**全局输出混音（0）**：
                        // 需要 RECORD_AUDIO（本应用分贝计功能已申请过；缺失时静默
                        // 跳过、绝不弹窗）。内容=整机混音，对音乐播放器的频谱形态
                        // 基本一致。
                        micGranted = androidx.core.content.ContextCompat.checkSelfPermission(
                            this, android.Manifest.permission.RECORD_AUDIO,
                        ) == android.content.pm.PackageManager.PERMISSION_GRANTED
                        Log.d(VIZ_TAG, "own-session attach failed; RECORD_AUDIO=$micGranted")
                        if (micGranted) {
                            viz = createVisualizer(0)
                            if (viz == null) {
                                mixFailed = true
                            } else {
                                usedOutputMix = true
                            }
                        }
                    }
                    // 机型信息随结果回传（识别已知缺 Visualizer 引擎的 OEM 固件）。
                    val device = "${android.os.Build.MANUFACTURER} " +
                        "${android.os.Build.MODEL} API${android.os.Build.VERSION.SDK_INT}"
                    if (viz == null) {
                        // ⚠️ 不返回 error：把**完整决策树**经 success 写回 Dart 落盘
                        //（云电脑环境没有 logcat，error 的字符串经 PlatformException
                        // 也能落盘，但拿不到 mix/mic 的分支信息）。
                        result.success(mapOf(
                            "attached" to false,
                            "ownFailed" to ownFailed,
                            "micGranted" to micGranted,
                            "mixFailed" to mixFailed,
                            "lastError" to (vizLastError ?: "unknown"),
                            "device" to device,
                        ))
                    } else {
                        visualizer = viz
                        vizAttachedId = if (usedOutputMix) 0 else sid
                        result.success(mapOf(
                            "attached" to true,
                            "outputMix" to usedOutputMix,
                            // getSamplingRate() 单位是毫赫兹（44100Hz → 44100000），
                            // 换算回 Hz 再回传（旧值透传曾导致 Dart 分桶全挤进 bin1）。
                            "sampleRate" to viz.samplingRate / 1000,
                            "captureSize" to viz.captureSize,
                            "device" to device,
                        ))
                    }
                }
                // Dart 侧自愈：数据持续全零 / 帧饿死时重挂一次（原生仍持有目标
                // 会话号；输出混音回退时为 0，createVisualizer(0) 同样成立）。
                "restart" -> {
                    val target = vizAttachedId
                    try {
                        visualizer?.release()
                    } catch (_: Exception) {
                    }
                    visualizer = null
                    val viz = createVisualizer(target)
                    Log.d(VIZ_TAG, "restart target=$target ok=${viz != null}")
                    if (viz == null) {
                        result.success(false)
                    } else {
                        visualizer = viz
                        result.success(true)
                    }
                }
                "stop" -> {
                    Log.d(VIZ_TAG, "stop target=$vizAttachedId frames=$vizFrameCount")
                    try {
                        visualizer?.enabled = false
                        visualizer?.release()
                    } catch (_: Exception) {
                    }
                    visualizer = null
                    vizAttachedId = 0
                    vizFrameCount = 0
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }

        // 系统音量同步：供视频播放器滑块与系统音量保持一致。
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.sequl.zenfile/volume").setMethodCallHandler { call, rawResult ->
            val result = rawResult.replyOnce()
            try {
                val audioManager = getSystemService(Context.AUDIO_SERVICE) as android.media.AudioManager
                when (call.method) {
                    "getStreamVolume" -> {
                        val current = audioManager.getStreamVolume(android.media.AudioManager.STREAM_MUSIC).toFloat()
                        val max = audioManager.getStreamMaxVolume(android.media.AudioManager.STREAM_MUSIC).toFloat()
                        val volume = if (max > 0) current / max else 0f
                        result.success(volume.toDouble())
                    }
                    "setStreamVolume" -> {
                        val volume = (call.argument<Number>("volume")?.toFloat() ?: 0f).coerceIn(0f, 1f)
                        val max = audioManager.getStreamMaxVolume(android.media.AudioManager.STREAM_MUSIC)
                        val target = (volume * max).toInt()
                        audioManager.setStreamVolume(android.media.AudioManager.STREAM_MUSIC, target, 0)
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                result.error("VOLUME_ERROR", e.message, null)
            }
        }

        // 系统音量变化事件：硬件音量键 / 系统音量面板改的是 STREAM_MUSIC 时，
        // 把归一化后的音量（0..1）推给 Dart —— 音频播放器底部工具行的音量按钮
        // 依靠它与系统媒体音量**双向同步**。接收器随 EventChannel 订阅起停。
        // VOLUME_CHANGED_ACTION 是受保护的系统广播（仅系统可发），用 NOT_EXPORTED
        // 注册仍能收到系统源的事件，同时屏蔽其他应用伪造。
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, "com.sequl.zenfile/volume_events")
            .setStreamHandler(object : EventChannel.StreamHandler {
                private var receiver: BroadcastReceiver? = null
                override fun onListen(args: Any?, events: EventChannel.EventSink?) {
                    receiver = object : BroadcastReceiver() {
                        // ⚠️ EXTRA_VOLUME_STREAM_TYPE 是 @hide 常量（公开 SDK 没有），
                        // 只能用字面量（AOSP：android.media.EXTRA_VOLUME_STREAM_TYPE）。
                        // extra 缺失时放行：宁可多刷一次图标，也不漏掉真音量变化。
                        override fun onReceive(ctx: Context?, intent: Intent?) {
                            val type = intent?.getIntExtra(
                                "android.media.EXTRA_VOLUME_STREAM_TYPE", Int.MIN_VALUE,
                            )
                            if (type != Int.MIN_VALUE &&
                                type != android.media.AudioManager.STREAM_MUSIC
                            ) return
                            try {
                                val am =
                                    getSystemService(Context.AUDIO_SERVICE) as android.media.AudioManager
                                val cur = am.getStreamVolume(android.media.AudioManager.STREAM_MUSIC).toFloat()
                                val max = am.getStreamMaxVolume(android.media.AudioManager.STREAM_MUSIC).toFloat()
                                if (max > 0) events?.success((cur / max).toDouble())
                            } catch (_: Exception) {
                            }
                        }
                    }
                    val filter = IntentFilter("android.media.VOLUME_CHANGED_ACTION")
                    if (android.os.Build.VERSION.SDK_INT >= 33) {
                        registerReceiver(receiver, filter, Context.RECEIVER_NOT_EXPORTED)
                    } else {
                        registerReceiver(receiver, filter)
                    }
                }

                override fun onCancel(args: Any?) {
                    try {
                        receiver?.let { unregisterReceiver(it) }
                    } catch (_: Exception) {
                    }
                    receiver = null
                }
            })

        // 音频会话 ID：mpv 的 ao_audiotrack 驱动只暴露两个选项 —— pcm-float
        // 与 session-id（options_prefix=audiotrack，故 Dart 侧属性名为
        // audiotrack-session-id）。不设置时 Android 会为每个新建的 AudioTrack
        // 另分配一个会话号，于是按 session 追踪或挂音效的软件（如免 Root 的
        // RootlessJamesDSP）会在开播/切歌时「丢失目标」。这里提供一个由系统
        // 生成的会话号，供 mpv 在创建 AudioTrack 时绑定。
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.sequl.zenfile/audio_session").setMethodCallHandler { call, rawResult ->
            val result = rawResult.replyOnce()
            try {
                when (call.method) {
                    "generateAudioSessionId" -> {
                        val audioManager = getSystemService(Context.AUDIO_SERVICE) as android.media.AudioManager
                        result.success(audioManager.generateAudioSessionId())
                    }
                    // 自检：复刻 RootlessJamesDSP 的「往该会话挂静音音效」动作。
                    "probeEffectAttach" -> {
                        val sid = call.argument<Number>("sessionId")?.toInt() ?: -1
                        result.success(probeEffectAttach(sid))
                    }
                    // 设备音频输出画像（fast mixer 帧数/原生采样率 + 活跃播放配置）
                    "describeAudioOutput" -> result.success(describeAudioOutput())
                    // 音频效果控制会话广播 —— Android 官方的「播放器宣告自己正在哪个
                    // 会话上出声」协议（AudioEffect.ACTION_OPEN/CLOSE_AUDIO_EFFECT_
                    // CONTROL_SESSION）。**播放器侧必须主动广播**，效果类应用（系统
                    // 均衡器、免 Root 音效软件如 RootlessJamesDSP）才能按会话挂效果。
                    // 详见 notifyEffectSession() 的注释。
                    "notifyEffectSession" -> {
                        val sid = call.argument<Number>("sessionId")?.toInt() ?: 0
                        val isOpen = call.argument<Boolean>("open") ?: true
                        val contentType = call.argument<Number>("contentType")?.toInt()
                            ?: android.media.audiofx.AudioEffect.CONTENT_TYPE_MUSIC
                        result.success(notifyEffectSession(sid, isOpen, contentType))
                    }
                    // 安装包指纹：证明「手机上跑的到底是哪个包」。版本号在两版诊断包
                    // 之间通常不变，故**必须**带上 lastUpdateTime，否则无法区分
                    // 「装的是旧包」与「代码路径没走到」（2026-09-23 白跑一轮的教训）。
                    "buildStamp" -> {
                        val pi = packageManager.getPackageInfo(packageName, 0)
                        val stampTime = java.text.SimpleDateFormat("MM-dd HH:mm:ss", java.util.Locale.US)
                            .format(java.util.Date(pi.lastUpdateTime))
                        result.success("${pi.versionName ?: "?"}@$stampTime")
                    }
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                result.error("AUDIO_SESSION_ERROR", e.message, null)
            }
        }

        // 崩溃取证通道（实现见 CrashForensics）：
        //   exportToPublicDir → 把私有存档导出到 /storage/emulated/0/ZenFile/crash/
        //   recordDartError   → Dart 未捕获错误落盘
        //   describe          → 归档概况（诊断日志用）
        CrashForensics.registerChannel(flutterEngine.dartExecutor.binaryMessenger, this)

        // 系统 HTTP 代理读取（实现见 NetProxy）：
        //   getHttpProxy → 返回 "host:port"，供 Dart 侧 HttpClient.findProxy 使用。
        //   Dart 的 HttpClient 默认忽略 Android 系统代理，读环境变量那条路在
        //   Android 上无效（进程没有 http_proxy），只能读 Java 层 ProxySelector。
        NetProxy.registerChannel(flutterEngine.dartExecutor.binaryMessenger)
    }

    /**
     * 复刻 RootlessJamesDSP 的「往目标音频会话挂一个静音音效」动作，用于在
     * **设备上**直接自证兼容性（本机是云电脑、无法用 adb，只能靠应用自己取证）。
     *
     * RJ（rootless）的判定链：从 `dumpsys media.audio_flinger` 拿到 sid →
     * `RootlessSessionDatabase.createSession` → `MutedAudioEffectFactory.make`：
     * 先试 `DynamicsProcessing`，失败再试隐藏的 Volume 效果；**两个都挂不上**
     * 就调 `onAppProblemDetected(uid)` → 弹「不兼容」并 `stopSelf()`，
     * 也就是用户截图那一幕（文案见 RJ 的 app_compat_* 字符串）。
     *
     * ⚠️ 这里只 create + 立即 release：**不 enable、不改增益**，因此绝不会
     * 静音正常播放。priority 取 0（而非 RJ 的 Int.MAX_VALUE）是为了**不去抢**
     * RJ 已持有的控制权 —— 抢控制会让 RJ 误判「会话控制丢失」，反而破坏现场。
     */
    /**
     * 广播「本应用开始在会话 [sessionId] 上播放音频」/「已停止播放」。
     *
     * 这是 Android 官方的**音频效果控制协议**：
     * `AudioEffect.ACTION_OPEN_AUDIO_EFFECT_CONTROL_SESSION` 由**播放器**在开始
     * 播放时发出，携带 `EXTRA_AUDIO_SESSION` / `EXTRA_PACKAGE_NAME` /
     * `EXTRA_CONTENT_TYPE`；停止时发对应的 `..._CLOSE_...`。系统的音频效果面板、
     * 系统均衡器以及免 Root 音效软件（RootlessJamesDSP）都靠这条广播按会话挂效果。
     *
     * ⚠️ 少了这条广播，效果类应用只能从 `dumpsys media.audio_flinger` 的 dump 里
     * 猜我们的会话；猜不到 / 挂不上就判定本应用「不受支持」并停止处理
     * （RootlessJamesDSP 的表现就是弹「音频处理已暂停，以防止重复音频」）。
     * 这是本应用与其它播放器之间**唯一**的协议级差异 —— VLC / YouTube Music /
     * Poweramp 都实现了它，所以它们能被处理而我们不能。
     *
     * ⚠️ 依赖**固定的会话号**：由 `audiotrack-session-id` 交给 mpv 的
     * `ao_audiotrack` 使用。走 opensles 时（含 `auto` 档位）会话号由系统分配，
     * 本应用无从得知，也就无从宣告 —— 这是「AudioTrack 档位才谈得上兼容音效
     * 软件」的根本原因。
     */
    private fun notifyEffectSession(sessionId: Int, isOpen: Boolean, contentType: Int): String {
        if (sessionId <= 0) return "skip:invalid-session($sessionId)"
        return try {
            val action = if (isOpen)
                android.media.audiofx.AudioEffect.ACTION_OPEN_AUDIO_EFFECT_CONTROL_SESSION
            else
                android.media.audiofx.AudioEffect.ACTION_CLOSE_AUDIO_EFFECT_CONTROL_SESSION
            val intent = Intent(action)
            intent.putExtra(android.media.audiofx.AudioEffect.EXTRA_AUDIO_SESSION, sessionId)
            intent.putExtra(android.media.audiofx.AudioEffect.EXTRA_PACKAGE_NAME, packageName)
            intent.putExtra(android.media.audiofx.AudioEffect.EXTRA_CONTENT_TYPE, contentType)
            sendBroadcast(intent)
            (if (isOpen) "open" else "close") + ":" + sessionId
        } catch (t: Throwable) {
            "error:" + (t.message ?: t.javaClass.simpleName)
        }
    }

    private fun probeEffectAttach(sessionId: Int): String {
        if (sessionId <= 0) return "skip:invalid-session($sessionId)"
        if (android.os.Build.VERSION.SDK_INT < android.os.Build.VERSION_CODES.P) {
            return "skip:sdk<28"
        }
        // ① RJ 的首选：DynamicsProcessing（API 28+）。
        //    注意：公开构造函数只有 DynamicsProcessing(int audioSession) 一个；
        //    RJ 用的 (priority, session, config) 三参版本是 @hide，Kotlin 编译期就过不了。
        var dp: android.media.audiofx.DynamicsProcessing? = null
        try {
            dp = android.media.audiofx.DynamicsProcessing(sessionId)
            return "ok:DynamicsProcessing"
        } catch (t: Throwable) {
            val dyn = "fail:DynamicsProcessing:${t.javaClass.simpleName}:${t.message}"
            // ② 兜底探针：RJ 的兜底是隐藏的 "Volume" 效果
            //    （靠 AudioEffect(uuid, EFFECT_TYPE_NULL, priority, session) 四参构造 + EFFECT_TYPE_NULL 常量，
            //    两者均 @hide，无法直接调用）。Equalizer 与它同属「可挂到任意 session 的
            //    普通效果」，作为等价探针足够：它能挂上就说明这条轨道本身允许挂效果。
            //    priority 取 0（！=控制权抢占级）且仅 create+release，不 enable、不改增益。
            var eq: Equalizer? = null
            try {
                eq = Equalizer(0, sessionId)
                return "ok:Equalizer; $dyn"
            } catch (t2: Throwable) {
                return "$dyn | fail:Equalizer:${t2.javaClass.simpleName}:${t2.message}"
            } finally {
                try {
                    eq?.release()
                } catch (_: Throwable) {
                }
            }
        } finally {
            try {
                dp?.release()
            } catch (_: Throwable) {
            }
        }
    }

    /**
     * 设备侧音频输出画像：fast mixer 的帧数/原生采样率（Android 公共低延迟属性）
     * + 当前活跃的播放配置（usage / contentType / flags / isActive）。
     *
     * 为什么需要它：RJ 把「挂不上静音音效」归因为 fast track（其文档原话
     * "HW-accelerated audio playback (fast tracks)"），而 fast 路径对采样率、
     * 声道、缓冲都有要求；这两个属性正是判断我们这条轨道有没有落进 fast 的依据。
     * 注：无 MODIFY_AUDIO_ROUTING 时 clientUid 会被打码，故**不按 uid 过滤**，
     * 而是把当前活跃配置整体带出来（同时一般只有一两条）。
     */
    private fun describeAudioOutput(): String {
        val sb = StringBuilder()
        try {
            val am = getSystemService(Context.AUDIO_SERVICE) as android.media.AudioManager
            sb.append("rate=")
                .append(am.getProperty(android.media.AudioManager.PROPERTY_OUTPUT_SAMPLE_RATE) ?: "?")
            sb.append(",framesPerBuffer=")
                .append(am.getProperty(android.media.AudioManager.PROPERTY_OUTPUT_FRAMES_PER_BUFFER) ?: "?")
            if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O) {
                val configs = am.activePlaybackConfigurations
                sb.append(",active=").append(configs?.size ?: 0).append(": ")
                val items = ArrayList<String>()
                try {
                    configs?.forEach { c ->
                        try {
                            val attr = c.audioAttributes
                            // ⚠️ getAudioDeviceInfo() 是 @hide（在 audio_services
                            // 模块里，不在 framework.jar 的公开 API 中）⇒ 真机上必然抛
                            // NoSuchMethodError。必须**单独** try 住它：它原本与
                            // usage/content/flags 写在同一个表达式里，一次异常就把整条
                            // 属性全吞掉 —— 而 usage/contentType 恰恰是判断「我们的轨道是
                            // 普通轨道还是 fast 轨道」最有用的信息（2026-09-23 日志里那两
                            // 行 attrError 就是被吞掉的现场）。
                            val dev = try {
                                if (android.os.Build.VERSION.SDK_INT >= 28)
                                    c.audioDeviceInfo?.type?.toString() ?: "?"
                                else "na"
                            } catch (_: Throwable) {
                                "unavailable"
                            }
                            items.add(
                                "usage=${attr.usage}/content=${attr.contentType}/" +
                                    "flags=0x${Integer.toHexString(attr.flags)}/dev=$dev"
                            )
                        } catch (t: Throwable) {
                            // 无 MODIFY_AUDIO_ROUTING 时读属性可能抛异常：把原因带出来，
                            // 否则「有 N 条活跃配置却一条都列不出来」无法解释。
                            items.add("attrError=${t.javaClass.simpleName}:${t.message}")
                        }
                    }
                } catch (_: Throwable) {
                }
                sb.append(items.take(4).joinToString(" | "))
            } else {
                sb.append(",active=?")
            }
        } catch (t: Throwable) {
            sb.append("error:${t.javaClass.simpleName}:${t.message}")
        }
        return sb.toString()
    }

    /// 修改 APK 的 AndroidManifest.xml（简化版：使用 aapt 工具或二进制修改）。
    /// 注意：完整实现需要 apktool 级别的二进制 XML 解析，这里提供基础框架。
    private fun modifyApkManifest(
        apkPath: String,
        minSdkVersion: Int? = null,
        targetSdkVersion: Int? = null,
        versionCode: Int? = null,
        versionName: String? = null
    ): Boolean {
        // 完整实现需要：
        // 1. 解压 APK
        // 2. 解析二进制 AndroidManifest.xml（需要 apktool 库）
        // 3. 修改 minSdkVersion/targetSdkVersion/versionCode/versionName
        // 4. 重新打包并签名
        // 当前版本返回 false，表示需要外部工具（如 MT Manager）完成
        // TODO: 集成 apktool 或 aapt2 实现完整编辑
        return minSdkVersion == null && targetSdkVersion == null && versionCode == null && versionName == null
    }

    // 查询系统 MediaStore.Files 表：返回匹配扩展名或路径包含关键字的全部文件
    // （path + size + modified）。系统已预建索引，瞬时返回、穷尽且完整，无需递归遍历磁盘。
    private fun queryMediaStoreFiles(extensions: List<String>, pathContains: String?): List<Map<String, Any>> {
        val cr = applicationContext.contentResolver
        val uri = android.provider.MediaStore.Files.getContentUri("external")
        val projection = arrayOf(
            android.provider.MediaStore.Files.FileColumns.DATA,
            android.provider.MediaStore.Files.FileColumns.SIZE,
            android.provider.MediaStore.Files.FileColumns.DATE_MODIFIED
        )
        val selectionParts = mutableListOf<String>()
        val selectionArgs = mutableListOf<String>()
        for (ext in extensions) {
            selectionParts.add("${android.provider.MediaStore.Files.FileColumns.DATA} LIKE ?")
            selectionArgs.add("%$ext")
        }
        if (!pathContains.isNullOrEmpty()) {
            selectionParts.add("${android.provider.MediaStore.Files.FileColumns.DATA} LIKE ?")
            selectionArgs.add("%$pathContains%")
        }
        val selection = if (selectionParts.isEmpty()) null else selectionParts.joinToString(" OR ")
        val args = if (selectionArgs.isEmpty()) null else selectionArgs.toTypedArray()
        val list = mutableListOf<Map<String, Any>>()
        val cursor = cr.query(uri, projection, selection, args, "${android.provider.MediaStore.Files.FileColumns.DATA} ASC")
        cursor?.use {
            val dataIdx = it.getColumnIndexOrThrow(android.provider.MediaStore.Files.FileColumns.DATA)
            val sizeIdx = it.getColumnIndex(android.provider.MediaStore.Files.FileColumns.SIZE)
            val modIdx = it.getColumnIndex(android.provider.MediaStore.Files.FileColumns.DATE_MODIFIED)
            while (it.moveToNext()) {
                val path = it.getString(dataIdx) ?: continue
                val size = if (sizeIdx >= 0 && !it.isNull(sizeIdx)) it.getLong(sizeIdx) else 0L
                val modified = if (modIdx >= 0 && !it.isNull(modIdx)) it.getLong(modIdx) * 1000L else 0L
                list.add(mapOf("path" to path, "size" to size, "modified" to modified))
            }
        }
        return list
    }

    private fun installSplitApks(apkPaths: List<String>, result: MethodChannel.Result) {
        executor.execute {
            try {
                val pm = packageManager
                val packageInstaller = pm.packageInstaller
                val params = PackageInstaller.SessionParams(PackageInstaller.SessionParams.MODE_FULL_INSTALL)
                
                val sessionId = packageInstaller.createSession(params)
                val session = packageInstaller.openSession(sessionId)
                
                for (path in apkPaths) {
                    val file = File(path)
                    if (!file.exists()) continue
                    val name = file.name
                    val size = file.length()
                    
                    val out = session.openWrite(name, 0, size)
                    file.inputStream().use { input ->
                        input.copyTo(out)
                    }
                    session.fsync(out)
                    out.close()
                }
                
                // Create a status intent
                val intent = Intent("com.sequl.zenfile.INSTALL_STATUS")
                val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    PendingIntent.FLAG_MUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
                } else {
                    PendingIntent.FLAG_UPDATE_CURRENT
                }
                val pendingIntent = PendingIntent.getBroadcast(this, sessionId, intent, flags)
                
                session.commit(pendingIntent.intentSender)
                session.close()
                
                runOnUiThread { result.success(true) }
            } catch (e: Exception) {
                e.printStackTrace()
                runOnUiThread { result.error("INSTALL_ERROR", e.message, null) }
            }
        }
    }

    private fun getInstalledApps(includeSystem: Boolean): List<Map<String, Any>> {
        val pm = packageManager
        val apps = pm.getInstalledApplications(PackageManager.GET_META_DATA)
        val resultList = mutableListOf<Map<String, Any>>()
        
        val hasUsageStats = isUsageStatsPermissionGranted()
        var storageStatsManager: StorageStatsManager? = null
        var storageUuid: java.util.UUID? = null
        var user: android.os.UserHandle? = null

        if (hasUsageStats && Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            try {
                storageStatsManager = getSystemService(Context.STORAGE_STATS_SERVICE) as? StorageStatsManager
                storageUuid = StorageManager.UUID_DEFAULT
                user = Process.myUserHandle()
            } catch (e: Exception) {}
        }

        for (appInfo in apps) {
            val isSystem = (appInfo.flags and ApplicationInfo.FLAG_SYSTEM) != 0
            if (!includeSystem && isSystem) {
                continue
            }
            
            val packageName = appInfo.packageName
            val apkFile = File(appInfo.sourceDir)
            val apkSize = if (apkFile.exists()) apkFile.length() else 0L
            
            var totalSize = apkSize
            if (storageStatsManager != null && storageUuid != null && user != null && Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                try {
                    val stats = storageStatsManager.queryStatsForPackage(storageUuid, packageName, user)
                    totalSize = stats.appBytes + stats.dataBytes + stats.cacheBytes
                } catch (e: Exception) {}
            }
            
            val appName = appInfo.loadLabel(pm).toString()
            
            var versionName = ""
            var installTime = 0L
            try {
                val pkgInfo = pm.getPackageInfo(packageName, 0)
                versionName = pkgInfo.versionName ?: ""
                installTime = pkgInfo.firstInstallTime
            } catch (e: Exception) {}

            val splitDirs = appInfo.splitSourceDirs?.toList() ?: emptyList<String>()
            val appMap = mapOf(
                "name" to appName,
                "packageName" to packageName,
                "version" to versionName,
                "apkSize" to totalSize,
                "isSystem" to isSystem,
                "installTime" to installTime,
                "sourceDir" to appInfo.sourceDir,
                "splitSourceDirs" to splitDirs
            )
            resultList.add(appMap)
        }
        return resultList
    }

    /**
     * 解码一张媒体的缩略图并编码成 JPEG 字节；失败返回 null。
     *
     * ## 为什么不能直接用 `getFrameAtTime`
     *
     * `getFrameAtTime` 返回的是**全分辨率帧**：1080p 一帧 = 1920×1080×4 = **8.3MB**，
     * 4K = 3840×2160×4 = **33MB**。老实现先取全分辨率帧、再 `createScaledBitmap`
     * 缩到 300，而且**原图既没有 `recycle()`、只能等 GC 才释放** ⇒
     * 单次调用净泄漏一张全尺寸位图。并发十几个就是几百 MB 原生堆 ——
     * 这正是历史上 `RssHwmKb ≈ 1.2 GB` 的直接来源之一。
     *
     * 现在：
     * * **API 27+** 用 `getScaledFrameAtTime`，**解码器直接按目标尺寸输出**，
     *   全分辨率帧根本不会被分配；目标尺寸由视频自身宽高换算而来，
     *   **保持原始宽高比**。
     * * **API 24~26** 没有该 API，退回全分辨率路径，但显式 `recycle()` 掉原图。
     * * 音频内嵌封面用 `inSampleSize` **降采样解码**，不整张进内存。
     */
    private fun decodeThumbnailBytes(filePath: String, isVideo: Boolean): ByteArray? {
        val retriever = MediaMetadataRetriever()
        try {
            try {
                retriever.setDataSource(filePath)
            } catch (e: Exception) {
                // 部分 ROM 对个别容器（实测 FLAC）setDataSource 直接抛异常 →
                // 提取器链路整体不可用，连 embeddedPicture 都拿不到。音频此时
                // 直接走容器手动解析兜底；视频保持原语义（异常上抛 → null）。
                if (!isVideo) {
                    val containerCover = parseFlacCoverArt(filePath)
                        ?: parseOggCoverArt(filePath)
                    if (containerCover != null) {
                        val bmp = decodeSampled(containerCover, thumbMaxSize)
                        if (bmp != null) {
                            val stream = ByteArrayOutputStream()
                            bmp.compress(Bitmap.CompressFormat.JPEG, 80, stream)
                            bmp.recycle()
                            return stream.toByteArray()
                        }
                    }
                    return null
                }
                throw e
            }
            val bitmap: Bitmap? = if (isVideo) {
                // 视频容器封面优先：MP4（moov/udta/covr 原子）与 MKV（Attachments
                // 附件）常内嵌海报图。有封面（如电影海报）用封面，无封面回退首帧
                // （decodeVideoFrame）。
                val embedded = retriever.embeddedPicture
                var cover = if (embedded == null) null else decodeSampled(embedded, thumbMaxSize)
                // Android 两个提取器对内嵌封面都残缺：MP4 extractor 对
                // moov/udta/meta/ilst/covr 支持残缺；MatroskaExtractor 则完全不
                // 解析 Attachments 附件区——embeddedPicture 对 MKV 视频同样返回
                // null（用户反馈「只能获取到标题，没有获取到封面」）。按容器类型
                // 手动解析兜底：MP4 走 box 树，MKV 走 EBML 附件区。
                if (cover == null) {
                    val containerCover = parseMp4CoverArt(filePath)
                        ?: parseMkvCoverArt(filePath)
                    if (containerCover != null) {
                        cover = decodeSampled(containerCover, thumbMaxSize)
                    }
                }
                cover ?: decodeVideoFrame(retriever)
            } else {
                val embedded = retriever.embeddedPicture
                var cover = if (embedded == null) null else decodeSampled(embedded, thumbMaxSize)
                // MediaMetadataRetriever.embeddedPicture 对 FLAC 的 PICTURE 块
                // 与 OGG/Opus 的 Vorbis Comment(METADATA_BLOCK_PICTURE) 支持残缺，
                // 基本只对 MP3(APIC)/M4A(covr) 生效 → 这两类内嵌封面读出来恒为 null。
                // 按容器手动解析兜底（同视频侧的 MP4/MKV 兜底思路）。
                if (cover == null) {
                    val containerCover = parseFlacCoverArt(filePath)
                        ?: parseOggCoverArt(filePath)
                    if (containerCover != null) {
                        cover = decodeSampled(containerCover, thumbMaxSize)
                    }
                }
                cover
            }
            if (bitmap == null) return null
            try {
                val stream = ByteArrayOutputStream()
                bitmap.compress(Bitmap.CompressFormat.JPEG, 80, stream)
                return stream.toByteArray()
            } finally {
                // 用完立刻回收：位图是原生堆对象，缩略图这一层完全不需要留着它。
                bitmap.recycle()
            }
        } finally {
            retriever.release()
        }
    }

    // ── FLAC / OGG 容器内嵌封面手动解析 ──────────────────────────────────
    //
    // MediaMetadataRetriever.embeddedPicture 对 FLAC 的 PICTURE 元数据块与
    // OGG/Opus 的 Vorbis Comment `METADATA_BLOCK_PICTURE`（base64）支持残缺，
    // 内嵌封面恒返回 null。这里按容器格式手动读封面字节，让播放页背景与
    // 系统媒体通知都能显示内嵌封面。
    //
    // 只读文件头部的 metadata 区（FLAC）或页首 OggS 页（OGG），不搬运整段
    // 音频数据；RandomAccessFile 按需 seek，内存占用与封面图大小同阶。

    /** 从字节数组 [b] 的 [off] 处读 big-endian 无符号 32 位整数。 */
    private fun be32(b: ByteArray, off: Int): Long =
        ((b[off].toLong() and 0xFF) shl 24) or ((b[off + 1].toLong() and 0xFF) shl 16) or
            ((b[off + 2].toLong() and 0xFF) shl 8) or (b[off + 3].toLong() and 0xFF)

    /**
     * FLAC 内嵌封面：遍历 metadata blocks，找 PICTURE(type=6) 且 picture
     * type=3(front cover) 的块，返回其图片字节（JPEG/PNG 原样，交给
     * BitmapFactory 解码）。
     */
    private fun parseFlacCoverArt(filePath: String): ByteArray? {
        val raf = RandomAccessFile(filePath, "r")
        try {
            if (raf.length() < 4) return null
            val magic = ByteArray(4)
            raf.readFully(magic)
            if (!magic.contentEquals(byteArrayOf(0x66, 0x4C, 0x61, 0x43))) return null // "fLaC"

            var fallback: ByteArray? = null
            while (true) {
                val header = ByteArray(4)
                if (raf.read(header) < 4) return fallback
                val isLast = (header[0].toInt() and 0x80) != 0
                val type = header[0].toInt() and 0x7F
                val len = ((header[1].toInt() and 0xFF) shl 16) or
                    ((header[2].toInt() and 0xFF) shl 8) or (header[3].toInt() and 0xFF)
                if (len <= 0 || len > 64 * 1024 * 1024) return fallback

                if (type == 6) { // PICTURE block
                    val body = ByteArray(len)
                    raf.readFully(body)
                    var off = 0
                    if (off + 4 > body.size) return fallback
                    val pictureType = be32(body, off).toInt(); off += 4
                    if (off + 4 > body.size) return fallback
                    val mimeLen = be32(body, off).toInt(); off += 4
                    if (mimeLen < 0 || off + mimeLen > body.size) return fallback
                    off += mimeLen // MIME type (image/jpeg 等)
                    if (off + 4 > body.size) return fallback
                    val descLen = be32(body, off).toInt(); off += 4
                    if (descLen < 0 || off + descLen > body.size) return fallback
                    off += descLen // description
                    off += 16 // width(4) + height(4) + depth(4) + colors(4)
                    if (off + 4 > body.size) return fallback
                    val imgLen = be32(body, off).toInt(); off += 4
                    if (imgLen <= 0 || off + imgLen > body.size) return fallback
                    val img = body.copyOfRange(off, off + imgLen)
                    if (pictureType == 3) return img // front cover 优先
                    if (fallback == null) fallback = img
                } else {
                    raf.seek(raf.filePointer + len) // 跳过其它块，不读入内存
                }
                if (isLast) break
            }
            return fallback
        } catch (e: Exception) {
            return null
        } finally {
            raf.close()
        }
    }

    /**
     * OGG / Opus 内嵌封面：`METADATA_BLOCK_PICTURE=<base64>` 位于 Vorbis
     * Comment 里。这里不逐页解析 Ogg 容器，直接在文件头部窗口内搜索该
     * key 与其 base64 值；封面数据通常写在第一、二页（几十 KB 内）。
     */
    private fun parseOggCoverArt(filePath: String): ByteArray? {
        val raf = RandomAccessFile(filePath, "r")
        try {
            val windowSize = minOf(raf.length(), 1024 * 1024L).toInt() // 头 1MB
            if (windowSize < 32) return null
            val head = ByteArray(windowSize)
            raf.readFully(head)
            val key = "METADATA_BLOCK_PICTURE=".toByteArray(Charsets.US_ASCII)
            // 在头部窗口里找 key（ASCII，大小写敏感，Vorbis Comment 规范固定大写）
            outer@ for (i in 0..(head.size - key.size)) {
                for (j in key.indices) if (head[i + j] != key[j]) continue@outer
                var e = i + key.size
                while (e < head.size && head[e] != '\n'.code.toByte() &&
                    head[e] != '\r'.code.toByte() && head[e] != 0.toByte()
                ) e++
                if (e <= i + key.size) continue@outer
                val b64 = String(head, i + key.size, e - (i + key.size), Charsets.US_ASCII).trim()
                if (b64.isEmpty()) continue@outer
                return try {
                    val pic = android.util.Base64.decode(b64, android.util.Base64.DEFAULT)
                    // 解码结果即 FLAC PICTURE block body（同结构）：type/mime/desc/.../img
                    if (pic.size < 32) null else extractFlacPictureBody(pic)
                } catch (e2: Exception) {
                    null
                }
            }
            return null
        } catch (e: Exception) {
            return null
        } finally {
            raf.close()
        }
    }

    /** 从一段 FLAC PICTURE block body（base64 解码结果）里取图片字节。 */
    private fun extractFlacPictureBody(body: ByteArray): ByteArray? {
        var off = 0
        if (off + 4 > body.size) return null
        val pictureType = be32(body, off).toInt(); off += 4
        if (off + 4 > body.size) return null
        val mimeLen = be32(body, off).toInt(); off += 4
        if (mimeLen < 0 || off + mimeLen > body.size) return null
        off += mimeLen
        if (off + 4 > body.size) return null
        val descLen = be32(body, off).toInt(); off += 4
        if (descLen < 0 || off + descLen > body.size) return null
        off += descLen
        off += 16 // width/height/depth/colors
        if (off + 4 > body.size) return null
        val imgLen = be32(body, off).toInt(); off += 4
        if (imgLen <= 0 || off + imgLen > body.size) return null
        if (pictureType != 3) return null // 仅 front cover
        return body.copyOfRange(off, off + imgLen)
    }

    // ── MP4 容器内嵌封面（covr 原子）手动解析 ───────────────────────────
    //
    // ## 为什么不用 MediaMetadataRetriever.embeddedPicture
    // MP4 extractor 对 `moov/udta/meta/ilst/covr` 原子支持残缺；Matroska
    // extractor 则完全不解析 Attachments 附件区——MP4/MKV 视频内嵌海报
    // embeddedPicture 普遍返回 null（用户反馈「只能获取到标题，没有获取到
    // 封面」），它基本只对 MP3/M4A 等音频内嵌图生效。
    //
    // 实现：RandomAccessFile 按 box 树逐级 seek——不认识的 box 只读 8/16 字节
    // header 就跳过，不搬运整段数据；moov 在文件尾（非 faststart）同样能读到，
    // O(深度) 次 seek 完成，无大块内存分配。
    private class Mp4Box(val contentOffset: Long, val contentSize: Long)

    private fun readUInt32(raf: RandomAccessFile): Long {
        val b = ByteArray(4)
        raf.readFully(b)
        return ((b[0].toLong() and 0xFF) shl 24) or ((b[1].toLong() and 0xFF) shl 16) or
            ((b[2].toLong() and 0xFF) shl 8) or (b[3].toLong() and 0xFF)
    }

    private fun readBoxType(raf: RandomAccessFile): String {
        val b = ByteArray(4)
        raf.readFully(b)
        return String(b, Charsets.US_ASCII)
    }

    /** 在 [start, start+span) 范围内扫描同级 box，返回第一个类型为 [type] 的 box 内容区。 */
    private fun findMp4Box(raf: RandomAccessFile, start: Long, span: Long, type: String): Mp4Box? {
        var pos = start
        val end = start + span
        while (pos + 8 <= end) {
            raf.seek(pos)
            var size = readUInt32(raf)
            val boxType = readBoxType(raf)
            var headerLen = 8L
            if (size == 1L) {
                // 64 位 largesize：紧跟 8 字节真实大小
                val hi = readUInt32(raf)
                val lo = readUInt32(raf)
                size = (hi shl 32) or lo
                headerLen = 16L
            } else if (size == 0L) {
                // size==0：box 延伸到扫描范围末尾
                size = end - pos
            }
            if (size < headerLen || pos + size > end) return null // 损坏结构，终止
            if (boxType == type) {
                return Mp4Box(pos + headerLen, size - headerLen)
            }
            pos += size
        }
        return null
    }

    /**
     * 解析 MP4（mp4/m4v/mov/m4a）内嵌封面图，返回图片原始字节（JPEG/PNG）；
     * 无封面或结构异常返回 null。
     *
     * 封面路径：`moov/udta/meta/ilst/covr/data`（部分封装器省略 udta，
     * 依次尝试两条路径）。`meta` 与 `data` 均为 FullBox：version+flags 占
     * 4 字节；`data` 内容布局为 version/flags(4) + 类型指示(4，13=JPEG、
     * 14=PNG) + locale(4) + 图像字节。
     */
    private fun parseMp4CoverArt(filePath: String): ByteArray? {
        val ext = filePath.substringAfterLast('.', "").lowercase()
        if (ext !in setOf("mp4", "m4v", "mov", "m4a")) return null
        return try {
            RandomAccessFile(filePath, "r").use { raf ->
                val moov = findMp4Box(raf, 0, raf.length(), "moov") ?: return null
                val udta = findMp4Box(raf, moov.contentOffset, moov.contentSize, "udta")
                // 首选 moov/udta/meta/ilst，缺 udta 时尝试 moov/meta/ilst
                val meta = if (udta != null) {
                    findMp4Box(raf, udta.contentOffset, udta.contentSize, "meta")
                        ?: findMp4Box(raf, moov.contentOffset, moov.contentSize, "meta")
                } else {
                    findMp4Box(raf, moov.contentOffset, moov.contentSize, "meta")
                } ?: return null
                // meta 是 FullBox：version(1)+flags(3) 占 4 字节，ilst 从 content+4 开始
                val ilst = findMp4Box(raf, meta.contentOffset + 4, (meta.contentSize - 4).coerceAtLeast(0), "ilst")
                    ?: return null
                val covr = findMp4Box(raf, ilst.contentOffset, ilst.contentSize, "covr") ?: return null
                val data = findMp4Box(raf, covr.contentOffset, covr.contentSize, "data") ?: return null
                // data 内容：version/flags(4) + 类型指示(4) + locale(4) + 图像字节；
                // 类型指示 13=JPEG、14=PNG（其余类型对缩略图无意义，不取）。
                if (data.contentSize <= 8 || data.contentSize > 32L * 1024 * 1024) return null
                raf.seek(data.contentOffset + 4)
                val typeIndicator = readUInt32(raf)
                if (typeIndicator != 13L && typeIndicator != 14L) return null
                val imgLen = (data.contentSize - 8).toInt()
                val buf = ByteArray(imgLen)
                raf.seek(data.contentOffset + 8) // 跳过 version/flags + locale
                raf.readFully(buf)
                buf
            }
        } catch (e: Exception) {
            null
        }
    }

    // ── MKV 容器内嵌封面（Attachments 附件）手动解析 ────────────────────
    //
    // AOSP MatroskaExtractor（media/module/extractors/mkv）只处理音视频轨道，
    // **完全不解析 MKV 的 Attachments 附件区**（无任何 cover art 逻辑），所以
    // embeddedPicture 对 MKV 视频一律返回 null。这里手动扫 EBML 找附件封面。
    //
    // 实现：RandomAccessFile 顺序扫描 EBML 元素头（ID vint + size vint），
    // Segment 层只找 Attachments（0x1941A469），在其 AttachedFile（0x61A7）里
    // 读 FileName/FileMimeType/FileData；命中 image/* 附件返回原始字节，同名
    // 约定 cover 开头的附件优先。只 seek 元素头不搬运数据，Attachments 之外的
    // 顶层元素（Cluster 等）按 size 直接跳过，O(元素数) 次 seek 完成。
    private class MkvElement(val contentOffset: Long, val contentEnd: Long, val unknownSize: Boolean)

    private class MkvHeader(val id: ByteArray, val contentOffset: Long, val contentEnd: Long, val unknownSize: Boolean)

    private class MkvAttachment(
        var name: String? = null,
        var mime: String? = null,
        var dataOffset: Long = -1,
        var dataLen: Long = 0,
    )

    private val MKV_ID_SEGMENT = byteArrayOf(0x18, 0x53, 0x80.toByte(), 0x67)       // Segment
    private val MKV_ID_ATTACHMENTS = byteArrayOf(0x19, 0x41, 0xA4.toByte(), 0x69) // Attachments
    private val MKV_ID_ATTACHED_FILE = byteArrayOf(0x61, 0xA7.toByte())     // AttachedFile
    private val MKV_ID_FILE_NAME = byteArrayOf(0x46, 0x6E)                  // FileName
    private val MKV_ID_FILE_MIME = byteArrayOf(0x46, 0x60)                  // FileMimeType
    private val MKV_ID_FILE_DATA = byteArrayOf(0x46, 0x5C)                  // FileData

    /** 读取一个 EBML 元素头（ID vint + size vint），返回定位信息；流结束/损坏返回 null。 */
    private fun readMkvHeader(raf: RandomAccessFile): MkvHeader? {
        // ── ID vint：首字节前导 0 的个数 + 1 = 总长度（1~4 字节），ID 值含标记位
        val first = raf.read()
        if (first < 0) return null
        var len = 1
        var m = 0x80
        while (m != 0 && (first and m) == 0) {
            m = m shr 1
            len++
        }
        if (len > 4) return null // 本解析器只涉及 2~4 字节 ID
        val id = ByteArray(len)
        id[0] = first.toByte()
        if (len > 1 && raf.read(id, 1, len - 1) != len - 1) return null
        // ── size vint：独立变长整数（1~8 字节），首字节标记位不计入值
        val sFirst = raf.read()
        if (sFirst < 0) return null
        var sLen = 1
        m = 0x80
        while (m != 0 && (sFirst and m) == 0) {
            m = m shr 1
            sLen++
        }
        if (sLen > 8) return null
        val valueMask = (1 shl (8 - sLen)) - 1
        var size = (sFirst and valueMask).toLong()
        var unknown = size == valueMask.toLong() // 值位全 1 = unknown size（流式封装）
        for (i in 1 until sLen) {
            val b = raf.read()
            if (b < 0) return null
            unknown = unknown && b == 0xFF
            size = (size shl 8) or b.toLong()
        }
        val payloadStart = raf.filePointer
        return MkvHeader(
            id,
            payloadStart,
            if (unknown) Long.MAX_VALUE else payloadStart + size,
            unknown,
        )
    }

    /** 在 [start,end) 内顺序扫描，返回首个 id 匹配 [want] 的元素；未找到返回 null。 */
    private fun findMkvElement(raf: RandomAccessFile, start: Long, end: Long, want: ByteArray): MkvElement? {
        var pos = start
        while (pos < end) {
            raf.seek(pos)
            val h = readMkvHeader(raf) ?: return null
            val contentEnd = if (h.unknownSize) end else h.contentEnd
            if (h.id.contentEquals(want)) return MkvElement(h.contentOffset, contentEnd, h.unknownSize)
            // 不认识的元素按 size 跳过；unknown size（通常是流式 Cluster）无法跳过则放弃
            if (h.unknownSize || contentEnd <= pos) return null
            pos = contentEnd
        }
        return null
    }

    /**
     * 解析 MKV（mkv/webm/mka）内嵌封面附件，返回图片原始字节；无附件或结构
     * 异常返回 null。路径：Segment/Attachments/AttachedFile，取 mime 为
     * image/jpeg|png|webp|gif 的附件，文件名 cover 开头的优先（mkvtoolnix 约定）。
     */
    private fun parseMkvCoverArt(filePath: String): ByteArray? {
        val ext = filePath.substringAfterLast('.', "").lowercase()
        if (ext !in setOf("mkv", "webm", "mka")) return null
        return try {
            RandomAccessFile(filePath, "r").use { raf ->
                val fileEnd = raf.length()
                val segment = findMkvElement(raf, 0L, fileEnd, MKV_ID_SEGMENT) ?: return null
                val attachments = findMkvElement(raf, segment.contentOffset, segment.contentEnd, MKV_ID_ATTACHMENTS)
                    ?: return null
                // 遍历 AttachedFile：收集 name/mime/data 位置，选最优附件后再读数据
                var pos = attachments.contentOffset
                val end = attachments.contentEnd
                var best: MkvAttachment? = null
                while (pos < end) {
                    raf.seek(pos)
                    val h = readMkvHeader(raf) ?: break
                    val contentEnd = if (h.unknownSize) end else h.contentEnd
                    if (h.id.contentEquals(MKV_ID_ATTACHED_FILE)) {
                        val att = MkvAttachment()
                        var ok = true
                        var p = h.contentOffset
                        while (p < contentEnd) {
                            raf.seek(p)
                            val sub = readMkvHeader(raf)
                            if (sub == null) {
                                ok = false
                                break
                            }
                            val subEnd = if (sub.unknownSize) contentEnd else sub.contentEnd
                            when {
                                sub.id.contentEquals(MKV_ID_FILE_NAME) -> {
                                    val b = ByteArray(subEnd.subLength(sub.contentOffset).toInt())
                                    raf.seek(sub.contentOffset)
                                    raf.readFully(b)
                                    att.name = String(b, Charsets.UTF_8).trim()
                                }
                                sub.id.contentEquals(MKV_ID_FILE_MIME) -> {
                                    val b = ByteArray(subEnd.subLength(sub.contentOffset).toInt())
                                    raf.seek(sub.contentOffset)
                                    raf.readFully(b)
                                    att.mime = String(b, Charsets.US_ASCII).trim()
                                }
                                sub.id.contentEquals(MKV_ID_FILE_DATA) -> {
                                    att.dataOffset = sub.contentOffset
                                    att.dataLen = subEnd - sub.contentOffset
                                }
                            }
                            if (subEnd <= p) {
                                ok = false
                                break
                            }
                            p = subEnd
                        }
                        val mime = att.mime?.lowercase()
                        val isImage = mime == "image/jpeg" || mime == "image/png" ||
                            mime == "image/webp" || mime == "image/gif"
                        if (ok && isImage && att.dataOffset >= 0 &&
                            att.dataLen in 1..(32L * 1024 * 1024)
                        ) {
                            val current = best
                            val attIsCover = att.name?.startsWith("cover", ignoreCase = true) == true
                            val bestIsCover = current?.name?.startsWith("cover", ignoreCase = true) == true
                            if (current == null || (attIsCover && !bestIsCover)) best = att
                        }
                    }
                    if (contentEnd <= pos) break
                    pos = contentEnd
                }
                val chosen = best ?: return null
                val buf = ByteArray(chosen.dataLen.toInt())
                raf.seek(chosen.dataOffset)
                raf.readFully(buf)
                buf
            }
        } catch (e: Exception) {
            null
        }
    }

    /** [end]-[start] 的安全差值（负数归零）。 */
    private fun Long.subLength(start: Long): Long = (this - start).coerceAtLeast(0)

    /**
     * 取出视频的一帧并缩到 [thumbMaxSize]。
     *
     * 旧实现固定取 1 秒处的帧，用户实测「大部分视频缩略图黑屏」——开头的
     * 淡入/黑场在 1 秒处仍是纯黑。这里改为多时间点采样：1/2/3 秒、时长
     * 10%/25%/50%，逐个解码并检测亮度，取第一张「非近黑」的帧；全部都是
     * 黑场（例如真正的黑屏视频）时返回第一张，避免缩略图彻底消失。
     * 被丢弃的帧立即 recycle，避免多次采样累积原生堆内存。
     */
    private fun decodeVideoFrame(retriever: MediaMetadataRetriever): Bitmap? {
        val w = retriever.extractMetadata(
            MediaMetadataRetriever.METADATA_KEY_VIDEO_WIDTH
        )?.toIntOrNull() ?: 0
        val h = retriever.extractMetadata(
            MediaMetadataRetriever.METADATA_KEY_VIDEO_HEIGHT
        )?.toIntOrNull() ?: 0
        val tw: Int
        val th: Int
        if (w > 0 && h > 0) {
            val scale = thumbMaxSize.toFloat() / maxOf(w, h)
            tw = (w * scale).toInt().coerceAtLeast(1)
            th = (h * scale).toInt().coerceAtLeast(1)
        } else {
            tw = thumbMaxSize
            th = thumbMaxSize
        }

        val durationMs = retriever.extractMetadata(
            MediaMetadataRetriever.METADATA_KEY_DURATION
        )?.toLongOrNull() ?: 0L
        val durationUs = durationMs * 1000L
        val candidates = LinkedHashSet<Long>()
        candidates.add(1_000_000L)
        candidates.add(2_000_000L)
        candidates.add(3_000_000L)
        if (durationUs > 0) {
            candidates.add(durationUs / 10)
            candidates.add(durationUs / 4)
            candidates.add(durationUs / 2)
        }
        // 最后兜底取 0s 首帧：远程视频缩略图只下载前 8MB 头部，高码率
        // faststart 视频的头部可能只覆盖 0.x 秒，1s 起点会全部取不到帧而
        // 退回占位图标。0s 放在最后，不影响本地完整视频的非黑帧采样策略。
        candidates.add(0L)

        var firstValid: Bitmap? = null
        for (timeUs in candidates) {
            if (timeUs <= 0 || (durationUs > 0 && timeUs >= durationUs)) continue
            val frame = decodeFrameAt(retriever, timeUs, tw, th) ?: continue
            if (!isFrameMostlyBlack(frame)) {
                firstValid?.recycle()
                return frame
            }
            if (firstValid == null) firstValid = frame else frame.recycle()
        }
        return firstValid
    }

    /** 在指定时间点取一帧，按目标宽高解码并控制内存。 */
    private fun decodeFrameAt(
        retriever: MediaMetadataRetriever,
        timeUs: Long,
        tw: Int,
        th: Int,
    ): Bitmap? {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            // API 27+：按目标宽高**直接解码**，不分配全分辨率帧。
            // 宽高按视频自身比例换算，避免 getScaledFrameAtTime 的宽高约束
            // 导致画面变形。
            val scaled: Bitmap? = try {
                retriever.getScaledFrameAtTime(
                    timeUs,
                    MediaMetadataRetriever.OPTION_CLOSEST_SYNC,
                    tw,
                    th,
                )
            } catch (e: Throwable) {
                null
            }
            if (scaled != null) return scaled
            // 兜底：个别机型/编码的 `getScaledFrameAtTime` 会抛异常或返回 null。
            // 这里退回「全分辨率帧 + 立即缩放 + 立即 recycle」的旧路径，
            // 保证缩略图**不会因为优化而彻底消失**（老实现能出图，这里就必须能出图）。
            val full: Bitmap? = try {
                retriever.getFrameAtTime(
                    timeUs,
                    MediaMetadataRetriever.OPTION_CLOSEST_SYNC,
                )
            } catch (e2: Throwable) {
                null
            }
            if (full == null) return null
            return scaleAndRecycle(full, thumbMaxSize)
        }
        // API 24~26：只能取全分辨率帧 —— 取完立刻缩放并**回收原图**，
        // 不能像老实现那样把 8~33MB 的原图留给 GC。
        val full = try {
            retriever.getFrameAtTime(
                timeUs,
                MediaMetadataRetriever.OPTION_CLOSEST_SYNC,
            )
        } catch (e: Throwable) {
            null
        } ?: return null
        return scaleAndRecycle(full, thumbMaxSize)
    }

    /** 是否近似全黑：网格抽样亮度，超过 4% 像素明显亮于黑场即判定为有效画面。 */
    private fun isFrameMostlyBlack(bitmap: Bitmap): Boolean {
        val width = bitmap.width
        val height = bitmap.height
        if (width <= 0 || height <= 0) return false
        val sampleStep = maxOf(1, minOf(width, height) / 24)
        var sampled = 0
        var bright = 0
        try {
            for (y in 0 until height step sampleStep) {
                for (x in 0 until width step sampleStep) {
                    val color = bitmap.getPixel(x, y)
                    val lum = (
                        ((color shr 16) and 0xFF) * 299 +
                            ((color shr 8) and 0xFF) * 587 +
                            (color and 0xFF) * 114
                        ) / 1000
                    sampled++
                    if (lum > 28) bright++
                }
            }
        } catch (e: Throwable) {
            return false
        }
        if (sampled == 0) return false
        return bright * 100 < sampled * 4
    }

    /** 缩到最长边 [maxSize]，并**立即回收**原图（原图可达 33MB，不能等 GC）。 */
    private fun scaleAndRecycle(src: Bitmap, maxSize: Int): Bitmap {
        if (src.width <= maxSize && src.height <= maxSize) return src
        val scale = maxSize.toFloat() / maxOf(src.width, src.height)
        val scaled = Bitmap.createScaledBitmap(
            src,
            (src.width * scale).toInt().coerceAtLeast(1),
            (src.height * scale).toInt().coerceAtLeast(1),
            true,
        )
        if (scaled !== src) src.recycle()
        return scaled
    }

    /** 按 [maxSize] **降采样解码**（不先整张解码再缩小）。 */
    private fun decodeSampled(bytes: ByteArray, maxSize: Int): Bitmap? {
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeByteArray(bytes, 0, bytes.size, bounds)
        if (bounds.outWidth <= 0 || bounds.outHeight <= 0) return null
        var sample = 1
        while (bounds.outWidth / (sample * 2) >= maxSize &&
            bounds.outHeight / (sample * 2) >= maxSize
        ) {
            sample *= 2
        }
        val opts = BitmapFactory.Options().apply { inSampleSize = sample }
        return BitmapFactory.decodeByteArray(bytes, 0, bytes.size, opts)
    }

    private fun getAppIcon(packageName: String): ByteArray? {
        return try {
            val pm = packageManager
            val iconDrawable = pm.getApplicationIcon(packageName)
            val bitmap = when (iconDrawable) {
                is BitmapDrawable -> iconDrawable.bitmap
                else -> {
                    val width = iconDrawable.intrinsicWidth.coerceAtLeast(1)
                    val height = iconDrawable.intrinsicHeight.coerceAtLeast(1)
                    val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
                    val canvas = Canvas(bitmap)
                    iconDrawable.setBounds(0, 0, canvas.width, canvas.height)
                    iconDrawable.draw(canvas)
                    bitmap
                }
            }
            val stream = ByteArrayOutputStream()
            bitmap.compress(Bitmap.CompressFormat.PNG, 100, stream)
            stream.toByteArray()
        } catch (e: Exception) {
            null
        }
    }

    /**
     * 去掉 IM（QQ / 微信 / TIM）追加的序号后缀：`app.xapk.1` → `app.xapk`。
     * 规则与 Dart 侧 `lib/core/im_suffix.dart` 完全一致：末尾 1~4 位纯数字、无前导零、
     * 且点号前已有扩展名才剥（`.001` 分卷 / `README.1` 不动）。
     */
    private fun stripImAppendedSuffix(path: String): String {
        val dot = path.lastIndexOf('.')
        if (dot <= 0 || dot == path.length - 1) return path
        val tail = path.substring(dot + 1)
        if (tail.length > 4) return path
        if (tail[0] == '0') return path
        if (!tail.all { it in '0'..'9' }) return path
        if (!path.substring(0, dot).contains('.')) return path
        return path.substring(0, dot)
    }

    // 安装包安装状态判定已迁到 InstallStatusResolver.kt（严格口径：包名 + 版本号 + 架构）。

    private fun getApkIcon(apkPath: String): ByteArray? {
        // bundle（.xapk/.apks/.apkm）靠扩展名分流到「解压取 icon.png / base.apk」分支；
        // 被 IM 改名成 `app.xapk.1` 时该判定失效 → 落到按内容解析 zip 的分支 → 拿不到图标。
        val lowerPath = stripImAppendedSuffix(apkPath.lowercase())
        if (lowerPath.endsWith(".xapk") || lowerPath.endsWith(".apks") || lowerPath.endsWith(".apkm")) {
            return try {
                val zipFile = java.util.zip.ZipFile(apkPath)
                var iconBytes: ByteArray? = null
                
                // For XAPK, look for icon.png/icon.webp first
                if (lowerPath.endsWith(".xapk")) {
                    val entries = zipFile.entries()
                    while (entries.hasMoreElements()) {
                        val entry = entries.nextElement()
                        if (entry.name.equals("icon.png", ignoreCase = true) || 
                            entry.name.equals("icon.webp", ignoreCase = true)) {
                            val stream = zipFile.getInputStream(entry)
                            val outStream = ByteArrayOutputStream()
                            val buffer = ByteArray(1024)
                            var length: Int
                            while (stream.read(buffer).also { length = it } != -1) {
                                outStream.write(buffer, 0, length)
                            }
                            iconBytes = outStream.toByteArray()
                            stream.close()
                            break
                        }
                    }
                }
                
                // If icon is not found, extract base.apk or the first/largest apk
                if (iconBytes == null) {
                    var apkEntry: java.util.zip.ZipEntry? = null
                    val entries = zipFile.entries()
                    var maxApkSize = 0L
                    
                    while (entries.hasMoreElements()) {
                        val entry = entries.nextElement()
                        if (entry.name.endsWith(".apk", ignoreCase = true)) {
                            // base.apk is preferred, otherwise take largest apk
                            if (entry.name.equals("base.apk", ignoreCase = true) || 
                                entry.name.split("/").last().equals("base.apk", ignoreCase = true)) {
                                apkEntry = entry
                                break
                            } else if (entry.size > maxApkSize) {
                                apkEntry = entry
                                maxApkSize = entry.size
                            }
                        }
                    }
                    
                    if (apkEntry != null) {
                        val tempFile = java.io.File.createTempFile("temp_base", ".apk", cacheDir)
                        val stream = zipFile.getInputStream(apkEntry)
                        val outStream = java.io.FileOutputStream(tempFile)
                        val buffer = ByteArray(4096)
                        var length: Int
                        while (stream.read(buffer).also { length = it } != -1) {
                            outStream.write(buffer, 0, length)
                        }
                        outStream.close()
                        stream.close()
                        
                        iconBytes = getApkIconFromPath(tempFile.absolutePath)
                        tempFile.delete()
                    }
                }
                zipFile.close()
                iconBytes
            } catch (e: Exception) {
                null
            }
        }
        return getApkIconFromPath(apkPath)
    }

    private fun getApkIconFromPath(apkPath: String): ByteArray? {
        return try {
            val pm = packageManager
            val info = pm.getPackageArchiveInfo(apkPath, 0)
            if (info != null) {
                val appInfo = info.applicationInfo
                if (appInfo != null) {
                    appInfo.sourceDir = apkPath
                    appInfo.publicSourceDir = apkPath
                    val iconDrawable = appInfo.loadIcon(pm)
                    val bitmap = when (iconDrawable) {
                        is BitmapDrawable -> iconDrawable.bitmap
                        else -> {
                            val width = iconDrawable.intrinsicWidth.coerceAtLeast(1)
                            val height = iconDrawable.intrinsicHeight.coerceAtLeast(1)
                            val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
                            val canvas = Canvas(bitmap)
                            iconDrawable.setBounds(0, 0, canvas.width, canvas.height)
                            iconDrawable.draw(canvas)
                            bitmap
                        }
                    }
                    val stream = ByteArrayOutputStream()
                    bitmap.compress(Bitmap.CompressFormat.PNG, 100, stream)
                    stream.toByteArray()
                } else {
                    null
                }
            } else {
                null
            }
        } catch (e: Exception) {
            null
        }
    }

    /**
     * 硬编码兜底别名（与 AndroidManifest.xml 的 activity-alias 一一对应）。
     *
     * 与 [declaredLauncherAliases] 取并集使用：动态枚举依赖 PackageManager 的返回，
     * 极少数 ROM 有可能不列出「已禁用」的组件，两者合并才真正稳。
     */
    private fun legacyIconAliases(): List<String> = listOf(
        "com.sequl.zenfile.MainActivityDefault",
        "com.sequl.zenfile.MainActivityClassic2",
        "com.sequl.zenfile.MainActivityClassic3",
        "com.sequl.zenfile.MainActivityClassic4",
        "com.sequl.zenfile.MainActivityCyberpunk",
        "com.sequl.zenfile.MainActivityGlassmorphism",
        "com.sequl.zenfile.MainActivity3DGradient",
        "com.sequl.zenfile.MainActivityGlossyBlue",
        "com.sequl.zenfile.MainActivityPaperGray",
        "com.sequl.zenfile.MainActivityMetalFrost",
        "com.sequl.zenfile.MainActivityBlueFolder",
        "com.sequl.zenfile.MainActivityBlueFolderWhite",
        "com.sequl.zenfile.MainActivityBlueFolderGradient",
        "com.sequl.zenfile.MainActivityDeepBlueGold",
        "com.sequl.zenfile.MainActivitySunsetZf",
        "com.sequl.zenfile.MainActivityBlueGold",
        "com.sequl.zenfile.MainActivityOriginal",
        "com.sequl.zenfile.MainActivityM3Expressive",
        "com.sequl.zenfile.MainActivityMinimalFlat",
        "com.sequl.zenfile.MainActivityNeumorphism"
    )

    /**
     * 动态枚举本包在 AndroidManifest.xml 里声明的全部 activity-alias（桌面图标入口）。
     *
     * 只认 `targetActivity != null` 的组件：MainActivity **本体**的名字同样以
     * `$packageName.MainActivity` 开头，但它不是 alias（targetActivity 为空），
     * 且一旦把它禁用，所有 alias 都会失效 —— 必须排除。
     */
    @Suppress("DEPRECATION")
    private fun declaredLauncherAliases(): List<String> {
        return try {
            val info = packageManager.getPackageInfo(packageName, PackageManager.GET_ACTIVITIES)
            info.activities
                ?.filter {
                    it.name.startsWith("$packageName.MainActivity") && it.targetActivity != null
                }
                ?.map { it.name }
                ?: emptyList()
        } catch (e: Exception) {
            emptyList()
        }
    }


    private fun isUsageStatsPermissionGranted(): Boolean {
        return try {
            val appOps = getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
            val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                appOps.unsafeCheckOpNoThrow(AppOpsManager.OPSTR_GET_USAGE_STATS, Process.myUid(), packageName)
            } else {
                appOps.checkOpNoThrow(AppOpsManager.OPSTR_GET_USAGE_STATS, Process.myUid(), packageName)
            }
            mode == AppOpsManager.MODE_ALLOWED
        } catch (e: Exception) {
            false
        }
    }

    /**
     * 兼容低版本 Android 的「带超时等待进程结束」。
     *
     * Process.waitFor(long, TimeUnit) 是 API 26（Android 8.0）才加入的方法，
     * 在 API 25 及更低版本（见崩溃报告 #87-#90 的 Android 7.1.2）上调用会抛
     * NoSuchMethodError —— 它属于 Error 而非 Exception，现有的 catch(Exception) 拦不住，
     * 会直接冲垮线程池线程。
     *
     * 这里改用无参 waitFor()（API 1 起可用）+ daemon 线程 join(timeout) 实现等价语义：
     * 进程在 timeoutMs 内结束返回 true，超时返回 false（由调用方 destroy 进程并降级）。
     */
    private fun waitForProcessCompat(process: java.lang.Process, timeoutMs: Long): Boolean {
        val waiter = Thread {
            try {
                process.waitFor()
            } catch (_: Throwable) {
                // waitFor() 正常不会抛；吞掉以防异常冒到未捕获处理器
            }
        }
        waiter.isDaemon = true
        waiter.start()
        waiter.join(timeoutMs)
        return !waiter.isAlive
    }

    private fun checkRootAvailable(): Boolean {
        return try {
            val process = Runtime.getRuntime().exec(arrayOf("su", "-c", "id"))
            // 加超时防止 vivo 等定制 ROM 的 su 弹出权限对话框导致永久挂起，
            // 进而使 checkStatus / loadDirectory 永远不返回。
            val completed = waitForProcessCompat(process, 3 * 1000L)
            if (!completed) {
                process.destroy()
                return false
            }
            // 仅退出码为 0 不足以判断（部分厂商 ROM 内置非标准 su 可能返回 0
            // 但非真正 root）。校验 stdout 输出包含 uid=0，确保是真正的 root 提权，
            // 避免 useRootMode 误判粘性导致 Android/data 永远走 su 失败显示空。
            val output = process.inputStream.bufferedReader().use { it.readText() }
            val exitCode = process.exitValue()
            exitCode == 0 && output.contains("uid=0")
        } catch (e: Exception) {
            false
        }
    }

    // su 调用形式的候选（下标即「上次成功」的记忆值，避免每次都从头试）。
    // ① 标准写法，Magisk / KernelSU / APatch 均支持；
    // ② -M = --mount-master，切到 global mount namespace：部分 ROM 在 App 自身的
    //    mount namespace 下看不到 /data/media/0（FUSE 的真实后端），只有走它才能
    //    列出 Android/data 这类受限目录，否则 find 报错、输出为空；
    // ③ 旧式 AOSP su 语法（su 0 sh -c ...）。
    private val suVariants = arrayOf(
        arrayOf("su", "-c"),
        arrayOf("su", "-M", "-c"),
        arrayOf("su", "0", "sh", "-c"),
    )
    @Volatile private var preferredSuVariant = 0

    /// 执行 shell 命令。
    ///
    /// [fallbackSu] 为 true 时（只给「列目录」这类**输出为空无法区分『真·空目录』
    /// 与『命令或路径不可达』**的命令用），root 侧依次尝试多种 su 调用形式，
    /// 命中「有输出」即采用并记住该形式，后续调用优先复用它。
    private fun runShellCommand(command: String, useRoot: Boolean, fallbackSu: Boolean = false): String {
        if (useRoot && fallbackSu) {
            val n = suVariants.size
            val order = (0 until n).sortedBy { (it - preferredSuVariant + n) % n }
            var last = ""
            for (idx in order) {
                val text = try {
                    readProcess(Runtime.getRuntime().exec(suVariants[idx] + command))
                } catch (e: Exception) {
                    "EXCEPTION: ${e.message}"
                }
                if (text.isNotBlank() && !text.startsWith("EXCEPTION:")) {
                    preferredSuVariant = idx
                    return text
                }
                last = text
            }
            return last
        }

        if (useRoot) {
            return readProcess(Runtime.getRuntime().exec(arrayOf("su", "-c", command)))
        }

        // Shizuku：以 shell(uid 2000) 身份执行，继承 adbd 环境（PATH 正常）。
        val method = Shizuku::class.java.getDeclaredMethod("newProcess", Array<String>::class.java, Array<String>::class.java, String::class.java)
        method.isAccessible = true
        return readProcess(method.invoke(null, arrayOf("sh", "-c", command), null, null) as java.lang.Process)
    }

    /// 启动进程并完整读出 stdout / stderr，两路输出都不丢。
    ///
    /// ⚠️ 必须**并发**排空两个流。若沿用「先读 stdout 到 EOF、再读 stderr」的写法，
    /// 子进程写 stderr 超过管道缓冲（约 64KB）时会阻塞在写，stdout 也因此永不 EOF，
    /// 双方互等形成死锁——表现为 loadDirectory 永不返回（界面一直转圈）。
    /// 命令末尾的 `2>/dev/null` 过去只是**掩盖**了这个隐患。
    private fun readProcess(process: java.lang.Process): String {
        val errBuf = StringBuilder()
        val errThread = Thread {
            try {
                BufferedReader(InputStreamReader(process.errorStream)).use { r ->
                    var l: String?
                    while (r.readLine().also { l = it } != null) errBuf.append(l).append("\n")
                }
            } catch (_: Exception) {
            }
        }
        errThread.isDaemon = true
        errThread.start()

        val outBuf = StringBuilder()
        BufferedReader(InputStreamReader(process.inputStream)).use { r ->
            var l: String?
            while (r.readLine().also { l = it } != null) outBuf.append(l).append("\n")
        }

        val exitCode = process.waitFor()
        errThread.join(500)

        val output = outBuf.toString()
        val errOutput = errBuf.toString()
        if (exitCode != 0 && output.isEmpty() && errOutput.isNotEmpty()) {
            throw Exception(errOutput.trim())
        }
        // 非零退出码时把 stderr 附在输出尾部（带 [stderr] 标记），供 Dart 侧
        // 诊断失败根因（EACCES / cross-device / Read-only 等），成功时原样返回。
        if (exitCode != 0 && errOutput.isNotEmpty()) {
            return output + "[stderr] " + errOutput.trim()
        }
        return output
    }

    // ─────────────────────── 分贝仪（AudioRecord 实时音量） ───────────────────────
    private var decibelRecord: AudioRecord? = null
    private var decibelChannel: MethodChannel? = null
    private var decibelThread: Thread? = null
    private var decibelRunning = false

    // 创建并启用挂在 [sid] 会话上的 Visualizer（start / restart 共用）。
    // 失败返回 null（异常细节进 logcat），调用方回落 error → Dart 侧用伪波形。
    private fun createVisualizer(sid: Int): Visualizer? {
        var viz: Visualizer? = null
        return try {
            viz = Visualizer(sid)
            // 捕获尺寸取设备允许上限（2 的幂，一般 1024，个别 2048）：FFT 点数
            // 越大，低频 log 分桶的分辨率越高。audioMotion 用 8192（AnalyserNode），
            // Visualizer 上限受限但 512 bin 够用。
            val range = Visualizer.getCaptureSizeRange()
            val size = if (range != null && range.size >= 2) {
                range[1].coerceAtMost(2048)
            } else {
                1024
            }
            viz.captureSize = size
            vizFrameCount = 0
            val listener = object : Visualizer.OnDataCaptureListener {
                // 走【波形采集】：8bit 无符号、128 = 静音中心，格式无歧义。
                // （此前走 getFft：官方布局是「前半实部/后半虚部」，但实测部分
                // 机型无法据此解出正常谱形，格式存疑 ⇒ 改由 Dart 侧用波形自算
                // 真实 FFT，任何机型都成立。）
                override fun onWaveFormDataCapture(
                    v: Visualizer?, waveform: ByteArray?, samplingRate: Int
                ) {
                    if (waveform == null) return
                    vizFrameCount++
                    // 首帧 + 每 100 帧打印一次峰值（诊断会话是否错挂：错挂时恒为 max=0）
                    if (vizFrameCount == 1 || vizFrameCount % 100 == 0) {
                        var m = 0
                        for (b in waveform) {
                            val u = b.toInt() and 0xFF
                            if (u > m) m = u
                        }
                        Log.d(VIZ_TAG, "wave frame=$vizFrameCount len=${waveform.size} max=$m")
                    }
                    visualizerEventSink?.success(waveform)
                }

                override fun onFftDataCapture(v: Visualizer?, fft: ByteArray?, samplingRate: Int) {}
            }
            // 采样率取设备允许上限（毫赫兹单位，一般 20000 = 20Hz）；
            // 帧间的平滑/回落由 Dart 侧渲染节拍补齐。
            viz.setDataCaptureListener(listener, Visualizer.getMaxCaptureRate(), true, false)
            viz.enabled = true
            Log.d(VIZ_TAG, "attached sid=$sid size=$size samplingRate=${viz.samplingRate}")
            viz
        } catch (e: Exception) {
            Log.d(VIZ_TAG, "attach FAILED sid=$sid err=$e")
            // ⚠️ 构造成功后（captureSize/监听器/enable）任一步抛出，都会留下一个
            // **已初始化但未释放**的 Visualizer 实例 —— 效果引擎的实例数有上限，
            // 泄漏会让后续每次 attach 都失败（-3 症状雪上加霜），必须就地释放。
            try {
                viz?.release()
            } catch (_: Exception) {
            }
            vizLastError = e.toString()
            null
        }
    }

    private fun startDecibelMeter() {
        if (decibelRunning) return
        val sampleRate = 44100
        val minBuf = AudioRecord.getMinBufferSize(
            sampleRate,
            AudioFormat.CHANNEL_IN_MONO,
            AudioFormat.ENCODING_PCM_16BIT
        )
        val bufSize = maxOf(minBuf, sampleRate / 5) // 200ms buffer
        val record = try {
            AudioRecord(
                MediaRecorder.AudioSource.MIC,
                sampleRate,
                AudioFormat.CHANNEL_IN_MONO,
                AudioFormat.ENCODING_PCM_16BIT,
                bufSize
            )
        } catch (e: Exception) {
            return
        }
        if (record.state != AudioRecord.STATE_INITIALIZED) {
            record.release()
            return
        }
        decibelRecord = record
        decibelRunning = true
        val engine = flutterEngine
        decibelChannel = MethodChannel(engine!!.dartExecutor.binaryMessenger, "com.sequl.zenfile/decibel_meter")
        val shortBuf = ShortArray(bufSize / 2)
        val byteBuf = ByteArray(bufSize)

        decibelThread = Thread {
            record.startRecording()
            while (decibelRunning) {
                try {
                    val read = record.read(byteBuf, 0, byteBuf.size)
                    if (read <= 0) continue
                    // Byte 转 Short（小端）
                    var sumSq = 0.0
                    var samples = 0
                    for (i in 0 until read - 1 step 2) {
                        val s = (byteBuf[i].toInt() and 0xFF) or ((byteBuf[i + 1].toInt() and 0xFF) shl 8)
                        val v = s.toShort().toDouble()
                        sumSq += v * v
                        samples++
                    }
                    if (samples == 0) continue
                    val rms = sqrt(sumSq / samples)
                    // 分贝近似：满量程 32768 → 约 90 dB SPL 校准
                    val db = if (rms < 1) 0.0 else 20.0 * ln(rms / 32768.0) / ln(10.0) + 90.0
                    val clamped = db.coerceIn(0.0, 120.0)
                    runOnUiThread {
                        decibelChannel?.invokeMethod("onData", clamped)
                    }
                } catch (e: Exception) {
                    if (decibelRunning) {
                        // 短暂等待后继续
                        try { Thread.sleep(50) } catch (_: InterruptedException) {}
                    }
                }
            }
            try { record.stop() } catch (_: Exception) {}
            record.release()
        }
        decibelThread?.start()
    }

    private fun stopDecibelMeter() {
        decibelRunning = false
        try { decibelThread?.interrupt() } catch (_: Exception) {}
        decibelThread = null
        decibelRecord = null
        decibelChannel = null
    }

    /** support-v4 FileProvider 与常见自定义 provider 的虚拟根目录名。 */
    private val FILE_PROVIDER_VIRTUAL_ROOTS = setOf(
        "external", "external_files", "external-files", "external_path", "external-path",
        "external_storage", "external-storage", "externalstorage", "files", "file",
        "root", "cache", "media", "download", "downloads", "docs", "doc", "shared",
        "images", "videos", "audio", "data", "internal", "internal_cache", "internal_files"
    )

    /** 从 provider authority 推导候选应用包名（com.tencent.mobileqq.fileprovider → com.tencent.mobileqq 等）。 */
    private fun authorityPackageCandidates(authority: String): List<String> {
        val out = linkedSetOf<String>()
        val suffixes = listOf(
            ".fileprovider", ".fileprovider2", ".FileProvider", ".file_provider",
            ".provider", ".providers", ".files", ".file", ".share", ".sharing",
            ".documents", ".externalstorage"
        )
        val lower = authority.lowercase()
        for (s in suffixes) {
            if (lower.endsWith(s)) {
                out.add(authority.substring(0, authority.length - s.length))
            }
        }
        // 取前三段（com.tencent.mobileqq）
        val parts = authority.split('.')
        if (parts.size > 3) out.add(parts.take(3).joinToString("."))
        // authority 本身只有在「看起来就是包名」（不含 provider/file/share/doc 等词）
        // 时才作为包名候选 —— 否则会拼出 Android/data/com.tencent.mobileqq.fileprovider/
        // 这类不存在的目录（真机实测 2026-12-15：曾因此产生双重路径）。
        if (!lower.contains("provider") && !lower.contains("file") &&
            !lower.contains("share") && !lower.contains("doc")
        ) {
            out.add(authority)
        }
        return out.filter { it.contains('.') }
    }

    /// FileProvider 启发式真实路径重建（解析链第 ③ 条）。
    ///
    /// QQ/微信等应用用自家 FileProvider 分享（content://<pkg>.fileprovider/<root>/<相对路径>），
    /// DocumentsContract 与 MediaStore DATA 列都解析不到。文件管理器通用的做法是：
    /// 把 URI 相对路径与「provider 包名对应的常见真实目录」拼成候选逐一验证存在性 ——
    /// NP/ES 定位到 QQ 下载目录（Android/data/com.tencent.mobileqq/Tencent/QQfile_recv）
    /// 正是这一招。三层验证从强到弱：
    ///  ① 存在且可读 → 直接用；
    ///  ② 存在但不可读（受限目录）→ 用，由 Dart 走受限目录通道；
    ///  ③ 不存在但路径落在 Android/data/<pkg> 下、且末段与 provider 报告的
    ///     DISPLAY_NAME 完全一致 → 仍视为命中（FUSE 下 exists() 也可能 false，
    ///     定位失败无副作用，比复制进缓存更贴近 NP/ES 行为）。
    private fun reconstructPathFromFileProvider(uri: Uri, displayName: String?): String? {
        val authority = uri.authority ?: return null
        if (authority == "com.android.externalstorage.documents") return null // ① 已处理
        val segments = uri.pathSegments
        if (segments.isEmpty()) return null
        val extRoot = Environment.getExternalStorageDirectory().absolutePath

        // 候选相对路径：
        //  · 去掉虚拟根后的部分（support-v4 FileProvider 风格）；
        //  · URI 自带绝对路径（QQ 实测 2026-12-15：content://com.tencent.mobileqq.
        //    fileprovider/storage/emulated/0/Android/data/... ，首段就是 "storage"）
        //    —— 直接补一个「加前导斜杠还原」的候选，这是 QQ 场景的精确解；
        //  · 完整 path（自定义根可能本就是真实子目录名）。
        val joined = segments.joinToString("/")
        val first = segments[0].lowercase()
        val rests = mutableListOf<String>()
        if (segments.size > 1 && first in FILE_PROVIDER_VIRTUAL_ROOTS) {
            rests.add(segments.drop(1).joinToString("/"))
        }
        if (first == "storage" || first == "sdcard" || first == "sdcard0" || first == "emulated") {
            rests.add(joined)
        }
        rests.add(joined)

        val pkgs = authorityPackageCandidates(authority)
        val candidates = linkedSetOf<String>()
        for (rest in rests) {
            if (rest.isEmpty()) continue
            if (rest.startsWith("storage/") || rest.startsWith("sdcard")) {
                candidates.add("/$rest") // URI 自带绝对路径：加前导斜杠直接还原
            }
            candidates.add("$extRoot/$rest")
            for (pkg in pkgs) {
                candidates.add("/storage/emulated/0/Android/data/$pkg/$rest")
                candidates.add("/storage/emulated/0/Android/data/$pkg/files/$rest")
                candidates.add("/storage/emulated/0/Android/media/$pkg/$rest")
                candidates.add("/data/data/$pkg/$rest")
                candidates.add("/data/user/0/$pkg/$rest")
            }
        }
        // 过滤拼接出「双重路径」的候选（真机实测曾出现
        // /storage/emulated/0/Android/data/com.tencent.mobileqq.fileprovider/
        // storage/emulated/0/Android/data/... —— 绝对路径又被套了一层基座）。
        candidates.removeAll { !isPlausibleResolvedPath(it) }

        for (p in candidates) {
            val f = File(p)
            if (f.exists() && f.canRead()) return p
        }
        for (p in candidates) {
            if (File(p).exists()) return p
        }
        if (displayName != null) {
            for (p in candidates) {
                if (p.startsWith("/storage/emulated/0/Android/data/") &&
                    p.substringAfterLast('/') == displayName
                ) return p
            }
        }
        return null
    }

    /** 过滤双重路径候选（storage/emulated 或 Android/data 出现两次即为拼接错误）。 */
    private fun isPlausibleResolvedPath(p: String): Boolean {
        var idx = p.indexOf("storage/emulated")
        if (idx != -1 && p.indexOf("storage/emulated", idx + 1) != -1) return false
        idx = p.indexOf("Android/data")
        if (idx != -1 && p.indexOf("Android/data", idx + 4) != -1) return false
        return true
    }

    /// 从外部存储文档 URI 反解真实文件路径。
    ///
    /// 只处理 `com.android.externalstorage.documents`（系统文件选择器 / 其它文件
    /// 管理器分享外部存储文件时的标准 authority）：document id 形如
    /// `primary:Download/foo.txt` ⇒ `/storage/emulated/0/Download/foo.txt`。
    /// 树 URI（ACTION_OPEN_DOCUMENT_TREE）与其它 authority 一律返回 null，
    /// 交回 MediaStore DATA 列 / 缓存复制兜底。任何解析异常都吞掉返回 null。
    private fun resolveExternalStorageDocument(uri: Uri): String? {
        try {
            if (uri.authority != "com.android.externalstorage.documents") return null
            val docId = try {
                DocumentsContract.getDocumentId(uri)
            } catch (_: IllegalArgumentException) {
                DocumentsContract.getTreeDocumentId(uri)
            }
            val split = docId.split(":")
            if (split.size != 2) return null
            if (split[0] != "primary") return null
            val root = Environment.getExternalStorageDirectory().absolutePath
            val rel = split[1]
            return if (rel.isEmpty()) root else "$root/$rel"
        } catch (_: Exception) {
            return null
        }
    }

    /// 把 content URI 的内容复制进应用 cache，返回临时文件。
    /// 供「私有 provider 分享」与「受限目录分享后选择打开」两条路径复用。
    /// 输入流打不开时返回 null（调用方回报 RESOLVE_ERROR）。
    private fun copyContentUriToCache(uri: Uri, fileName: String): File? {
        val cacheDir = applicationContext.cacheDir
        val ts = System.currentTimeMillis()
        // 保留原始文件名（incoming_<ts>_<原名>），只清洗文件系统非法字符；
        // 原名不可用时退化为旧的「仅扩展名」命名。此前 .apk.1 的扩展名取
        // substringAfterLast('.') 只剩 ".1"，缓存里看到 incoming_..._.1 难以辨认。
        val safeName = fileName.replace('/', '_').replace('\\', '_').replace('\u0000', '_').trim()
        val tempFile = if (safeName.isNotEmpty() && safeName != "temp_file" && safeName != ".") {
            File(cacheDir, "incoming_" + ts + "_" + safeName)
        } else {
            val prefix = "incoming_" + ts + "_"
            val ext = if (fileName.contains(".")) {
                "." + fileName.substringAfterLast(".")
            } else {
                ""
            }
            File.createTempFile(prefix, ext, cacheDir)
        }
        val inputStream = applicationContext.contentResolver.openInputStream(uri)
            ?: return null
        inputStream.use { stream ->
            FileOutputStream(tempFile).use { outputStream ->
                stream.copyTo(outputStream)
            }
        }
        return tempFile
    }
}
