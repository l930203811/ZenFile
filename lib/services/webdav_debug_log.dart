import 'dart:async';
import 'dart:io';

/// WebDAV / 远程流式播放诊断日志。
///
/// 直接追加写到 `/storage/emulated/0/ZenFile/webdav_debug.log`，用于无法使用
/// USB / adb（如云电脑环境）时，用任意文件管理器即可取出日志。
///
/// 设计约束：
/// * 绝不能因写日志而影响主流程 —— 所有异常一律吞掉；
/// * release 包同样输出（不依赖 debugPrint / adb）；
/// * 文件超过 [_maxBytes] 自动清空重写，避免长期增长占满存储；
/// * 自动脱敏 URL 中的 `user:pass@` 凭据，避免日志泄露密码。
class WebdavDebugLog {
  WebdavDebugLog._();

  /// 日志文件路径（与 App 既有的 /storage/emulated/0/ZenFile 目录一致）。
  static const String filePath = '/storage/emulated/0/ZenFile/webdav_debug.log';

  /// 超过此大小（2MB）则清空重写。
  static const int _maxBytes = 2 * 1024 * 1024;

  /// 总开关。排查完毕可在发布前置 false（保留代码便于下次排查）。
  ///
  /// 排查远程加密（cryptremote）播放问题期间曾临时打开，问题已解决并改回 false。
  /// 2026-09-15 起复用为**通用诊断日志**：Android/{data,obb} 受限目录的
  /// 新建/写入失败（root_shizuku_service）也会经此落盘，便于无 adb 环境下
  /// 直接取出 shell 命令与 stderr。排查结束后务必改回 false 再发版。
  /// 2026-09-15 视频黑屏诊断期间临时开启：用于采集黑屏机型播放器错误与
  /// 自动回退判定记录；黑屏问题定位并解决后务必改回 false。
  /// 2026-09-16 远程 SMB/FTP/SFTP 播放卡顿三次修复（顺序流式→Range 反代块缓存
  /// →0 字节响应修复）期间开启，用户实测已解决，现改回 false。
  /// 2026-09-23 RootlessJamesDSP「不兼容」排查期间**重新开启**：需要采集
  /// 「实际生效的 mpv 音频输出（AO）」等运行期证据（见
  /// `MpvAudioOutputService`）。⚠️ **发版前必须改回 false**。
  /// 2026-09-23 v2.1.6 发版：已改回 false。
  /// 2026-09-27「音频和视频都开启后台播放后，播放视频会崩溃闪退」排查期间**再次
  /// 开启**：10 份崩溃报告全是 `CRASH_NATIVE` 且系统不提供 trace（无 adb），只能靠
  /// `ZenFileAudioHandler` 在 attach / 退役 / detach 各关键动作落盘的 `[bg]` 序列，
  /// 判断崩溃前**最后执行到哪一步**。⚠️ **发版前必须改回 false**。
  /// 2026-09-28 v3.2.0 发版：已改回 false。
  /// 🔴 **血的教训（务必看完再动这个开关）**：本开关不只是「要不要往 SD 卡写日志」，
  /// 它**曾**同时决定 `MpvAudioOutputService` 的 AO 延迟回读诊断是否运行
  /// （2026-09-28 已解耦到 [aoDiagnostics]）；该诊断走
  /// **裸原生 `getProperty`**，且有「8s 兜底 + 内层 3s」的最长 **11 秒窗口**；player
  /// 一旦在此期间被销毁就是 use-after-free（`CRASH_NATIVE` 且无栈，`try/catch` 抓不住）。
  /// ⇒ **（解耦前）开着它发布出去的每个包，都自带「播放中偶发闪退」的悬垂窗口**，
  /// 而它的存在感又极低（只在本文件的 webdav_debug.log 里留痕）。
  /// ⇒ 任何情况下：**发版前必须回到 false，且要 grep 复核，
  ///   不要相信 WORKLOG / memory 里「应该已经关了」的文字描述。**
  /// ⚠️⚠️ **2026-09-28 起临时置 true**：视频后台播放「反复进出播放页崩溃」的
  /// 取证构建。取完日志（`/storage/emulated/0/ZenFile/webdav_debug.log` 与
  /// `.prev` **一起**取）**必须改回 false 再发版**，并 grep 复核 ——
  /// 不要相信 WORKLOG / memory 里「应该已经关了」的文字描述。
  /// 2026-09-28 晚：真机复测 `7204ac6`（接管退役）后**用户确认不再崩溃** ⇒
  /// 取证结束，**已改回 false**。
  ///
  /// 与 AO 诊断**已解耦**（见 [aoDiagnostics]）：打开本开关不再顺手装上那条
  /// 11 秒的裸原生悬垂窗口，所以取证包不会再自带崩因、不会把取证引向错误结论。
  /// 2026-09-30 网盘取证期间曾临时置 true 采集 `[netdisk:*]` 序列；
  /// **发版前已按红线改回 false**（今后每次取证结束都要改回并 grep 复核）。
  /// 2026-10-29 音频频谱（Visualizer FFT）排查期间曾临时置 true；
  /// **取证结束已按红线改回 false**。
  /// 与 [aoDiagnostics] 已解耦 ⇒ 打开它也不会带上那条 11 秒的裸原生悬垂窗口。
  /// ⚠️⚠️ **2026-10-29 20:10 曾临时置 true**：频谱可视化改「波形采集 +
  /// Dart 自算 FFT」链路的取证构建（采集波形 min/max/avg 与解码后 bins 采样）。
  /// **2026-10-29 发版前已改回 false 并 grep 复核。**
  ///
  /// **2026-10-30 二轮取证结论**：链路全程正常——「部分机型无频谱」最终查明
  /// 是**该设备媒体音量为 0**（静音 ⇒ 波形数据恒 128 ⇒ 解码后全零 ⇒ 频谱区
  /// 空白）。非代码缺陷，无需修复。**已按红线改回 false 并 grep 复核。**
  static bool enabled = false; // 2026-10-30 频谱二轮取证完毕（根因=设备静音），按红线改回

  /// AO（音频输出）延迟回读诊断的**独立开关**，默认关闭。
  ///
  /// ## 为什么必须与 [enabled] 拆开（2026-09-28 血的教训）
  ///
  /// `MpvAudioOutputService.schedulePlaybackDiagnostics` 会挂
  /// 「8s 兜底 + 内层 3s」最长 **11 秒**的延迟回读窗口，且走**裸原生 `getProperty`**；
  /// player 一旦在此期间被销毁就是 use-after-free（`CRASH_NATIVE`、系统不给 trace、
  /// `try/catch` 抓不住 native 段错误）。
  /// 原先两者**共用 `enabled` 一个开关** ⇒ 为了抓崩溃而打开文件日志，会顺手把这条
  /// 悬垂窗口也装上 ⇒ 诊断包自带「播放中偶发闪退」的崩因，取证时极易得出
  /// 「上一轮修复无效」的错误结论。
  /// ⇒ 抓崩溃只开 [enabled]；查 AO 才额外把本开关置 true（两者都开才真正订阅）。
  static bool aoDiagnostics = false;

  /// 待落盘的日志行（内存缓冲）。
  ///
  /// ## 为什么必须缓冲而不是直接写文件（2026-11-28 关键修复）
  ///
  /// 旧实现是 `file.writeAsStringSync(line, mode: FileMode.append, flush: true)` ——
  /// **同步 + flush**，写的是 `/storage/emulated/0/...`，在 Android 上是 **FUSE**
  /// 挂载（sdcardfs/fuse）。FUSE 的一次「写 + fsync」要走用户态守护进程，
  /// 在存储繁忙时（**而存储恰恰是繁忙的：ZenFile 正在扫描整棵目录树**）
  /// 单次写入可以耗时数百毫秒甚至数秒。
  ///
  /// 而这段同步写发生在 **UI isolate** 上 ⇒ 每次记一行日志都会**把界面卡住**。
  /// 真机日志里那条「主线程阻塞 1724ms」的时间点，恰好就在探针写
  /// 「探针启动 v3」这行日志之后 —— 探针**自己制造了它要测量的卡顿**。
  ///
  /// 现在改成：写日志只往内存队列里塞一行（纳秒级），真正的落盘由
  /// [flush] 用**全异步**的文件 API 完成（`await file.writeAsString`）。
  /// 异步写由 IO 线程执行，UI isolate 只是 await ⇒ **不再阻塞界面**，
  /// 同时保留 `flush: true` 的落盘持久性（崩溃现场不丢）。
  static final List<String> _pending = <String>[];

  /// 落盘节流计时器：把高频日志攒成批，避免每行一次 open/close。
  static Timer? _flushTimer;

  /// 是否正在落盘（防止并发写同一个文件）。
  static bool _flushing = false;

  /// 写入一行日志（**异步落盘**，见 [_pending] 的说明）。
  static void log(String msg) {
    if (!enabled) return;
    _write(msg);
  }
  /// logAlways（无条件落盘通道）的**总闸**，默认关闭。
  ///
  /// ## 背景（2026-12-17）
  ///
  /// 此前 SMB「卡 99%」与输入/卡顿排查期间埋设了大批 logAlways 取证点
  /// （[touch]/[tap]/[mem]/[nav]/[stall]/[慢操作]/[smb] 等 50+ 处），问题
  /// 全部闭环后这些常驻落盘成了纯噪音（webdav_debug.log 被高频触摸/点击
  /// 日志灌满，还占用 FUSE 写入 I/O）。在 logAlways 入口统一加闸：
  /// **一处关闭、全部静默**，需要再取证时把本开关置 true 重装即可，
  /// 无需逐个恢复 50+ 个调用点。
  /// 副作用：issue #55 的共享枚举失败取证也随之静默（同样受本闸控制）。
  static bool logAlwaysEnabled = false;

  /// 写入一行**不受 [enabled] 控制**的日志，只用于「低频、必现、用户无 adb」
  /// 的失败现场。
  ///
  /// ## 为什么需要这个口子（2026-11-04，issue #55）
  ///
  /// [enabled] 是发版红线（默认 false），但「SMB 连上了却看不到共享」这类
  /// 问题的现场只有失败那一刻才有：用户不可能为一个 Bug 长期开着全量日志。
  /// 于是这里只对**枚举失败**开放 `logAlways`：一台机器只会在进根目录且
  /// 枚举不到共享时写一小段（含 host/用户名/各级状态码），正常使用零写入，
  /// 也不含密码。配合「反馈可附带运行时日志」，这类问题以后不必再问用户
  /// 「有没有日志」。
  ///
  /// ⚠️ 新增调用点前请确认：**低频 + 必现 + 不含敏感串**，三者缺一不可。
  /// ⚠️ 受 [logAlwaysEnabled] 总闸控制（2026-12-17 起默认 false）。
  static void logAlways(String msg) {
    if (!logAlwaysEnabled) return;
    _write(msg);
  }

  static void _write(String msg) {
    try {
      final ts = DateTime.now().toIso8601String();
      _pending.add('[$ts] $msg\n');
      _scheduleFlush();
    } catch (_) {
      // 日志绝不能影响主流程
    }
  }

  /// 安排一次落盘（300ms 内合并写）。
  ///
  /// 用 `Timer` 而不是 `scheduleMicrotask`：微任务队列会被 UI isolate 上
  /// 其它微任务（目录遍历等）无限推迟，反而让日志迟迟不落盘。
  static void _scheduleFlush() {
    _flushTimer ??= Timer(const Duration(milliseconds: 300), () {
      _flushTimer = null;
      // ignore: unawaited_futures
      flush();
    });
  }

  /// 把缓冲区的日志**异步**写到文件。
  ///
  /// 全程使用异步文件 API（`await`），IO 在 IO 线程完成，UI isolate 不阻塞。
  /// 调用方无需 await（内部自带并发保护）。
  static Future<void> flush() async {
    if (_flushing) return;
    if (_pending.isEmpty) return;
    _flushing = true;
    final lines = _pending.join();
    _pending.clear();
    try {
      final file = File(filePath);
      final parent = file.parent;
      if (!await parent.exists()) {
        await parent.create(recursive: true);
      }
      // 超过上限则清空重写（异步 length()，不做同步 stat）。
      final len = await file.length();
      if (len > _maxBytes) {
        await file.writeAsString('', mode: FileMode.write, flush: true);
      }
      await file.writeAsString(lines, mode: FileMode.append, flush: true);
    } catch (_) {
      // 日志绝不能影响主流程
    } finally {
      _flushing = false;
      // 落盘期间又攒了新的行 → 再排一次。
      if (_pending.isNotEmpty) _scheduleFlush();
    }
  }

  /// **同步**落盘（仅用于「必须马上进文件」的关键现场，如崩溃前）。
  ///
  /// 绝大多数日志走 [flush] 即可；只有在进程即将被系统杀死、来不及等
  /// 300ms 节流窗口时才用本方法（例如切后台时主动落盘）。
  static void flushSync() {
    try {
      _flushTimer?.cancel();
      _flushTimer = null;
      if (_pending.isEmpty) return;
      final file = File(filePath);
      if (!file.parent.existsSync()) {
        file.parent.createSync(recursive: true);
      }
      if (file.existsSync() && file.lengthSync() > _maxBytes) {
        file.writeAsStringSync('', mode: FileMode.write, flush: true);
      }
      final text = _pending.join();
      _pending.clear();
      file.writeAsStringSync(text, mode: FileMode.append, flush: true);
    } catch (_) {
      // 日志绝不能影响主流程
    }
  }

  /// 启动时把**上一次运行**的日志另存为 `webdav_debug.log.prev`。
  ///
  /// ## 为什么必须保全现场
  ///
  /// 本项目要定位的崩溃是 **native 段错误**（`CRASH_NATIVE`），进程当场死掉，
  /// 系统不给 trace —— 此时**日志的最后一行就是崩溃前最后执行的语句**，是
  /// 无 adb 环境下唯一能回答「崩在哪一步」的依据。
  ///
  /// 但崩溃后用户必然会**重新打开应用**看结果，而 `[boot]` 序列会立刻往同一个
  /// 文件继续追加，把真正的现场越埋越深（2026-09-27 真机里就出现过「日志里只剩
  /// 一次 boot、`[bg]` 一行都没有」的情况，导致这一轮只能靠推理定位）。
  /// 于是每次启动先把现有内容**复制**一份到 `.prev`：
  /// * `.log` 保持连续（不丢历史，也不会让文件管理器看不到主日志）；
  /// * `.prev` 恒为「**本次启动之前**那一段」，即崩溃现场。
  ///
  /// 只保留一代（每次都覆盖）。取日志时请把 `webdav_debug.log` 与
  /// `webdav_debug.log.prev` **一起**取走。
  static void snapshotPrevious() {
    if (!enabled) return;
    try {
      // 先把缓冲区落盘，保证 .prev 里包含「本次启动之前」的最后几行。
      flushSync();
      final file = File(filePath);
      if (!file.existsSync() || file.lengthSync() == 0) return;
      final prev = File('$filePath.prev');
      if (prev.existsSync()) {
        prev.deleteSync();
      }
      file.copySync(prev.path);
    } catch (_) {
      // 日志绝不能影响主流程
    }
  }

  /// 清空日志（每次开始新的排查时可调用）。
  static void clear() {
    try {
      _flushTimer?.cancel();
      _flushTimer = null;
      _pending.clear();
      final file = File(filePath);
      if (file.parent.existsSync()) {
        file.writeAsStringSync('', mode: FileMode.write, flush: true);
      }
    } catch (_) {}
  }

  /// 脱敏：把 `scheme://user:pass@host` 中的凭据替换为 `***:***`。
  static String mask(String text) {
    try {
      return text.replaceAllMapped(
        RegExp(r'(https?://)([^/@\s]+):([^/@\s]+)@'),
        (m) => '${m.group(1)}***:***@',
      );
    } catch (_) {
      return text;
    }
  }
}
