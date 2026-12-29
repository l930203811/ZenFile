import 'dart:io';
import 'dart:async';
import 'dart:isolate';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:zenfile/l10n/generated/app_localizations.dart';
import 'package:provider/provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:media_kit/media_kit.dart';
import 'package:dynamic_color/dynamic_color.dart';
import 'services/remote/smart_fallback_client.dart';
// dynamic_color 2.x 的 DynamicColorBuilder 回调返回 material_ui 的 ColorScheme（M3 Expressive 生态），
// 本应用仍使用经典 Flutter Material，需转换为 Flutter ColorScheme 后再交给 AppTheme。
// 映射角色与 dynamic_color 1.x 的 CorePalette→ColorScheme 官方转换逐项一致，视觉效果不变。
import 'package:material_ui/material_ui.dart' as mui;
import 'package:device_info_plus/device_info_plus.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:audio_service/audio_service.dart';

import 'core/theme.dart';
import 'core/icon_fonts/broken_icons.dart';
import 'core/navigator_key.dart';
import 'providers/file_manager_provider.dart';
import 'providers/media_provider.dart';
import 'services/preferences_service.dart';
import 'services/startup_gate.dart';
import 'services/webdav_debug_log.dart';
import 'services/thumb_byte_cache.dart';
import 'services/ui_stall_watchdog.dart';
// import 'services/tap_latency_probe.dart'; // 2026-12-17 探针停用（[tap] 日志关闭），保留代码待取证时恢复
import 'services/input_trace_messenger.dart';
import 'services/mpv_audio_output_service.dart';
import 'services/cache_clean_service.dart';
import 'package:path_provider/path_provider.dart';
import 'services/bugly_report_service.dart';
import 'services/crash_forensics_service.dart';
import 'ui/widgets/crash_report_dialog.dart';
import 'ui/widgets/privacy_policy_dialog.dart';
import 'ui/widgets/gesture_slop_scope.dart';
import 'services/network_connections_service.dart';
import 'services/share_intent_service.dart';
import 'services/pin_service.dart';
import 'services/recycle_bin_service.dart';
import 'services/audio_background_handler.dart';
import 'ui/screens/home_screen.dart';
import 'ui/screens/internal_file_picker_screen.dart';
import 'ui/screens/audio_player/audio_player_screen.dart';
import 'ui/screens/remote_guard_screen.dart';
import 'services/remote_guard_service.dart';
import 'services/net_proxy_service.dart';
import 'services/update_apk_cache.dart';
import 'services/update_check_service.dart';
import 'ui/screens/update_screen.dart';
import 'services/crypt_auto_encrypt_service.dart';
import 'services/system_file_picker_service.dart';
import 'services/install_status_service.dart';

final GlobalKey<_ZenFileAppState> appStateKey = GlobalKey<_ZenFileAppState>();

/// material_ui.ColorScheme → Flutter ColorScheme。
/// 先 fromSeed 填充新增角色（surfaceContainer* 等），再用 OS 动态取色值覆盖传统角色，
/// 与 dynamic_color 1.x 官方转换逻辑一致。
ColorScheme? _muiSchemeToFlutter(
  mui.ColorScheme? scheme,
  Brightness brightness,
) {
  if (scheme == null) return null;
  return ColorScheme.fromSeed(
    seedColor: scheme.primary,
    brightness: brightness,
  ).copyWith(
    primary: scheme.primary,
    onPrimary: scheme.onPrimary,
    primaryContainer: scheme.primaryContainer,
    onPrimaryContainer: scheme.onPrimaryContainer,
    secondary: scheme.secondary,
    onSecondary: scheme.onSecondary,
    secondaryContainer: scheme.secondaryContainer,
    onSecondaryContainer: scheme.onSecondaryContainer,
    tertiary: scheme.tertiary,
    onTertiary: scheme.onTertiary,
    tertiaryContainer: scheme.tertiaryContainer,
    onTertiaryContainer: scheme.onTertiaryContainer,
    error: scheme.error,
    onError: scheme.onError,
    errorContainer: scheme.errorContainer,
    onErrorContainer: scheme.onErrorContainer,
    outline: scheme.outline,
    outlineVariant: scheme.outlineVariant,
    surface: scheme.surface,
    onSurface: scheme.onSurface,
    surfaceVariant: scheme.surfaceVariant,
    onSurfaceVariant: scheme.onSurfaceVariant,
    inverseSurface: scheme.inverseSurface,
    onInverseSurface: scheme.onInverseSurface,
    inversePrimary: scheme.inversePrimary,
    shadow: scheme.shadow,
    surfaceTint: scheme.primary,
    scrim: scheme.scrim,
  );
}

void main() {
  runZonedGuarded(
    () async {
      ZenFileBinding.ensureInitialized();
      final messenger = ServicesBinding.instance.defaultBinaryMessenger;
      if (messenger is InputTraceMessenger) {
        messenger.verifyInstalled();
      } else {
        WebdavDebugLog.logAlways(
          '[input] BinaryMessenger未接管 ${messenger.runtimeType}',
        );
      }

      // 图片解码缓存上限（纯同步内存参数，无 await，不影响启动时序）。
      _configureImageCache();

      // 点击延迟取证探针（2026-11-27）：区分「点击被吞」与「点击迟到」。
      // 只监听指针事件与帧耗时，开销可忽略；日志走 logAlways，正式版也能取到。
      // 2026-12-17 关闭：SMB 卡顿问题已闭环，[tap]/[mem] 持续落盘 webdav_debug.log
      // 属纯噪音；需要取证时手动恢复本调用即可（探针代码保留）。
      // TapLatencyProbe.start();

      // 捕获 Flutter 框架错误，防止 release 模式闪退
      FlutterError.onError = (FlutterErrorDetails details) {
        FlutterError.presentError(details);
        debugPrint('[ZenFile] Flutter error: ${details.exception}');
        debugPrint('[ZenFile] Flutter error stack: ${details.stack}');
        // ⚠️ 同时写进诊断日志文件：框架错误**不会杀死进程**，用户只看到
        // 「界面没反应 / 点了没变化」，而 debugPrint 只进 logcat ⇒ 用户拿不到
        // ⇒ 这类错误在真机上等于完全不可见。详见 [_logRuntimeError] 的说明。
        _logRuntimeError('框架错误', details.exception, details.stack);
        // 崩溃取证：框架层错误也留证。它通常不会杀死进程，但往往正是「用户看到
        // 的异常表现」的根源，且时间戳能与原生 report 互相印证。
        // recordError 内部全程 try/catch，绝不会反过来影响这里。
        CrashForensicsService.recordError(
          'FlutterError',
          details.exception,
          details.stack,
        );
        // 同步上报 Bugly（非致命异常面板可查）；内部吞异常，绝不影响主流程。
        unawaited(
          BuglyReportService.recordError(
            details.exception,
            details.stack,
            tag: 'FlutterError',
          ),
        );
      };

      // MediaKit.ensureInitialized() loads libmpv.so. On armv7 devices where the
      // native library may be missing (e.g. when media_kit jars for armeabi-v7a
      // are not packaged), an uncaught error here would prevent runApp() from
      // executing, resulting in a white screen. Wrap in try-catch so the app
      // always launches; media playback will simply be unavailable if it fails.
      try {
        MediaKit.ensureInitialized();
      } catch (e) {
        debugPrint('[ZenFile] MediaKit.ensureInitialized failed: $e');
      }
      // 崩溃现场保全：把上一次运行的日志另存为 `webdav_debug.log.prev`，
      // 再开始写本次的 `[boot]` 序列（否则现场会被本进程的日志淹没）。
      // 同步 IO 且已有上限（2MB），放在 MediaKit 初始化之后、首条日志之前。
      WebdavDebugLog.snapshotPrevious();
      WebdavDebugLog.log('[boot] MediaKit ok');

      try {
        await PreferencesService.init();
      } catch (e) {
        debugPrint('[ZenFile] PreferencesService.init failed: $e');
      }
      WebdavDebugLog.log('[boot] prefs ok');

      // 启动里程碑哨兵（**诊断版专用**）。
      //
      // `WebdavDebugLog.enabled == false` 时 `log()` 直接 return，release 下零开销；
      // 一旦打开开关，这些行是**无 adb** 真机排查里唯一能回答「崩在哪一步」的依据：
      // 日志停在哪个里程碑，故障就在它之后那段初始化里；**一行都没有**则说明崩在
      // Dart 之前（引擎 / 原生层，Dart 侧再怎么写日志也看不到）。
      //
      // ⚠️ 这里**绝不能有 `await`**：`runApp()` 之前任何挂住的 await 都会让应用起不来，
      // 那样连「进程启动过」都不留痕，排查会彻底失去着力点（2026-09-23 已因此白跑
      // 一轮构建）。安装包指纹要 await 一次原生通道，故移到 `runApp()` **之后**再写
      // —— 见 [_logBootFingerprint]。
      WebdavDebugLog.log('[boot] main() entered');

      try {
        await PinService.init();
      } catch (e) {
        debugPrint('[ZenFile] PinService.init failed: $e');
      }
      WebdavDebugLog.log('[boot] pin ok');

      // ⚠️ 启动提速（2026-10-30）：NetworkConnections / CryptAutoEncrypt /
      // RecycleBin 三个服务此前在这里串行 await，但它们各自都藏着慢 IO——
      // secure storage 的 Keystore 解密读（连接凭据）、自动加密的兜底补加密
      // 扫描、回收站过期项的文件删除清理——低端机上把首帧拖后 1~2 秒。
      // 它们都不影响首帧渲染，且页面真正用到时（连接页 / 加密目录写文件 /
      // 回收站）远晚于启动后的几百毫秒，故移到 runApp 之后并行执行
      // （见下方 [_initDeferredServices]）。各 init 内部自带幂等与异常兜底，
      // 语义不变。

      // Load custom font dynamically if configured
      try {
        final customFontPath = PreferencesService.getCustomFontPath();
        if (customFontPath != null && customFontPath.isNotEmpty) {
          final file = File(customFontPath);
          if (file.existsSync()) {
            final loader = FontLoader('CustomFont');
            final bytes = await file.readAsBytes();
            loader.addFont(Future.value(ByteData.sublistView(bytes)));
            await loader.load();
            debugPrint('Successfully loaded custom font at startup');
          }
        }
      } catch (e) {
        debugPrint('Error loading custom font at startup: $e');
      }
      WebdavDebugLog.log('[boot] font ok');

      // 初始化媒体通知链路：统一使用 audio_service（原生 MediaSessionCompat + MediaStyle 通知）。
      // audio_service 0.18.18 全安卓版本通用；安卓 13+ 的通知权限由
      // audio_background_handler 在首次播放时经 permission_handler 动态申请。
      try {
        await AudioService.init(
          builder: () => getAudioHandler(),
          config: const AudioServiceConfig(
            androidNotificationChannelId: 'com.sequl.zenfile.audio.v2',
            androidNotificationChannelName: 'ZenFile Audio Player',
            // ⚠️ 必须指向「确定打进 APK」的资源：本项目的 AndroidManifest 已把应用图标
            // 换成 @drawable/ic_launcher_*（多图标切换），而 build.gradle.kts 里
            // isShrinkResources = true ⇒ 只被 Dart 字符串引用的资源（AGP 看不见）会被裁掉，
            // 用 'mipmap/ic_launcher' 会解析成 0 ⇒ setSmallIcon(0) ⇒ Android 11+ 抛
            // 「Invalid notification (no valid small icon)」⇒ 播放/切歌时进程被杀。
            // ic_stat_zenfile 已在 res/raw/keep.xml 登记，保证不被裁。
            androidNotificationIcon: 'drawable/ic_stat_zenfile',
            androidShowNotificationBadge: true,
            androidStopForegroundOnPause: false,
            // 允许点击通知空白区域启动 MainActivity，从而跳转到音频播放页。
            // fork 版 audio_service 在 androidNotificationClickStartsActivity: true 时
            // 会自动生成有效的 contentIntent，不会传入 null。
            androidNotificationClickStartsActivity: true,
            // ⚠️ 不能给亮色/高饱和色：部分国产 ROM 会把 MediaStyle 通知整张卡片
            // 按 setColor 着色（无内嵌封面时没有封面主色可兜底），旧值 0xFF6200EE
            // 被渲染成白/淡紫底 + 白字，深色模式下看不清。改用深中性灰，
            // 有封面时系统仍取封面主色，行为不变。
            notificationColor: Color(0xFF242424),
          ),
        );
        isAudioServiceInitialized = true;
      } catch (e) {
        isAudioServiceInitialized = false;
        debugPrint('[ZenFile] Media notification init failed: $e');
      }
      WebdavDebugLog.log('[boot] audio_service ok=$isAudioServiceInitialized');

      WebdavDebugLog.log('[boot] runApp() calling');
      runApp(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => FileManagerProvider()),
            ChangeNotifierProvider(create: (_) => MediaProvider()),
          ],
          child: ZenFileApp(key: appStateKey),
        ),
      );

      StartupGate.instance.armColdStart();

      // 「界面真的起来了」的证明。与上面的里程碑合起来可区分「崩在起 UI 之前」
      // 与「UI 起来了才崩」——这两者要查的方向完全相反。
      WidgetsBinding.instance.addPostFrameCallback((_) {
        WebdavDebugLog.log('[boot] first frame rendered');
      });

      // 延迟初始化的服务（见上方「启动提速」注释）：runApp 之后立即并行启动，
      // 不等待、不阻塞首帧之后的任何渲染路径。
      unawaited(_initDeferredServices());

      // 安装包指纹（`apk=` 那一行）挪到这里：它要 await 一次原生通道，
      // **必须**在 `runApp()` 之后，原因见 [_logBootFingerprint]。
      unawaited(_logBootFingerprint());

      // 崩溃取证：把「上次异常退出」的证据导出到用户随手可取的目录。
      // 与指纹哨兵同理，**只能**放在 `runApp()` 之后（要 await 原生通道）。
      unawaited(_checkCrashForensics());

      // 让之后写下的每份 dart_error 报告自带「版本 + 机型」。同样只能在
      // `runApp()` 之后，理由见 [_primeCrashEnvironment]。
      unawaited(_primeCrashEnvironment());
    },
    (error, stackTrace) {
      // 捕获所有未处理的异步错误，防止 release 模式闪退
      debugPrint('[ZenFile] Unhandled async error: $error\n$stackTrace');
      _logRuntimeError('异步错误', error, stackTrace);
      CrashForensicsService.recordError('runZonedGuarded', error, stackTrace);
      unawaited(
        BuglyReportService.recordError(error, stackTrace, tag: 'AsyncError'),
      );
    },
  );
}

/// 把运行时异常写进诊断日志文件（用户可直接导出）。
///
/// ## 为什么必须写进文件而不是只 debugPrint
///
/// 框架错误（如「setState() called during build」「A RenderFlex overflowed」、
/// 「无法在 dispose 后使用」…）**不会杀死进程**，用户看到的是「界面没反应 /
/// 点了没变化」，而日志只进 logcat —— 用户拿不到 logcat，于是这类错误
/// 在真机上等于**完全不可见**。
///
/// 最新的现象描述是「奇数次点击失败、偶数次成功」，这与「回调执行了但
/// 重建抛异常导致画面没更新」高度吻合 ⇒ 必须让框架错误可见。
///
/// 限频：同一类错误 3 秒内只记一次，避免异常风暴把日志刷爆。
final Set<String> _recentErrorKeys = <String>{};
DateTime? _lastRuntimeErrorAt;

void _logRuntimeError(String tag, Object error, StackTrace? stack) {
  try {
    final msg = error.toString();
    final key = '$tag|${msg.length > 120 ? msg.substring(0, 120) : msg}';
    final now = DateTime.now();
    final last = _lastRuntimeErrorAt;
    if (last == null || now.difference(last) >= const Duration(seconds: 3)) {
      _lastRuntimeErrorAt = now;
      _recentErrorKeys.add(key);
      if (_recentErrorKeys.length > 50)
        _recentErrorKeys.remove(_recentErrorKeys.first);
    } else if (_recentErrorKeys.contains(key)) {
      // 同类错误在限频窗口内：静默，避免刷屏。
      return;
    } else {
      _recentErrorKeys.add(key);
    }
    // 只取前 6 帧：够定位，又不至于把日志撑爆。
    final frames = stack == null
        ? ''
        : ' | ${stack.toString().split('\n').take(6).map((s) => s.trim()).join(' <- ')}';
    WebdavDebugLog.logAlways('[异常] $tag: $msg$frames');
  } catch (_) {
    // 诊断绝不能影响主流程
  }
}

/// 启动提速：把与首帧渲染无关、但内含慢 IO 的三个服务初始化挪到
/// runApp **之后**执行（原串行位置与理由见 main() 内「启动提速」注释）。
///
/// * [NetworkConnectionsService.init]：secure storage 的 Keystore 解密读
///   （连接凭据水合）——连接页打开时早已完成；
/// * [CryptAutoEncryptService.init]：自动加密开关读取 + 前台监听服务注册
///   + 兜底补加密扫描——用户在加密目录写入新文件的时机远晚于启动；
/// * [RecycleBinService.init]：回收站元数据读取 + 过期项文件清理——纯后台维护。
///
/// 任何一个失败都不影响其余服务与应用启动（各 init 自身也带 try/catch 幂等兜底）。
Future<void> _initDeferredServices() async {
  try {
    await NetworkConnectionsService.init();
  } catch (e) {
    debugPrint('[ZenFile] NetworkConnectionsService.init failed: $e');
  }
  try {
    await CryptAutoEncryptService.instance.init();
  } catch (e) {
    debugPrint('[ZenFile] CryptAutoEncryptService.init failed: $e');
  }
  try {
    await RecycleBinService.init();
  } catch (e) {
    debugPrint('[ZenFile] RecycleBinService.init failed: $e');
  }
  WebdavDebugLog.log('[boot] deferred services ok');
}

/// 收紧 Flutter 图片解码缓存（`ImageCache`）上限。
///
/// Flutter 默认 **100 MB / 1000 张**，对文件管理器偏宽松：本应用所有缩略图都
/// 显式给了 `cacheWidth`/`cacheHeight`（列表/网格 160 px、分类页 300 px、双窗口
/// 80 px），单张解码后约 0.1–0.4 MB，所以**字节上限才是内存的实际闸门**，条数
/// 上限只作「海量小图」的兜底；原图/大图只出现在查看器里，同样被字节上限挡住。
///
/// 取 64 MB / 500 张（默认值的 2/3 内存、1/2 条数），把 RAM 让给核心功能。条数
/// 没有压到 300 是为了避免 160 px 小图被过早淘汰 —— 回滚列表时反复重新解码，
/// 省下的是内存，赔掉的是流畅度。
///
/// 要再省或再松只改下面两行；真机上可在「开发者选项 → 内存」里观察
/// Graphics/Images 一项的前后变化。注意这是**进程内**的解码缓存，与磁盘缩略图
/// 缓存（`CacheCleanService` 管的那些文件）互不影响：清磁盘缓存不会释放这里的
/// 内存配额，反之亦然。
void _configureImageCache() {
  final cache = PaintingBinding.instance.imageCache;
  cache.maximumSizeBytes = 64 << 20; // 64 MiB（默认 100 MiB）
  cache.maximumSize = 500; // 500 张（默认 1000）
}

/// 一次性释放**所有可回收的内存缓存**，返回一段可直接进日志的现场摘要。
///
/// ## 为什么要有这个函数（issue #52 / #53 / #58）
/// 三份 ANR 报告的共性：`RssHwmKb ≈ 1.2 GB`、主线程 `state=R` 卡在 `libapp.so`
/// 里的 Dart 代码上。这种「主 isolate 被占住 + 内存高压」的组合里，最廉价也最
/// 有效的自救动作就是**把手里的可回收内存吐出来**，让接下来的分配不再触发
/// 连续 GC。可回收的东西一共三处，彼此独立，故集中在这里清：
///
///  * `PaintingBinding.imageCache` —— Flutter 解码后的位图，上限 64 MB
///    （见 [_configureImageCache]）。`clear()` 清掉非活跃条目，
///    `clearLiveImages()` 连「正在被引用」的也放掉，低内存时宁可重解码。
///  * `ThumbnailCache` —— 磁盘缩略图的**字节**内存 LRU，上限 64 MB
///    （见 media_provider.dart）。
///  * `ThumbByteCache` —— 分类页视频缩略图**字节** LRU，上限 12 MB
///    （见 services/thumb_byte_cache.dart）。
///
/// 三处都只清内存、不动磁盘：被清掉的条目下次用到时重新生成/读取，不丢数据。
/// 上次处理系统内存压力的时间。引擎的一次内存事件可能连续回调两次
/// `didHaveMemoryPressure`，日志里表现为成对的 `[mem]`；首次已把三处缓存全清，
/// 紧随其后的那次既无可释放内存、也只会多写一行噪声，故做 2 秒合并。
DateTime? _lastMemoryReliefAt;

String _relieveMemoryPressure(String reason) {
  final cache = PaintingBinding.instance.imageCache;
  final before =
      'img=${(cache.currentSizeBytes / 1048576).toStringAsFixed(1)}MB'
      '/${cache.currentSize}张'
      ' thumb=${(ThumbnailCache.memoryBytes / 1048576).toStringAsFixed(1)}MB'
      ' tile=${(ThumbByteCache.byteSize / 1048576).toStringAsFixed(1)}MB';
  // ⚠️ 媒体索引的条数也要打出来（2026-11-27）。
  //
  // 真机日志显示：这台机器在 RSS=258MB 时就回调 system-low-memory，
  // 而上面三个缓存**永远是 0** ⇒ 系统喊内存紧张时我们其实**什么都没释放**。
  // 那 258MB 去了哪？先排除 GPU 侧（layerCache/pictureCache 实测≈0），
  // 剩下的最大嫌疑就是媒体索引（mtime/size/视频资产/各分类列表），
  // 它们全是 Dart 对象、条数多但此前完全不可见。
  // 打出条数，下一份日志就能直接判断是不是它 —— 不再靠猜。
  String mediaIndex = '';
  try {
    mediaIndex = ' ${MediaProvider.memoryFootprint()}';
  } catch (_) {}
  try {
    cache.clear();
    cache.clearLiveImages();
  } catch (_) {}
  try {
    ThumbnailCache.clearMemory();
  } catch (_) {}
  try {
    ThumbByteCache.clearAll();
  } catch (_) {}
  return '$reason 释放前: $before$mediaIndex${_processMemoryLine()}';
}

/// 进程级内存占用（RSS + 峰值 RSS）。
///
/// ## 为什么必须带上它
///
/// 之前 `[mem] system-low-memory` 只打印三个 Dart 缓存的占用，而这三个缓存
/// **经常是 0**（原生 Bitmap 与 Dart 主列表都不在它们的口径内）。于是日志
/// 给出「系统说内存紧张，但我们什么都没占」的矛盾读数，真相无从判断。
///
/// [ProcessInfo.currentRss] 是**整个进程**的常驻内存（含原生堆、GPU 资源、
/// Flutter 引擎、Dart 堆），maxRss 是历史峰值 —— 这正是 Android 的
/// `onTrimMemory` 与历史 ANR 报告里 `RssHwmKb` 看到的东西。
/// 有了它，下一轮就能一眼分清「吃内存的是原生侧还是 Dart 侧」。
String _processMemoryLine() {
  var rss = -1;
  var peak = -1;
  try {
    rss = ProcessInfo.currentRss;
    peak = ProcessInfo.maxRss;
  } catch (_) {}
  if (rss < 0) return '';
  return '  RSS=${(rss / 1048576).toStringAsFixed(0)}MB'
      '  peakRSS=${(peak / 1048576).toStringAsFixed(0)}MB';
}

/// 当前缓存占用摘要（给卡顿看门狗当现场信息用）。
String _memoryStatsLine() {
  final cache = PaintingBinding.instance.imageCache;
  return '  life=${WidgetsBinding.instance.lifecycleState?.name ?? '?'}'
      '  img=${(cache.currentSizeBytes / 1048576).toStringAsFixed(1)}MB'
      '/${cache.currentSize}张'
      '  thumb=${(ThumbnailCache.memoryBytes / 1048576).toStringAsFixed(1)}MB'
      '  tile=${(ThumbByteCache.byteSize / 1048576).toStringAsFixed(1)}MB'
      '${_processMemoryLine()}';
}

/// 启动指纹哨兵：记下「本机跑的到底是哪个包」+ 当前 AO 档位 / 日志开关状态。
///
/// ⚠️ **只能在 `runApp()` 之后调用**：它要 `await` 一次原生 MethodChannel
/// （`buildStamp`）。`runApp()` 之前任何等待都会推迟界面启动，最坏情况是原生侧
/// 不回应、靠 3s 超时兜底 —— 等于白等 3 秒，低端机上足够触发「应用无响应」，
/// 用户看到的就是「打开就崩/闪退」。诊断信息再有用，也不该有这种能力。
///
/// `apk=` 是安装包指纹「版本号 @ lastUpdateTime」：版本号在两版诊断包之间通常
/// 不变，**只有 lastUpdateTime 能证明装的是哪一次构建的包**（2026-09-23 曾因
/// 无法区分「装的是旧包」与「代码路径没走到」白跑一轮构建）。
///
/// 开关关闭（release）时**直接返回**，连那一次原生往返都省掉。
Future<void> _logBootFingerprint() async {
  if (!WebdavDebugLog.enabled) return;
  try {
    WebdavDebugLog.log(
      '[boot] ZenFile started  aoMode=${PreferencesService.getAudioOutputMode().key}  '
      'diag=${WebdavDebugLog.enabled}  apk=${await MpvAudioOutputService.buildStamp()}',
    );
  } catch (e) {
    // 诊断绝不能有阻断启动的能力
    debugPrint('[ZenFile] boot fingerprint failed: $e');
  }
}

/// 崩溃取证的「环境指纹」：让每份 `dart_error_*.txt` 抬头自带版本与机型。
///
/// ## 为什么必须补（2026-09-25 真实踩到）
/// `dart_error_*` 原本只写「设备/版本见同目录 exit_*.txt」，**自身没有版本号**。
/// 于是手上拿到 13 份报告，却说不清它们来自正式版还是某个自建诊断包 —— 只能靠
/// 同目录 `exit_*` 的安装时间去推，那次判断恰好就卡在这里。
///
/// ## 为什么这样取
///  * 版本 / 安装时间：`MpvAudioOutputService.buildStamp()` 已有「版本名 @ lastUpdateTime」；
///  * 机型 / 系统：pubspec 已依赖 `device_info_plus`；
/// 组装成一个字符串**注入**给 `CrashForensicsService.setEnvironmentLine`，让那个类
/// 保持零新依赖 —— 它会被单测直接跑在宿主上，一旦自己 `import` 播放器服务，
/// 整个单测就被拖进 `media_kit`。
///
/// ⚠️ **只能在 `runApp()` 之后调用**：两个来源都要 `await`（原生通道 / 插件），
/// `runApp()` 之前任何等待都可能让应用起不来。整个函数包在 try/catch 里，
/// 缺任何一项都不影响启动 —— 拿不到就让报告如实写「(未知)」。
Future<void> _primeCrashEnvironment() async {
  try {
    final parts = <String>[];
    try {
      parts.add('apk=${await MpvAudioOutputService.buildStamp()}');
    } catch (_) {
      // 少一项就少一项，绝不影响启动
    }
    try {
      final info = await DeviceInfoPlugin().androidInfo;
      parts.add(
        '${info.manufacturer} ${info.model} · '
        'Android ${info.version.release} (SDK ${info.version.sdkInt})',
      );
    } catch (_) {
      // 非 Android / 插件不可用时只留版本那一项
    }
    CrashForensicsService.setEnvironmentLine(
      parts.isEmpty ? null : parts.join('  |  '),
    );
  } catch (e) {
    debugPrint('[ZenFile] crash env prime failed: $e');
  }
}

/// 启动期崩溃取证：把「上次异常退出」的证据镜像到用户随手可取的目录。
///
/// 没有 adb 的环境里（如云电脑），这是唯一能拿到崩溃现场的手段：原生侧用
/// `ApplicationExitInfo` 在 `MainActivity.onCreate` 最早期就把系统记录的原因与
/// trace 落盘（见 `CrashForensics.kt`），这里负责把它镜像到
/// `/storage/emulated/0/ZenFile/crash/`，让用户能用任意文件管理器取出。
///
/// ⚠️ 与 [_logBootFingerprint] 同样**只能在 `runApp()` 之后调用**：内部要 await
/// 一次原生通道。它服务的是**下一次**崩溃，本次启动快慢与它无关；但它同样
/// 不该有拖挂启动的能力，故整个函数包在 try/catch 里。
///
/// ## 为什么要维护「已交付台账」
/// 私有存档才是权威、公共目录只是**镜像** ⇒ 公共目录缺什么就补什么。副作用是
/// **用户手删后会原样复活**（2026-09-28 用户实测：「我清空了，什么都没操作，
/// 关掉应用再打开又出现一堆日志，但没发现崩溃」）。所以：
///   台账（曾经交付过的名字）− 公共目录现状 = **用户删过的** ⇒ 告诉原生别再补回。
Future<void> _checkCrashForensics() async {
  try {
    // ① 导出**前**的公共目录现状（必须在调原生之前取，否则分不清「原本就在」与「刚补的」）
    final before = CrashForensicsService.listAllReports().toSet();
    // ② 已交付台账（持久化）：曾经出现在公共目录里的报告名，含后来被删掉的
    final delivered = PreferencesService.getDeliveredCrashReports();
    // ③ 交过、现在不在了 ⇒ 用户主动删的 ⇒ 本次不补回
    final suppress = CrashForensicsService.selectSuppressed(delivered, before);
    // ④ 让原生补拷（会跳过 suppress 名单）
    final result = await CrashForensicsService.checkPreviousExit(
      suppress: suppress,
    );
    // ⑤ 台账 = 旧台账 ∪ 导出后真的存在的；顺序**不能**与 ④ 颠倒
    await PreferencesService.saveDeliveredCrashReports(
      CrashForensicsService.mergeLedger(
        delivered,
        CrashForensicsService.listAllReports(),
      ),
    );
    if (result == null) return;
    WebdavDebugLog.log(
      '[crash] forensics new=${result.newReports} skipped=${result.skipped} '
      'suppressed=${result.suppressed} dir=${result.dir ?? "-"} '
      'error=${result.error ?? "-"}',
    );
    _maybeNotifyCrashReports();
  } catch (e) {
    debugPrint('[ZenFile] crash forensics failed: $e');
  }
}

/// 「要不要提示用户」的判据。
///
/// ## 为什么不再看 `newReports`
/// 旧实现认的是「本次往公共目录里**新增**了几份报告」。这个判据隐含一个假设：
/// 报告一旦导出就会一直待在公共目录里。而「自动清理缓存」会把 `ZenFile/`
/// 整棵子树（曾包含 `crash/`）删掉，于是**同一份**崩溃报告会在每次启动时被重新
/// 导出、每次都被当成「新增」⇒ 用户被无限重复提示（2026-09-25 实测复现）。
/// 清理范围已修（见 [CacheCleanService]），但判据本身也不该依赖「文件不会被删」。
///
/// 现在的判据：
///  * 只看**真的落在公共目录里**的「异常退出」报告（`exit_*` / `java_crash_*`）
///    —— 提示文案说的是「报告已保存到 ZenFile/crash」，那就必须真的有；
///    Dart 层非致命错误（`dart_error_*`）**不算**，那是误报；
///  * 与持久化的「已提示过」集合比对，**同一次崩溃只提示一次**（现在与将来
///    都不受清理、手动删除、重装等行为影响）。
void _maybeNotifyCrashReports() {
  final exitReports = CrashForensicsService.listExitReports();
  if (exitReports.isEmpty) return;
  final fresh = CrashForensicsService.selectUnnotified(
    exitReports,
    PreferencesService.getNotifiedCrashReports(),
  );
  if (fresh.isEmpty) return;
  _notifyCrashReportSaved(exitReports);
}

/// 提示用户「已保存诊断报告」。刻意做得极保守：
/// 延迟到启动动画之后、拿不到 Navigator 就静默跳过 ——
/// **弹提示失败绝不能变成又一次崩溃**。
///
/// [notified] 提示成功后才落盘：若因为拿不到 navigator 而没弹出来，下次启动会
/// 再试一次（否则「提示失败」会变成「永远不再提示」，反而丢了现场）。
///
/// 弹的是 [CrashReportDialog]（kind=crash）：用户可描述问题并连同诊断日志
/// 一键上报（Workers → GitHub Issue），也可「稍后再说」—— 稍后仍可在
/// 关于页「问题反馈」里补交（已上传过的日志按台账去重，不会重复发送）。
void _notifyCrashReportSaved(List<String> notified) {
  Timer(const Duration(milliseconds: 1500), () {
    try {
      final ctx = navigatorKey.currentContext;
      if (ctx == null || !ctx.mounted) return;
      showDialog(
        context: ctx,
        useRootNavigator: true,
        builder: (_) => CrashReportDialog(kind: 'crash', logNames: notified),
      );
      unawaited(PreferencesService.saveNotifiedCrashReports(notified));
    } catch (_) {
      // 静默：提示失败不影响任何功能
    }
  });
}

const _gestureExclusionChannel = MethodChannel(
  'com.sequl.zenfile/gesture_exclusion',
);

Future<void> _updateSystemGestureExclusion(
  bool disableLeftBack,
  double width,
  double screenHeight,
  double devicePixelRatio,
) async {
  if (!Platform.isAndroid) return;
  try {
    final List<Map<String, int>> rects = [];
    if (disableLeftBack) {
      // Android enforces a strict vertical limit of 200dp per edge for gesture exclusions.
      // We center a 200dp zone along the left edge of the screen.
      const double exclusionHeight = 200.0;
      final double topDp = (screenHeight - exclusionHeight) / 2.0;

      final left = 0;
      final top = (topDp * devicePixelRatio).toInt();
      final right = (width * devicePixelRatio).toInt();
      final bottom = ((topDp + exclusionHeight) * devicePixelRatio).toInt();
      rects.add({'left': left, 'top': top, 'right': right, 'bottom': bottom});
    }
    await _gestureExclusionChannel.invokeMethod(
      'setSystemGestureExclusionRects',
      {'rects': rects},
    );
  } catch (e) {
    debugPrint('Failed to set system gesture exclusion: $e');
  }
}

/// 启动「发现新版本」弹窗的返回值。
///
/// `null`（返回键 / 点外部关闭）刻意**不映射**到任何分支 ⇒ 不持久化任何标记，
/// 下次启动仍会提示。
///
/// * [ignore] —— **只忽略本次**：什么都不写，下次启动遇到同一版本照样提示；
/// * [noRemind] —— **不再提醒**：关掉总开关（`update_prompt_enabled`），
///   与「版本更新」页卡片里的同名开关是同一个键 ⇒ 两边永远一致；
/// * [update] —— 跳到「版本更新」页。
enum _UpdatePromptAction { ignore, noRemind, update }

class ZenFileApp extends StatefulWidget {
  const ZenFileApp({super.key});

  @override
  State<ZenFileApp> createState() => _ZenFileAppState();
}

class _ZenFileAppState extends State<ZenFileApp> with WidgetsBindingObserver {
  ThemeMode _themeMode = ThemeMode.system;
  Locale? _locale = const Locale('en', 'US');
  bool? _hasPermission;

  /// 隐私协议是否已同意（对当前 [kPrivacyPolicyVersion]）。
  ///
  /// 字段声明处同步初始化（`runApp` 前 PreferencesService 已 ensureInitialized）。
  /// 覆盖安装的旧版用户没有该存储键，读取返回 0 < 当前版本 ⇒ 升级后首次启动
  /// 必弹一次协议页（合规要求）；同意后落盘版本号，日常启动恒为 true、零开销。
  bool _privacyAccepted =
      PreferencesService.getPrivacyPolicyAcceptedVersion() >=
      kPrivacyPolicyVersion;
  // 启动应用保护：开关状态 + 本次运行是否已解锁 + 是否已读取过开关
  bool _appLockEnabled = false;
  bool _appUnlocked = true;
  bool _appLockChecked = false;
  bool _isPermanentlyDenied = false;
  bool _isMediaOnlyPermission = false;
  bool _isResolvingIntent = false;
  // 首次启动标志：未选择语言时为 true，用于延迟权限申请直到语言选择完成
  bool _isFirstLaunch = false;
  // 音频通知栏点击跳转：监听 AudioService.notificationClicked，点击时打开音频播放页并恢复当前播放
  StreamSubscription<bool>? _audioNotificationClickSub;
  // 防抖：避免同一通知点击事件被重复处理
  bool _isHandlingNotificationClick = false;
  // 缓存上次的导航栏隐藏开关，避免 MaterialApp.builder 在每次重建（如键盘 Insets
  // 逐帧变化）时重复调用平台通道 setEnabledSystemUIMode。
  bool? _lastHideNavigationBar;
  // 缓存主题对象，避免键盘 Insets 逐帧变化时每帧重建整套 ThemeData（builder 内仅为取导航栏颜色）。
  ThemeData? _cachedThemeLight;
  ThemeData? _cachedThemeDark;
  // 主题缓存键：字体 | AMOLED | 种子色 | 动态浅色方案 | 动态深色方案。
  // 变化时才重算（见 build 里那段注释：每次重算 = 2 次 fromSeed(fidelity) + 4 次 ThemeData）。
  String? _themeCacheKey;
  // 缓存上次的 SystemUiOverlayStyle，避免每帧调用平台通道 setSystemUIOverlayStyle。
  SystemUiOverlayStyle? _cachedOverlayStyle;
  String? _lastOverlayKey;
  // 缓存上次手势排他区域参数，避免每帧调用平台通道（setSystemGestureExclusionRects）。
  String? _lastGestureKey;
  // 启动版本检测：本进程是否已跑过（权限从设置页回来时不会重复弹）+ 弹窗是否正在显示。
  bool _updatePromptChecked = false;
  bool _updatePromptShowing = false;
  // 被第三方 App 以「选文件」为目的调起时的上下文（系统文件选择器模式）。
  // 查询完成前 _pickerInfoChecked 为 false，首页保持空屏等待结果。
  SystemFilePickerInfo _pickerInfo = SystemFilePickerInfo.none;
  bool _pickerInfoChecked = false;
  // 选择器模式会话号：每次进入选择器模式自增，作为 _SystemFilePickerHost 的 key，
  // 强制重建它的 State（重置内部的 _opened 一次性闸门，允许重复进入选择器）。
  int _pickerSession = 0;
  // 防止 resumed 抖动导致重复补查 picker 状态。
  bool _pickerInfoRefreshing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initAppLock();
    final hideNav = PreferencesService.getHideNavigationBar();
    if (hideNav) {
      SystemChrome.setEnabledSystemUIMode(
        SystemUiMode.manual,
        overlays: [SystemUiOverlay.top],
      );
    } else {
      SystemChrome.setEnabledSystemUIMode(
        SystemUiMode.manual,
        overlays: SystemUiOverlay.values,
      );
    }
    _lastHideNavigationBar = hideNav;
    SystemChrome.setSystemUIChangeCallback((bool visible) async {
      if (visible) {
        if (PreferencesService.getHideNavigationBar()) {
          await Future.delayed(const Duration(milliseconds: 1500));
          // ⚠️ 输入法正在显示时**不能**改系统栏可见性：MIUI / HyperOS 上
          // 输入法本身也会触发这个回调，1.5s 后正赶上键盘弹出/收回的动画尾巴，
          // 此时再改一次 decorView 的 systemUiVisibility 会让输入法做一次额外
          // 的 insets 重新分发 ⇒ 动画「顿一下」。等键盘收完（下次回调）再补。
          if (PreferencesService.getHideNavigationBar() && !_isImeVisible()) {
            SystemChrome.setEnabledSystemUIMode(
              SystemUiMode.manual,
              overlays: [SystemUiOverlay.top],
            );
          }
        }
      }
    });
    _themeMode = PreferencesService.getThemeMode();
    final savedLocale = PreferencesService.getAppLocale();
    _locale = _localeFromCode(savedLocale);
    _initializeApplication();
    _initAudioNotificationClickListener();
    _loadSystemPickerInfo();
    // ZenFile 已在后台时第三方再次调起选文件不会走 onCreate，靠原生主动推送。
    SystemFilePickerService.setIntentHandler(_onSystemPickerIntent);
    // 分享目标（SEND / VIEW）同理：后台复用靠原生 onNewIntent 推送 + resumed 补查。
    ShareIntentService.setIntentHandler(_onShareIntentPush);
    // 闸门 → _isResolvingIntent（处理外部分享期间不插更新弹窗）。
    ShareIntentGate.pending.addListener(_syncShareIntentResolving);
    // UI isolate 卡顿看门狗（issue #52 / #53 / #58 缺少的取证维度）。
    // 检测到 ≥2.5s 的卡顿就记一条日志，并顺手把可回收内存吐掉自救；
    // 只在 `main()` 里跑一次，重复调用无副作用。
    UiStallWatchdog.start(
      context: _memoryStatsLine,
      // ⚠️ 这条路径以前**把返回值丢掉了**，于是「每次 ≥2.5s 卡顿都会静默清空
      // 三个缓存」这件事在日志里完全看不见 —— 只能从「下一次 [mem] 打印时三个
      // 缓存都是 0」反推，是「始终排查不出原因」的关键盲区之一。
      // 现在把它记下来，并带上进程 RSS / Dart 堆占用。
      onStall: (stall) {
        final line = _relieveMemoryPressure(
          'ui-stall-${stall.inMilliseconds}ms',
        );
        WebdavDebugLog.logAlways('[stall] 卡顿自愈 $line');
      },
      // 启动时通常还没收到生命周期回调，用当前状态做初值；后续变化由
      // didChangeAppLifecycleState 同步，后台期间看门狗会完全停表。
      foreground:
          WidgetsBinding.instance.lifecycleState != AppLifecycleState.paused &&
          WidgetsBinding.instance.lifecycleState != AppLifecycleState.hidden &&
          WidgetsBinding.instance.lifecycleState != AppLifecycleState.detached,
    );
  }

  /// 切换到「选文件」界面并开启一个新的选择器会话。
  void _enterPickerMode(SystemFilePickerInfo info) {
    setState(() {
      _pickerInfo = info;
      _pickerInfoChecked = true;
      _pickerSession++;
    });
  }

  /// 原生侧 onNewIntent 主动推送的选文件请求（ZenFile 仍在后台、Activity 实例存活时）。
  void _onSystemPickerIntent(SystemFilePickerInfo info) {
    if (!mounted || !info.isPicker || _pickerInfo.isPicker) return;
    _enterPickerMode(info);
  }

  /// 查询本次是否为「系统文件选择器」启动（被第三方 App 调起选文件）。
  /// ⚠️ 在 initState 里启动但**不 await**：`runApp()` 之前任何挂住的 await 都会让
  /// 界面起不来（见 main() 中相关说明）。这里只登记 Future，结果回来后 setState。
  Future<void> _loadSystemPickerInfo() async {
    try {
      final info = await SystemFilePickerService.getInfo();
      if (!mounted) return;
      // 若原生推送已先一步把状态置为 picker，这一次（可能因通道未就绪而拿到 none 的）
      // 查询不得把它回退掉 —— 两者存在竞态。
      if (_pickerInfo.isPicker && !info.isPicker) return;
      setState(() {
        _pickerInfo = info;
        _pickerInfoChecked = true;
      });
    } catch (e) {
      // 该通道是 Android 专属实现：桌面端必然 MissingPluginException。
      // 查询失败必须按「非选择器启动」放行，否则 _pickerInfoChecked 永远
      // 为 false，home 恒为空白 Scaffold（桌面端首页空白的根因）。
      debugPrint(
        '[ZenFile] loadSystemPickerInfo failed (treated as non-picker): $e',
      );
      if (!mounted) return;
      setState(() => _pickerInfoChecked = true);
    }
  }

  /// 回到前台时主动补查一次 picker 状态 —— **这条才是「ZenFile 在后台被第三方调起
  /// 选文件」的主通路**，不能只依赖原生推送：
  /// ZenFile 用的是 audio_service 的缓存引擎（FlutterEngineCache /
  /// shouldDestroyEngineWithHost=false）。后台被调起时：
  ///   - 若 Activity 实例还活着 ⇒ 走 onNewIntent，原生会主动推送；
  ///   - 若 Activity 已被系统销毁、但进程与 Dart isolate 都还在（很常见，缓存引擎会
  ///     让进程常驻）⇒ **Flutter 对 cached engine 会跳过 Dart 入口**，Dart 不会重新
  ///     执行 main()/initState，initState 里那次查询永远不再发生；而重建的 Activity
  ///     走的是 onCreate，不回调 onNewIntent ⇒ 没有任何推送。
  /// 所以每次回到前台都补查一次，任何一种情况都能正确切进选择器。
  Future<void> _refreshPickerInfoOnResume() async {
    if (!Platform.isAndroid) return; // Android 专属通道，桌面端跳过
    if (_pickerInfoRefreshing) return;
    _pickerInfoRefreshing = true;
    try {
      final info = await SystemFilePickerService.getInfo();
      if (!mounted || info.isPicker == _pickerInfo.isPicker) return;
      if (info.isPicker) {
        _enterPickerMode(info);
      } else {
        // 原生侧已复位（上一轮选文件已结束，本次是普通启动）⇒ 必须退回普通首页。
        // 缓存引擎下 Dart 状态会跨启动存活，少了这一步就会出现「点桌面图标却停在
        // 选择器宿主页」的死状态。
        setState(() {
          _pickerInfo = SystemFilePickerInfo.none;
          _pickerInfoChecked = true;
        });
      }
    } finally {
      _pickerInfoRefreshing = false;
    }
  }

  /// 输入法是否正在显示。
  ///
  /// 直接读 [PlatformDispatcher] 的实时 insets：这里处在平台回调里，
  /// 既拿不到可靠的 BuildContext，也绝不能为了一次判断去订阅 MediaQuery
  /// （那会让整棵树跟着键盘逐帧重建）。
  bool _isImeVisible() {
    try {
      for (final view in WidgetsBinding.instance.platformDispatcher.views) {
        if (view.viewInsets.bottom > 0) return true;
      }
    } catch (_) {}
    return false;
  }

  /// 读取「启动应用保护」开关，决定是否在冷启动时显示 PIN 闸门
  Future<void> _initAppLock() async {
    final enabled = await RemoteGuardService.isAppLockEnabled();
    if (!mounted) return;
    setState(() {
      _appLockEnabled = enabled;
      // 未启用保护，或本次会话已解锁（冷启动默认未解锁）→ 决定是否显示闸门
      _appUnlocked = !enabled || RemoteGuardService.isAppUnlocked;
      _appLockChecked = true;
    });
    // 权限检查可能比这里更早完成（那时还不知道要不要显示闸门，已把媒体加载
    // 暂缓）；现在闸门状态明确了，未上锁就立刻补上。
    _flushPendingMediaLoad();
  }

  /// 启动应用保护闸门验证通过后的回调：切换到主界面
  void _onAppUnlocked() {
    RemoteGuardService.unlockApp();
    // 从这一帧起进入主 isolate 静默期：输入法正在收起（各 ROM 250~400ms，
    // 小米/红米上更久），期间任何全量扫描或目录穷举都会把收起动画挤掉。
    // 媒体加载与目录初始化都会先 `await StartupGate.waitIfSettling()`。
    StartupGate.instance.armAfterUnlock();
    if (mounted) setState(() => _appUnlocked = true);
    _flushPendingMediaLoad();
  }

  /// 系统低内存回调（Android `onTrimMemory` → Flutter 派发）。
  ///
  /// ## 为什么必须实现（issue #52 / #53 / #58）
  /// 本项目此前**完全没有接这个回调** —— 系统在进程接近上限时给出「我快撑不住
  /// 了」的信号，应用却把 64 MB 位图解缓存 + 数十 MB 缩略图字节缓存一直攥在
  /// 手里，直到自己触发连续 GC。三份 ANR 报告里 `RssHwmKb ≈ 1.2 GB`、主线程
  /// 长时间卡在 Dart 代码上，正是这个形态。
  ///
  /// 现在收到信号就把可回收内存整体吐掉（见 [_relieveMemoryPressure]）：
  /// 代价是部分缩略图要重新解码一次，收益是避免一次 ANR/被系统杀掉。
  @override
  void didHaveMemoryPressure() {
    super.didHaveMemoryPressure();
    final now = DateTime.now();
    final last = _lastMemoryReliefAt;
    if (last != null) {
      final delta = now.difference(last).inMilliseconds;
      if (delta >= 0 && delta < 2000) return;
    }
    _lastMemoryReliefAt = now;
    final summary = _relieveMemoryPressure('system-low-memory');
    // 2026-12-17 logAlways → log：内存释放动作保留，落盘改为受诊断开关控制
    //（此前无条件写 [mem] 行，SMB 问题闭环后不再需要常开取证）。
    WebdavDebugLog.log('[mem] $summary');
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // 看门狗只在前台计时：退到后台停心跳、回前台重置基准，否则整段后台
    // 冻结时间会被误记成「UI 卡顿」（日志里曾出现 15,938,050ms 的假卡顿）。
    UiStallWatchdog.setForeground(state == AppLifecycleState.resumed);
    // 真正退到后台时把缓冲区里的日志**同步**落盘：进程可能在后台被系统回收，
    // 300ms 的异步节流窗口会丢掉最后几行（而这几行往往正是现场）。
    // issue #131：inactive（下拉通知栏/控制中心、系统弹窗等仅失焦）不走同步写盘，
    // 改为异步 flush —— 此时进程并未后台，同步 flushSync 会在 I/O 饱和时阻塞
    // 主线程触发 Input dispatching timed out ANR。仅 paused/detached 保留同步落盘。
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      WebdavDebugLog.flushSync();
    } else if (state == AppLifecycleState.inactive) {
      unawaited(WebdavDebugLog.flush());
    }
    if (state == AppLifecycleState.resumed) {
      // 系统可能在应用切到后台/恢复时重置系统 UI 样式，恢复时重新应用缓存的样式
      // （仅在确有缓存时调用，不引入每帧平台通道开销）。
      if (_cachedOverlayStyle != null) {
        SystemChrome.setSystemUIOverlayStyle(_cachedOverlayStyle!);
      }
      // 被第三方 App 调起选文件时，回到前台补查一次（缓存引擎下 Dart 不重启，
      // 只靠 initState 那次查询会漏掉，详见 _refreshPickerInfoOnResume 注释）。
      unawaited(_refreshPickerInfoOnResume());
      // 分享目标同理：Activity 重建（无 onNewIntent）时靠这次补查兜底。
      unawaited(_checkPendingShareIntent());
      // 用户可能刚在系统安装器里装了 / 卸载了应用 ⇒ 安装包的「已安装」状态会变，
      // 清掉缓存让列表在下次构建时重新查询。
      InstallStatusCache.instance.invalidateAll();
    }
    // 首次启动（语言选择流程中）不触发权限检查，避免与语言选择器冲突；
    // 隐私协议未同意时同样不触发（合规顺序：协议在前）。
    if (state == AppLifecycleState.resumed &&
        _hasPermission != true &&
        !_isFirstLaunch &&
        _privacyAccepted) {
      _checkStoragePermission();
    }
  }

  @override
  void dispose() {
    _cancelAutoCleanTimer();
    UiStallWatchdog.stop();
    WidgetsBinding.instance.removeObserver(this);
    ShareIntentGate.pending.removeListener(_syncShareIntentResolving);
    _audioNotificationClickSub?.cancel();
    super.dispose();
  }

  Future<void> _initializeApplication() async {
    // 检查是否为首次启动（未选择语言）
    _isFirstLaunch = !PreferencesService.hasSelectedLanguage();

    if (_isFirstLaunch) {
      // 首次启动：保持 _hasPermission = null，让 build 显示空白 Scaffold。
      // 不设置 _hasPermission = true，避免 HomeScreen 被创建并触发
      // refreshMediaBackground() 在无权限时访问文件系统导致闪退。
      // 与 NFile 原项目逻辑一致：权限检查是异步的，在此之前不显示任何功能页面。
      if (mounted) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _showFirstTimeLanguagePicker();
        });
      }
      return;
    }

    // 隐私政策（2026-10-30 重构）：同意页改为 **build 树内的全屏拦截页**
    // （PrivacyGateScreen，见 privacy_policy_dialog.dart 的说明）—— 由 home
    // 顶部按 [_privacyAccepted] 直接渲染，首帧即是协议页，彻底摆脱
    // 「本 State 的 context 在 MaterialApp 之上、showDialog 拿不到
    // Localizations/Navigator」的时序问题（旧实现的 dialog 抛异常 → await 链
    // 断 → 权限检查永不执行 ⇒ 覆盖安装用户黑屏、resumed 补查绕过协议）。
    // 未同意协议前**不申请任何权限**（合规顺序：协议在前）—— 同意回调
    // [_onPrivacyAccepted] 里再触发权限检查。
    if (!_privacyAccepted) return;

    // 非首次启动：检查权限（_checkStoragePermission 内部已用真实目录枚举探测，
    // 避免「清除数据/缓存」后系统误报已授权导致误判）。权限确认后由 _checkStoragePermission
    // 内部完成缓存迁移、监听与媒体加载，无需在此重复。
    await _checkStoragePermission();
  }

  /// 隐私协议同意回调（[PrivacyGateScreen]）：版本号落盘已由组件完成，
  /// 这里放行权限申请（合规顺序：协议在前）。首次安装（语言选择后）与
  /// 覆盖安装（旧版升级）共用同一条路径。
  void _onPrivacyAccepted() {
    if (!mounted) return;
    setState(() => _privacyAccepted = true);
    if (_hasPermission != true) {
      _checkPermissionAfterLanguageSelection();
    }
  }

  /// 监听音频通知栏点击事件：点击通知时打开音频播放页并恢复当前后台播放。
  /// fork 版 audio_service 将点击事件经 platform channel 推送到
  /// `AudioService.notificationClicked`（BehaviorSubject<bool>），点击时变为 true。
  void _initAudioNotificationClickListener() {
    if (_audioNotificationClickSub != null) return;
    _audioNotificationClickSub = AudioService.notificationClicked
        .distinct()
        .where((clicked) => clicked)
        .listen((_) => _openAudioPlayerFromNotification());
  }

  /// 从通知栏点击跳转到音频播放页。复用后台播放中的 player，
  /// 保持当前播放状态与进度不中断。
  Future<void> _openAudioPlayerFromNotification() async {
    if (_isHandlingNotificationClick) return;
    _isHandlingNotificationClick = true;
    try {
      // 延迟到首帧渲染后再跳转，避免冷启动/后台恢复时 navigator 尚未就绪
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        try {
          final handler = getAudioHandler();
          final item = handler.currentMediaItem;
          final player = handler.currentPlayer;
          if (item == null || player == null) return;

          // ⚠️ 视频后台播放（videoSession）时 mediaItem 里装的是**视频**：点通知栏
          // 绝不能打开音频播放页 —— 那会拿视频的 player 去播音频，UI 与播放状态
          // 完全错位（用户反馈 2026-09-27 的同源问题）。视频会话暂不响应，
          // 「点通知栏回到视频播放页」待确认后再做。
          if (handler.videoSession) return;

          // 后台恢复时首帧 navigator 可能尚未就绪，延迟重试一次再跳转，
          // 避免直接 return 导致点击通知后停在「最后使用的页面」而非正在播放页。
          var context = navigatorKey.currentContext;
          if (context == null || !context.mounted) {
            await Future.delayed(const Duration(milliseconds: 300));
            context = navigatorKey.currentContext;
          }
          if (context == null || !context.mounted) return;

          // 判断是否远程路径：remote:// 前缀或 http(s) 流式 URL
          final id = item.id;
          final bool isRemote =
              id.startsWith('remote://') ||
              id.startsWith('http://') ||
              id.startsWith('https://');

          Navigator.of(context, rootNavigator: true).push(
            MaterialPageRoute(
              builder: (_) => AudioPlayerScreen(
                audioPath: id,
                title: item.title,
                artist: item.artist ?? '',
                isRemote: isRemote,
                existingPlayer: player,
              ),
            ),
          );
        } finally {
          // 稍作延时复位，避免连续点击被误过滤
          await Future.delayed(const Duration(milliseconds: 500));
          _isHandlingNotificationClick = false;
        }
      });
    } catch (_) {
      _isHandlingNotificationClick = false;
    }
  }

  /// 迁移旧的 Download/ZenFile_Remote 缓存目录到新的 /ZenFile 目录。
  /// 旧目录已废弃，缓存文件不需要保留，直接删除旧目录。
  /// 在 isolate 中执行，避免同步递归删除阻塞主线程。
  void _migrateOldCacheDir() {
    try {
      final oldDir = Directory('/storage/emulated/0/Download/ZenFile_Remote');
      if (oldDir.existsSync()) {
        Isolate.run(() {
          try {
            oldDir.deleteSync(recursive: true);
          } catch (_) {}
        });
        debugPrint('[ZenFile] 已移除旧的 Download/ZenFile_Remote 缓存目录');
      }
    } catch (e) {
      debugPrint('[ZenFile] 移除旧缓存目录失败: $e');
    }
  }

  void _showFirstTimeLanguagePicker() {
    final context = navigatorKey.currentContext;
    if (context == null || !context.mounted) return;

    String selectedLocale = 'system';

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: Column(
                children: [
                  Text(
                    L10n.of(ctx).ui_select_language_title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Select Language / 选择语言',
                    style: TextStyle(
                      fontSize: 13,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
              content: SizedBox(
                width: double.maxFinite,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        L10n.of(ctx).ui_select_language_desc,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: theme.colorScheme.onSurface.withValues(
                            alpha: 0.6,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      _buildLanguageOption(
                        ctx,
                        'system',
                        L10n.of(ctx).ui_follow_system,
                        'Auto / System',
                        selectedLocale == 'system',
                        (val) {
                          setDialogState(() => selectedLocale = val);
                        },
                      ),
                      const SizedBox(height: 12),
                      _buildLanguageOption(
                        ctx,
                        'zh',
                        '简体中文',
                        'Simplified Chinese',
                        selectedLocale == 'zh',
                        (val) {
                          setDialogState(() => selectedLocale = val);
                        },
                      ),
                      const SizedBox(height: 12),
                      _buildLanguageOption(
                        ctx,
                        'en',
                        'English',
                        'English',
                        selectedLocale == 'en',
                        (val) {
                          setDialogState(() => selectedLocale = val);
                        },
                      ),
                      const SizedBox(height: 12),
                      _buildLanguageOption(
                        ctx,
                        'zh_TW',
                        '繁體中文',
                        'Traditional Chinese',
                        selectedLocale == 'zh_TW',
                        (val) {
                          setDialogState(() => selectedLocale = val);
                        },
                      ),
                      const SizedBox(height: 12),
                      _buildLanguageOption(
                        ctx,
                        'ja',
                        '日本語',
                        'Japanese',
                        selectedLocale == 'ja',
                        (val) {
                          setDialogState(() => selectedLocale = val);
                        },
                      ),
                      const SizedBox(height: 12),
                      _buildLanguageOption(
                        ctx,
                        'ko',
                        '한국어',
                        'Korean',
                        selectedLocale == 'ko',
                        (val) {
                          setDialogState(() => selectedLocale = val);
                        },
                      ),
                      const SizedBox(height: 12),
                      _buildLanguageOption(
                        ctx,
                        'de',
                        'Deutsch',
                        'German',
                        selectedLocale == 'de',
                        (val) {
                          setDialogState(() => selectedLocale = val);
                        },
                      ),
                      const SizedBox(height: 12),
                      _buildLanguageOption(
                        ctx,
                        'fr',
                        'Français',
                        'French',
                        selectedLocale == 'fr',
                        (val) {
                          setDialogState(() => selectedLocale = val);
                        },
                      ),
                      const SizedBox(height: 12),
                      _buildLanguageOption(
                        ctx,
                        'es',
                        'Español',
                        'Spanish',
                        selectedLocale == 'es',
                        (val) {
                          setDialogState(() => selectedLocale = val);
                        },
                      ),
                      const SizedBox(height: 12),
                      _buildLanguageOption(
                        ctx,
                        'ru',
                        'Русский',
                        'Russian',
                        selectedLocale == 'ru',
                        (val) {
                          setDialogState(() => selectedLocale = val);
                        },
                      ),
                      const SizedBox(height: 12),
                      _buildLanguageOption(
                        ctx,
                        'ar',
                        'العربية',
                        'Arabic',
                        selectedLocale == 'ar',
                        (val) {
                          setDialogState(() => selectedLocale = val);
                        },
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                FilledButton(
                  onPressed: () async {
                    PreferencesService.saveAppLocale(selectedLocale);
                    PreferencesService.setHasSelectedLanguage(true);
                    Navigator.of(ctx).pop();
                    if (mounted) {
                      setState(() {
                        _locale = _localeFromCode(selectedLocale);
                        _isFirstLaunch = false;
                      });
                      // 语言选择完成。隐私协议在 home 顶部拦截页等待同意
                      // （[_privacyAccepted]，合规顺序：协议在前）—— 同意后由
                      // [_onPrivacyAccepted] 触发权限申请，此处不再重复。
                    }
                  },
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(double.infinity, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    '确定 / Confirm',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  /// 语言选择完成后，检查并申请存储权限。
  /// 此方法在应用完全启动到首页后被调用，避免启动过程中权限弹窗导致闪退。
  Future<void> _checkPermissionAfterLanguageSelection() async {
    // 先标记 _isFirstLaunch = false，让 didChangeAppLifecycleState 能正常工作
    _isFirstLaunch = false;

    // 检查权限（_checkStoragePermission 已用真实目录枚举探测确认，
    // 不会因「清除数据/缓存」后的权限状态不一致而误判为已授权）。
    // 权限确认后由 _checkStoragePermission 内部完成缓存迁移、监听与媒体加载；
    // 无权限时 _hasPermission = false，build 会显示 _StoragePermissionShield，
    // 由用户主动点击按钮请求权限（与原项目 NFile 交互一致）。
    await _checkStoragePermission();
  }

  /// 媒体加载是否因为「启动应用保护」闸门未通过而暂缓。
  bool _mediaLoadPending = false;

  /// 在获得完整权限后加载媒体数据。
  ///
  /// ⚠️ 启动应用保护开启且本次尚未解锁时**不启动**媒体加载：
  /// 全量媒体索引（MediaStore 拉取 + 磁盘缓存反序列化 + 排序，大存储设备上万条）
  /// 全部落在主 isolate 上，而此刻用户正在输解锁密码 —— 输入法弹出 / 收回的
  /// 动画只有 250~350ms，正好被这批工作挤掉，就是「一弹键盘就卡」的根因。
  /// 闸门通过后由 [_flushPendingMediaLoad] 补一次，体感上反而更快（首页要等解锁后
  /// 才构建，提前扫完的缓存此刻也用不上）。
  void _loadMediaAfterPermission() {
    if (!_appLockChecked || (_appLockEnabled && !_appUnlocked)) {
      _mediaLoadPending = true;
      return;
    }
    _startMediaLoad();
  }

  void _startMediaLoad() {
    try {
      final context = navigatorKey.currentContext;
      if (context != null && context.mounted) {
        context.read<MediaProvider>().loadMedia();
      }
    } catch (_) {}
  }

  /// 解锁 / 初始化完成后补上被暂缓的媒体加载。
  ///
  /// 这里**不再**用固定 400ms 猜 IME 收起时长（实测小米上比 400ms 更久，
  /// 固定值要么不够、要么白等）：真正的等待交给 [StartupGate]，它按真实的
  /// `viewInsets.bottom` 归零 + 最小等待放行，各 ROM 都能自适应。
  /// 此处只排到下一帧，避免在解锁那次 `setState` 的同一帧里启动全量扫描。
  /// `HomeScreen.initState` 也会调一次 `loadMedia`（两个入口都会被闸门拦住，
  /// provider 内部还有并发守卫，先进先出）。
  void _flushPendingMediaLoad() {
    if (!_mediaLoadPending) return;
    if (!_appLockChecked || (_appLockEnabled && !_appUnlocked)) return;
    _mediaLoadPending = false;
    WidgetsBinding.instance.addPostFrameCallback((_) => _startMediaLoad());
  }

  Widget _buildLanguageOption(
    BuildContext ctx,
    String locale,
    String label,
    String subtitle,
    bool isSelected,
    ValueChanged<String> onTap,
  ) {
    final theme = Theme.of(ctx);
    return InkWell(
      onTap: () => onTap(locale),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: isSelected
              ? theme.colorScheme.primary.withValues(alpha: 0.1)
              : theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? theme.colorScheme.primary
                : theme.dividerColor.withValues(alpha: 0.3),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              isSelected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              color: isSelected
                  ? theme.colorScheme.primary
                  : theme.colorScheme.onSurface.withValues(alpha: 0.4),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: isSelected
                          ? FontWeight.w600
                          : FontWeight.w500,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 真实探测 MANAGE_EXTERNAL_STORAGE 是否真正可用（枚举 + 写删探针）。
  ///
  /// 系统权限状态在多种场景下可能与实际访问能力不一致，不能只信单一 API：
  /// * 「清除数据 / 清除缓存」后 isGranted 可能误报 true（幽灵授权），但枚举存储抛异常；
  /// * 小米 HyperOS「手机分身空间」下 permission_handler 的
  ///   `Environment.isExternalStorageManager()` 误报 false（issue #128），
  ///   而系统设置里已授予「所有文件访问权限」，MT/NP 等管理器均能正常读写。
  ///
  /// 因此用一次真实的目录枚举 + 一次探针文件的写/删来验证读写权限真正生效，
  /// 既防「误报已授权」，也防「误报未授权」把用户永久卡在权限引导页。
  Future<bool> _verifyManageStorageAccess() async {
    try {
      final dir = Directory('/storage/emulated/0');
      await dir
          .list(followLinks: false, recursive: false)
          .first
          .timeout(const Duration(seconds: 3));
    } catch (_) {
      return false;
    }
    // 写删探针：进一步确认写权限生效（某些 ROM 允许列目录但不允许写公共存储）。
    // 放在 ZenFile 公共目录下，避免污染根目录；失败仅记录，不否决枚举成功结果
    // （读权限已确认，写权限异常交由具体业务路径报错，避免更严格的误判）。
    try {
      final probe = File(
        '${CacheCleanService.basePath}/.perm_probe_${DateTime.now().microsecondsSinceEpoch}',
      );
      await probe.writeAsString('ok').timeout(const Duration(seconds: 3));
      if (probe.existsSync()) {
        await probe.delete().timeout(const Duration(seconds: 3));
      }
    } catch (_) {
      // 写探针失败不否决枚举结论，仅作增强验证
    }
    return true;
  }

  Future<void> _checkStoragePermission() async {
    if (Platform.isAndroid) {
      bool manageStorageGranted = false;
      bool mediaOnlyPermission = false;

      /// manage 权限状态为 granted（乐观放行路径）—— 放行后仍需后台枚举确认，
      /// 见下方「乐观放行」注释。
      bool manageNeedsBackgroundVerify = false;
      try {
        // 与 NFile 原项目一致：使用 permission_handler 检查权限。
        // 仅信任 isGranted 会在「清除数据/缓存」后出现误判（报已授权但实际被拒，
        // 即「幽灵授权」），故仍需真实目录枚举兜底 —— 但枚举确认**不在启动关键
        // 路径上同步执行**（见下方「乐观放行」注释），只在放行后、媒体扫描前确认。
        final rawManageGranted =
            await Permission.manageExternalStorage.isGranted;
        if (rawManageGranted) {
          // 启动提速（2026-10-30）：此处**不再**同步跑目录枚举确认（它要等存储
          // FUSE 挂载唤醒，冷启动可达数秒，是覆盖安装后启动黑/白屏的根因）。
          // granted 即乐观放行首屏；枚举确认已移至 setState 放行之后、媒体扫描
          // 之前执行（见下方「乐观放行」注释）—— 幽灵授权防护不变。
          manageStorageGranted = true;
          manageNeedsBackgroundVerify = true;
        }

        // 检查媒体权限
        final standardStorageGranted = await Permission.storage.isGranted;
        bool audioGranted = true;
        try {
          final info = await DeviceInfoPlugin().androidInfo;
          final sdk = info.version.sdkInt;
          if (sdk >= 33) {
            audioGranted = await Permission.audio.isGranted;
          }
        } catch (_) {}

        // Fallback（issue #128）：permission_handler 的 isGranted 在小米 HyperOS
        // 「手机分身空间」等独立用户/特殊 ROM 下会误报 false（系统设置里已授予
        // 「所有文件访问权限」，但 Environment.isExternalStorageManager() 返回值
        // 与实际授权不一致），而 Android 11+ 上 Permission.storage.isGranted 恒为
        // false —— 原先以 `standardStorageGranted` 为门控导致探测永远不执行，
        // 用户被永久卡在「需要存储权限」引导页。
        // 因此只要 isGranted 报未授权（rawManageGranted == false），就无条件跑一次
        // 真实读写探测。此时本来就进不了首页（要显示权限引导页），探测开销不会
        // 影响正常已授权用户的冷启动速度。
        if (!manageStorageGranted) {
          manageStorageGranted = await _verifyManageStorageAccess();
          debugPrint(
            '[ZenFile] real storage access fallback probe '
            '(isGranted=$rawManageGranted, storage=$standardStorageGranted): '
            'granted=$manageStorageGranted',
          );
          if (manageStorageGranted) {
            // 真实读写已生效：补齐 setupDone 标志，避免下方
            // `hasPermission = manageStorageGranted && setupDone` 仍把用户挡在引导页
            // （分身空间首次通过系统设置授权时不会走 request 的成功分支）。
            await PreferencesService.setPermissionSetupDone(true);
          }
        }

        mediaOnlyPermission =
            !manageStorageGranted && (standardStorageGranted && audioGranted);
      } catch (e) {
        debugPrint('[ZenFile] Permission check failed: $e');
        manageStorageGranted = false;
        mediaOnlyPermission = false;
      }

      // 必须授予「所有文件管理」(MANAGE_EXTERNAL_STORAGE) 权限才能进入首页。
      // 仅媒体权限不足以放行：此前错误地允许仅媒体权限直接进入，导致后续音频播放
      // 等需要完整文件访问的功能在无权限时崩溃（「清除应用数据后仅音频闪退」的根因）。
      // 缺少全部文件权限时返回 false，由 _StoragePermissionShield(isMediaOnly) 重新引导
      // 用户前往设置授予「所有文件管理权限」——与首次启动行为一致。
      //
      // 额外防护：部分 ROM（如澎湃OS）在「清除应用数据」后，系统仍报告
      // MANAGE_EXTERNAL_STORAGE 已授权（permission_handler 的 isGranted 返回 true），
      // 但实际访问被拒（幽灵授权），仅音频等需完整文件访问的功能会崩溃。此时
      // SharedPreferences 中的 permissionSetupDone 标志已被清空，故用
      // `manageStorageGranted && setupDone` 强制重新弹窗，引导用户前往设置
      // 「关闭并重新开启所有文件管理权限」，与首次安装行为完全一致。
      final setupDone = PreferencesService.getPermissionSetupDone();
      final hasPermission = manageStorageGranted && setupDone;

      final wasPermissionDenied =
          _hasPermission == false || _hasPermission == null;

      if (mounted) {
        setState(() {
          _hasPermission = hasPermission;
          _isMediaOnlyPermission = mediaOnlyPermission && !manageStorageGranted;
        });
      }

      // 启动提速（2026-10-30「覆盖安装后启动黑/白屏数秒，切任务栏再回立即恢复」）：
      // 上面的目录枚举探测（_verifyManageStorageAccess）在**冷启动第一毫秒**执行时
      // 要等存储 FUSE 挂载唤醒，低端机可达数秒 —— 这期间 _hasPermission 仍是 null，
      // build 只能渲染空白 Scaffold（浅色白屏/深色黑屏）；枚举完成后 setState 标脏，
      // 但首帧往往仍未画出，直到用户切一次任务栏才补画 —— 正是用户描述的现象。
      // （全新安装不黑屏是因为未授权直接跳过枚举、落到授权引导页。）
      //
      // 因此改为**乐观放行**：manage 权限状态为 granted 就先显示首页，把枚举确认
      // 挪到放行**之后**、媒体扫描**之前** —— 幽灵授权防护完全不变（确认失败仍会
      // 拉回授权引导页，且媒体加载永远不会在无权限时启动），只是从「进首页前拦截」
      // 变成「进首页后纠正」。
      if (manageNeedsBackgroundVerify) {
        final verified = await _verifyManageStorageAccess();
        if (!verified) {
          debugPrint(
            '[ZenFile] Ghost grant detected after entry, reverting to setup screen',
          );
          if (mounted) {
            setState(() {
              _hasPermission = false;
              _isMediaOnlyPermission = false;
            });
          }
          return;
        }
      }

      if (wasPermissionDenied && hasPermission) {
        if (manageStorageGranted) {
          _migrateOldCacheDir();
          _startAutoCleanTimer();
        }
        _checkPendingShareIntent();
        _loadMediaAfterPermission();
      } else if (manageStorageGranted && _isMediaOnlyPermission) {
        // 此前处于「仅媒体权限」状态（缺全部文件权限），现已升级为「所有文件管理」权限，
        // 需重新加载媒体——之前因缺权限媒体扫描为空。
        _migrateOldCacheDir();
        _startAutoCleanTimer();
        _checkPendingShareIntent();
        _loadMediaAfterPermission();
      }
    } else {
      if (mounted) {
        setState(() => _hasPermission = true);
      }
    }

    // 权限就绪 ⇒ 触发一次启动版本检测（幂等，见 [_checkUpdateOnStartup]）。
    // 刻意挂在权限判定**之后**：否则弹窗会盖在权限引导页 / 启动保护闸门上，
    // 而「忽略 / 更新」在那种场景下点了也没意义。
    if (_hasPermission == true) unawaited(_checkUpdateOnStartup());
  }

  /// 启动时静默检测新版本；发现更高版本且未被忽略时弹窗询问「忽略 / 更新」。
  ///
  /// 设计要点：
  /// * **不阻塞启动**：调用方 `unawaited`，且 [UpdateCheckService.check] 契约上
  ///   不抛异常、有总超时上限 ⇒ 最坏只是静默失败，绝不影响界面；
  /// * **一个进程只跑一次**：`_updatePromptChecked` 置位在最前（含异常路径），
  ///   所以「从设置页授权回来」触发的第二次权限检查不会再弹一遍；
  /// * **纯静默成功不打扰**：只有 `hasUpdate` 才弹；「已是最新」什么都不做
  ///   （想看结果的人自己去「版本更新」页，那里信息更全）；
  /// * **总开关优先**：用户在「版本更新」页关掉「启动时弹窗提醒」（或点过弹窗里的
  ///   「不再提醒」）后，这里**一次网络都不发**直接返回 —— 开关是关掉整个功能，
  ///   不只是关掉那一次弹窗；
  /// * **「忽略」只忽略本次**：不写任何持久化标记，下次启动该版本仍会提示；
  ///   想彻底安静只能关总开关（或在旧版曾点过忽略时，用「版本更新」页的
  ///   「恢复默认」清掉遗留的 [PreferencesService.saveIgnoredUpdateVersion] 标记，
  ///   判据与「版本更新」页共用 [UpdateCheckService.isVersionIgnored]）；
  /// * **顺带清缓存**：顺手清一次自动下载留下的历史安装包
  ///   （[UpdateApkCache]，数量恒定、失败静默），**与弹不弹窗无关**。
  Future<void> _checkUpdateOnStartup() async {
    if (_updatePromptChecked) return;
    _updatePromptChecked = true;

    // 刻意放在总开关判断**之前**：关掉「启动时弹窗提醒」只是关掉提醒，
    // 不该连带让缓存清理也不再发生。不 await：清理不该拖慢启动。
    unawaited(UpdateApkCache.sweep());

    // 总开关关掉 ⇒ 连检测请求都不发（既省流量，也避免用户看到「明明关了还联网」）。
    if (!PreferencesService.getUpdatePromptEnabled()) return;

    try {
      final info = await PackageInfo.fromPlatform();
      final result = await UpdateCheckService(
        apiUrlOverride: PreferencesService.getUpdateApiUrl(),
        httpProxyProvider: NetProxyService.getHttpProxy,
        logger: WebdavDebugLog.log,
      ).check(info.version);

      if (!result.ok || !result.hasUpdate) return;
      if (UpdateCheckService.isVersionIgnored(
        result.remoteVersion,
        PreferencesService.getIgnoredUpdateVersion(),
      )) {
        return;
      }
      if (!mounted) return;
      // 启动保护闸门还锁着 / 权限未确认 / 正在处理外部打开请求时不要插入弹窗：
      // 会盖在闸门或引导页上，且此时点「更新」也去不了该去的地方。
      if (_hasPermission != true || _isResolvingIntent) return;
      if (_appLockEnabled && !_appUnlocked) return;

      // 让首页先渲染完再弹，避免冷启动时与首帧争抢。
      await Future.delayed(const Duration(milliseconds: 600));
      if (!mounted) return;
      await _showUpdateDialog(result);
    } catch (e) {
      // 启动路径上的任何异常都不许外溢（service 已承诺不抛，这里是最后一道保险）
      debugPrint('[ZenFile] startup update check failed: $e');
    }
  }

  /// 启动「发现新版本」弹窗。返回后：
  /// * 选了「忽略」 ⇒ **只忽略本次**（不持久化），下次启动仍会提示；
  /// * 选了「不再提醒」 ⇒ 关掉总开关 [PreferencesService.saveUpdatePromptEnabled]，
  ///   与「版本更新」页卡片里的开关同步，以后启动都不再弹；
  /// * 选了「更新」 ⇒ 跳到「版本更新」页（下载 / ABI 匹配 / 安装器链路都在那里）；
  /// * 直接返回（返回键 / 点外部）⇒ 同样什么都不写，下次启动仍会提示。
  Future<void> _showUpdateDialog(UpdateCheckResult result) async {
    if (_updatePromptShowing) return;
    _updatePromptShowing = true;
    try {
      // 冷启动时 navigator 可能还没挂好：重试一次再放弃。
      var context = navigatorKey.currentContext;
      if (context == null || !context.mounted) {
        await Future.delayed(const Duration(milliseconds: 400));
        context = navigatorKey.currentContext;
      }
      if (context == null || !context.mounted) return;

      final l10n = L10n.of(context);
      // GitHub 的 body 是 CRLF 原文，统一成 LF（Text 对 \r\n 会多渲染一个空行）。
      final notes = result.releaseNotes.replaceAll('\r\n', '\n');

      final action = await showDialog<_UpdatePromptAction>(
        context: context,
        builder: (ctx) {
          final theme = Theme.of(ctx);
          // 日志区高度上限：屏高 55%（240~560 之间取值，平板/横屏不至于过高）。
          final notesMaxHeight = (MediaQuery.sizeOf(ctx).height * 0.55)
              .clamp(240.0, 560.0);
          return AlertDialog(
            // 参考主流「发现新版本」卡片样式：近乎满宽（左右边距 16）、
            // 内容区占屏幕大半高度——更新日志是长文本，旧版 440 宽 + 200 高
            // 的小灰框阅读体验很差（用户反馈）。insetPadding 是 AlertDialog
            // 的参数（showDialog 没有它），控制弹窗距屏幕边缘的留白。
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 24,
            ),
            constraints: const BoxConstraints(maxWidth: 560),
            title: Text(l10n.update_new_version(result.remoteVersion)),
            content: SizedBox(
              width: double.maxFinite,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (notes.isNotEmpty) ...[
                    Text(
                      l10n.msg305734ce, // 「更新日志」
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: 0.7,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      // ⚠️ 高度必须有界，否则弹窗内容会溢出屏幕（用户看不到按钮）。
                      constraints: BoxConstraints(maxHeight: notesMaxHeight),
                      child: Scrollbar(
                        child: SingleChildScrollView(
                          child: SelectableText(
                            notes,
                            style: TextStyle(
                              fontSize: 13.5,
                              height: 1.55,
                              color: theme.colorScheme.onSurface.withValues(
                                alpha: 0.85,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ] else
                    Text(
                      l10n.update_changelog_empty,
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.5,
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: 0.6,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            // 低 dpi / 窄屏下三个按钮直接进 actions 会被挤成竖排且全靠右。
            // 用 Row：三个按钮永远同一行，文字按钮用 Flexible(loose) 包裹，
            // 长语言下按钮内文字折行而不是把「更新」挤到下一行。
            // spaceEvenly：弹窗加宽后按钮若仍全靠右会挤成一小团（用户反馈），
            // 改为沿整行均匀分布，视觉重心与宽卡片平衡。
            actions: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Flexible(
                    fit: FlexFit.loose,
                    child: TextButton(
                      onPressed: () =>
                          Navigator.pop(ctx, _UpdatePromptAction.ignore),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        l10n.update_dialog_ignore,
                        style: const TextStyle(fontSize: 13),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                  Flexible(
                    fit: FlexFit.loose,
                    child: TextButton(
                      onPressed: () =>
                          Navigator.pop(ctx, _UpdatePromptAction.noRemind),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        l10n.update_dialog_no_remind,
                        style: const TextStyle(fontSize: 13),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  FilledButton(
                    onPressed: () =>
                        Navigator.pop(ctx, _UpdatePromptAction.update),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      minimumSize: const Size(64, 36),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      l10n.update_dialog_update,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      );

      if (action == _UpdatePromptAction.ignore) {
        // 「忽略」= 只忽略**本次**：刻意不写任何持久化标记（既不写总开关，
        // 也不写 `update_ignored_version`），下次启动遇到同一版本还会提示。
        // 想彻底安静请点「不再提醒」（关总开关）或在「版本更新」页关开关。
        WebdavDebugLog.log(
          '[update] startup prompt dismissed (this time only) for '
          '${result.remoteVersion}',
        );
        return;
      }
      if (action == _UpdatePromptAction.noRemind) {
        // 与「版本更新」页卡片里的开关共用同一个键 ⇒ 回那边看开关就是关的。
        await PreferencesService.saveUpdatePromptEnabled(false);
        WebdavDebugLog.log('[update] startup prompt disabled by user');
        // 关掉的是**永久**开关 ⇒ 点错了必须有路回来，所以用 SnackBar 指路
        // （与「版本更新」页的「已忽略该版本 + 恢复默认」同一个设计原则）。
        // 拿不到 messenger 就静默跳过：弹提示失败绝不能变成又一次崩溃，
        // 与 [_notifyCrashReportSaved] 是同一套保守写法。
        try {
          final ctx = navigatorKey.currentContext;
          final messenger = ctx == null ? null : ScaffoldMessenger.maybeOf(ctx);
          messenger?.showSnackBar(
            SnackBar(
              content: Text(l10n.update_prompt_off_hint),
              behavior: SnackBarBehavior.floating,
            ),
          );
        } catch (_) {
          // 静默：提示失败不影响任何功能
        }
        return;
      }
      if (action == _UpdatePromptAction.update) {
        // 走「版本更新」页而不是就地下载：那里有完整的 ABI 匹配、下载进度、
        // 失败分类提示与安装器链路，也能看全更新日志。
        navigatorKey.currentState?.push(
          MaterialPageRoute(builder: (_) => const UpdateScreen()),
        );
      }
    } finally {
      _updatePromptShowing = false;
    }
  }

  Future<void> _requestStoragePermission() async {
    if (Platform.isAndroid) {
      try {
        // 与 NFile 原项目一致：使用 permission_handler 的 request() 方法
        // 真实探测：防止系统误报已授权而实际仍被拒，导致后续扫描闪退。
        final manageStorageGrantedRaw = await Permission.manageExternalStorage
            .request()
            .isGranted;
        bool manageStorageGranted =
            manageStorageGrantedRaw && await _verifyManageStorageAccess();
        bool standardStorageGranted = false;
        bool audioGranted = true;
        try {
          final info = await DeviceInfoPlugin().androidInfo;
          final sdk = info.version.sdkInt;
          if (sdk >= 33) {
            audioGranted = await Permission.audio.request().isGranted;
          } else {
            standardStorageGranted = await Permission.storage
                .request()
                .isGranted;
          }
        } catch (_) {}

        // Fallback（issue #128）：与 _checkStoragePermission 一致——分身空间/HyperOS
        // 下 request() 后 manageExternalStorage 仍可能误报 false，且 Android 11+
        // 的 standardStorageGranted 恒为 false。不能再用传统存储/音频权限做门控，
        // 只要 manageExternalStorage 报未授权就无条件用真实读写探测兜底。
        if (!manageStorageGranted && !manageStorageGrantedRaw) {
          manageStorageGranted = await _verifyManageStorageAccess();
          debugPrint(
            '[ZenFile] real storage access fallback probe after request: '
            'granted=$manageStorageGranted',
          );
        }

        final mediaOnlyPermission =
            !manageStorageGranted && (standardStorageGranted && audioGranted);
        // 必须授予「所有文件管理」权限才放行（见 _checkStoragePermission 说明）。
        // 授权成功后持久化「已完成权限配置」标志：清除应用数据会清空该标志，
        // 从而让下一次启动重新弹窗引导（与首次安装一致）。
        if (manageStorageGranted) {
          await PreferencesService.setPermissionSetupDone(true);
        }
        final setupDone = PreferencesService.getPermissionSetupDone();
        final hasPermission = manageStorageGranted && setupDone;

        if (mounted) {
          setState(() {
            _hasPermission = hasPermission;
            _isMediaOnlyPermission =
                mediaOnlyPermission && !manageStorageGranted;
            if (!hasPermission) {
              _isPermanentlyDenied = true;
            }
          });
        }

        if (hasPermission) {
          if (manageStorageGranted) {
            _migrateOldCacheDir();
            _startAutoCleanTimer();
          }
          _checkPendingShareIntent();
          _loadMediaAfterPermission();
        }
      } catch (e) {
        debugPrint('[ZenFile] Permission request failed: $e');
        if (mounted) {
          setState(() {
            _hasPermission = false;
            _isPermanentlyDenied = true;
            _isMediaOnlyPermission = false;
          });
        }
      }
    } else {
      if (mounted) {
        setState(() => _hasPermission = true);
      }
    }
  }

  /// 打开系统的「所有文件访问权限」设置页面。
  /// 使用 ACTION_MANAGE_ALL_FILES_ACCESS_PERMISSION intent 直接跳转到特定页面，
  /// 而不是通用的应用设置页面。
  Future<void> _openManageExternalStorageSettings() async {
    try {
      const channel = MethodChannel('com.sequl.zenfile/permissions');
      await channel.invokeMethod('openManageExternalStorageSettings');
    } catch (_) {
      await openAppSettings();
    }
  }

  /// 分享目标就绪后的补查入口（原 receive_sharing_intent 观察者的替代）：
  /// 查询原生 ShareIntentBridge 的 pending URI，有则交给 [_dispatchShareIntent]。
  /// 在「权限确认完成」与「回到前台（resumed）」两个时机调用（后者是
  /// Activity 被系统销毁重建、无 onNewIntent 推送时的唯一通路）。
  Future<void> _checkPendingShareIntent() async {
    // ShareIntentBridge 是 Android 专属通道：桌面端直接跳过，
    // 避免 getPendingUris 抛 MissingPluginException 成未处理异步错误。
    if (!Platform.isAndroid) return;
    unawaited(_checkPendingRemoteShortcut());
    final info = await ShareIntentService.getPendingUris();
    if (info == null || !mounted) return;
    await _dispatchShareIntent(info.uris, action: info.action);
  }

  Future<void> _checkPendingRemoteShortcut() async {
    if (!Platform.isAndroid || _hasPermission != true || !mounted) return;
    try {
      const ch = MethodChannel('com.sequl.zenfile/remote_shortcut');
      ch.setMethodCallHandler((call) async {
        if (call.method == 'onOpenRemoteShortcut' && call.arguments is Map) {
          await _handleRemoteShortcutPayload(Map<String, dynamic>.from(call.arguments as Map));
        }
      });
      final pending = await ch.invokeMethod<Map<dynamic, dynamic>>('getPendingRemoteShortcut');
      if (pending != null) {
        await ch.invokeMethod('consumePendingRemoteShortcut');
        await _handleRemoteShortcutPayload(Map<String, dynamic>.from(pending));
      }
    } catch (_) {}
  }

  Future<void> _handleRemoteShortcutPayload(Map<String, dynamic> payload) async {
    final map = <String, String>{};
    payload.forEach((k, v) { if (v != null) map[k.toString()] = v.toString(); });
    if (map.isNotEmpty) RemoteShortcutGate.publish(map);
  }

  /// 原生 onNewIntent 主动推送的分享请求（ZenFile 仍在后台、Activity 实例存活时）。
  void _onShareIntentPush(ShareIntentInfo info) {
    if (!mounted) return;
    unawaited(_dispatchShareIntent(info.uris, action: info.action));
  }

  /// 分发外部分享的文件：消费掉原生 pending 状态后，把**原始 URI**投到
  /// [ShareIntentGate]，由首页（HomeScreen）在自己挂载后用自己的 context 处理。
  /// 与旧实现的差异：
  ///  · 传给原生的是**原始 URI**（旧实现经 receive_sharing_intent 已被复制进
  ///    cache，普通目录的文件也躲不掉）；是否复制由对话框选择后按需决定；
  ///  · 冷启动修复：旧实现拿 navigatorKey 的 context（= Navigator 自己）去
  ///    `Navigator.of(ctx)`，release 下取不到 NavigatorState，处理链断在
  ///    popUntil；且处理期间首页被换成加载页，HomeScreen 被卸载，切 tab /
  ///    定位通道一起失效 —— 表现为「分享进来只停在分类页」。现在交给首页
  ///    自己处理，权限闸门 / 应用锁期间闸门会一直挂着，首页出现即被消费。
  Future<void> _dispatchShareIntent(List<String> uris, {String? action}) async {
    if (uris.isEmpty) return;
    // 权限未就绪：不消费 pending，等 resumed / 权限完成后的补查再处理。
    if (_hasPermission != true) {
      debugPrint('[ZenFile] Defer external share: permission not ready yet');
      return;
    }

    await ShareIntentService.consume();
    ShareIntentGate.publish(uris.first, action: action);
  }

  /// 闸门状态 → [_isResolvingIntent]（仅用于「处理外部分享期间不要插更新弹窗」）。
  void _syncShareIntentResolving() {
    final resolving = ShareIntentGate.pending.value != null;
    if (!mounted || resolving == _isResolvingIntent) return;
    setState(() => _isResolvingIntent = resolving);
  }

  /// 顶栏主题按钮：三态循环 跟随系统 → 浅色 → 深色 → 跟随系统。
  /// 「跟随系统」是默认态（新装用户 `getThemeMode()` 缺省即 system），
  /// 任何状态下连续点按都能回到它。
  void _toggleTheme() {
    setState(() {
      _themeMode = switch (_themeMode) {
        ThemeMode.system => ThemeMode.light,
        ThemeMode.light => ThemeMode.dark,
        ThemeMode.dark => ThemeMode.system,
      };
    });
    PreferencesService.saveThemeMode(_themeMode);
  }

  Locale? _getLocale() => _locale;

  Locale? _localeFromCode(String code) {
    switch (code) {
      case 'system':
        return null; // 跟随系统语言
      case 'en':
        return const Locale('en', 'US');
      case 'zh_TW':
        return const Locale('zh', 'TW');
      case 'ja':
        return const Locale('ja', 'JP');
      case 'ko':
        return const Locale('ko', 'KR');
      case 'de':
        return const Locale('de', 'DE');
      case 'fr':
        return const Locale('fr', 'FR');
      case 'es':
        return const Locale('es', 'ES');
      case 'ru':
        return const Locale('ru', 'RU');
      case 'ar':
        return const Locale('ar', 'SA');
      default:
        return const Locale('zh', 'CN');
    }
  }

  void setLocale(String localeCode) {
    setState(() {
      _locale = _localeFromCode(localeCode);
    });
    PreferencesService.saveAppLocale(localeCode);
  }

  @override
  Widget build(BuildContext context) {
    // ⚠️ 这里**必须**是 Selector 而不是 Consumer（2026-11-27 卡顿修复）。
    //
    // FileManagerProvider 里有 185 处 notifyListeners()，而 Consumer 会让
    // **每一次**通知都重建整棵 MaterialApp —— 连带把下面两套主题重算一遍。
    // 旧写法每次通知要付 2 次 ColorScheme.fromSeed(fidelity)（M3 里最贵的色调
    // 映射）+ 4 次 ThemeData 构造（getAppTheme 内部还额外建了一个 ThemeData
    // 只为取 textTheme）。低端机上单次通知就能吃掉一两帧预算，启动期几十次
    // 通知直接表现为「打开应用后特别卡顿」，指针事件被挤到几百个 IO 回调之后
    // 才处理 —— 用户看到的就是「点了没反应，再点一次才生效」。
    //
    // MaterialApp 这一层真正依赖的只有下面 5 个字段；其余 provider 状态由各页面
    // 自己的 context.watch / Consumer 订阅，重建范围不变、行为不变。
    return Selector<
      FileManagerProvider,
      ({
        String accent,
        int seedValue,
        int themeRevision,
        String font,
        bool systemFontReady,
        bool cjkFallbackReady,
        bool amoled,
        bool hideNavBar,
        bool disableLeftBack,
      })
    >(
      selector: (_, fm) => (
        accent: fm.accentColorOption,
        // 自定义主题色再次取色时 accent 仍是 'custom'，仅 notifyListeners()
        // 不会让 Selector 重建（选中字段全相等）⇒ 主题缓存键不变 ⇒ 切换主题色
        // 不生效，必须切一次 AMOLED 才刷新。把种子色值本身纳入选中字段。
        seedValue: PreferencesService.getSeedColor(fm.accentColorOption).value,
        themeRevision: fm.themeRevision,
        font: fm.fontFamilyOption,
        systemFontReady: fm.systemFontReady,
        cjkFallbackReady: fm.cjkFallbackReady,
        amoled: fm.amoledMode,
        hideNavBar: fm.hideNavigationBar,
        disableLeftBack: fm.disableLeftBackGesture,
      ),
      builder: (context, sel, _) {
        final currentAccentOption = sel.accent;
        final baseSeedColor = Color(sel.seedValue);

        return DynamicColorBuilder(
          builder: (mui.ColorScheme? dynamicLight, mui.ColorScheme? dynamicDark) {
            final activeLightScheme = currentAccentOption == 'dynamic'
                ? _muiSchemeToFlutter(dynamicLight, Brightness.light)
                : null;
            final activeDarkScheme = currentAccentOption == 'dynamic'
                ? _muiSchemeToFlutter(dynamicDark, Brightness.dark)
                : null;

            // 主题缓存：MaterialApp 的 theme/darkTheme 与下面 builder 里取导航栏
            // 颜色用的是**同一组输入**，这里一次算好两套、内外共用，避免每次通知
            // 都重算 2 次 fromSeed(fidelity) + 4 次 ThemeData 构造。
            //
            // 键里用 ColorScheme.hashCode 是安全的：ColorScheme 按值实现了
            // ==/hashCode（逐字段比较），同样的动态取色算出来的 hashCode 相同，
            // 不会每次都判为「变了」。
            final themeKey =
                '${sel.accent}|${sel.themeRevision}|${sel.font}|${sel.systemFontReady}|${sel.cjkFallbackReady}|${sel.amoled}|${baseSeedColor.toString()}'
                '|${activeLightScheme?.hashCode ?? -1}'
                '|${activeDarkScheme?.hashCode ?? -1}';
            if (_themeCacheKey != themeKey) {
              _themeCacheKey = themeKey;
              _cachedThemeLight = AppTheme.getAppTheme(
                light: true,
                seed: baseSeedColor,
                customScheme: activeLightScheme,
                fontFamily: sel.font,
              );
              _cachedThemeDark = AppTheme.getAppTheme(
                light: false,
                pitchBlack: sel.amoled,
                seed: baseSeedColor,
                customScheme: activeDarkScheme,
                fontFamily: sel.font,
              );
            }

            return MaterialApp(
              navigatorKey: navigatorKey,
              title: 'ZenFile',
              debugShowCheckedModeBanner: false,
              localizationsDelegates: const [
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
                L10n.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              supportedLocales: L10n.supportedLocales,
              locale: _getLocale(),
              localeResolutionCallback: (locale, supportedLocales) {
                if (locale == null) return const Locale('en', 'US');
                // 优先精确匹配 languageCode + countryCode（如 zh_TW）
                for (final supported in supportedLocales) {
                  if (supported.languageCode == locale.languageCode &&
                      supported.countryCode == locale.countryCode) {
                    return supported;
                  }
                }
                // 回退：仅匹配 languageCode
                for (final supported in supportedLocales) {
                  if (supported.languageCode == locale.languageCode) {
                    return supported;
                  }
                }
                return const Locale('en', 'US');
              },
              theme: _cachedThemeLight!,
              darkTheme: _cachedThemeDark!,
              themeMode: _themeMode,
              builder: (context, child) {
                final isDark = _themeMode == ThemeMode.system
                    ? (MediaQuery.platformBrightnessOf(context) ==
                          Brightness.dark)
                    : (_themeMode == ThemeMode.dark);

                // 主题已在上一层的缓存里算好（theme/darkTheme 与这里取色共用同一组
                // 输入），此处直接按当前亮度挑一套即可 —— 不再重复构造。
                final theme = isDark ? _cachedThemeDark! : _cachedThemeLight!;

                final navBarColor = theme.scaffoldBackgroundColor;

                // 导航栏颜色与 SystemUiOverlayStyle 仅在 isDark / 主题变化时改变；
                // 键盘 Insets 逐帧变化时这些输入都不变，因此仅在变化时调用平台通道，
                // 避免每帧 setSystemUIOverlayStyle 的平台通道往返导致的掉帧。
                final overlayKey =
                    '${isDark ? "d" : "l"}|${navBarColor.toString()}';
                if (_lastOverlayKey != overlayKey) {
                  _lastOverlayKey = overlayKey;
                  _cachedOverlayStyle = SystemUiOverlayStyle(
                    statusBarColor: Colors.transparent,
                    statusBarIconBrightness: isDark
                        ? Brightness.light
                        : Brightness.dark,
                    statusBarBrightness: isDark
                        ? Brightness.dark
                        : Brightness.light,
                    systemNavigationBarColor: navBarColor,
                    systemNavigationBarDividerColor: Colors.transparent,
                    systemNavigationBarIconBrightness: isDark
                        ? Brightness.light
                        : Brightness.dark,
                    systemNavigationBarContrastEnforced: false,
                    systemStatusBarContrastEnforced: false,
                  );
                  SystemChrome.setSystemUIOverlayStyle(_cachedOverlayStyle!);
                }

                // 仅在开关变化时调用平台通道，避免键盘 Insets 逐帧变化时每帧调用。
                if (_lastHideNavigationBar != sel.hideNavBar) {
                  _lastHideNavigationBar = sel.hideNavBar;
                  if (sel.hideNavBar) {
                    SystemChrome.setEnabledSystemUIMode(
                      SystemUiMode.manual,
                      overlays: [SystemUiOverlay.top],
                    );
                  } else {
                    SystemChrome.setEnabledSystemUIMode(
                      SystemUiMode.manual,
                      overlays: SystemUiOverlay.values,
                    );
                  }
                }

                final disableLeftBack = sel.disableLeftBack;
                // 按aspect取值：整取 MediaQuery.of 会订阅整份 MediaQueryData，
                // 键盘 Insets 动画期间这个 builder 每帧重跑一遍（虽然 child 是同一
                // 实例、Navigator 不会跟着重建，但没必要付这笔钱）。
                final size = MediaQuery.sizeOf(context);
                final devicePixelRatio = MediaQuery.devicePixelRatioOf(context);
                // 手势排他区域仅在开关或屏幕尺寸变化时改变，键盘 Insets 动画期间完全不变；
                // 仅在其变化时调度平台通道调用，避免每帧 setSystemGestureExclusionRects。
                final gestureKey =
                    '$disableLeftBack|${size.height}|$devicePixelRatio';
                if (_lastGestureKey != gestureKey) {
                  _lastGestureKey = gestureKey;
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    _updateSystemGestureExclusion(
                      disableLeftBack,
                      40.0,
                      size.height,
                      devicePixelRatio,
                    );
                  });
                }

                return AnnotatedRegion<SystemUiOverlayStyle>(
                  value: _cachedOverlayStyle!,
                  // ⚠️ 全局放宽手势 slop（2026-11-28 第十一轮）。
                  //
                  // `LongPressGestureRecognizer` 的 `preAcceptSlopTolerance`
                  // 取自 `MediaQuery.gestureSettings`，**长按死线到达前手指
                  // 累计移动超过它就直接 reject ⇒ 长按永不触发**。
                  // 平台在 Android 上通常只给 8 逻辑像素（比 Flutter 兜底的
                  // 18px 还小），低端机上「按住」几乎不可能纹丝不动 ⇒
                  // **所有支持长按的按钮长按全灭**，而普通点击正常
                  // （点击不靠定时器，抬起即触发）。
                  //
                  // 详见 [GestureSlopScope] 的注释。放在 `MaterialApp.builder`
                  // 里是因为 `MediaQuery.fromView` 建在 `View` 层（高于整棵
                  // App 树），只有在这里才能覆盖全 App。
                  child: GestureSlopScope(child: child!),
                );
              },
              // ⚠️ 首页**不能**在处理外部分享时被换成别的页面：HomeScreen 一旦
              // 卸载，它持有的切 tab / 定位通道就没了，分享处理完也回不到该去的
              // 页面（历史 bug：分享进来只停在分类页）。分享统一走
              // ShareIntentGate，由挂载后的 HomeScreen 自己消费。
              home:
                  // 隐私协议拦截页（build 树内全屏，非 dialog——原因见
                  // PrivacyGateScreen 文档）：同意后才放行后续所有 home 分支。
                  // ⚠️ 首次安装（[_isFirstLaunch]）先显示语言选择器（dialog 叠在
                  // 空白页上），选完语言 setState 重建后才轮到协议页 —— 协议
                  // 文案必须按用户所选语言渲染。
                  (!_isFirstLaunch && !_privacyAccepted
                  ? PrivacyGateScreen(onAccepted: _onPrivacyAccepted)
                  : (!_pickerInfoChecked ||
                            _hasPermission == null ||
                            !_appLockChecked
                        ? const Scaffold()
                        : (_hasPermission == true
                              ? (_appLockEnabled && !_appUnlocked
                                    ? RemoteGuardScreen(
                                        mode: RemoteGuardMode.appLock,
                                        onUnlocked: _onAppUnlocked,
                                      )
                                    : (_pickerInfo.isPicker
                                          ? _SystemFilePickerHost(
                                              key: ValueKey(
                                                'picker-session-$_pickerSession',
                                              ),
                                              info: _pickerInfo,
                                            )
                                          : HomeScreen(
                                              toggleTheme: _toggleTheme,
                                              themeMode: _themeMode,
                                            )))
                              : _StoragePermissionShield(
                                  onRequestPermission:
                                      _requestStoragePermission,
                                  onOpenSettings:
                                      _openManageExternalStorageSettings,
                                  isPermanentlyDenied: _isPermanentlyDenied,
                                  isMediaOnly: _isMediaOnlyPermission,
                                )))),
            );
          },
        );
      },
    );
  }
}

/// 系统文件选择器宿主页：被第三方 App 调起选文件时，直接打开 ZenFile **自己的**
/// 文件浏览器（InternalFilePickerScreen），用户选完后把结果回传给调起方，
/// 原生侧随即 setResult 并 finish 本页。
///
/// 这样用户在 QQ / 微信等 App 里选文件时用的是 ZenFile 的完整浏览体验，
/// 而不是系统选择器里由 DocumentsUI 渲染的简陋「ZenFile Storage」列表。
class _SystemFilePickerHost extends StatefulWidget {
  final SystemFilePickerInfo info;

  const _SystemFilePickerHost({super.key, required this.info});

  @override
  State<_SystemFilePickerHost> createState() => _SystemFilePickerHostState();
}

class _SystemFilePickerHostState extends State<_SystemFilePickerHost> {
  bool _opened = false;

  @override
  void initState() {
    super.initState();
    // 等首页第一帧绘制完再推选择页，避免在 build 过程中操作 Navigator。
    WidgetsBinding.instance.addPostFrameCallback((_) => _openPicker());
  }

  Future<void> _openPicker() async {
    if (_opened) return;
    _opened = true;
    final provider = context.read<FileManagerProvider>();
    // 选择器宿主不走首页那条初始化链路（provider.init() 在 DirectoryScreen 里才调用），
    // 此时 storageVolumes 只有构造时塞的默认「内部存储」一条 ⇒ 右上角驱动选择器里
    // 看不到 SD 卡/U 盘。这里主动刷一次真实卷列表（失败不致命，选择器有兜底路径）。
    try {
      await provider.refreshStorageVolumes();
    } catch (e) {
      debugPrint('[file_picker] refreshStorageVolumes failed: $e');
    }
    if (!mounted) return;
    final picked = await InternalFilePickerScreen.show(
      context,
      rootPath: provider.rootPath,
      pickDirectory: false,
    );
    if (!mounted) return;
    if (picked == null || picked.isEmpty) {
      await SystemFilePickerService.cancelPick();
      return;
    }
    // 调起方未允许多选时只回传第一个。
    final paths = widget.info.allowMultiple ? picked : picked.take(1).toList();
    // 成功与否原生侧都会结束本页（成功回传 URI，失败按「取消」处理）。
    await SystemFilePickerService.finishPick(paths);
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}

class _StoragePermissionShield extends StatelessWidget {
  final VoidCallback onRequestPermission;
  final VoidCallback onOpenSettings;
  final bool isPermanentlyDenied;
  final bool isMediaOnly;

  const _StoragePermissionShield({
    required this.onRequestPermission,
    required this.onOpenSettings,
    required this.isPermanentlyDenied,
    this.isMediaOnly = false,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32.0),
            child: SingleChildScrollView(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    isMediaOnly ? Broken.document_sketch : Broken.folder_cross,
                    size: 72,
                    color: isMediaOnly
                        ? Theme.of(
                            context,
                          ).colorScheme.primary.withValues(alpha: 0.8)
                        : Theme.of(
                            context,
                          ).colorScheme.error.withValues(alpha: 0.8),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    isMediaOnly
                        ? L10n.of(context).msg_media_only_permission_title
                        : L10n.of(context).msga1b2c3d6,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    isMediaOnly
                        ? L10n.of(context).msg_media_only_permission_desc
                        : (isPermanentlyDenied
                              ? L10n.of(context).ui_open_settings_desc
                              : L10n.of(context).zenfile),
                    textAlign: TextAlign.center,
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(color: Colors.grey),
                  ),
                  const SizedBox(height: 32),
                  if (isPermanentlyDenied || isMediaOnly) ...[
                    FilledButton.icon(
                      // media-only 时点击「确定」先尝试重新 request + 真实目录探测放行，
                      // 避免 MIUI 等 ROM 把传统存储权限与所有文件权限合并管理时
                      // 跳转设置页出现循环授权、无法进入应用的问题。
                      onPressed: isMediaOnly
                          ? onRequestPermission
                          : onOpenSettings,
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 32,
                          vertical: 16,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      icon: const Icon(Broken.shield_tick),
                      label: Text(
                        L10n.of(context).msg_grant_full_storage_permission,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ] else ...[
                    FilledButton.icon(
                      onPressed: onRequestPermission,
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 32,
                          vertical: 16,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      icon: const Icon(Broken.shield_tick),
                      label: Text(
                        L10n.of(context).msga1b2c3d7,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextButton.icon(
                      onPressed: onOpenSettings,
                      icon: const Icon(Broken.setting, size: 18),
                      label: Text(L10n.of(context).ui_open_settings),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 自动清理缓存的定时器（顶层变量）
Timer? _autoCleanTimer;

/// 启动自动清理缓存的定时器
void startAutoCleanTimer() {
  _autoCleanTimer?.cancel();
  final autoCleanMinutes = PreferencesService.getRemoteCacheAutoCleanMinutes();
  if (autoCleanMinutes <= 0) return; // 未启用自动清理

  // 立即执行一次清理
  _autoCleanRemoteCache();

  // 启动定时器，按设定间隔周期性清理
  _autoCleanTimer = Timer.periodic(
    Duration(minutes: autoCleanMinutes),
    (_) => _autoCleanRemoteCache(),
  );
}

/// 内部启动函数（权限通过后调用）
void _startAutoCleanTimer() => startAutoCleanTimer();

/// 取消自动清理定时器
void _cancelAutoCleanTimer() {
  _autoCleanTimer?.cancel();
  _autoCleanTimer = null;
}

/// 自动清理缓存（在 isolate 中执行，避免阻塞主线程）。
///
/// 行为：清空 [CacheCleanService.basePath] 下**除诊断数据与用户数据外**的内容
/// —— 保留清单见 [CacheCleanService.preservedNames]（`Backups` / `crash` /
/// `Receive` / `webdav_debug.log`）。同时清空应用私有 cache 目录（远程缩略图 /
/// zip 缩略图 / 临时下载文件），与公共存储清理一并触发。
///
/// ⚠️ 曾经的实现是「除 `Backups` 外全删」，把崩溃报告目录与诊断日志一起删了，
/// 直接造成「崩溃后拿不到报告 + 每次启动都重复提示异常退出」的事故（2026-09-25，
/// 详见 [CacheCleanService] 的类注释）。清理范围**只允许**在
/// [CacheCleanService.preservedNames] 里维护，不要再在这里写第二份判断。
///
/// 间隔（默认 0 = 不自动清理）只控制「多久触发一次全量清理」，触发后一律整目录
/// 清空（而非按 mtime 筛选），因此与间隔设定无关、必然生效。
void _autoCleanRemoteCache() async {
  try {
    final autoCleanMinutes =
        PreferencesService.getRemoteCacheAutoCleanMinutes();
    if (autoCleanMinutes <= 0) return; // 未启用自动清理（「不自动清理」选项）

    final baseDir = Directory(CacheCleanService.basePath);
    if (!baseDir.existsSync()) return;

    // 取应用私有 cache 路径（远程缩略图 / 临时下载都在这里）。
    // 失败时降级为只清公共存储，不影响主流程。
    String? appCachePath;
    try {
      final appCacheDir = await getApplicationCacheDirectory();
      appCachePath = appCacheDir.path;
    } catch (_) {}

    // 清理交给唯一实现；只传 String 进 isolate，避免跨 isolate 序列化失败
    // （历史上在闭包里捕获 Directory 导致清理静默失败）。
    // 结果落一行诊断日志：这次到底删了多少条，事后只有这里有据可查 ——
    // 2026-09-25 的「报告凭空消失」正是因为清理**一声不响**地删掉了 crash/。
    unawaited(
      CacheCleanService.wipe(appCachePath: appCachePath).then(
        (n) => WebdavDebugLog.log('[cache] auto clean removed=$n entries'),
      ),
    );

    // 记录本次清理时间
    PreferencesService.saveRemoteCacheLastCleanTime(
      DateTime.now().millisecondsSinceEpoch,
    );
  } catch (e) {
    debugPrint('自动清理缓存失败: $e');
  }
}
