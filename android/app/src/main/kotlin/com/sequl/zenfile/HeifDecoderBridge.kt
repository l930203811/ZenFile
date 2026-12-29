package com.sequl.zenfile

import android.annotation.SuppressLint
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.ImageDecoder
import android.os.Build
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import java.util.concurrent.Executors
import kotlin.math.max

/**
 * HEIC/HEIF 的「安全解码」桥（issue #61）。
 *
 * 背景：Flutter engine 在 Android 上对 Skia 不认识的格式（相机 HEIC/HEIF）会
 * 交给 `AndroidImageGenerator`：Java 侧 `ImageDecoder` **整幅全尺寸解码**，
 * 忽略 Dart 传下来的 cacheWidth / ResizeImage；一旦 Java 抛异常（OOM、
 * 10-bit HDR、损坏数据），engine 的
 * `android_image_generator.cc(117) FML_CHECK(fml::jni::CheckException(env))`
 * 直接 SIGABRT —— Dart 侧 try/catch、errorBuilder、ResizeImage 全都兜不住。
 *
 * 这里绕开 engine 那条路径：自己在**单线程**里用 `ImageDecoder` 降采样解码，
 * `try/catch (Throwable)` 把包括 OutOfMemoryError 在内的异常全部吃掉，再把
 * 结果压成普通 JPEG 字节交回 Dart（Skia 解码，绝不再触发 ImageGenerator）。
 *
 * 关键点：
 *  1. `ALLOCATOR_SOFTWARE` —— 避免 HARDWARE bitmap，且能被 setTargetSampleSize 采样；
 *  2. `MEMORY_POLICY_LOW_RAM` —— 降低解码期间的堆峰值；
 *  3. 单线程 executor —— 列表里几十张 HEIC 并发全尺寸解码正是 OOM 的元凶；
 *  4. `Throwable` 全捕获 —— 失败只返回 null（Dart 显示格式图标），绝不 abort。
 */
object HeifDecoderBridge {
    private const val CHANNEL = "com.sequl.zenfile/heif_decoder"
    private const val MAX_SOURCE_BYTES = 120L * 1024 * 1024

    /**
     * 单次解码结果允许回传的字节上限（8 MB）。
     *
     * MethodChannel 的返回值会被 `StandardMethodCodec` 一次性编码进直接内存
     * （`ByteBuffer.allocateDirect`），几十 MB 的一次性申请会直接触发
     * `OutOfMemoryError` 杀掉进程（issue #132）。8 MB 足以覆盖 4096 长边的
     * JPEG(92) 输出，又远低于系统直接内存上限。
     */
    private const val MAX_RETURN_BYTES = 8 * 1024 * 1024

    /**
     * 允许使用 PNG（无损）输出的最大像素数（2 MP，约 1800×1200 量级）。
     *
     * 相机照片的 PNG 体积约 4~5 字节/像素（噪点多的原图更糟）：12 MP 原图
     * 编码出来可达 **50 MB 以上**（issue #132 实测分配失败于 59,419,439 字节）。
     * 2 MP 对应约 8~10 MB，已接近 [MAX_RETURN_BYTES]；超过这个量级就直接用
     * JPEG(95)，避免几十 MB 的 PNG 走通道把进程撑爆。
     */
    private const val MAX_PNG_PIXELS = 2L * 1024 * 1024

    private val mainHandler = Handler(Looper.getMainLooper())
    private val worker = Executors.newSingleThreadExecutor { runnable ->
        Thread(runnable, "zenfile-heif").apply { isDaemon = true }
    }

    fun registerChannel(messenger: BinaryMessenger) {
        MethodChannel(messenger, CHANNEL).setMethodCallHandler { call, result ->
            if (call.method != "decode") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            val path = call.argument<String>("path")
            val side = call.argument<Int>("side") ?: 2048
            // lossless=true：全屏查看用 PNG 输出，保留解码后的全部像素（相机
            // HEIC 无损编码的图片不再被 JPEG(88) 二次有损压缩）；缩略图仍用
            // JPEG，避免 PNG 体积/解码开销拖慢列表滚动。
            val lossless = call.argument<Boolean>("lossless") == true
            if (path.isNullOrEmpty()) {
                result.success(null)
                return@setMethodCallHandler
            }
            worker.execute {
                // decodeToBytes 内部已捕异常；外层再兜一层，保证 result 一定被回复。
                val reply = try {
                    decodeToBytes(path, side.coerceIn(64, 4096), lossless)
                } catch (_: Throwable) {
                    null
                }
                mainHandler.post { result.success(reply) }
            }
        }
    }

    /**
     * 返回 `[bytes, width, height]`：bytes 为降采样后的图像（lossless=false 用
     * JPEG，lossless=true 用 PNG），width/height 为 **原始**尺寸（供「适应高度」
     * 显示模式计算缩放，不受降采样影响）。任何失败都返回 null。
     */
    @SuppressLint("NewApi")
    private fun decodeToBytes(
        path: String,
        targetSide: Int,
        lossless: Boolean,
    ): Map<String, Any>? {
        // ImageDecoder 需要 API 28；更低版本上系统本身也不会产生 HEIC 照片。
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.P) return null
        val file = File(path)
        if (!file.isFile || file.length() > MAX_SOURCE_BYTES) return null

        var decoded: Bitmap? = null
        var converted: Bitmap? = null
        return try {
            var sourceWidth = 0
            var sourceHeight = 0
            decoded = ImageDecoder.decodeBitmap(ImageDecoder.createSource(file)) { decoder, info, _ ->
                sourceWidth = info.size.width
                sourceHeight = info.size.height
                val longest = max(sourceWidth, sourceHeight)
                // sample 必须是 2 的幂；按长边把目标位图限制在 targetSide 内，
                // 峰值内存 ≈ targetSide² × 4B，与原始像素数无关。
                var sample = 1
                while (longest / sample > targetSide && sample < 64) sample *= 2
                if (sample > 1) decoder.setTargetSampleSize(sample)
                decoder.allocator = ImageDecoder.ALLOCATOR_SOFTWARE
                decoder.memorySizePolicy = ImageDecoder.MEMORY_POLICY_LOW_RAM
            }
            val src = decoded ?: return null

            // 10-bit HDR HEIF 可能给到 RGBA_F16 / HARDWARE，不能直接压 JPEG；
            // 统一落到 ARGB_8888（带 alpha 的先铺白底）。此时尺寸已降采样，
            // 这次额外分配最多十几 MB，安全。
            val target = if (src.config == Bitmap.Config.ARGB_8888 && !src.hasAlpha()) {
                src
            } else {
                val flat = Bitmap.createBitmap(src.width, src.height, Bitmap.Config.ARGB_8888)
                val canvas = Canvas(flat)
                canvas.drawColor(Color.WHITE)
                canvas.drawBitmap(src, 0f, 0f, null)
                converted = flat
                flat
            }

            // ⚠️ issue #132：回传字节数必须有硬上限。
            //
            // 全屏查看会把 side 提到 4096（_kMaxDecodeSide），此时 PNG（无损）
            // 编码 4096×3072 的照片可达 **数十 MB**（实测约 59 MB）。这些字节
            // 要经 MethodChannel 回传，`StandardMethodCodec.encodeSuccessEnvelope`
            // 会一次性 `ByteBuffer.allocateDirect(bytes.size)` —— 直接内存申请失败
            // 抛 `java.lang.OutOfMemoryError`，**Dart 侧 catch 不到**（native 崩溃，
            // 整个进程被杀）。
            //
            // 三道防线：
            //  1. 编码**前**按像素量决定格式：超过 MAX_PNG_PIXELS 直接用 JPEG，
            //     避免先把几十 MB 的 PNG 灌进堆内存再丢弃（那是双倍浪费）；
            //  2. 编码后若仍超上限，回退 JPEG(92)（同尺寸视觉无损，体积约 1/10）；
            //  3. 再超就判失败，让 Dart 侧降级显示格式图标 —— 绝不让单条通道
            //     消息把进程撑爆。
            val pixels = target.width.toLong() * target.height.toLong()
            val usePng = lossless && pixels <= MAX_PNG_PIXELS
            val out = ByteArrayOutputStream()
            // PNG 无损：保留解码后的全部像素，不再叠加 JPEG 量化损失。
            // 10-bit HDR 原图在转 ARGB_8888 时已降到 8-bit（Android Bitmap 上限），
            // 这是平台限制；对 8-bit HEIC 无损编码则是端到端无损。
            val format = if (usePng) Bitmap.CompressFormat.PNG else Bitmap.CompressFormat.JPEG
            // 大图走 JPEG 时用 95，肉眼与无损无异；小图仍保持 PNG 端到端无损。
            val quality = if (usePng) 100 else 95
            if (!target.compress(format, quality, out)) return null
            var bytes = out.toByteArray()

            if (bytes.size > MAX_RETURN_BYTES) {
                val jpegOut = ByteArrayOutputStream()
                if (!target.compress(Bitmap.CompressFormat.JPEG, 92, jpegOut)) return null
                bytes = jpegOut.toByteArray()
            }
            if (bytes.size > MAX_RETURN_BYTES) return null

            mapOf(
                "bytes" to bytes,
                "width" to sourceWidth,
                "height" to sourceHeight,
            )
        } catch (_: Throwable) {
            null
        } finally {
            try { converted?.recycle() } catch (_: Throwable) {}
            try { decoded?.recycle() } catch (_: Throwable) {}
        }
    }
}
