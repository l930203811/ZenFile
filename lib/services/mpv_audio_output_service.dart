import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/services.dart';
import 'package:media_kit/media_kit.dart';

import 'webdav_debug_log.dart';

/// mpv 属性写入（与 `NativePlayer.setProperty` 同签名）。
typedef MpvPropertySetter = Future<void> Function(String key, String value);

/// mpv 属性读取（与 `NativePlayer.getProperty` 同签名）。
typedef MpvPropertyGetter = Future<String> Function(String key);

/// mpv 音频输出（AO）兼容模式。
///
/// ## 背景（2026-09 复核 RootlessJamesDSP 判「不兼容」时逐条查实）
///
/// 旧实现只有一个布尔开关，语义是「启用 OpenSL ES 输出流」，前提假设是
/// **mpv 默认走 AudioTrack、开开关才切 OpenSL ES**。该前提是**错的**：
///
/// * media_kit（`NativePlayer` 初始化，real.dart）在 Android **真机**上默认
///   就把 `ao` 写成**单值** `opensles`：
///   `if (isPhysicalDevice || APILevel > 25) 'ao': 'opensles'`。
///   ⇒ 旧开关**开与不开，实际生效的 AO 完全相同**，只是开启后多了一个
///   `audiotrack` 兜底候选。开关名不副实，也解释不了 RJ 的行为。
/// * RJ（rootless）的判定机制（源码 `RootlessSessionDatabase.createSession`）：
///   它为 `dumpsys media.audio_flinger` 里发现的每个 session 挂一个**静音
///   AudioEffect**（`DynamicsProcessing`，失败退到隐藏的 `Volume` 效果），
///   **挂不上就调 `onAppProblemDetected(uid)` → 弹「不兼容」+ `stopSelf()`**，
///   正是用户截图那一幕。RJ 官方文档把这一类失败归因为
///   「HW-accelerated audio playback (**fast tracks**)」。
/// * 两条链路在 mpv 源码里的差异：
///   - `ao_audiotrack`：**不**请求低延迟（无 `PERFORMANCE_MODE_LOW_LATENCY`、
///     无 `FLAG_LOW_LATENCY`），缓冲固定 `getMinBufferSize*2` 再 clamp 到
///     75~150ms，AudioAttributes = `USAGE_MEDIA`(+`CONTENT_TYPE_MUSIC/MOVIE`)
///     ⇒ 普通混音轨道，**理论上可挂音效**（RJ 能接管）；
///   - `ao_opensles`：交给 libOpenSLES 自建 AudioTrack，是否落 fast 由系统
///     决定 —— 这正是 RJ 举「某些 Unity 游戏」为例的那一类。
///
/// ⇒ 真正**从没被验证过**的组合是「把 `audiotrack` 放到链路**最前面**」：
/// media_kit 默认是 opensles 单值，我们此前也只是把 opensles 放在前面。
///
/// ## 2026-09-23 真机逐档位实测（定稿结论）
///
/// | 档位 | 真机 `current-ao` | 会话号被采用 | 音效软件（RJ） |
/// |---|---|---|---|
/// | `audiotrack` 优先（[MpvAoMode.auto] / [MpvAoMode.audioTrack16]） | `audiotrack` | ✅ | ✅ 接管成功、音效可听 |
/// | `opensles` 优先（[MpvAoMode.openSlEs]） | `opensles` | ❌ 被 mpv 丢弃 | ❌ 仍弹「不兼容」 |
///
/// 关键机理：`ao_opensles` **不认识** `audiotrack-session-id`，它自建的 AudioTrack
/// 由系统另分配会话号 ⇒ 我们**无从广播**「本应用在哪个会话上出声」
/// （日志实证 `skip OPEN：current-ao="opensles"`）⇒ 效果软件只能去猜、猜不到就判
/// 「不受支持」。这是协议层面的死结，不是参数问题：
/// **opensles 档位无法与音效类应用共存**。
/// ⇒ 默认档位绝不能落在 opensles 上，见 [MpvAoMode.auto]。
///
/// ## 设计约束
///
/// * 所有原生调用失败一律吞掉并只记日志 —— **绝不能因为诊断让音频播不出来**；
/// * 诊断只在 [WebdavDebugLog.aoDiagnostics] 打开时才产生（订阅都省掉，零运行时开销）；
/// * [configureBeforeOpen] **必须**在 `player.open()` 之前调用：mpv 只在初始化
///   AO 时读这些选项，播放开始后再设已经晚了一个 AudioTrack。
enum MpvAoMode {
  /// **推荐默认档位**：`audiotrack` 优先（失败回退 `opensles`）+ 固定音频会话号
  /// + 广播「音频效果控制会话」。
  ///
  /// ⚠️ 本档位**曾经**的语义是「完全不覆盖 `ao`，沿用 media_kit 默认」，而
  /// media_kit 在 Android 真机上的默认值是**单值 `opensles`** —— 那等于把默认
  /// 用户直接送进「音效软件判不兼容」的坑里（真机日志 `current-ao="opensles"`
  /// + `skip OPEN`）。「什么都不做」在本项目里**不是安全默认**，它的两个后果
  /// 都已实测：会话号由系统分配 ⇒ 无从广播；单值候选链建不起来 ⇒ 不回退、直接静音。
  ///
  /// 现在它等价于原 `AudioTrack` 档位（v2.1.5 的独立 `audiotrack` 档位已合并进来，
  /// 见 [fromKey]）。选它的理由：`ao_audiotrack` 不请求低延迟、走 75~150ms 普通
  /// 缓冲、USAGE_MEDIA，是**唯一**能被免 Root 音效软件接管的链路。
  auto('auto'),

  /// 同 [auto]，但把送进 AudioTrack 的采样格式从 float32 换成 16-bit PCM
  /// （`audiotrack-pcm-float=no`）—— 用于排除个别设备 float 输出异常的情况。
  ///
  /// ⚠️ **实现方式必须是独立属性**，绝不能写成 `--ao=audiotrack:pcm-float=no`：
  /// mpv 自 **0.23.0** 起移除了 `--vo/--ao` 的「驱动:子选项」语法
  /// （`options/m_option.c` `m_obj_parse_sub_config()` 原话：
  /// *"Sub-options for --vo and --ao were removed from mpv in release 0.23.0."*，
  /// 命中即 `return M_OPT_INVALID`）—— 所以那种写法会让**整条 `ao` 被拒绝**，
  /// 而 media_kit 会**静默吞掉**这次写失败（不抛异常）。
  /// 真机症状：档位存下了、日志也打了，但 `requested-ao` 回读到的还是旧值，
  /// 完全没生效（2026-09-23 日志 `mode=audiotrack16 requested-ao="opensles"`
  /// 正是此症；见 [extraOptions] 与 [applyAudioOutputConfig] 的写后回读校验）。
  ///
  /// 注：经核对 `ao_audiotrack.c`，其缓冲窗口按 `bps * channels` 换算后 clamp 到
  /// 75~150ms，16-bit 与 float32 **帧数一致**，故本档位与 [auto] 在
  /// 「是否为低延迟/fast 轨道」上没有差别，只影响送进 AudioTrack 的位深。
  audioTrack16('audiotrack16'),

  /// `opensles` 优先，audiotrack 兜底（= 旧「OpenSL ES 输出流」开关的语义）。
  ///
  /// ⚠️ **本档位无法与音效类应用共存**（真机实测，2026-09-23）：`ao_opensles`
  /// 自建 AudioTrack 且不认识 `audiotrack-session-id` ⇒ 会话号由系统分配 ⇒
  /// 我们无从广播 OPEN ⇒ RootlessJamesDSP 之类仍会弹「不兼容」。
  /// 保留它只为「个别设备上 audiotrack 建不起来」这一种兜底场景（此时链路会
  /// 自动回退到 audiotrack 并正常广播），**不要**把它当推荐档位。
  openSlEs('opensles');

  const MpvAoMode(this.key);

  /// 持久化用的稳定键（**不要改**，改了会丢用户设置）。
  final String key;

  /// 面向用户的技术标签。`OpenSL ES` / `AudioTrack` 是产品/技术名，
  /// 各语言均不译，因此这一行**刻意不进 l10n**。
  ///
  /// `Auto` 后面标出实际驱动（`audiotrack` 优先）—— 否则用户无法从档位名看出
  /// 「Auto 到底走的是哪条链路」，而那正是本 bug 的现场（名字叫 Auto，
  /// 实际走 opensles，于是音效软件判我们不兼容）。
  String get label => switch (this) {
        MpvAoMode.auto => 'Auto (AudioTrack)',
        MpvAoMode.audioTrack16 => 'AudioTrack 16-bit',
        MpvAoMode.openSlEs => 'OpenSL ES',
      };

  /// 写入 mpv 的 `ao` 候选链。
  ///
  /// ⚠️ 每条链都**必须**保留第二个候选：`--ao` 是候选列表（前一个建不起来才
  /// 试下一个），写单值等于把另一个从候选里整个删掉 —— 建不起来时 mpv
  /// **不回退、直接静音**，而「静音」与「开关没生效」在体感上无法区分，
  /// 正是这个 bug 长期定位不到的原因。
  ///
  /// ⚠️ 本属性**非空**：没有任何档位允许「不写 `ao`」—— 不写就沿用 media_kit
  /// 真机默认的**单值 `opensles`**，那是上面两个坑的合集（见 [auto] 的注释）。
  String get aoChain => switch (this) {
        MpvAoMode.auto => 'audiotrack,opensles',
        // ⚠️ 这里**只放驱动名**：`--ao=驱动:子选项=值` 语法自 mpv 0.23.0 起已移除，
        // 带 `:` 会让整条 ao 被拒（静默失败）。子选项走 [extraOptions]。
        MpvAoMode.audioTrack16 => 'audiotrack,opensles',
        MpvAoMode.openSlEs => 'opensles,audiotrack',
      };

  /// 档位需要的**附加 AO 选项**，以 mpv 全局选项 `<prefix>-<option>` 形式写入
  /// （`ao_audiotrack` 的 `options_prefix = "audiotrack"`）。
  ///
  /// 为什么不能用 `--ao=audiotrack:pcm-float=no`：见 [audioTrack16] 的注释。
  /// 这些键同样要经 `setProperty` + **写后回读**校验，否则「写了但没生效」
  /// 会毫无痕迹（media_kit 吞异常的坑）。
  ///
  /// ⚠️ [auto] **显式写 `yes`**（= mpv 默认值）而不是「不写」：mpv 的选项在
  /// **同一实例内是残留的**，从 [audioTrack16] 切回 [auto] 若什么都不写，
  /// 位深会静默留在 16-bit（「切了档位行为却不变」正是本项目反复踩的坑）。
  /// [openSlEs] 不写：它走 opensles 驱动，该选项只对 `ao_audiotrack` 有意义。
  List<MapEntry<String, String>> get extraOptions => switch (this) {
        MpvAoMode.auto => const [
            MapEntry<String, String>('audiotrack-pcm-float', 'yes'),
          ],
        MpvAoMode.audioTrack16 => const [
            MapEntry<String, String>('audiotrack-pcm-float', 'no'),
          ],
        MpvAoMode.openSlEs => const <MapEntry<String, String>>[],
      };

  /// 该档位是否需要固定音频会话号（`audiotrack-session-id` 只有 `ao_audiotrack`
  /// 认识；`ao_opensles` 会把它丢在一边）。
  ///
  /// 判据是**候选链里有没有 audiotrack**，而不是「当前驱动是不是 audiotrack」：
  /// 即使 opensles 排在首位（[openSlEs]），一旦它建不起来就会回退到 audiotrack，
  /// 那时固定的会话号依然有效、并且**依然可以广播 OPEN**（[shouldAnnounceOpen]
  /// 会在回读 `current-ao` 后决定是否真宣告）。反过来，链里没有 audiotrack 时
  /// 向系统要会话号才是纯粹的浪费。
  bool get usesSessionId => aoChain.contains('audiotrack');

  /// 从持久化键还原档位。
  ///
  /// ⚠️ **历史键 `audiotrack`**（v2.1.5 曾是一个独立档位）已**合并**进 [auto]
  /// （两者行为逐字节相同：链 `audiotrack,opensles` + 固定会话号 + 会话广播），
  /// 故它不在 [values] 里，经 [orElse] 落到 [auto] —— 老用户设置不会跳变。
  static MpvAoMode fromKey(String? key) =>
      values.firstWhere((m) => m.key == key, orElse: () => MpvAoMode.auto);
}

/// mpv 音频输出（AO）配置 + 诊断。
class MpvAudioOutputService {
  MpvAudioOutputService._();

  /// 与 MainActivity 的 `com.sequl.zenfile/audio_session` 通道对应。
  static const MethodChannel _sessionChannel =
      MethodChannel('com.sequl.zenfile/audio_session');

  /// 最近一次为某个 [Player] 固定下来的音频会话号。
  ///
  /// 起播后的自检要用**同一个**会话号去复刻 RJ 的「挂静音音效」动作，
  /// 否则测的不是 RJ 会看到的那条轨道。`Expando` 不持有强引用，
  /// Player 被释放后条目自动失效。
  static final Expando<int> _sessionIdOf = Expando<int>('zenfile.aoSessionId');

  /// [player] 固定的音频会话号（[configureBeforeOpen] / [applyToRunningPlayer]
  /// 时申请并写入 mpv 的 `audiotrack-session-id`，AudioTrack 建立即绑这个会话）。
  ///
  /// 供音频频谱可视化读取：`Visualizer` 必须挂在**真正出声的那个会话**上才有
  /// FFT 数据。返回 null 表示该 player 从未固定会话号（非 Android / 通道失败 /
  /// 档位不含 audiotrack 候选），可视化应回落伪波形。
  static int? sessionIdOf(Player player) => _sessionIdOf[player];

  /// 已经挂过 mpv 日志转储的 [Player]（同一实例只挂一次，避免重复刷盘）。
  static final Expando<bool> _logAttached = Expando<bool>('zenfile.mpvLogAttached');

  /// 已经完成过一轮采样的 [Player]（`playing` 事件与定时兜底可能都会触发，
  /// 用它去重，保证同一实例只写一组数据）。
  static final Expando<bool> _diagnosed = Expando<bool>('zenfile.aoDiagnosed');

  /// APK 指纹（`versionName @ lastUpdateTime`）的缓存。首次取值走一次原生通道，
  /// 之后复用 —— 这样每条播放日志都能带上它，代价接近零。
  static String? _apkStamp;

  /// 已经挂上「音频效果控制会话广播器」的 [Player]（同一实例只挂一次）。
  static final Expando<bool> _fxNotifier = Expando<bool>('zenfile.fxSessionNotifier');

  /// 上一次**广播出去**的播放状态。`playing` 事件会重复发射，而 OPEN/CLOSE
  /// 只应在状态**翻转**时各发一次，否则效果类应用会被反复重建会话。
  static final Expando<bool> _fxAnnounced = Expando<bool>('zenfile.fxSessionAnnounced');

  /// 已被调用方声明「**作废**」的 [Player]：之后任何延迟任务都不得再碰它。
  ///
  /// ## 为什么必须有（2026-09-27 真机崩溃的根因）
  ///
  /// 本服务的诊断几乎全是「**延迟 N 秒后回读 mpv 属性**」——因为 AO 要等起播才
  /// 建得起来。而这些回读（[NativePlayer.getProperty]）是**裸原生调用**。
  /// 这段时间里调用方完全可能已经 `player.dispose()`：
  /// * 用户退出播放页（`_disposePlayerAfterEqDetach`）；
  /// * 打开/切换视频（handler `_retirePlayer` 退役上一个 player）；
  /// * **「黑屏自动软解回退」** —— 起播后 5 秒触发 `_switchHwdec` 销毁旧 player，
  ///   与诊断的 3s / 8s 窗口**正面相撞**，是本项目原生崩溃的高频路径。
  ///
  /// mpv ctx 一旦释放，后续 `getProperty` 就是 use-after-free ⇒ SIGSEGV ⇒
  /// `CRASH_NATIVE`（native 段错误，Dart 侧拿不到任何栈，崩溃报告只写
  /// 「系统未提供 trace」）。**`try/catch` 抓不住 native 段错误** —— 唯一有效的
  /// 防线就是发原生调用**之前**查这道登记。
  ///
  /// 生命周期：调用方在销毁 player **之前**调 [abandon]；条目用 `Expando` 存
  /// （不持有强引用，player 被 GC 后自动消失，不会泄漏）。
  static final Expando<bool> _abandoned = Expando<bool>('zenfile.aoAbandoned');

  /// 存活 player 的**近似**计数：每次 `Player()` 构造后调 [notePlayerCreated]，
  /// 每个销毁点（都会先调 [abandon]）自动减一。
  ///
  /// ## 为什么需要（2026-09-28 真机崩溃现场）
  ///
  /// 「反复进出视频播放页就崩」这类问题必须回答一个数字：**同时有几个 mpv 实例活着**。
  /// 日志里的 `[ledger] live=N` 是唯一直接证据 —— 后台会话被霸占 + media_kit 的
  /// `dispose()` 要延迟 5s 才 `mpv_terminate_destroy`，N 会随进出次数单调上升，
  /// 崩溃点就落在 N≥3 的时候。
  static int _livePlayers = 0;

  /// 当前存活（已 notePlayerCreated 且未 abandon）的 mpv 实例数。
  /// AO 档位决策据此兜底：>1 时避免多实例交叉使用 ao_audiotrack 的 JNI 竞态。
  static int get livePlayers => _livePlayers;

  /// 记录一次 `Player()` 构造（**新增创建点时必须一并接入**，否则计数偏小）。
  static void notePlayerCreated(Player player, String where) {
    _livePlayers++;
    WebdavDebugLog.log(
      '[ledger] create($where, #${identityHashCode(player)}) → live=$_livePlayers',
    );
  }

  /// 声明 [player] 已作废（**必须在 `player.dispose()` 之前调用**）。
  ///
  /// 全库 `Player.dispose()` 只有 5 处，均已接入；新增销毁点时**必须一并接入**，
  /// 否则该路径上的延迟诊断又会变成悬垂原生调用。
  static void abandon(Player player) {
    // 台账减一（幂等：同一 player 重复 abandon 不重复计数）。
    if (_abandoned[player] != true) {
      _livePlayers--;
      WebdavDebugLog.log(
        '[ledger] abandon(#${identityHashCode(player)}) → live=$_livePlayers',
      );
    }
    _abandoned[player] = true;
  }

  /// [player] 是否已被声明作废（延迟任务执行前必须先查）。
  static bool isAbandoned(Player player) => _abandoned[player] == true;

  /// 在 `player.open()` **之前**完成 AO 相关配置。
  ///
  /// [tag] 仅用于日志区分调用方（`audio` / `video` / `video-switch`）。
  /// 返回固定下来的会话号（未固定时为 null），供 [schedulePlaybackDiagnostics]
  /// 复用；调用方无需自己保存。
  static Future<int?> configureBeforeOpen(
    Player player, {
    required MpvAoMode mode,
    required String tag,
  }) async {
    final platform = player.platform;
    if (platform is! NativePlayer) return null;

    // 只要候选链里有 audiotrack 就固定会话号（[MpvAoMode.usesSessionId]）：
    // 那是宣告「本应用在哪个会话上出声」的唯一凭据。
    final sessionId = mode.usesSessionId ? await _generateAudioSessionId() : null;

    await applyAudioOutputConfig(
      setProperty: platform.setProperty,
      getProperty: platform.getProperty,
      mode: mode,
      sessionId: sessionId,
      tag: tag,
    );

    if (sessionId != null) _sessionIdOf[player] = sessionId;
    // 音频效果控制会话广播（Android 官方协议）——起播时挂上监听。这不是诊断，
    // 是**功能**：没有它，系统均衡器与免 Root 音效软件都不知道我们的会话。
    attachEffectSessionNotifier(player, isVideo: tag.startsWith('video'), tag: tag);
    return sessionId;
  }

  /// 对**已经建好音频输出**的播放器热应用档位。
  ///
  /// mpv 的 `ao` 是**运行时可写**属性：写入会重建音频输出（可能有极短静音）。
  ///
  /// 为什么必须存在这个入口：档位此前**只在 `open` 之前生效**
  /// （[configureBeforeOpen]），于是「播放中切档位」永远没有任何效果 ——
  /// 而 AO 是**输出路径、不是音质**，用户唯一能观察到的差异只有「声音有没有
  /// 变化」，体感上完全等同「这个功能坏了」。真机反馈原文（2026-09-23）：
  /// 「切换了 4 个模式没有任何效果」。
  ///
  /// 另一个必须调用它的场景：**复用已有播放器**时（音频播放器的
  /// `existingPlayer` / 后台 player 两条分支）不会新建 Player，因此也不会走
  /// [configureBeforeOpen] —— 那两条路径此前同样完全没有应用档位。
  static Future<void> applyToRunningPlayer(
    Player player, {
    required MpvAoMode mode,
    required String tag,
  }) async {
    final platform = player.platform;
    if (platform is! NativePlayer) return;

    final before = await _tryGetProperty(player, 'current-ao');
    // ⚠️ 复用已有 player（existingPlayer / 后台 player）时**绝不能**重新申请会话号：
    // 正在出声的 AudioTrack 绑定在旧会话上，重新申请只改 mpv 选项、不会让已存在的
    // AudioTrack 迁到新会话，导致 _sessionIdOf[player] 与真正出声会话脱节 —— Visualizer
    // 挂在记录的「新会话」上取不到 FFT，频谱消失，直到切歌重建 AudioTrack 才恢复
    // （真机反馈：后台播放退出后，从文件/类别列表点击同一首进入不显示，切歌恢复）。
    // 复用旧会话号保证音频链路与可视化始终指向同一会话；仅当该 player 从未固定过
    // 会话号（如此前是 opensles 档位）才新申请。
    final existingSid = _sessionIdOf[player];
    final sessionId = mode.usesSessionId
        ? ((existingSid != null && existingSid > 0)
            ? existingSid
            : await _generateAudioSessionId())
        : null;

    await applyAudioOutputConfig(
      setProperty: platform.setProperty,
      getProperty: platform.getProperty,
      mode: mode,
      sessionId: sessionId,
      tag: tag,
    );

    if (sessionId != null) _sessionIdOf[player] = sessionId;
    attachEffectSessionNotifier(player, isVideo: tag.startsWith('video'), tag: tag);
    _reannounceIfPlaying(player, isVideo: tag.startsWith('video'), tag: tag);
    _verifyHotSwitch(player, tag: tag, mode: mode, before: before);
  }

  /// 热切换后回读 `current-ao` —— 判断「档位到底有没有生效」的**唯一客观依据**
  /// （耳朵听不出来，见 [applyToRunningPlayer] 的注释）。
  static void _verifyHotSwitch(
    Player player, {
    required String tag,
    required MpvAoMode mode,
    required String before,
  }) {
    Future<void>.delayed(const Duration(milliseconds: 900), () async {
      // 900ms 内 player 可能已被销毁（退出播放页 / 换解码）⇒ 先查作废登记
      if (isAbandoned(player)) return;
      try {
        final after = await _tryGetProperty(player, 'current-ao');
        final same = before == after;
        WebdavDebugLog.log(
          '[AO/$tag] hot-switch mode=${mode.key} chain="${mode.aoChain}" '
          'current-ao: "$before" -> "$after"${same ? '（未变化：该档位与当前驱动等价，或 mpv 忽略了热切换）' : ''}',
        );
      } catch (_) {
        // 诊断绝不能影响播放
      }
    });
  }

  /// [configureBeforeOpen] 的可测内核：原生调用以回调注入，便于单测覆盖
  /// 「各档位链」「session 有无」「写属性失败」等分支。
  ///
  /// `open` 之前与播放中热切换走的是**同一条**路径：所有档位在任何时刻都显式
  /// 写 `ao`（[MpvAoMode.aoChain] 非空），不存在「不覆盖」这一态 —— 原因见
  /// [MpvAoMode.auto] 的注释（不覆盖 = 落到 media_kit 真机默认的单值 opensles）。
  @visibleForTesting
  static Future<void> applyAudioOutputConfig({
    required MpvPropertySetter setProperty,
    required MpvPropertyGetter getProperty,
    required MpvAoMode mode,
    required int? sessionId,
    required String tag,
  }) async {
    WebdavDebugLog.log(
      '[AO/$tag] mode=${mode.key} 意图：ao="${mode.aoChain}" '
      'sessionId=${sessionId ?? "-"}',
    );

    // ① 固定音频会话 + 档位附加选项：**必须在写 `ao` 之前**。
    //    mpv 的 `ao_audiotrack` 只在 AudioTrack 初始化时读取 `audiotrack-session-id`
    //    与 `audiotrack-pcm-float` 等全局选项；而写 `ao` 会触发 AudioTrack 重建。
    //    若先写 `ao` 再写这些选项，重建出的 AudioTrack 绑的是**旧会话/旧位深**，
    //    新值只躺在选项里不生效 ⇒ `_sessionIdOf[player]` 与真正出声会话脱节，
    //    Visualizer 挂错会话、频谱消失（切歌重建 AudioTrack 才恢复）。
    //    0 与 null 都表示「没有可用会话号」，跳过即可（设 0 等于让系统另分配）。
    if (sessionId != null && sessionId != 0) {
      await setAndVerify(
        setProperty: setProperty,
        getProperty: getProperty,
        key: 'audiotrack-session-id',
        value: sessionId.toString(),
        tag: tag,
      );
    }
    // 档位附加选项（如 16-bit PCM）。同样必须回读校验，见 [setAndVerify]。
    for (final option in mode.extraOptions) {
      await setAndVerify(
        setProperty: setProperty,
        getProperty: getProperty,
        key: option.key,
        value: option.value,
        tag: tag,
      );
    }

    // ② AO 候选链放最后：此时所有 audiotrack-* 选项已就位，重建的 AudioTrack
    //    一次性读到最新会话号与位深。
    await setAndVerify(
      setProperty: setProperty,
      getProperty: getProperty,
      key: 'ao',
      value: mode.aoChain,
      tag: tag,
    );
  }

  /// 写一个 mpv 选项，**并回读校验**——本项目排查 AO 问题时最重要的一条纪律。
  ///
  /// 为什么不能只写不查：**media_kit 会静默吞掉 mpv 的写失败**。mpv 拒绝非法值时
  /// 只返回错误码（例如 `--ao=驱动:子选项=值` 自 mpv 0.23.0 起非法 → 返回
  /// `M_OPT_INVALID`），media_kit 不抛异常，于是「写了、但一个字都没生效」在
  /// 应用侧毫无痕迹。真机症状就是 2026-09-23 那轮：档位存了、日志打了
  /// （`mode=audiotrack16 requested-ao="opensles"`），实际 AO 完全没变。
  ///
  /// 返回是否确认生效（无法回读时返回 false 并明确标注「无法判定」）。
  @visibleForTesting
  static Future<bool> setAndVerify({
    required MpvPropertySetter setProperty,
    required MpvPropertyGetter getProperty,
    required String key,
    required String value,
    required String tag,
  }) async {
    try {
      await setProperty(key, value);
    } catch (e) {
      WebdavDebugLog.log('[AO/$tag] set $key="$value" 抛异常：$e');
      return false;
    }
    try {
      final got = await getProperty(key);
      if (got == '?') {
        WebdavDebugLog.log(
          '[AO/$tag] set $key="$value" 已写入，但**回读不到**该选项'
          '（选项不存在 / 本构建未编入 → 该设置无效）',
        );
        return false;
      }
      final ok = got.contains(value);
      final verdict = ok
          ? '✅生效'
          : '❌未生效（mpv 拒绝了这个值 —— 语法非法/选项不存在；'
              '注意 media_kit 不会报错，只静默丢弃）';
      WebdavDebugLog.log('[AO/$tag] set $key="$value" 回读="$got" $verdict');
      return ok;
    } catch (e) {
      WebdavDebugLog.log('[AO/$tag] set $key="$value" 已写入，回读失败：$e（无法判定）');
      return false;
    }
  }

  /// 起播后采集一次音频输出诊断（仅在 [WebdavDebugLog.aoDiagnostics] 打开时工作；
  /// 取证用的 [WebdavDebugLog.enabled] **不再**连带开启本诊断）。
  ///
  /// 采集三样东西，缺一不可：
  /// 1. `current-ao` —— mpv **运行时实际解析出的驱动**（`ao` 只是候选列表的
  ///    回显，读它等于自欺欺人，上一版就栽在这里）；
  /// 2. mpv 自己的日志行（`[cplayer] AO: [xxx]`、`[ao] ... failed ...`）——
  ///    AO 建不起来时唯一的原因来源；
  /// 3. **原生复刻自检**：用同一个会话号去挂 `DynamicsProcessing`（RJ 的判定
  ///    动作），直接给出「RJ 会不会判我们不兼容」的预测。
  static void schedulePlaybackDiagnostics(Player player, String tag) {
    // 🔴 两个开关都开才订阅：只开 enabled（抓崩溃）不再顺手装上那条 11 秒的
    // 裸原生悬垂窗口；只开 aoDiagnostics 则诊断无日志可查、纯白挂窗口。
    if (!WebdavDebugLog.enabled || !WebdavDebugLog.aoDiagnostics) return;
    _attachMpvLog(player, tag);

    // ⚠️ 无条件哨兵：证明这段代码**确实被执行到了**。
    // 上一轮真机测试的日志里连一行 AO 都没有，当时无法区分「调用点根本没走到」
    // 与「走到了但事件没触发」→ 白跑一轮构建。有这一行就能一眼分开。
    WebdavDebugLog.log('[AO/$tag] diagnostics armed (playing=${player.state.playing})');
    // 再补一行**包指纹**。理由：`[boot]` 只在进程启动时写一次，而实测日志里
    // 常常见不到它（用户为取干净日志会先删掉日志文件，删掉后新文件就从半路
    // 开始记）。此时「手机上跑的到底是哪个包」又变成一笔糊涂账，只能再花一次
    // 构建去确认。把指纹挂在每次播放上，半路开始的日志也能自证。
    unawaited(_logApkStamp(tag));

    // ① 事件触发（起播瞬间采样最准）。
    try {
      if (player.state.playing) {
        _runDiagnostics(player, tag);
        return;
      }
      late StreamSubscription<bool> sub;
      sub = player.stream.playing.listen((playing) {
        if (!playing) return;
        sub.cancel();
        // player 可能已经换掉/销毁（页面里换了播放器但事件晚到）⇒ 丢弃
        if (isAbandoned(player)) return;
        _runDiagnostics(player, tag);
      });
    } catch (_) {
      // 诊断绝不能影响播放
    }

    // ② 定时兜底：`playing` 事件不一定会到（复用已有 player 时它可能早已为 true
    //    且不再重复发射、远程流起播慢、用户没真的播……），8s 后无条件采一次。
    //    没有这一层，「日志里什么都没有」就永远是个无法收敛的疑问。
    // ⚠️ 8 秒足够用户退出播放页 / 让「黑屏自动软解回退」换掉播放器，
    //    [isAbandoned] 必须在这一刻再查一次（`_runDiagnostics` 内部还会再查）。
    Future<void>.delayed(const Duration(seconds: 8), () {
      if (isAbandoned(player)) return;
      _runDiagnostics(player, tag);
    });
  }

  /// 把 mpv 自身的日志（AO 相关）转存到落盘日志。
  ///
  /// 这是判断「候选链里到底谁建起来了、为什么没建起来」的唯一直接证据：
  /// mpv 会打出 `AO: [<driver>] ...`，失败时则打出 `Failed to initialize
  /// audio driver '<name>'` 之类，而 `getProperty('ao')` 只会回显候选列表。
  static void _attachMpvLog(Player player, String tag) {
    if (_logAttached[player] == true) return;
    _logAttached[player] = true;
    try {
      player.stream.log.listen((e) {
        try {
          final text = e.text;
          final lower = text.toLowerCase();
          final prefix = e.prefix.toLowerCase();
          final keep = lower.contains('opensles') ||
              lower.contains('audiotrack') ||
              text.contains('AO:') ||
              (lower.contains('audio') &&
                  (prefix == 'ao' ||
                      prefix.startsWith('ao/') ||
                      prefix.startsWith('cplayer')));
          if (!keep) return;
          WebdavDebugLog.log('[mpv/$tag][${e.prefix}] ${e.text}');
        } catch (_) {
          // 单行日志失败不影响播放
        }
      });
    } catch (_) {
      // 诊断绝不能影响播放
    }
  }

  /// 往日志里补一行 APK 指纹（版本号 @ 安装时间），供**半路开始**的日志自证
  /// 「手机上跑的到底是哪个包」。指纹只在首次取值时走一次原生通道并缓存。
  static Future<void> _logApkStamp(String tag) async {
    try {
      _apkStamp ??= await buildStamp();
      WebdavDebugLog.log('[AO/$tag] apk=${_apkStamp}');
    } catch (_) {
      // 诊断绝不能影响播放
    }
  }

  /// 挂上「音频效果控制会话」广播器：起播 → OPEN，停止 → CLOSE。
  ///
  /// ## 为什么必须有它（2026-09-23 追到 RootlessJamesDSP 源码级后的结论）
  ///
  /// Android 的音频效果控制协议要求**播放器自己**广播
  /// `AudioEffect.ACTION_OPEN_AUDIO_EFFECT_CONTROL_SESSION`（带会话号 + 包名 +
  /// 内容类型），效果类应用（系统均衡器、免 Root 音效软件）才知道「这个应用的
  /// 音频在哪个会话上」，从而按会话挂效果。
  ///
  /// 本应用此前**从未**广播过 —— 这正是「同一台机器上 RJ 能处理 Poweramp、
  /// 却点名 ZenFile 不受支持」的**协议级差异**：RJ 的 `SessionReceiver` 在清单里
  /// 注册的就是这两个 action，而 VLC / YouTube Music / Poweramp 全都实现了它。
  ///
  /// 只对**固定了会话号**的档位有意义：会话号来自 `audiotrack-session-id`，
  /// 由 mpv 的 `ao_audiotrack` 使用。走 `opensles`（[MpvAoMode.openSlEs] 档位，
  /// 或 [MpvAoMode.auto] 回退到 opensles 时）会话号由系统分配，我们无从得知、
  /// 也就无从宣告 —— 此时 [shouldAnnounceOpen] 会拦住这次广播。
  ///
  /// ⚠️ 全程不抛异常：广播失败**绝不能**影响播放。
  static void attachEffectSessionNotifier(
    Player player, {
    required bool isVideo,
    required String tag,
  }) {
    if (_fxNotifier[player] == true) return;
    _fxNotifier[player] = true;
    try {
      player.stream.playing.listen((playing) {
        // player 可能已被销毁（本监听绑定的是它的 stream，事件可能晚到）
        if (isAbandoned(player)) return;
        final last = _fxAnnounced[player];
        if (last == playing) return; // 只认状态翻转
        // 从未宣告过 OPEN 就不必发 CLOSE（避免给一个没人知道的会话发关闭）。
        if (!playing && last != true) return;
        _fxAnnounced[player] = playing;
        unawaited(_announceEffectSession(
          player,
          open: playing,
          isVideo: isVideo,
          tag: tag,
        ));
      });
    } catch (_) {
      // 广播失败绝不影响播放
    }
  }

  /// 会话号变化后**补一次宣告**。
  ///
  /// 为什么必须补：播放中切档位会重新取一个会话号，而 `playing` **不会**因为换
  /// 会话号而重复发射（它一直是 true）⇒ 光靠 [attachEffectSessionNotifier] 的
  /// 监听，效果软件会永远停在**旧会话**上，表现为「切了档位音效就没了」。
  static void _reannounceIfPlaying(
    Player player, {
    required bool isVideo,
    required String tag,
  }) {
    try {
      if (isAbandoned(player)) return;
      if (!player.state.playing) return;
      _fxAnnounced[player] = true;
      unawaited(_announceEffectSession(
        player,
        open: true,
        isVideo: isVideo,
        tag: tag,
      ));
    } catch (_) {
      // 广播失败绝不影响播放
    }
  }

  /// 真正的广播动作（OPEN 前先确认 mpv 确实把 AudioTrack 建在我们固定的会话号上）。
  static Future<void> _announceEffectSession(
    Player player, {
    required bool open,
    required bool isVideo,
    required String tag,
  }) async {
    try {
      // 本方法**跨多个 await**（下面还有 1s×3 的重试），全程可能被 dispose 掉
      if (isAbandoned(player)) return;
      final sid = _sessionIdOf[player];
      if (sid == null || sid == 0) return; // 会话号由系统分配 → 无从宣告
      final platform = player.platform;
      if (platform is! NativePlayer) return;
      if (open) {
        // ⚠️ 只有 `current-ao` 真的落在 audiotrack 时，这个会话号才是**有音频流过
        // 的那个**。否则等于让效果应用去挂一个空会话 —— 那种「挂上了却没有声音
        // 流过」的状态，在 RJ 那边会被判成「失去路由控制」，反而触发弹窗。
        //
        // `playing` 事件可能早于 AO 初始化（远程流首帧更慢），所以给几次机会：
        // 否则会静默丢掉这一次宣告，而这正是整条链路的起点。
        var ao = await _tryGetProperty(player, 'current-ao');
        for (var attempt = 0;
            attempt < 3 && !ao.toLowerCase().contains('audiotrack');
            attempt++) {
          await Future<void>.delayed(const Duration(seconds: 1));
          if (isAbandoned(player)) return; // 已作废，别再空等
          ao = await _tryGetProperty(player, 'current-ao');
        }
        if (!shouldAnnounceOpen(sessionId: sid, currentAo: ao)) {
          WebdavDebugLog.log(
            '[FX/$tag] skip OPEN：current-ao="$ao"（固定会话号未被 mpv 采用；'
            '不要让音效类应用接管就忽略本条；想让它接管请改用「Auto (AudioTrack)」或'
            '「AudioTrack 16-bit」档位 —— OpenSL ES 的会话号由系统分配，'
            '在协议层面无法宣告，本应用对其无能为力）',
          );
          return;
        }
      }
      final r = await _notifyEffectSessionNative(
        sessionId: sid,
        open: open,
        isVideo: isVideo,
      );
      WebdavDebugLog.log(
        '[FX/$tag] ${open ? "OPEN" : "CLOSE"} session=$sid -> $r',
      );
    } catch (_) {
      // 广播失败绝不影响播放
    }
  }

  /// [attachEffectSessionNotifier] 的判定核心：现在该不该向系统宣告
  /// 「本应用正在这个会话上出声」。
  ///
  /// 抽成**纯函数**以便回归测试（真机行为无法自动化）。钉住的不变式：
  /// 「有会话号」且「该会话号真的被 mpv 用上」（`current-ao` 落在 audiotrack）
  /// 两个条件**同时**满足才宣告 —— 缺一个就会让效果应用挂到一个空会话上，
  /// 而那种状态在 RootlessJamesDSP 那边会被判成「失去路由控制」并弹窗。
  @visibleForTesting
  static bool shouldAnnounceOpen({
    required int? sessionId,
    required String? currentAo,
  }) {
    if (sessionId == null || sessionId == 0) return false;
    return (currentAo ?? '').toLowerCase().contains('audiotrack');
  }

  static Future<String> _notifyEffectSessionNative({
    required int sessionId,
    required bool open,
    required bool isVideo,
  }) async {
    if (!Platform.isAndroid) return 'skip:not-android';
    try {
      final r = await _sessionChannel.invokeMethod<String>(
        'notifyEffectSession',
        <String, dynamic>{
          'sessionId': sessionId,
          'open': open,
          // AudioEffect.CONTENT_TYPE_MUSIC = 2 / CONTENT_TYPE_MOVIE = 4
          'contentType': isVideo ? 4 : 2,
        },
      );
      return r ?? 'null';
    } catch (e) {
      return 'error:$e';
    }
  }

  static void _runDiagnostics(Player player, String tag) {
    // ⚠️ player 已作废（调用方即将/已经 dispose）⇒ 一次原生调用都不能发
    if (isAbandoned(player)) return;
    if (_diagnosed[player] == true) return; // 事件与定时兜底二选一，只采一组
    _diagnosed[player] = true;
    Future<void>(() async {
      try {
        // 等 AO 真正建起来（远程流首帧可能较慢），3s 后回读。
        await Future<void>.delayed(const Duration(seconds: 3));
        // ⚠️ 这 3 秒里 player 完全可能已被销毁 —— 退出播放页、打开下一部视频、
        //    或「黑屏自动软解回退」（起播后 5s 触发 `_switchHwdec` 销毁旧 player）
        //    都会走到 dispose。对已释放的 mpv ctx 取属性 = use-after-free ⇒
        //    CRASH_NATIVE（Dart 侧无栈）。所以**每个 await 之后都要重查**。
        if (isAbandoned(player)) return;
        final platform = player.platform;
        if (platform is! NativePlayer) return;

        final current = await _tryGetProperty(player, 'current-ao');
        final requested = await _tryGetProperty(player, 'ao');
        // `audio-params` = 解码后送进 AO 的参数，`audio-out-params` = 真正
        // 送到设备的参数（采样率/声道/格式）—— fast 路径对三者都有要求。
        final params = await _tryGetProperty(player, 'audio-params');
        final outParams = await _tryGetProperty(player, 'audio-out-params');
        WebdavDebugLog.log(
          '[AO/$tag] ACTUAL current-ao="$current" requested-ao="$requested"',
        );
        WebdavDebugLog.log(
          '[AO/$tag] params=$params | out-params=$outParams',
        );

        final sid = _sessionIdOf[player];
        if (sid == null || sid == 0) {
          WebdavDebugLog.log('[AO/$tag] effect-attach probe: skipped（本模式未固定会话号）');
        } else {
          final verdict = await _probeEffectAttach(sid);
          // ⚠️⚠️ 语义边界（**不要**再像 v2 那样把它当成「RJ 会不会判我们不兼容」
          // 的预测）：这个探针是**本应用 uid 给自己创建的 session** 挂效果 ——
          // Android 对 session 属主永远放行，所以它必然 ok，与 RJ 的处境是两件事。
          // RJ 是**从它自己的 uid 往别人的 session** 挂 → 需要
          // MODIFY_AUDIO_ROUTING 级别权限（Shizuku/root 那条路），本探针测不到。
          // 它真正能证明的只有两件事：
          //   ① 该 session id 真实存在于音频系统且接受 effect（⇒ 不是 offload/DIRECT）；
          //   ② 结合 current-ao=audiotrack，可确认「固定会话号」这条链真的走通了。
          WebdavDebugLog.log(
            '[AO/$tag] effect-attach probe sid=$sid -> $verdict'
            '（⚠️本 uid 对自己 session 必然 ok，**不能**预测 RJ 跨 uid 能否挂上）',
          );
        }
        final device = await _describeAudioOutput();
        WebdavDebugLog.log('[AO/$tag] device=$device');
      } catch (e) {
        WebdavDebugLog.log('[AO/$tag] diagnostics failed: $e');
      }
    });
  }

  /// 单条属性回读失败（老版本 mpv 无此属性等）不应中断整段诊断。
  ///
  /// ⚠️ **收 [Player] 而不是 [NativePlayer]，是为了在发原生调用前查 [isAbandoned]**：
  /// 本方法的调用点几乎都在 `Future.delayed` 之后，而玩家可能早已 `dispose()`。
  /// 对已释放的 mpv ctx 调 `getProperty` 是 use-after-free ⇒ `CRASH_NATIVE`，
  /// 且 `try/catch` **抓不住** native 段错误 —— 只有这道显式检查能拦住它。
  /// 这里**每次调用都重新取 `player.platform`**，不缓存旧引用。
  static Future<String> _tryGetProperty(Player player, String key) async {
    if (isAbandoned(player)) return '?';
    try {
      final platform = player.platform;
      if (platform is! NativePlayer) return '?';
      if (isAbandoned(player)) return '?';
      // 崩溃定位哨兵：本行之后就是**裸原生调用**。若进程崩在这里（native 段错误，
      // Dart 侧拿不到栈），这行就是 webdav_debug.log 的**最后一行** —— 无 adb 时
      // 唯一能把「崩溃」钉到具体语句上的证据。
      WebdavDebugLog.log(
        '[AO] → getProperty "$key" (#${identityHashCode(player)})',
      );
      return await platform.getProperty(key);
    } catch (_) {
      return '?';
    }
  }

  /// 复刻 RJ 的「挂静音音效」动作，返回可读结论。
  ///
  /// ⚠️ **不要**把它当成「RJ 会不会判我们不兼容」的预测（v2 的诊断文案曾这样写，
  /// 是错的）：这里用的是**本应用 uid、对自己创建的 session**，属主必然放行。
  /// 它的价值只有两条：
  /// 1. 证明该 session 真实有效 —— offload/DIRECT 输出**完全不接受 effect**，
  ///    能挂上就说明我们不是那条路径；
  /// 2. 证明 `audiotrack-session-id` 固定下来的会话号真的被 mpv 用上了。
  /// 原生侧只创建 + 立即释放（不 enable、不改增益），**绝不会静音播放**。
  static Future<String> _probeEffectAttach(int sessionId) async {
    if (!Platform.isAndroid) return 'skip:not-android';
    try {
      final r = await _sessionChannel.invokeMethod<String>(
        'probeEffectAttach',
        <String, dynamic>{'sessionId': sessionId},
      );
      return r ?? 'null';
    } catch (e) {
      return 'error:$e';
    }
  }

  /// 设备侧音频输出画像（fast mixer 帧数/原生采样率 + 活跃播放配置）。
  static Future<String> _describeAudioOutput() async {
    if (!Platform.isAndroid) return 'skip:not-android';
    try {
      final r = await _sessionChannel.invokeMethod<String>('describeAudioOutput');
      return r ?? 'null';
    } catch (e) {
      return 'error:$e';
    }
  }

  /// 安装包指纹：`<versionName>@<lastUpdateTime>`（由原生侧提供）。
  ///
  /// 用途：在**无 adb** 的真机排查里证明「手机上跑的到底是哪个包」。
  /// 版本号在两版诊断包之间通常不变（都不发版），**必须带 lastUpdateTime**
  /// 否则无法区分「装了旧包」与「代码路径没走到」——2026-09-23 已因此白跑一轮。
  static Future<String> buildStamp() async {
    if (!Platform.isAndroid) return 'not-android';

    // MissingPluginException 重试（2026-11-01）：本应用用 audio_service 的缓存
    // 引擎，冷启动恢复路径下 Dart 的首次通道查询可能早于原生 handler 注册，
    // 注册完成只需毫秒级 —— 等一小会儿重发即可。仅对这一种「预期内的暂时性
    // 失败」重试，其余异常维持原语义。
    for (var attempt = 0; ; attempt++) {
      try {
        // ⚠️ 必须带超时：这个方法在 `main()` 里被 `await`（`[boot]` 哨兵），
        // 而它走的是 MethodChannel —— 原生侧一旦不回应（引擎未就绪、主线程被
        // 播放器初始化占住……），`runApp()` 之前的这个 await 就会**把启动卡死**。
        // 诊断绝不能有这种能力。
        final r = await _sessionChannel
            .invokeMethod<String>('buildStamp')
            .timeout(const Duration(seconds: 3));
        return r ?? '?';
      } on MissingPluginException {
        if (attempt >= 3) return 'error:MissingPluginException';
        await Future<void>.delayed(const Duration(milliseconds: 500));
      } catch (e) {
        return 'error:$e';
      }
    }
  }

  /// 向系统申请一个音频会话号。
  ///
  /// 返回 null 表示不可用（非 Android / 通道缺失 / 原生异常）——
  /// 调用方应静默跳过 `audiotrack-session-id`，绝不能因此中断播放。
  static Future<int?> _generateAudioSessionId() async {
    if (!Platform.isAndroid) return null;
    try {
      return await _sessionChannel.invokeMethod<int>('generateAudioSessionId');
    } catch (_) {
      // 测试环境无原生实现（MissingPluginException）属预期，静默返回
      return null;
    }
  }
}
