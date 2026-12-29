import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:path/path.dart' as p;
import 'package:zenfile/core/icon_fonts/broken_icons.dart';
import 'package:zenfile/l10n/generated/app_localizations.dart';
import 'package:zenfile/services/preferences_service.dart';
import 'package:zenfile/services/remote_streaming_service.dart';
import 'package:zenfile/services/webdav_debug_log.dart';
import 'package:zenfile/services/network_connections_service.dart';
import 'package:zenfile/services/subtitle_parser.dart';
import 'package:zenfile/services/remote_media_text_service.dart';
import 'package:zenfile/services/audio_background_handler.dart';
import 'package:zenfile/services/background_play_permission.dart';
import 'package:zenfile/services/audio_equalizer_service.dart';
import 'package:zenfile/services/mpv_audio_output_service.dart';
import 'package:zenfile/services/media_thumbnail_service.dart';
import 'package:audio_service/audio_service.dart';
import 'package:zenfile/providers/file_manager_provider.dart';
import 'package:provider/provider.dart';
import '../internal_file_picker_screen.dart';
import '../../navigation/shell_navigator.dart';
import 'video_loading_indicator.dart';
import 'video_seek_indicator.dart';
import 'video_controls_overlay.dart';
import 'vertical_slider_widget.dart';
import '../image_editor_screen.dart';

class VideoPlayerScreen extends StatefulWidget {
  final String videoPath;
  final List<dynamic>? playlist;

  /// 播放列表对应的显示名（可选）。加密文件应传入解密后的真实文件名，
  /// 否则列表会显示密文名或流式 URL（如 decrypt.mp4?path=...）。
  final List<String>? playlistTitles;
  final List<AssetEntity>? assetPlaylist;
  final int? initialIndex;
  final bool isRemote;

  /// 进场时是否保持暂停。默认 false：点击文件/分类页卡片打开即自动播放。
  /// 仅分类页「继续播放」卡片显式传 true（停在记忆进度、不自动出声）。
  final bool startPaused;

  const VideoPlayerScreen({
    super.key,
    required this.videoPath,
    this.playlist,
    this.playlistTitles,
    this.assetPlaylist,
    this.initialIndex,
    this.isRemote = false,
    this.startPaused = false,
  });

  @override
  State<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen>
    with TickerProviderStateMixin {
  late Player player;
  late VideoController controller;

  late int _currentIndex;
  bool _isResolvingAsset = false;
  String? _currentFilePath;

  bool _controlsVisible = true;
  // 进度条常驻：控制条隐藏时底部保留细进度条（播放器更多菜单可切换，持久化）
  bool _alwaysShowProgress = false;
  bool _isPlaying = false;
  bool _isSeeking = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  double _sliderValue = 0;
  bool _isFullScreen = false;
  // 用户是否通过全屏按钮手动锁定全屏。手动锁定后会强制横屏（不被系统旋转退出）；
  // 系统自动横屏进入的全屏不锁定，手机转回竖屏即退出全屏 UI。
  bool _userLockedFullScreen = false;
  // 最近一次系统方向，供手动全屏/退出全屏决策使用。
  Orientation _currentOrientation = Orientation.portrait;
  bool _isLocked = false;
  // 后台播放模式：页面退出后保留 player，由通知栏媒体控制器继续控制
  bool _isBackgroundMode = false;
  // 定时关闭
  Timer? _sleepTimer;
  int? _sleepTimerMinutes;
  // 横向拖动快进快退前是否正在播放（拖动结束后恢复播放状态）
  bool _wasPlayingBeforeDrag = false;
  // 黑屏自动软解回退：部分机型硬解（hwdec=auto-safe）出现"有声音无画面"。
  // 播放开始后持续检测无视频帧则自动切软解重开一次；error 事件视频相关时同样触发。
  bool _autoHwdecFallbackDone = false;
  Timer? _blackScreenCheckTimer;
  int _noVideoSeconds = 0;
  // vo 兼容模式：部分机型 GPU 无法编译 spline36/mitchell 高质量着色器，导致 mpv
  // 视频输出（vo）失败——表现为「黑屏有声音」，且与解码方式无关（软解硬解同样黑屏，
  // 其他播放器正常）。置位后所有视频缩放属性一律使用通用 bilinear，并保持到会话结束。
  bool _voCompatMode = false;
  // 黑屏诊断：记录 videoParams 空/非空变化瞬间，用于区分「解码失败」与「解码成功但输出失败」
  bool _lastVideoParamsWasNull = false;
  double _playbackSpeed = 1.0;
  // 音频均衡器（复用音频播放器的 mpv lavfi equalizer 服务）
  final AudioEqualizerService _eqService = AudioEqualizerService();
  EqPreset _eqPreset = EqPreset.flat;
  bool _isBuffering = false;
  bool _isWaitingForCache = false;
  Timer? _cacheCheckTimer;

  // 横向滑动 seek 固定速率：滑满一屏宽对应的秒数（与视频时长无关）。
  static const double _fullSwipeSeekSeconds = 90.0;

  // 双击左右区域的快进/快退秒数（参考 NextPlayer，默认 10 秒）。
  static const int _doubleTapSeekSeconds = 10;

  // 长按倍速值（可在播放器菜单「手势设置」中自定义，默认 2.0）。
  double _longPressSpeed = 2.0;
  // 左侧上下滑调节亮度（默认 true：左亮度右音量，与主流播放器一致）。
  bool _brightnessOnLeft = true;

  // ── 双指缩放画面 ──
  // 视频画面当前变换矩阵（缩放 + 平移）；identity = 未缩放。
  Matrix4 _videoTransform = Matrix4.identity();
  // 画面已被缩放/平移（用于在非沉浸式时显示「还原画面」按钮）。
  bool _isVideoZoomed = false;
  // 双指捏合进行中（第二根手指落下到抬起之间，屏蔽单指 seek/音量/亮度路由）。
  bool _pinchActive = false;
  // 捏合开始时的焦点与基准矩阵：scale 相对 onScaleStart 累积，
  // 新矩阵 = 焦点平移 * 绕起始焦点缩放 * 基准矩阵。
  Offset _pinchStartFocal = Offset.zero;
  Matrix4 _pinchBaseMatrix = Matrix4.identity();
  // 单指拖动轴向路由：0 未 determined，1 横向 seek，2 纵向音量/亮度。
  int _singleDragAxis = 0;
  Offset _singleDragStart = Offset.zero;

  // 远程流式播放
  String? _currentStreamUrl;

  // Swipes for Volume & Brightness
  double _volume = 0.8; // 0.0 to 1.0
  double _brightness = 1.0; // 0.0 to 1.0
  bool _showVolumeSlider = false;
  bool _showBrightnessSlider = false;
  Timer? _sliderTimer;

  // 与系统音量同步：应用内音量滑块反映并控制系统媒体音量
  static const MethodChannel _volumeChannel = MethodChannel(
    'com.sequl.zenfile/volume',
  );
  Timer? _volumePollTimer;
  double _volumeBeforeMute = 0.5;

  Timer? _hideTimer;
  late AnimationController _controlsAnimController;
  late Animation<double> _controlsOpacity;

  // Horizontal drag seek
  bool _isHorizontalDragging = false;
  double _dragStartX = 0;
  Duration _dragStartPosition = Duration.zero;
  int _dragSeekDelta = 0;

  // Frame preview during drag
  bool _isPreviewDragging = false;
  Uint8List? _previewImage;
  Timer? _previewDebounceTimer;
  Duration _previewTarget = Duration.zero;

  // Double-tap seek accumulation & animation
  bool _showSeekLeft = false;
  bool _showSeekRight = false;
  Timer? _seekIndicatorTimer;
  int _seekSeconds = 0;

  // Long press 2.0x speed
  bool _isLongPressSpeed = false;
  double _previousSpeed = 1.0;

  // Utilities
  bool _isMuted = false;
  // Playback mode: 0=sequential, 1=list loop, 2=single loop, 3=shuffle
  int _playbackMode = 0;
  bool _isShuffled = false;
  List<int> _shuffleQueue = const [];
  int _shufflePos = 0;
  int _rotationTurns = 0; // 0=0°, 1=90°顺时针, 2=180°, 3=270°
  // 容器元数据标题（MP4/MKV 等内嵌 Title）。播放时标题栏优先显示，
  // 为空（无元数据/读取失败）回退文件名。切集与重建 player 后重置。
  String? _mediaTitle;
  // 顶栏副行的媒体编码/分辨率信息（如 "H264 / AAC • 1080p"）。
  // 数据源 = mpv 当前选中轨道（player.state.track 的 codec / demux 分辨率，
  // 兼取 videoParams 实际输出宽高），与容器标题同时机刷新（duration +
  // playing 兜底）；空串时 overlay 不渲染该段。切集重置。
  String _mediaInfoLine = '';
  int _aspectRatioMode =
      0; // 0=原始比例, 1=拉伸填充, 2=居中, 3=填充屏幕, 4=16:9, 5=4:3, 6=自定义
  double _customAspectRatio = 16 / 9;
  String? _aspectToast;
  Timer? _aspectToastTimer;

  // Subtitle
  bool _subtitleEnabled = false;
  String? _subtitlePath;
  double _subtitleFontSize = 24;
  double _subtitlePosition = 100; // 0=顶部, 100=底部
  bool _subtitleNoBackground = false;

  // Audio / Subtitle track selection
  List<AudioTrack> _availableAudioTracks = [];
  List<SubtitleTrack> _availableSubtitleTracks = [];
  AudioTrack _currentAudioTrack = const AudioTrack('auto', null, null);
  SubtitleTrack _currentSubtitleTrack = const SubtitleTrack('auto', null, null);
  StreamSubscription<Tracks>? _tracksSub;
  StreamSubscription<Track>? _trackSub;

  /// 播放器事件订阅（error / playing / position / duration / buffering / completed）。
  ///
  /// ⚠️ 必须保存、在 `dispose()` 时取消，并让 `_initListeners()` 幂等：
  /// `_switchHwdec()`（用户手动切硬解、或黑屏自动软解回退）会**重建 player 并再次
  /// 调用 `_initListeners()`**；不摘掉旧订阅，旧 player 上的回调会在重建窗口内继续
  /// 驱动本页 UI（两个 player 的事件同时打到同一个 State），而旧 player 退役后这些
  /// 订阅再也没有机会被取消。后台播放模式下本页销毁也不销毁 player，同理。
  final List<StreamSubscription<dynamic>> _playerSubs =
      <StreamSubscription<dynamic>>[];

  // 解码方式：true=硬解(auto-safe), false=软解(no)，持久化保存
  bool _useHardwareDecode = true;

  // ── 软解自适应画质档位 ────────────────────────────────────────────────
  // v1.1.41 及之前软解固定写死 skiploopfilter=all（无条件关掉去块滤波），
  // 低码率视频满屏块状伪影；同时 framedrop 因属性名写错（frame-drop）从未生效，
  // 于是「糊」和「不流畅」两头都占。现改为：默认画质优先，运行时按解码器丢帧
  // 计数自动逐级降质，流畅后再自动升回。
  // 0=画质优先（不跳滤波 + spline36）→ 3=流畅优先（跳全部滤波 + bilinear）
  int _swQualityTier = 0;
  Timer? _frameDropWatchTimer;
  int _frameDropCount = 0; // observeProperty 上报的最新解码器丢帧总数
  int _frameDropBaseline = 0; // 上一个监测窗口结束时的计数值
  // 下面两个只用于「播放信息」诊断，**不参与降质决策**：
  // 「解码一帧不丢却明显顿挫」和「解码跟不上」是两种完全不同的卡顿，
  // 只看解码器丢帧数会把前者判成「很流畅」。两个计数分开给，才能一眼分辨。
  int _renderDropCount = 0; // frame-drop-count：来不及显示的帧数
  int _delayedFrameCount = 0; // vo-delayed-frame-count：被延后显示的帧数
  // 这三个属性名是 mpv 版本/渲染后端相关的，注册失败时计数会**一直保持 0**。
  // 若不区分「真的是 0」和「根本没采集到」，「播放信息」会把采集失败报成
  // 「全程无丢帧」—— 假绿比不报更糟（用户回报 clean，我们却拿着没数据的结论）。
  bool _decDropWatchOk = false;
  bool _renderDropWatchOk = false;
  bool _delayedDropWatchOk = false;
  // 「播放信息」用的 Flutter UI 帧统计。
  // 视频画面走 Texture（原生直接渲染），其更新**不产生 Flutter frame** ⇒ 播放中
  // 若 frames 几乎不涨，说明 Flutter 侧根本没在渲染，卡顿必在视频管线；反之
  // janky 多就说明卡在 Flutter 这一层（控制栏动画 / 字幕 overlay / setState 重建）。
  // 这是目前唯一能把「视频管线卡」与「UI 层卡」分开的探针。
  int _uiFrameCount = 0;
  int _uiJankyFrames = 0;
  int _uiWorstFrameMs = 0;
  int _cleanWindowsInARow = 0;
  static const Duration _frameDropWindow = Duration(seconds: 2);
  // 一个窗口（2s）内解码器丢帧达到该值即判定「跟不上」，降一级
  static const int _frameDropDowngradeThreshold = 6;
  // 连续多少个零丢帧窗口后升一级（20s 完全流畅才恢复画质，避免反复横跳）
  static const int _cleanWindowsToUpgrade = 10;
  // 外挂字幕改用 Flutter overlay 渲染，确保字号/位置滑块对所有格式 100% 生效
  List<SubtitleCue> _externalCues = [];
  int _activeCueIndex = -1;
  StreamSubscription<Duration>? _positionSub;

  // Playback Progress
  Timer? _progressSaveTimer;
  bool _hasRestoredPosition = false;

  /// 本会话是否已经真正开始播过（playing=true 出现过至少一次）。
  /// 用于「恢复进度后是否自动起播」：startPaused 进场（继续播放卡片）保持
  /// 暂停，但用户手动开播后切下一集 / 完播自动连播仍要继续播；后台播放中
  /// 接管回来的会话在 listener 挂上瞬间也会收到 playing=true，同样正确。
  bool _everPlayed = false;

  // Dynamic playlist (auto-built from directory when widget.playlist is empty)
  List<dynamic>? _resolvedPlaylist;

  @override
  void initState() {
    super.initState();
    // 视频播放器是沉浸态页面：壳内导航（「导航栏常驻其他页面」开启）进入时，
    // 始终收起底部 4-tab，避免导航栏与播放器控制条重叠、挤压画面。dispose 复位。
    ShellNavigator.setChildImmersive(true);
    // 「播放信息」的 Flutter UI 帧统计（见 _onFrameTimings）；dispose 里成对摘除。
    SchedulerBinding.instance.addTimingsCallback(_onFrameTimings);
    _currentIndex = widget.initialIndex ?? 0;
    _customAspectRatio = PreferencesService.getVideoCustomAspectRatio();
    _subtitleFontSize = PreferencesService.getSubtitleFontSize();
    _subtitlePosition = PreferencesService.getSubtitlePosition();
    _subtitleNoBackground = PreferencesService.getSubtitleNoBackground();
    _useHardwareDecode = PreferencesService.getUseHardwareDecode();
    _alwaysShowProgress = PreferencesService.getVideoProgressAlwaysShow();
    _playbackSpeed = PreferencesService.getVideoPlaybackSpeed();
    _longPressSpeed = PreferencesService.getVideoLongPressSpeed();
    _brightnessOnLeft = PreferencesService.getVideoBrightnessOnLeft();
    _volume = PreferencesService.getVideoVolume();
    _isBackgroundMode = PreferencesService.getVideoBackgroundMode();
    if (_isBackgroundMode) {
      // 记住的后台播放偏好（开关状态已持久化）：首帧后把播放器挂到通知栏媒体
      // 控制器，离开页面即继续后台播放。
      // ⚠️ 这里**绝不能自动 pop 播放页**：旧实现调的是 `_startBackgroundMode()`，
      // 而它内部含 `Navigator.pop` + 「已进入后台播放」提示 ⇒ 只要开过一次后台
      // 播放（偏好被持久化为 true 且全库再无写 false 的地方），之后打开**任何**
      // 视频都会立刻退出播放页、画面根本没出现过，用户只看到一句提示。
      // 已经挂着同一个视频时（从通知栏返回 / 重复打开同一部）不重复 attach。
      // ⚠️ 这里走**纯 attach**、**不申请权限也不诊断**：偏好是粘性的，用户开过一次
      // 后台播放后，之后每打开一部视频都会进到这里；若走 `_startBackgroundMode()`，
      // 每次打开视频都会弹一次系统通知权限框（打断刚开播的画面，并让 Activity 反复
      // 切前后台）。权限提示只在用户**主动**点「后台播放」时给
      // （`_toggleBackgroundMode` → `_startBackgroundMode`）。
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        final handler = getAudioHandler();
        final source = widget.videoPath;
        if (source.isEmpty) return;
        // ① 幂等：**本页这个 player 已经在通知栏上**（`diagnose.onReattach`、
        //    `_switchHwdec` 重建后的内部重挂都会再走到这里）⇒ 直接返回。
        //    判据用**本页 player 的身份**，不用「源路径是否在播」那种猜法：后者在
        //    流地址解析前/后结果不同（远程/加密视频会变成带随机端口的代理 URL）。
        if (identical(handler.currentPlayer, player) && handler.videoSession)
          return;
        // ② 后台旧会话的**接管退役**已在启动流程最开始完成（见 initState 里
        //    「接管后台视频会话」那段注释），这里只剩「把本页 player 挂上去」。
        //    ⚠️ 绝不能改成上一版那样「发现后台已有会话就静默跳过 attach」：那会让
        //    第一个实例被永久霸占，每进出一次多一个存活 mpv 实例，第 3-4 次即
        //    `CRASH_NATIVE`（2026-09-28 真机日志，硬解/软解均复现）。
        WebdavDebugLog.log('[vp] postFrame 自动 attach 后台播放（偏好粘性）');
        // ⚠️ 必须 `silent: true`：这是「偏好粘性」的自动挂载，**不是**用户主动开启
        // 后台播放，弹「已进入后台播放」会变成「每次重进播放页都弹一次」
        // （用户反馈 2026-09-28）。与 `_switchHwdec` 重建后的内部重挂保持一致。
        await _attachToBackgroundHandler(silent: true);
      });
    }

    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeRight,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.portraitUp,
    ]);

    _controlsAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );
    _controlsOpacity = CurvedAnimation(
      parent: _controlsAnimController,
      curve: Curves.easeInOut,
    );
    _controlsAnimController.value = 1.0;

    // 软解模式使用更大的缓冲区，减少高码率视频卡顿
    const bufferSize = 64 * 1024 * 1024;
    player = Player(
      configuration: const PlayerConfiguration(
        ready: null,
        logLevel: MPVLogLevel.warn,
        bufferSize: bufferSize,
      ),
    );
    MpvAudioOutputService.notePlayerCreated(player, 'video-init');
    controller = VideoController(
      player,
      configuration: VideoControllerConfiguration(
        // 硬解=auto-safe，软解=no（纯 CPU 解码，兼容部分硬解黑屏/花屏的机型）
        hwdec: _useHardwareDecode ? 'auto-safe' : 'no',
      ),
    );
    // 播放器内部音量固定最大，由系统音量统一控制（与切换解码路径保持一致）
    player.setVolume(100.0);
    // ⚠️ 进入播放页**绝不回写系统音量**（issue #41）：旧逻辑在此把「上次记忆音量」
    // 写回系统（默认 1.0=最大），于是用户把手机调低/静音后，一播放就被顶回满音量；
    // 且 `setStreamVolume` 改的是**全局媒体音量**，连带之后播放音频也变满音量。
    // 正确做法：只读系统音量作为初始值（下方 `_syncVolumeFromSystem` 完成），
    // 仅在用户拖动应用内滑块/点静音时才写系统音量。

    // 排查远程（WebDAV/OpenList 302、本地代理）播放失败：记录 libmpv 的错误事件。
    // 与 webdav_debug.log 同源，release 包同样可查；排查完毕后随 WebdavDebugLog
    // 总开关一起关闭。
    // ⚠️ error / playing 两个监听已移入 `_initListeners()` 统一管理（见下方调用）：
    // 它们同属「player 事件订阅」，必须与 position/duration 等一样可被取消，否则
    // 每次 `_switchHwdec()` 重建 player 都会留下一份永不取消的旧订阅。顺带修掉一个
    // 既有缺口 —— 原先 error 只在首次 `initState` 挂，软解重建后新 player 的错误
    // 不再被记录，`_maybeAutoFallbackOnError` 也永远不会再触发。

    // 覆盖 media_kit 硬编码的 network-timeout=5s。
    // SMB/FTP/SFTP 建立连接+认证可能需要 5-10s，5s 超时会导致 libmpv
    // 在数据到达前就放弃播放。设为 60s 给本地代理足够时间启动下载。
    // 必须在 _startPlayback 之前完成，否则播放已经开始读取超时值。
    _initListeners();
    _initTrackListeners();
    () async {
      // 接管后台视频会话：后台还挂着**别的** player 时，先把它退役再配置/起播本页
      // 播放器 —— 保证本页 `open()` 时进程里只有一个 mpv 实例。
      // ⚠️ 时序很重要：放到这里（`configureBeforeOpen` 之前）而不是 postFrame，
      // 是因为真机崩溃就发生在 `open()` 里/后不久（2026-09-28 日志：`open()` 之后
      // 0.25s 崩、无任何日志）。旧实现让后台会话**永久霸占**第一个实例（既不退役
      // 也没人引用），每进出一次多一个存活实例，第 3-4 次即 `CRASH_NATIVE`。
      if (_isBackgroundMode) {
        final h = getAudioHandler();
        if (h.videoSession && !identical(h.currentPlayer, player)) {
          WebdavDebugLog.log(
            '[vp] 进场接管后台视频会话（同一部=${h.isPlayingSource(widget.videoPath)}）',
          );
          await h.takeOverBackgroundSession(reason: 'video-takeover');
        }
      }
      try {
        final platform = player.platform;
        if (platform is NativePlayer) {
          // 音频输出（AO 候选链 + 音频会话 id）配置：必须在 open 之前完成，
          // mpv 只在初始化音频输出链时读这些选项；档位语义见服务内注释。
          //
          // ⚠️ 档位动态决策（见 `_resolveVideoAoMode`，issue #102）：
          // 后台音乐（audiotrack）存活时强制 OpenSL ES —— 规避 ao_audiotrack
          // 共享 JNI 缓存的 refcount 竞态（2026-09-28 tombstone
          // "JNI DETECTED ERROR: mid == null"）；否则跟随用户档位
          // （默认 Auto = audiotrack 优先）。Android 14+ 部分新机型
          // opensles 建链成功却静音，`opensles,audiotrack` 候选链无法自救
          // （mpv 视 opensles「成功」就不回退），audiotrack 优先才能出声。
          // 代价：后台音乐播放中看视频时，音效软件（RootlessJamesDSP 类）
          // 在视频页不生效（opensles 无法广播会话号）。
          await MpvAudioOutputService.configureBeforeOpen(
            player,
            mode: _resolveVideoAoMode(),
            tag: 'video',
          );
          await platform.setProperty('network-timeout', '60');
          // 远程（含本地代理 127.0.0.1）播放：放大缓存与解复用缓冲，吸收代理喂流的
          // 脉冲式抖动，使 SFTP/FTP/SMB 与 WebDAV 直连一样流畅。此前这些仅在软解模式
          // 才设置，硬解（默认）下 demuxer 缓冲极小，代理轻微抖动即导致 libmpv 缓冲
          // 耗尽而周期性卡顿。WebDAV 直连不经过 Dart 代理故不受影响。
          //
          // ⚠️ 只对远程/代理源生效。`demuxer-max-bytes` 不是「预留」而是 mpv **真的
          // 会吃满**的内存上限：本地文件根本用不上 60s 预读，无条件抬到 300M 只会把
          // native 侧 RSS 顶高几百 MB，小内存机型被系统拖慢反而更卡。本地这里显式写成
          // 与 media_kit 的 bufferSize 同值（64M）——这样无论它和 media_kit 自身那份
          // 默认属性的写入顺序谁先谁后，本地都稳定落在 64M，不出现「谁后写谁生效」。
          if (_isRemoteSource) {
            await platform.setProperty('cache-secs', '60');
            await platform.setProperty('demuxer-max-bytes', '300M');
            await platform.setProperty('demuxer-readahead-secs', '60');
          } else {
            await platform.setProperty('demuxer-max-bytes', '64M');
            await platform.setProperty('demuxer-readahead-secs', '20');
          }
          // 注意：不在初始化时设置 sub-ass-override，否则会破坏 VOBSub 位图字幕渲染
          // sub-ass-override 仅在加载 ASS/SSA 字幕时应用（见 _applySubtitle）
          await platform.setProperty(
            'sub-font-size',
            _subtitleFontSize.round().toString(),
          );
          await platform.setProperty(
            'sub-pos',
            _subtitlePosition.round().toString(),
          );
          await _applySubtitleBackgroundProps(platform);
          // 软解模式启用「画质优先 + 自适应降质」；硬解模式只提升输出缩放质量
          if (!_useHardwareDecode) {
            await _applySoftwareDecodeOptimizations(platform);
          } else {
            await _applyVideoOutputQuality(platform, highQuality: true);
            // 硬解也挂上丢帧观测（不参与降质，见 _onFrameDropWindow）：
            // 「卡顿」这类反馈没有量化数字根本排不动，这一项是唯一的证据来源。
            await _startFrameDropWatch(platform);
          }
          // 音频均衡器：绑定到当前 mpv 原生播放器，恢复上次使用的预设
          try {
            await _eqService.attach(platform);
            final savedEq = PreferencesService.getAudioEqPreset();
            _eqPreset = EqPresetExtension.fromKey(savedEq);
            await _eqService.applyPreset(_eqPreset);
          } catch (eqErr) {
            debugPrint('视频均衡器初始化失败: $eqErr');
          }
        }
      } catch (e) {
        debugPrint('设置 network-timeout 失败: $e');
      }
      // 起播后采集音频输出诊断（回读实际生效的 AO + 复刻 RJ 的挂音效自检）
      // 仅在诊断日志开启时产生，否则零开销。
      MpvAudioOutputService.schedulePlaybackDiagnostics(player, 'video');
      _startPlayback();
      _resolvePlaylist();
    }();
    // 以系统音量为单一来源，播放器内部音量固定最大，避免双重缩放。
    // 进场首次对齐静默（不弹音量条），且不改写系统音量（issue #41）。
    _syncVolumeFromSystem(setPlayerVolume: true, showIndicator: false);
    _startVolumePolling();
    _startHideTimer();

    // 同步初始系统方向 -> 全屏状态。
    // 若用户从横屏状态打开视频（或系统已处于自动横屏），应立即进入全屏播放器 UI，
    // 避免出现"竖屏 UI 被旋转到横屏"的错位观感。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final orientation = MediaQuery.of(context).orientation;
      _syncFullScreenWithOrientation(orientation);
    });
  }

  /// 系统方向变化时自动同步全屏状态。
  /// 规则：
  /// - 系统进入横屏 -> 自动进入全屏（沉浸 + 控件按横屏布局），让"自动旋转"等价于"全屏播放"。
  /// - 系统回到竖屏 -> 退出全屏 UI（除非用户是手动全屏锁定，此时保持）。
  /// 注意：系统驱动的全屏不锁定方向（保持允许横竖屏），因此手机转回竖屏即可退出全屏；
  /// 只有用户手动点全屏才会锁定横屏。
  void _syncFullScreenWithOrientation(Orientation orientation) {
    // 用户手动锁定全屏时，忽略系统方向变化（保持锁定）。
    if (_userLockedFullScreen) return;

    final target = orientation == Orientation.landscape;
    if (target == _isFullScreen) return;

    _isFullScreen = target;
    // 仅切换系统 UI 沉浸状态，不锁定方向（方向仍由系统自动旋转控制）。
    if (target) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    } else {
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
    }
    if (mounted) setState(() {});
  }

  /// 当前片源是不是「远程 / 本地流式代理」。
  ///
  /// 这个判据只用于**性能取舍**（要不要开大缓冲、播放信息里显示哪种源），
  /// 不参与任何功能分支，所以按路径前缀判断即可。
  bool get _isRemoteSource {
    final path = widget.videoPath;
    return widget.isRemote ||
        path.startsWith('http://') ||
        path.startsWith('https://') ||
        path.startsWith('remote://');
  }

  /// 「播放信息」里的源类型：用户反馈卡顿时，这一行决定排查方向。
  String get _sourceKind {
    final path = widget.videoPath;
    if (path.startsWith('http://127.0.0.1') ||
        path.startsWith('http://localhost')) {
      return 'stream-proxy(127.0.0.1)';
    }
    if (path.startsWith('http://') || path.startsWith('https://')) {
      return 'http';
    }
    if (path.startsWith('remote://')) return 'remote';
    return 'local';
  }

  void _startPlayback() async {
    // 暂停远程缩略图队列：远程视频流式播放与缩略图下载共享同一网络带宽，
    // 边播边下缩略图是远程视频卡顿的主要诱因之一，这里把带宽优先让给播放流。
    MediaThumbnailService.beginPlayback();
    // 视频开始播放时，立即暂停后台音频，避免两路声音混在一起
    try {
      getAudioHandler().pauseForVideo();
    } catch (_) {}
    if (!widget.videoPath.startsWith('http://') &&
        !widget.videoPath.startsWith('https://') &&
        !widget.videoPath.startsWith('remote://')) {
      _currentFilePath = widget.videoPath;
    }
    // 最后播放文件始终记录（不受「记住播放位置」影响：顶部卡片需要）
    if (_currentFilePath != null) {
      PreferencesService.saveLastPlayedVideo(_currentFilePath!, _fileName);
    }

    // 处理 remote:// 路径（从视频类别打开远程视频）
    if (widget.videoPath.startsWith('remote://')) {
      setState(() => _isBuffering = true);
      final resolved = await _resolveRemotePath(widget.videoPath);
      if (resolved == null) {
        debugPrint('远程视频路径解析失败: ${widget.videoPath}');
        if (mounted) setState(() => _isBuffering = false);
        return;
      }
      _currentStreamUrl = resolved;
      player.open(Media(resolved), play: false);
      if (mounted) setState(() => _isBuffering = false);
      // 远程视频同样尝试自动加载同目录/已映射的外挂字幕（下载到本地缓存后
      // 走既有 _applySubtitle 流程），此前 remote:// 分支直接 return 跳过。
      _autoMatchSubtitle();
      return;
    }

    // 处理本地代理 URL（流式播放：http://127.0.0.1:PORT/stream...）
    // 记录到 _currentStreamUrl 以便 dispose 时清理流式会话（HTTP 服务器+后台下载）
    if (widget.videoPath.startsWith('http://127.0.0.1') ||
        widget.videoPath.startsWith('http://localhost')) {
      _currentStreamUrl = widget.videoPath;
    }

    // For remote files that are being cached, wait until the download completes
    // (download goes to .partial file, then renames to the actual file)
    if (widget.isRemote && !widget.videoPath.startsWith('http')) {
      final file = File(widget.videoPath);
      final initialSize = file.existsSync() ? file.lengthSync() : 0;
      // If file is empty or very small (placeholder), wait for download to complete
      if (initialSize < 1024) {
        // less than 1KB = placeholder file
        setState(() => _isWaitingForCache = true);
        _cacheCheckTimer = Timer.periodic(const Duration(milliseconds: 500), (
          timer,
        ) {
          if (!mounted) {
            timer.cancel();
            return;
          }
          try {
            if (!file.existsSync()) return;
            final currentSize = file.lengthSync();
            // File size significantly increased = download complete (renamed from .partial)
            if (currentSize > 1024 && currentSize != initialSize) {
              timer.cancel();
              if (mounted) {
                setState(() => _isWaitingForCache = false);
                _openMediaWithRetry();
              }
            }
          } catch (_) {}
        });
        return;
      }
    }
    _openMediaWithRetry();
  }

  void _openMediaWithRetry() {
    // 每个播放会话重置黑屏自动回退状态
    _autoHwdecFallbackDone = false;
    _noVideoSeconds = 0;
    _lastVideoParamsWasNull = false;
    WebdavDebugLog.log(
      '【黑屏诊断】打开视频 路径=${WebdavDebugLog.mask(widget.videoPath)} '
      '硬解=$_useHardwareDecode voCompat=$_voCompatMode',
    );
    _startBlackScreenCheck();
    player.open(Media(widget.videoPath), play: false);
    // startPaused=false（默认 / 分类页卡片 / 各打开入口）→ 进场即自动播放；
    // 仅「继续播放」卡片显式传 true，停在记忆进度保持暂停。
    if (!widget.startPaused) player.play();
    // 崩溃定位哨兵：`open()` 之后紧邻的一段没有任何日志，若进程崩在这里，上面那行
    // 「打开视频」就是日志最后一行 —— 用它把「崩在 open 里」和「崩在之后」分开。
    WebdavDebugLog.log('[vp] open() 已发出 player=#${identityHashCode(player)}');
    _autoMatchSubtitle();
  }

  // ─── 黑屏自动软解回退 ────────────────────────────────────────────────────
  // 部分 Android 机型在 mpv 硬解（hwdec=auto-safe）下播放所有视频均"有声音无画面"，
  // 播放器本身无错误事件。播放开始后若持续无视频帧输出（videoParams 为空）即判定
  // 黑屏，自动以软解重建并续播，无需用户手动切换。

  /// 启动黑屏检测：仅硬解模式启用；检测到连续无视频帧达到阈值后自动软解回退。
  void _startBlackScreenCheck() {
    _stopBlackScreenCheck();
    if (!_useHardwareDecode) return;
    _blackScreenCheckTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) {
        _stopBlackScreenCheck();
        return;
      }
      if (_autoHwdecFallbackDone) {
        _stopBlackScreenCheck();
        return;
      }
      // 记录 videoParams 空/非空变化瞬间（黑屏诊断关键证据）
      final vp = player.state.videoParams;
      if (vp == null) {
        if (!_lastVideoParamsWasNull) {
          WebdavDebugLog.log(
            '【黑屏诊断】视频帧消失 playing=${player.state.playing} '
            'buffering=${player.state.buffering} hwdec=$_useHardwareDecode voCompat=$_voCompatMode',
          );
          _lastVideoParamsWasNull = true;
        }
      } else {
        if (_lastVideoParamsWasNull) {
          WebdavDebugLog.log(
            '【黑屏诊断】视频帧恢复 ${vp.w}x${vp.h} '
            'pixel=${vp.pixelformat} hwPixel=${vp.hwPixelformat} '
            'hwdec=$_useHardwareDecode voCompat=$_voCompatMode',
          );
        }
        _lastVideoParamsWasNull = false;
      }
      // 仅正在播放时判定（暂停/未开始播放不算黑屏）
      if (!player.state.playing) {
        _noVideoSeconds = 0;
        return;
      }
      if (vp == null) {
        _noVideoSeconds++;
        if (_noVideoSeconds >= 5) {
          _noVideoSeconds = 0;
          _autoHwdecFallbackDone = true;
          _stopBlackScreenCheck();
          WebdavDebugLog.log('【黑屏诊断】触发自动软解回退: 播放中连续5秒无视频帧');
          unawaited(_autoFallbackToSoftDecode());
        }
      } else {
        _noVideoSeconds = 0;
      }
    });
    // 播放 3 秒后记录一次画面状态快照（即使检测未触发也能看到画面是否正常）
    Future.delayed(const Duration(seconds: 3), () {
      if (!mounted) return;
      final vp = player.state.videoParams;
      // texture id：由原生 SurfaceProducer 注册到 Flutter 引擎；null = Surface 未创建/未注册
      //（渲染管线在原生层即断裂）。rect：视频输出矩形，null = 尚未收到 Resize 回调。
      WebdavDebugLog.log(
        '【黑屏诊断】3秒快照 playing=${player.state.playing} '
        'videoParams=${vp != null ? "${vp.w}x${vp.h} pixel=${vp.pixelformat} hwPixel=${vp.hwPixelformat}" : "null"} '
        'textureId=${controller.id.value} rect=${controller.rect.value != null ? "${controller.rect.value!.width.toInt()}x${controller.rect.value!.height.toInt()}" : "null"} '
        'buffering=${player.state.buffering} hwdec=$_useHardwareDecode voCompat=$_voCompatMode',
      );
    });
  }

  void _stopBlackScreenCheck() {
    _blackScreenCheckTimer?.cancel();
    _blackScreenCheckTimer = null;
  }

  /// 播放错误分两类处理：
  /// 1. vo 视频输出层错误（vo/gpu/shader/display 等）——与解码方式无关，软解硬解
  ///    同样黑屏：先启用 vo 兼容模式（着色器降级 bilinear，无需重建），
  ///    若随后仍无视频帧再自动软解重建兜底。
  /// 2. 解码层错误（hwdec/mediacodec/vdpau/vaapi/vulkan/d3d 等）——硬解模式自动软解回退一次。
  void _maybeAutoFallbackOnError(String msg) {
    if (!mounted) return;
    final m = msg.toLowerCase();
    const voKeywords = [
      'vo/',
      'video output',
      'gpu',
      'shader',
      'display',
      'opengl',
      'gl_',
    ];
    const decKeywords = [
      'hwdec',
      'mediacodec',
      'vdpau',
      'vaapi',
      'vulkan',
      'd3d',
    ];
    if (voKeywords.any((k) => m.contains(k))) {
      unawaited(_enableVoCompatAndRecover());
    } else if (decKeywords.any((k) => m.contains(k)) &&
        _useHardwareDecode &&
        !_autoHwdecFallbackDone) {
      _autoHwdecFallbackDone = true;
      _stopBlackScreenCheck();
      unawaited(_autoFallbackToSoftDecode());
    }
  }

  /// 启用 vo 兼容模式：将 scale/cscale/dscale 重设为通用 bilinear。
  /// mpv 会在属性变化时重建 gpu 渲染器，通常可立即恢复画面（无需重建播放器）。
  /// 5 秒后若仍无视频帧，则自动软解重建兜底（重建同样保持兼容模式）。
  Future<void> _enableVoCompatAndRecover() async {
    if (_voCompatMode || !mounted) return;
    _voCompatMode = true;
    _stopBlackScreenCheck();
    WebdavDebugLog.log('【黑屏诊断】触发 vo 兼容模式（视频输出/着色器错误，降级 bilinear）');
    try {
      final platform = player.platform;
      if (platform is NativePlayer) {
        await platform.setProperty('scale', 'bilinear');
        await platform.setProperty('cscale', 'bilinear');
        await platform.setProperty('dscale', 'bilinear');
      }
    } catch (e) {
      debugPrint('vo 兼容模式设置失败: $e');
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          L10n.of(context).video_vo_compat,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: Theme.of(context).colorScheme.primary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
    // 等待 5 秒观察画面是否恢复；仍无视频帧则重建软解
    _blackScreenCheckTimer = Timer(const Duration(seconds: 5), () {
      if (!mounted) return;
      if (player.state.videoParams == null && !_autoHwdecFallbackDone) {
        _autoHwdecFallbackDone = true;
        unawaited(_autoFallbackToSoftDecode());
      }
    });
  }

  /// 自动软解回退：提示用户并复用 _switchHwdec 重建播放器续播。
  /// 重建前强制保持 vo 兼容模式，避免重建后的软解路径再次应用 spline36 导致依旧黑屏。
  Future<void> _autoFallbackToSoftDecode() async {
    if (!mounted || _autoHwdecFallbackDone) return;
    _autoHwdecFallbackDone = true;
    _voCompatMode = true;
    _stopBlackScreenCheck();
    WebdavDebugLog.log('【黑屏诊断】触发自动软解回退（重建播放器）');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          L10n.of(context).video_auto_fallback_soft,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: Theme.of(context).colorScheme.primary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
    await _switchHwdec(false);
  }

  Future<void> _autoMatchSubtitle() async {
    if (widget.videoPath.startsWith('http://') ||
        widget.videoPath.startsWith('https://')) {
      return;
    }
    if (widget.videoPath.startsWith('remote://')) {
      await _autoMatchRemoteSubtitle();
      return;
    }
    try {
      final videoFile = File(widget.videoPath);
      if (!await videoFile.exists()) return;

      // 优先恢复用户手动指定的外挂字幕（持久化映射），避免退出重播后需重新添加。
      final savedSubtitle = PreferencesService.getSubtitleMapping(
        widget.videoPath,
      );
      if (savedSubtitle != null && await File(savedSubtitle).exists()) {
        if (mounted) {
          setState(() {
            _subtitlePath = savedSubtitle;
            _subtitleEnabled = true;
          });
          // 延迟应用字幕，等待播放器初始化完成
          await Future.delayed(const Duration(milliseconds: 500));
          if (mounted) _applySubtitle(savedSubtitle);
        }
        return;
      }

      final dir = videoFile.parent;
      final videoNameWithoutExt = p.basenameWithoutExtension(widget.videoPath);
      final subtitleExtensions = ['.srt', '.ass', '.ssa', '.vtt', '.sub'];

      String? matchedSubtitle;
      for (final ext in subtitleExtensions) {
        final candidatePath = p.join(dir.path, '$videoNameWithoutExt$ext');
        if (await File(candidatePath).exists()) {
          // VOBSub 成对存在：优先用 .idx（mpv 加载位图字幕必须传 .idx）。
          if (ext == '.sub') {
            final idxPath = '${p.withoutExtension(candidatePath)}.idx';
            matchedSubtitle = await File(idxPath).exists()
                ? idxPath
                : candidatePath;
          } else {
            matchedSubtitle = candidatePath;
          }
          break;
        }
      }

      if (matchedSubtitle != null && mounted) {
        setState(() {
          _subtitlePath = matchedSubtitle;
          _subtitleEnabled = true;
        });
        // 延迟应用字幕，等待播放器初始化完成
        await Future.delayed(const Duration(milliseconds: 500));
        if (mounted) _applySubtitle(matchedSubtitle);
      }
    } catch (e) {
      debugPrint('自动匹配字幕失败: $e');
    }
  }

  /// 远程视频（remote://）自动匹配外挂字幕。
  /// 优先恢复用户手动映射（可指向 remote:// 或本地文件），否则在远程同目录按
  /// 扩展名优先级查找与视频同名的字幕文件；下载到本地缓存后复用 [_applySubtitle]。
  Future<void> _autoMatchRemoteSubtitle() async {
    try {
      final videoUri = widget.videoPath;
      final parsed = RemoteMediaTextService.parse(videoUri);
      if (parsed == null) return;
      final videoBase = p.posix
          .basenameWithoutExtension(parsed.remoteFilePath)
          .toLowerCase();

      // 1) 用户手动映射优先（持久化的是远程字幕虚拟路径或本地路径）
      final saved = PreferencesService.getSubtitleMapping(videoUri);
      if (saved != null) {
        String? localPath;
        if (saved.startsWith('remote://')) {
          localPath = await RemoteMediaTextService.downloadSubtitlePairToCache(
            saved,
          );
        } else if (await File(saved).exists()) {
          localPath = saved;
        }
        if (localPath != null && mounted) {
          setState(() {
            _subtitlePath = localPath;
            _subtitleEnabled = true;
          });
          await Future.delayed(const Duration(milliseconds: 500));
          if (mounted) _applySubtitle(localPath);
          return;
        }
      }

      // 2) 同目录同名自动匹配（.srt/.ass/.ssa/.vtt 优先，位图 .sub/.idx 兜底）
      const subtitleExtensions = [
        '.srt',
        '.ass',
        '.ssa',
        '.vtt',
        '.sub',
        '.idx',
      ];
      final siblings = await RemoteMediaTextService.listSiblingFiles(
        videoUri,
        extensions: subtitleExtensions.toSet(),
      );
      String? matchedUri;
      for (final ext in subtitleExtensions) {
        for (final s in siblings) {
          if (p.posix.extension(s.name).toLowerCase() == ext &&
              p.posix.basenameWithoutExtension(s.name).toLowerCase() ==
                  videoBase) {
            matchedUri = s.remoteUri;
            break;
          }
        }
        if (matchedUri != null) break;
      }
      if (matchedUri == null) return;
      final localPath = await RemoteMediaTextService.downloadSubtitlePairToCache(
        matchedUri,
      );
      if (localPath == null || !mounted) return;
      setState(() {
        _subtitlePath = localPath;
        _subtitleEnabled = true;
      });
      await Future.delayed(const Duration(milliseconds: 500));
      if (mounted) _applySubtitle(localPath);
    } catch (e) {
      debugPrint('自动匹配远程字幕失败: $e');
    }
  }

  void _applySubtitle(String subtitlePath) {
    try {
      // 解析外挂字幕，改用 Flutter overlay 渲染，确保字号/位置滑块 100% 生效
      final ext = p.extension(subtitlePath).toLowerCase();
      final isAss = ext == '.ass' || ext == '.ssa';
      // 外挂位图字幕：.idx（自动配对同名 .sub）、带同名 .idx 的 .sub、蓝光 .sup。
      // 无 .idx 配对的 .sub 视为文本字幕（MicroDVD），走文本解析分支。
      final isVobSub =
          ext == '.idx' ||
          ext == '.sup' ||
          (ext == '.sub' &&
              File('${p.withoutExtension(subtitlePath)}.idx').existsSync());
      // 仅对 ASS/SSA 字幕设置样式覆盖；VOBSub 等位图字幕必须保持 sub-ass-override=no
      final platform = player.platform;
      if (isAss) {
        if (platform is NativePlayer) {
          platform.setProperty('sub-ass-override', 'force');
        }
      } else if (isVobSub) {
        // VOBSub 位图字幕：必须设为 no 才能正确渲染。
        // VOBSub 由 .idx（文本索引）+ .sub（位图二进制）成对组成，mpv 加载时
        // 必须传入 .idx 路径（自动配对同名 .sub），且不能走 Flutter overlay
        // 文本解析（位图无法解析为 cue）。这里直接交给 mpv 渲染，跳过解析分支。
        if (platform is NativePlayer) {
          platform.setProperty('sub-ass-override', 'no');
        }
        _externalCues = const [];
        _activeCueIndex = -1;
        player.setSubtitleTrack(
          SubtitleTrack.uri(
            subtitlePath,
            title: L10n.of(context).external_subtitle_track,
          ),
        );
        // 关键修复：开启 mpv 原生渲染，否则位图字幕解码后不显示
        _syncSubVisibilityForTrack(
          SubtitleTrack.uri(
            subtitlePath,
            title: L10n.of(context).external_subtitle_track,
          ),
        );
        if (!_subtitleEnabled) {
          player.setSubtitleTrack(SubtitleTrack.no());
          _syncSubVisibilityForTrack(const SubtitleTrack('no', null, null));
        }
        // 位图字幕字号/位置由 mpv 自身控制，这里仍应用背景样式（不影响位图内容）。
        _applySubtitleBackground();
        if (mounted) setState(() {});
        return;
      }
      List<SubtitleCue>? cues;
      try {
        final content = File(subtitlePath).readAsStringSync();
        cues = SubtitleParser.parse(content, isAss: isAss);
      } catch (e) {
        debugPrint('解析外挂字幕失败，回退到 mpv 渲染: $e');
      }
      if (cues != null && cues.isNotEmpty) {
        _externalCues = cues;
        // 关闭 mpv 内嵌字幕渲染，避免与 overlay 双重显示
        try {
          player.setSubtitleTrack(SubtitleTrack.no());
        } catch (_) {}
        // 文本字幕走 Flutter overlay，同步关闭 mpv 原生渲染
        _syncSubVisibilityForTrack(const SubtitleTrack('no', null, null));
        _startSubtitlePositionSync();
        _updateActiveCue(_position);
        if (mounted) setState(() {});
        return;
      }
      // 解析失败兜底：仍用 mpv 渲染
      player.setSubtitleTrack(
        SubtitleTrack.uri(
          subtitlePath,
          title: L10n.of(context).external_subtitle_track,
        ),
      );
      // 文本兜底字幕走 SubtitleView，同步关闭 mpv 原生渲染
      _syncSubVisibilityForTrack(
        SubtitleTrack.uri(
          subtitlePath,
          title: L10n.of(context).external_subtitle_track,
        ),
      );
      if (!_subtitleEnabled) {
        player.setSubtitleTrack(SubtitleTrack.no());
      }
      _applySubtitleFontSize(_subtitleFontSize);
      _applySubtitlePosition(_subtitlePosition);
      _applySubtitleBackground();
      // 字幕轨刚加载时 mpv 可能尚未应用样式，延迟一帧重新应用，确保大小/位置生效
      Future.microtask(() {
        if (!mounted) return;
        _applySubtitleFontSize(_subtitleFontSize);
        _applySubtitlePosition(_subtitlePosition);
      });
    } catch (e) {
      debugPrint('应用字幕失败: $e');
    }
  }

  /// 监听播放进度，更新当前应显示的外挂字幕 cue
  void _startSubtitlePositionSync() {
    _positionSub?.cancel();
    _positionSub = player.stream.position.listen((pos) {
      _updateActiveCue(pos);
    });
  }

  void _updateActiveCue(Duration pos) {
    final total = _externalCues.length;
    if (total == 0) {
      if (_activeCueIndex != -1) {
        _activeCueIndex = -1;
        if (mounted) setState(() {});
      }
      return;
    }
    // ⚠️ 本方法挂在 position 流上（每秒若干次），此前每 tick 都全量线性扫描
    // `_externalCues`：一部电影上千条 cue，等于每个进度回调都跑一遍 O(n)。
    // 播放时绝大多数 tick 只有三种情况，都能 O(1) 判掉：
    //   ① 仍停在上一条 cue 上；② 刚进入下一条；③ 落在两条之间的间隙里。
    // 只有跳转（seek）或字幕文件本身乱序时才回退到全量扫描。
    final current = _activeCueIndex;
    var idx = -1;
    if (current >= 0 &&
        current < total &&
        pos >= _externalCues[current].start &&
        pos <= _externalCues[current].end) {
      idx = current;
    } else {
      final next = current + 1;
      if (next < total &&
          pos >= _externalCues[next].start &&
          pos <= _externalCues[next].end) {
        idx = next;
      } else if (current >= 0 &&
          current < total &&
          pos > _externalCues[current].end &&
          (next >= total || pos < _externalCues[next].start)) {
        // 间隙：明确没有字幕，不必扫
        idx = -1;
      } else if (current < 0 && pos < _externalCues[0].start) {
        // 片头还没到第一条
        idx = -1;
      } else {
        for (var i = 0; i < total; i++) {
          if (pos >= _externalCues[i].start && pos <= _externalCues[i].end) {
            idx = i;
            break;
          }
        }
      }
    }
    if (idx != _activeCueIndex) {
      _activeCueIndex = idx;
      if (mounted) setState(() {});
    }
  }

  void _toggleSubtitle() {
    setState(() {
      _subtitleEnabled = !_subtitleEnabled;
    });
    try {
      // 外挂字幕走 Flutter overlay，切换可见性即可，无需动 mpv 轨道
      if (_externalCues.isNotEmpty) return;
      if (_subtitleEnabled && _subtitlePath != null) {
        player.setSubtitleTrack(
          SubtitleTrack.uri(
            _subtitlePath!,
            title: L10n.of(context).external_subtitle_track,
          ),
        );
        // 按字幕类型同步 mpv 原生渲染开关（位图开、文本关）
        _syncSubVisibilityForTrack(
          SubtitleTrack.uri(
            _subtitlePath!,
            title: L10n.of(context).external_subtitle_track,
          ),
        );
        _applySubtitleFontSize(_subtitleFontSize);
        _applySubtitlePosition(_subtitlePosition);
        _applySubtitleBackground();
        Future.microtask(() {
          if (!mounted) return;
          _applySubtitleFontSize(_subtitleFontSize);
          _applySubtitlePosition(_subtitlePosition);
        });
      } else {
        player.setSubtitleTrack(SubtitleTrack.no());
        _syncSubVisibilityForTrack(const SubtitleTrack('no', null, null));
      }
    } catch (e) {
      debugPrint('切换字幕失败: $e');
    }
  }

  void _showPlaylist() {
    final hasPlaylist =
        (_effectivePlaylist != null && _effectivePlaylist!.isNotEmpty) ||
        (widget.assetPlaylist != null && widget.assetPlaylist!.isNotEmpty);
    if (!hasPlaylist) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(L10n.of(context).msg_no_playlist)));
      return;
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => _buildPlaylistPanel(ctx),
    );
  }

  Widget _buildPlaylistPanel(BuildContext ctx) {
    final theme = Theme.of(ctx);
    final playlist = _effectivePlaylist;
    final assetPlaylist = widget.assetPlaylist;
    final playlistLength = playlist?.length ?? assetPlaylist?.length ?? 0;

    return Container(
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Icon(
                  Icons.playlist_play_rounded,
                  color: theme.colorScheme.primary,
                  size: 24,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${L10n.of(context).msg_playlist} ($playlistLength)',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Flexible(
            fit: FlexFit.loose,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: playlistLength,
              padding: const EdgeInsets.only(bottom: 8),
              itemBuilder: (context, index) {
                String itemTitle = '';
                if (playlist != null) {
                  // 优先用调用方传入的真实文件名（加密文件解密后的名字），
                  // 避免显示密文名或流式 URL 的 basename（如 decrypt.mp4?path=...）。
                  final titles = widget.playlistTitles;
                  if (titles != null &&
                      index < titles.length &&
                      titles[index].isNotEmpty) {
                    itemTitle = titles[index];
                  } else {
                    final item = playlist[index];
                    if (item is String) {
                      itemTitle = item.split(RegExp(r'[/\\]')).last;
                    } else if (item is FileSystemEntity) {
                      itemTitle = item.path.split(RegExp(r'[/\\]')).last;
                    }
                  }
                } else if (assetPlaylist != null) {
                  final item = assetPlaylist[index];
                  itemTitle = item.title ?? '';
                }

                final isCurrent = index == _currentIndex;

                return ListTile(
                  leading: Icon(
                    isCurrent
                        ? Icons.play_circle_filled_rounded
                        : Icons.movie_rounded,
                    color: isCurrent
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                  title: Text(
                    itemTitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: isCurrent
                          ? FontWeight.bold
                          : FontWeight.normal,
                      color: isCurrent
                          ? theme.colorScheme.primary
                          : theme.colorScheme.onSurface,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    if (!isCurrent) {
                      _playAtIndex(index);
                    }
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _addSubtitle() async {
    if (widget.videoPath.startsWith('remote://')) {
      await _showRemoteSubtitlePicker();
      return;
    }
    await _addLocalSubtitle();
  }

  Future<void> _addLocalSubtitle() async {
    try {
      final provider = context.read<FileManagerProvider>();
      final pickedPaths = await InternalFilePickerScreen.show(
        context,
        rootPath: provider.rootPath,
      );
      if (pickedPaths != null && pickedPaths.isNotEmpty && mounted) {
        var subtitlePath = pickedPaths.first;
        // VOBSub 位图字幕由 .idx（文本索引）+ .sub（位图数据）成对组成，
        // mpv 加载 VOBSub 必须传入 .idx 路径（自动配对同名 .sub）。
        // 若用户选了 .sub，自动映射到同名的 .idx，否则 mpv 无法渲染。
        final pickedExt = p.extension(subtitlePath).toLowerCase();
        if (pickedExt == '.sub') {
          final idxPath = '${p.withoutExtension(subtitlePath)}.idx';
          if (await File(idxPath).exists()) {
            subtitlePath = idxPath;
          }
        }
        setState(() {
          _subtitlePath = subtitlePath;
          _subtitleEnabled = true;
        });
        // 持久化该视频手动指定的字幕路径，退出重播后自动恢复。
        if (!widget.videoPath.startsWith('http://') &&
            !widget.videoPath.startsWith('https://')) {
          await PreferencesService.saveSubtitleMapping(
            widget.videoPath,
            subtitlePath,
          );
        }
        _applySubtitle(subtitlePath);
      }
    } catch (e) {
      debugPrint('选择字幕文件失败: $e');
    }
  }

  /// 远程视频的「添加字幕」面板：列出远程同目录的字幕文件供选择，
  /// 另提供「本地」入口沿用原有本地文件选择器。
  Future<void> _showRemoteSubtitlePicker() async {
    const subtitleExtensions = {
      '.srt',
      '.ass',
      '.ssa',
      '.vtt',
      '.sub',
      '.idx',
    };
    final siblings = await RemoteMediaTextService.listSiblingFiles(
      widget.videoPath,
      extensions: subtitleExtensions,
    );
    if (!mounted) return;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF1E1E2E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        final l10n = L10n.of(ctx);
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                child: Row(
                  children: [
                    const Icon(Icons.subtitles_rounded, color: Colors.orange),
                    const SizedBox(width: 10),
                    Text(
                      l10n.msg_add_subtitle,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              ListTile(
                leading: const Icon(Icons.folder_open, color: Colors.white70),
                title: Text(
                  l10n.ui_local,
                  style: const TextStyle(color: Colors.white),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _addLocalSubtitle();
                },
              ),
              const Divider(height: 1, color: Colors.white12),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    l10n.ui_remote,
                    style: const TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                ),
              ),
              if (siblings.isEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                  child: Text(
                    l10n.msg_no_subtitle,
                    style: const TextStyle(color: Colors.white54),
                  ),
                )
              else
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: siblings.length,
                    itemBuilder: (_, i) {
                      final s = siblings[i];
                      return ListTile(
                        leading: const Icon(
                          Icons.subtitles_rounded,
                          color: Colors.orange,
                        ),
                        title: Text(
                          s.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white),
                        ),
                        onTap: () async {
                          Navigator.pop(ctx);
                          final local =
                              await RemoteMediaTextService
                                  .downloadSubtitlePairToCache(
                                    s.remoteUri,
                                    expectedSize: s.size > 0 ? s.size : null,
                                  );
                          if (local == null || !mounted) return;
                          setState(() {
                            _subtitlePath = local;
                            _subtitleEnabled = true;
                          });
                          await PreferencesService.saveSubtitleMapping(
                            widget.videoPath,
                            s.remoteUri,
                          );
                          _applySubtitle(local);
                        },
                      );
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  void _showSubtitleSettings() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1E1E2E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        final isLandscape =
            MediaQuery.of(ctx).orientation == Orientation.landscape;
        final maxHeight = isLandscape
            ? MediaQuery.of(ctx).size.height * 0.7
            : MediaQuery.of(ctx).size.height * 0.9;

        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return ConstrainedBox(
              constraints: BoxConstraints(maxHeight: maxHeight),
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: Colors.white24,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Icon(
                            Icons.subtitles_rounded,
                            color: Theme.of(ctx).colorScheme.primary,
                            size: 24,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            L10n.of(ctx).msg_subtitle_menu,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      // 添加字幕按钮
                      ListTile(
                        leading: Icon(
                          Icons.file_open_rounded,
                          color: Colors.white70,
                          size: 22,
                        ),
                        title: Text(
                          L10n.of(ctx).msg_add_subtitle,
                          style: TextStyle(color: Colors.white, fontSize: 15),
                        ),
                        trailing: Icon(
                          _subtitlePath != null
                              ? Icons.check_circle
                              : Icons.chevron_right,
                          color: _subtitlePath != null
                              ? Theme.of(ctx).colorScheme.primary
                              : Colors.white38,
                          size: 22,
                        ),
                        onTap: () async {
                          Navigator.pop(ctx);
                          await _addSubtitle();
                        },
                      ),
                      if (_subtitlePath != null) ...[
                        Divider(color: Colors.white12, height: 1),
                        // 字幕开关
                        SwitchListTile(
                          value: _subtitleEnabled,
                          onChanged: (v) {
                            setModalState(() => _subtitleEnabled = v);
                            _toggleSubtitle();
                          },
                          activeColor: Theme.of(ctx).colorScheme.primary,
                          title: Text(
                            _subtitleEnabled
                                ? L10n.of(ctx).msg_subtitle_on
                                : L10n.of(ctx).msg_subtitle_off,
                            style: TextStyle(color: Colors.white, fontSize: 15),
                          ),
                          secondary: Icon(
                            _subtitleEnabled
                                ? Icons.subtitles_rounded
                                : Icons.subtitles_off_rounded,
                            color: Colors.white70,
                            size: 22,
                          ),
                        ),
                      ],
                      Divider(color: Colors.white12, height: 1),
                      // 字幕大小滑块
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.format_size,
                              color: Colors.white70,
                              size: 22,
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    L10n.of(ctx).msg_subtitle_size,
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 15,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      Text(
                                        '12',
                                        style: TextStyle(
                                          color: Colors.white38,
                                          fontSize: 12,
                                        ),
                                      ),
                                      Expanded(
                                        child: Slider(
                                          value: _subtitleFontSize,
                                          min: 12,
                                          max: 60,
                                          divisions: 24,
                                          activeColor: Theme.of(
                                            ctx,
                                          ).colorScheme.primary,
                                          label: _subtitleFontSize
                                              .round()
                                              .toString(),
                                          onChanged: (v) {
                                            setModalState(
                                              () => _subtitleFontSize = v,
                                            );
                                            _applySubtitleFontSize(v);
                                            if (mounted) setState(() {});
                                          },
                                          onChangeEnd: (v) {
                                            PreferencesService.saveSubtitleFontSize(
                                              v,
                                            );
                                          },
                                        ),
                                      ),
                                      Text(
                                        '60',
                                        style: TextStyle(
                                          color: Colors.white38,
                                          fontSize: 12,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      SizedBox(
                                        width: 36,
                                        child: Text(
                                          _subtitleFontSize.round().toString(),
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 14,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      Divider(color: Colors.white12, height: 1),
                      // 字幕位置滑块
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.vertical_align_center,
                              color: Colors.white70,
                              size: 22,
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    L10n.of(ctx).msg_subtitle_position,
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 15,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      Text(
                                        L10n.of(ctx).msg_subtitle_pos_top,
                                        style: TextStyle(
                                          color: Colors.white38,
                                          fontSize: 12,
                                        ),
                                      ),
                                      Expanded(
                                        child: Slider(
                                          value: _subtitlePosition,
                                          min: 0,
                                          max: 100,
                                          divisions: 20,
                                          activeColor: Theme.of(
                                            ctx,
                                          ).colorScheme.primary,
                                          label: _subtitlePosition
                                              .round()
                                              .toString(),
                                          onChanged: (v) {
                                            setModalState(
                                              () => _subtitlePosition = v,
                                            );
                                            _applySubtitlePosition(v);
                                            if (mounted) setState(() {});
                                          },
                                          onChangeEnd: (v) {
                                            PreferencesService.saveSubtitlePosition(
                                              v,
                                            );
                                          },
                                        ),
                                      ),
                                      Text(
                                        L10n.of(ctx).msg_subtitle_pos_bottom,
                                        style: TextStyle(
                                          color: Colors.white38,
                                          fontSize: 12,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      SizedBox(
                                        width: 36,
                                        child: Text(
                                          _subtitlePosition.round().toString(),
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 14,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      Divider(color: Colors.white12, height: 1),
                      // 移除字幕背景透明层开关
                      SwitchListTile(
                        value: _subtitleNoBackground,
                        onChanged: (v) {
                          setModalState(() => _subtitleNoBackground = v);
                          _applySubtitleBackground();
                          PreferencesService.saveSubtitleNoBackground(v);
                        },
                        activeColor: Theme.of(ctx).colorScheme.primary,
                        title: Text(
                          L10n.of(ctx).msg_subtitle_no_background,
                          style: TextStyle(color: Colors.white, fontSize: 15),
                        ),
                        secondary: Icon(
                          Icons.layers_clear_rounded,
                          color: Colors.white70,
                          size: 22,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  /// 视频播放器音频均衡器对话框（复用音频播放器的 mpv lavfi equalizer）。
  /// 仅含均衡器预设，不包含播放速度/音调（视频通过顶部菜单单独调速度）。
  void _showEqualizerDialog() {
    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setModalState) {
          return DefaultTextStyle(
            style: const TextStyle(color: Colors.white),
            child: AlertDialog(
              backgroundColor: const Color(0xFF1E1E2E),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              title: Row(
                children: [
                  const Icon(
                    Icons.equalizer_rounded,
                    color: Colors.deepPurpleAccent,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    L10n.of(context).msgb7c87215,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ],
              ),
              content: SizedBox(
                width: double.maxFinite,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        L10n.of(dialogContext).eq_presets,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          for (final preset in EqPreset.values)
                            _eqPresetChip(preset, setModalState),
                        ],
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          icon: const Icon(
                            Icons.restart_alt_rounded,
                            color: Colors.white70,
                            size: 18,
                          ),
                          label: Text(
                            L10n.of(dialogContext).ui_restore_default,
                            style: const TextStyle(color: Colors.white70),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(
                              color: Colors.white.withValues(alpha: 0.2),
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          onPressed: () {
                            setModalState(() => _eqPreset = EqPreset.flat);
                            setState(() {});
                            _eqService.reset();
                            PreferencesService.saveAudioEqPreset('flat');
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: Text(
                    L10n.of(dialogContext).ui_done,
                    style: const TextStyle(
                      color: Colors.deepPurpleAccent,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  /// 均衡器预设芯片组件。
  Widget _eqPresetChip(EqPreset preset, StateSetter setModalState) {
    final isSelected = _eqPreset == preset;
    return ChoiceChip(
      label: Text(
        preset.labelL10n(L10n.of(context)),
        style: TextStyle(
          fontSize: 12,
          color: isSelected ? Colors.white : Colors.white70,
        ),
      ),
      selected: isSelected,
      selectedColor: Colors.deepPurpleAccent,
      backgroundColor: const Color(0xFF2A2A3E),
      onSelected: (selected) {
        if (!selected) return;
        setModalState(() => _eqPreset = preset);
        setState(() {});
        _eqService.applyPreset(preset);
        PreferencesService.saveAudioEqPreset(preset.key);
      },
    );
  }

  void _applySubtitleFontSize(double size) {
    try {
      final platform = player.platform;
      if (platform is NativePlayer) {
        // 仅使用 sub-font-size 设置绝对字号。之前同时设置 sub-scale 会导致
        // SRT 双重缩放、ASS 因内嵌样式被忽略而“大小不生效”，故移除 sub-scale。
        platform.setProperty('sub-font-size', size.round().toString());
      }
    } catch (e) {
      debugPrint('设置字幕大小失败: $e');
    }
  }

  void _applySubtitlePosition(double pos) {
    try {
      final platform = player.platform;
      if (platform is NativePlayer) {
        platform.setProperty('sub-pos', pos.round().toString());
      }
    } catch (e) {
      debugPrint('设置字幕位置失败: $e');
    }
  }

  Future<void> _applySubtitleBackgroundProps(NativePlayer platform) async {
    try {
      if (_subtitleNoBackground) {
        // 移除字幕背景透明层：背景全透明、无边框、无阴影
        await platform.setProperty('sub-back-color', '#00000000');
        await platform.setProperty('sub-border-size', '0');
        await platform.setProperty('sub-shadow-offset', '0');
      } else {
        // 恢复默认：无边框背景色（透明）、有边框、有阴影
        await platform.setProperty('sub-back-color', '#00000000');
        await platform.setProperty('sub-border-size', '3');
        await platform.setProperty('sub-shadow-offset', '1');
      }
    } catch (e) {
      debugPrint('设置字幕背景失败: $e');
    }
  }

  void _applySubtitleBackground() {
    try {
      final platform = player.platform;
      if (platform is NativePlayer) {
        _applySubtitleBackgroundProps(platform);
      }
    } catch (e) {
      debugPrint('设置字幕背景失败: $e');
    }
  }

  /// 视频页 AO 档位决策（issue #102：相机自录视频在部分新机型上静音）。
  ///
  /// ## 为什么要动态决策，而不是永远强制 OpenSL ES
  ///
  /// Android 14 起 OpenSL ES 被官方弃用（官方建议迁移 AAudio），部分新机型的
  /// `ao_opensles` **初始化成功却不出声**（issue #102 现场：Infinix Hot 60i，
  /// XOS 15.1 / Android 15 / Helio G81）。mpv 视其为「建链成功」，
  /// **不会**回退到候选链第二位的 audiotrack ⇒ 画面正常、全程静音；
  /// 同机音乐页走 `audiotrack,opensles`（[MpvAoMode.auto]）所以正常，
  /// 其他播放器（ExoPlayer/VLC，AudioTrack）同文件有声。
  ///
  /// ## 为什么后台音乐存活时仍要强制 OpenSL ES
  ///
  /// `ao_audiotrack` 的 JNI 方法缓存是 libmpv 全进程 static + 引用计数：
  /// 后台音乐（audiotrack）+ 视频页 Player 反复进出（每次建/毁一个
  /// audiotrack AO）会在计数归零清缓存时另一条 audiotrack 线程还活着
  /// ⇒ `CallIntMethod` 拿到已删除的 mid ⇒ ART abort（SIGABRT，tombstone
  /// 实锤 "JNI DETECTED ERROR: mid == null"）。所以后台还在放音乐
  /// （音乐侧占用 audiotrack）时，视频页维持 OpenSL ES —— 此时若设备
  /// 恰好 opensles 静音，属于已知取舍（比崩溃便宜）。
  ///
  /// 无后台音乐 ⇒ 跟随用户档位（默认 Auto = audiotrack 优先）。附带收益：
  /// 音效类应用的会话广播（contentType=MOVIE）在视频页重新变得可用。
  MpvAoMode _resolveVideoAoMode() {
    final handler = getAudioHandler();
    if (handler.hasActivePlayer && !handler.videoSession) {
      return MpvAoMode.openSlEs;
    }
    // issue #110 追复：对称兜底——多个 mpv 实例并存时统一避开 audiotrack
    // 的进程级 JNI 方法缓存竞态（mid==null / CallIntMethod，SIGABRT）。
    if (MpvAudioOutputService.livePlayers > 1) {
      return MpvAoMode.openSlEs;
    }
    return PreferencesService.getAudioOutputMode();
  }

  void _initListeners() {
    // 幂等：`_switchHwdec()` 重建 player 后会再次调用本方法，必须先摘掉旧订阅。
    _cancelPlayerSubs();

    // 排查远程（WebDAV/OpenList 302、本地代理）播放失败：记录 libmpv 的错误事件。
    // 与 webdav_debug.log 同源，release 包同样可查；排查完毕后随 WebdavDebugLog
    // 总开关一起关闭。
    _playerSubs.add(
      player.stream.error.listen((err) {
        WebdavDebugLog.log('【播放器错误】$err');
        _maybeAutoFallbackOnError(err.toString());
      }),
    );

    _playerSubs.add(
      player.stream.playing.listen((v) {
        if (v) {
          _everPlayed = true;
          WebdavDebugLog.log(
            '播放器开始播放 path=${WebdavDebugLog.mask(widget.videoPath)}',
          );
          // 兜底读容器标题：duration 事件时机元数据可能未就绪或键名未命中
          unawaited(_updateMediaTitle());
          unawaited(_updateMediaInfoLine());
        }
        if (!mounted) return;
        setState(() => _isPlaying = v);
      }),
    );

    _playerSubs.add(
      player.stream.position.listen((p) {
        if (!mounted || _isSeeking) return;
        // ⚠️ media_kit 对 `time-pos` **不做节流**（mpv 每次属性变化都推一次），
        // 直接 setState 等于每帧重建整页（控制层 + 播放列表 + 字幕层全在树上）。
        // 进度条与时间文本都只精确到秒 ⇒ 只在「显示的秒」变了才重建，
        // 重建频率从每秒几十次压到 1 次。拖动进度条时 `_isSeeking` 为真，
        // 本分支直接跳过，不会跟手指打架。
        if (p.inSeconds == _position.inSeconds) return;
        setState(() {
          _position = p;
          _sliderValue = p.inMilliseconds.toDouble();
        });
      }),
    );

    _playerSubs.add(
      player.stream.duration.listen((d) {
        if (!mounted) return;
        setState(() => _duration = d);
        if (!_hasRestoredPosition && d > Duration.zero) {
          _restorePlaybackPosition();
        }
        // mpv 解析完文件头（元数据可用），读取容器标题与副行编码/分辨率
        if (d > Duration.zero) {
          unawaited(_updateMediaTitle());
          unawaited(_updateMediaInfoLine());
        }
      }),
    );

    _playerSubs.add(
      player.stream.buffering.listen((v) {
        if (!mounted) return;
        setState(() => _isBuffering = v);
      }),
    );

    _playerSubs.add(
      player.stream.completed.listen((v) {
        if (!v || !mounted) return;
        _clearPlaybackPosition();
        _handlePlaybackCompleted();
      }),
    );
  }

  /// 取消全部播放器事件订阅（`dispose()` 与重复 `_initListeners()` 共用）。
  ///
  /// 对 media_kit 的 broadcast stream 而言 `cancel()` 是**同步摘除订阅者**，无需
  /// await；这里保持同步以贴合 `dispose()` 的 void 约束。
  void _cancelPlayerSubs() {
    if (_playerSubs.isEmpty) return;
    for (final sub in _playerSubs) {
      sub.cancel();
    }
    _playerSubs.clear();
  }

  /// 监听可用音轨/字幕轨变化与当前选中轨道，用于音轨/字幕轨选择 UI。
  void _initTrackListeners() {
    // 幂等：`_switchHwdec()` 重建 player 后会再次调用本方法。直接覆盖字段会让
    // **旧订阅彻底失去引用**（再也 cancel 不掉）⇒ 必须先显式取消。
    _tracksSub?.cancel();
    _trackSub?.cancel();
    _tracksSub = player.stream.tracks.listen((tracks) {
      if (!mounted) return;
      setState(() {
        _availableAudioTracks = tracks.audio;
        _availableSubtitleTracks = tracks.subtitle;
      });
      // mpv 自动选择的默认字幕轨若为位图字幕（如默认标记 VOBSub 的 MKV），
      // 需开启原生渲染才能显示
      _syncSubVisibilityFromMpv();
    });
    _trackSub = player.stream.track.listen((track) {
      if (!mounted) return;
      setState(() {
        _currentAudioTrack = track.audio;
        _currentSubtitleTrack = track.subtitle;
      });
    });
  }

  /// 选择音轨。传入 AudioTrack.no() 表示关闭音频。
  Future<void> _selectAudioTrack(AudioTrack track) async {
    if (!mounted) return;
    setState(() => _currentAudioTrack = track);
    await player.setAudioTrack(track);
  }

  /// 选择字幕轨。传入 SubtitleTrack.no() 表示关闭字幕。
  Future<void> _selectSubtitleTrack(SubtitleTrack track) async {
    if (!mounted) return;
    setState(() {
      _currentSubtitleTrack = track;
      _subtitleEnabled = track.id != 'no';
    });
    // 关键修复：在切换字幕轨之前先设置 sub-ass-override，避免 mpv 用错误的覆盖模式渲染
    // ASS/SSA 字幕需要 force 覆盖以应用样式；VOBSub 等位图字幕必须保持 no，否则不渲染
    final platform = player.platform;
    if (platform is NativePlayer) {
      try {
        if (track.id != 'no' && !_isLikelyAssSubtitle(track)) {
          // VOBSub 等位图字幕：必须先设为 no，再切换字幕轨
          await platform.setProperty('sub-ass-override', 'no');
        }
      } catch (_) {}
    }
    await player.setSubtitleTrack(track);
    // 关键修复：media_kit 默认 libass=false 会把 mpv 设为 sub-visibility=no
    // （解码但不渲染）。位图字幕（VOBSub/PGS）无文本，Flutter 侧无法显示，
    // 必须开启 mpv 原生渲染；文本字幕保持 no，由 Flutter 渲染。
    await _syncSubVisibilityForTrack(track);
    // 切换字幕轨后，再次确认 sub-ass-override 设置（确保 ASS/SSA 字幕启用 force）
    if (track.id != 'no' && _isLikelyAssSubtitle(track)) {
      if (platform is NativePlayer) {
        try {
          await platform.setProperty('sub-ass-override', 'force');
        } catch (_) {}
      }
    }
  }

  /// 判断字幕轨是否为 ASS/SSA 格式（基于标题/语言/文件扩展名启发式判断）。
  bool _isLikelyAssSubtitle(SubtitleTrack track) {
    final title = (track.title ?? '').toLowerCase();
    final language = (track.language ?? '').toLowerCase();
    // VOBSub 常见标识：vobsub, dvd, bitmap, idx, sub
    for (final keyword in ['vobsub', 'dvd', 'bitmap']) {
      if (title.contains(keyword) || language.contains(keyword)) return false;
    }
    for (final keyword in ['ass', 'ssa', 'advanced', 'substation']) {
      if (title.contains(keyword) || language.contains(keyword)) return true;
    }
    return false;
  }

  /// 判断字幕轨是否为位图字幕（VOBSub/PGS/DVB/XSub）。
  /// 位图字幕没有文本（mpv 的 sub-text 恒为空），Flutter 侧的 SubtitleView
  /// 与外挂字幕 overlay 均无法显示，只能由 mpv 原生渲染进视频画面。
  bool _isBitmapSubtitleTrack(SubtitleTrack track) {
    if (track.id == 'no' || track.id == 'auto') return false;
    final codec = (track.codec ?? '').toLowerCase();
    const bitmapCodecs = [
      'dvd_subtitle', // VOBSub（MKV 内嵌 / 外挂 .idx+.sub）
      'vobsub',
      'vob_subtitle',
      'hdmv_pgs_subtitle', // 蓝光 PGS
      'dvb_subtitle',
      'xsub',
    ];
    if (bitmapCodecs.any((c) => codec.contains(c))) return true;
    // 外挂字幕轨（id 为文件路径）：按扩展名判断
    final id = track.id.toLowerCase();
    if (id.endsWith('.idx') || id.endsWith('.sup')) return true;
    if (id.endsWith('.sub')) {
      // .sub 有二义性（VOBSub 位图 / MicroDVD 文本）：有同名 .idx 才是 VOBSub
      return File('${p.withoutExtension(track.id)}.idx').existsSync();
    }
    // 兜底：标题/语言含位图关键字
    final title = (track.title ?? '').toLowerCase();
    final language = (track.language ?? '').toLowerCase();
    for (final keyword in ['vobsub', 'pgs', 'bitmap']) {
      if (title.contains(keyword) || language.contains(keyword)) return true;
    }
    return false;
  }

  /// 按字幕轨类型同步 mpv 原生字幕渲染开关（sub-visibility）：
  /// - 位图字幕（VOBSub/PGS 等）：yes，由 mpv 渲染进视频画面
  /// - 文本字幕/关闭：no，保持 Flutter（SubtitleView/overlay）渲染
  ///
  /// 背景：media_kit 默认 libass=false 会把 mpv 设为 sub-visibility=no
  /// （解码但不渲染），导致内嵌 VOBSub 轨道"检测到却不显示"。
  /// Android 端 media_kit 同时设置了 sub-font-provider=none，mpv 渲染不出
  /// 文本字幕，因此文本轨道即使误开 yes 也不会与 Flutter 双重渲染。
  Future<void> _syncSubVisibilityForTrack(SubtitleTrack track) async {
    final platform = player.platform;
    if (platform is! NativePlayer) return;
    try {
      final visible = track.id != 'no' && _isBitmapSubtitleTrack(track);
      await platform.setProperty('sub-visibility', visible ? 'yes' : 'no');
    } catch (_) {}
  }

  /// 按 mpv 实际选中的字幕轨（sid）同步原生渲染开关。
  /// 覆盖"自动选择的默认字幕轨"场景（如默认标记为 VOBSub 的 MKV）；
  /// 用户显式选择轨道时以 _selectSubtitleTrack 的同步为准。
  Future<void> _syncSubVisibilityFromMpv() async {
    final platform = player.platform;
    if (platform is! NativePlayer) return;
    if (_currentSubtitleTrack.id != 'auto') return;
    try {
      final sid = await platform.getProperty('sid');
      if (sid == 'no' || sid == 'auto' || sid.isEmpty) {
        await platform.setProperty('sub-visibility', 'no');
        return;
      }
      SubtitleTrack? selected;
      for (final t in _availableSubtitleTracks) {
        if (t.id == sid) {
          selected = t;
          break;
        }
      }
      await platform.setProperty(
        'sub-visibility',
        selected != null && _isBitmapSubtitleTrack(selected) ? 'yes' : 'no',
      );
    } catch (_) {}
  }

  /// 显示音轨选择底部弹窗。
  void _showAudioTrackSelector() {
    if (!mounted) return;
    _hideTimer?.cancel();
    _showTrackSelectionSheet(
      title: L10n.of(context).msg_audio_track,
      tracks: _availableAudioTracks,
      currentTrack: _currentAudioTrack,
      getTrackId: (t) => t.id,
      getTrackLabel: (t) => _formatTrackLabel(t),
      onSelected: (t) {
        _selectAudioTrack(t);
        Navigator.of(context).pop();
      },
    );
    _startHideTimer();
  }

  /// 显示字幕轨选择底部弹窗。
  void _showSubtitleTrackSelector() {
    if (!mounted) return;
    _hideTimer?.cancel();
    _showTrackSelectionSheet(
      title: L10n.of(context).msg_subtitle_track,
      tracks: _availableSubtitleTracks,
      currentTrack: _currentSubtitleTrack,
      getTrackId: (t) => t.id,
      getTrackLabel: (t) => _formatTrackLabel(t),
      onSelected: (t) {
        _selectSubtitleTrack(t);
        Navigator.of(context).pop();
      },
    );
    _startHideTimer();
  }

  /// 格式化轨道显示标签：标题 > 语言 > ID。
  String _formatTrackLabel(dynamic track) {
    final title = track.title;
    final language = track.language;
    final id = track.id;
    if (title != null && title.isNotEmpty) {
      if (language != null && language.isNotEmpty) return '$title ($language)';
      return title;
    }
    if (language != null && language.isNotEmpty) return 'Track $id ($language)';
    return 'Track $id';
  }

  /// 通用轨道选择底部弹窗。
  void _showTrackSelectionSheet({
    required String title,
    required List<dynamic> tracks,
    required dynamic currentTrack,
    required String Function(dynamic) getTrackId,
    required String Function(dynamic) getTrackLabel,
    required void Function(dynamic) onSelected,
  }) {
    final l10n = L10n.of(context);
    final noTrackLabel = title.contains('Audio')
        ? l10n.msg_no_audio_track
        : l10n.msg_no_subtitle_track;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.black87,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              if (tracks.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    noTrackLabel,
                    style: const TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                )
              else
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: tracks.length,
                    itemBuilder: (_, i) {
                      final t = tracks[i];
                      final selected =
                          getTrackId(t) == getTrackId(currentTrack);
                      return ListTile(
                        dense: true,
                        leading: Icon(
                          selected ? Icons.check_circle : Icons.circle_outlined,
                          color: selected
                              ? Theme.of(context).colorScheme.primary
                              : Colors.white54,
                          size: 20,
                        ),
                        title: Text(
                          getTrackLabel(t),
                          style: TextStyle(
                            color: selected
                                ? Theme.of(context).colorScheme.primary
                                : Colors.white,
                            fontSize: 14,
                          ),
                        ),
                        onTap: () => onSelected(t),
                      );
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  /// 切换硬解/软解：销毁当前 Player/Controller 并用新 hwdec 重建，
  /// 重新打开同一媒体并恢复到切换前的播放位置与播放状态。
  Future<void> _switchHwdec(bool useHardware) async {
    if (useHardware == _useHardwareDecode) return;
    if (!mounted) return;
    // 崩溃定位哨兵：本方法会销毁旧 player，而旧的 player 上可能还挂着
    // 「延迟回读 mpv 属性」的诊断任务 ⇒ 是原生崩溃的高频路径
    WebdavDebugLog.log('[vp] switchHwdec → 硬件=$useHardware（将销毁旧 player）');
    final oldPlayer = player;
    final pos = oldPlayer.state.position;
    final wasPlaying = oldPlayer.state.playing;
    // 已解析的可播放地址：远程流优先 _currentStreamUrl，本地优先 _currentFilePath，否则原始路径
    final uri = _currentStreamUrl ?? _currentFilePath ?? widget.videoPath;

    // ⚠️ 后台播放中换 player：通知栏 handler 里挂的还是 `oldPlayer`，而 `player`
    // 马上被替换、oldPlayer 随后在 postFrame 里被销毁 ⇒ 销毁完成后通知栏按一下
    // 播放就是 use-after-free ⇒ CRASH_NATIVE。所以先解绑：`stopNotification()`
    // 只 emit idle + detach，**不** dispose（旧的仍由本页按「先解绑均衡器再销毁」
    // 的顺序释放），换完再把新 player 重新挂上去。
    final wasBackgroundMode = _isBackgroundMode;
    if (wasBackgroundMode) {
      getAudioHandler().stopNotification();
    }

    setState(() => _isBuffering = true);

    player = Player(
      configuration: const PlayerConfiguration(
        ready: null,
        logLevel: MPVLogLevel.warn,
        bufferSize: 64 * 1024 * 1024,
      ),
    );
    MpvAudioOutputService.notePlayerCreated(player, 'video-switch');
    controller = VideoController(
      player,
      configuration: VideoControllerConfiguration(
        hwdec: useHardware ? 'auto-safe' : 'no',
      ),
    );
    // 先让 Video 控件切到新 controller，再于下一帧释放旧的 Player；
    // 旧 VideoController 会随 oldPlayer.dispose() 内部的 release 回调自动释放
    //（VideoController 本身无 dispose() 方法），与本项目 dispose() 约定一致。
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // 释放旧播放器前先把均衡器从**这一个**旧 player 上解绑：既避免 _eqService
      // 仍指向已销毁对象，也避免无条件 detach 把**新**播放器的 af 一起清掉
      // （本回调在 `_eqService.attach(新 player)` 之后才跑）。
      // ⚠️ 必须等解绑真正完成再 dispose，否则 setProperty 与 dispose 并发 ⇒
      // native use-after-free。这条路正是「黑屏自动软解回退」
      // （_autoFallbackToSoftDecode → _switchHwdec），是原生崩溃的高频路径。
      //
      // ⚠️⚠️ 而且**必须先声明作废**：起播时 `schedulePlaybackDiagnostics` 挂了一个
      // 「3s / 8s 后回读 mpv 属性」的诊断任务，持有的是**这个 oldPlayer**。本回调
      // 发生在起播后 5s（黑屏检测）──与诊断窗口**正面相撞**：旧 player 一销毁，
      // 诊断任务恢复后就是对着已释放的 mpv ctx 调 getProperty ⇒ use-after-free
      // ⇒ CRASH_NATIVE（Dart 侧无栈）。这是「开启视频播放后闪退」的根因。
      MpvAudioOutputService.abandon(oldPlayer);
      final oldPlatform = oldPlayer.platform;
      if (oldPlatform is NativePlayer) {
        unawaited(
          _eqService.detachIfAttached(oldPlatform).whenComplete(() {
            try {
              oldPlayer.dispose();
            } catch (_) {}
          }),
        );
      } else {
        try {
          oldPlayer.dispose();
        } catch (_) {}
      }
    });

    // 复用初始化的网络超时/字幕属性（不设置 sub-ass-override，避免破坏 VOBSub 渲染）
    try {
      final platform = player.platform;
      if (platform is NativePlayer) {
        // 切换解码方式后同样要重设音频输出选项 —— 这里会重建 Player，
        // 新 Player 的 AO 还没初始化，是补设的唯一时机。
        // ⚠️ 与 video-init 同口径走 `_resolveVideoAoMode()` 动态决策
        // （后台音乐存活 ⇒ 强制 OpenSL ES 防 JNI 缓存竞态；否则用户档位，
        // 修复 issue #102 新机型 opensles 静音），详见 init 路径注释。
        await MpvAudioOutputService.configureBeforeOpen(
          player,
          mode: _resolveVideoAoMode(),
          tag: 'video-switch',
        );
        await platform.setProperty('network-timeout', '60');
        // 与初始播放**同一口径**：只有远程/代理源才放大缓存与解复用缓冲
        // （硬解默认路径此前只有 cache-secs=10，demuxer 缓冲极小 → 远程视频卡顿）；
        // 本地文件不需要大预读，`demuxer-max-bytes` 是 mpv 真的会吃满的内存上限，
        // 无条件抬到 300M 只会顶高 native RSS。本地显式写 64M —— 与 media_kit
        // 自身那份默认属性同值，避免「谁后写谁生效」的不确定性。
        if (_isRemoteSource) {
          await platform.setProperty('cache-secs', '60');
          await platform.setProperty('demuxer-max-bytes', '300M');
          await platform.setProperty('demuxer-readahead-secs', '60');
        } else {
          await platform.setProperty('demuxer-max-bytes', '64M');
          await platform.setProperty('demuxer-readahead-secs', '20');
        }
        await platform.setProperty(
          'sub-font-size',
          _subtitleFontSize.round().toString(),
        );
        await platform.setProperty(
          'sub-pos',
          _subtitlePosition.round().toString(),
        );
        await _applySubtitleBackgroundProps(platform);
        // 切换解码方式会重建 Player，旧的丢帧监测必须停掉（其 Timer 持有已废弃
        // 的 platform 引用），否则会对着销毁中的播放器 setProperty。
        _stopFrameDropWatch();
        _swQualityTier = 0;
        _cleanWindowsInARow = 0;
        if (!useHardware) {
          await _applySoftwareDecodeOptimizations(platform);
        } else {
          await _applyVideoOutputQuality(platform, highQuality: true);
          // 硬解同样挂丢帧观测（只采集、不降质），与初始化段落保持一致：
          // 否则「切一次解码方式」后播放信息里的 frame drops 就断了。
          await _startFrameDropWatch(platform);
        }
      }
    } catch (e) {
      debugPrint('切换解码方式后设置属性失败: $e');
    }
    // 重建播放器后保持内部音量为最大，由系统音量统一控制
    player.setVolume(100.0);
    _initListeners();
    // 重建 Player 后重新注册轨道监听（旧订阅随旧 Player 失效）；
    // 重置字幕轨选择与外挂字幕 overlay（overlay 的进度订阅已随旧 Player 失效），
    // 位图字幕渲染开关由新会话的轨道事件按 mpv 实际选择重新同步。
    _currentSubtitleTrack = const SubtitleTrack('auto', null, null);
    _externalCues = const [];
    _activeCueIndex = -1;
    _initTrackListeners();
    // 重建播放器后重新挂接音频均衡器，保持与首次打开一致（否则切换解码后 EQ 失效，
    // 且旧 player 销毁后 _eqService 仍指向已失效对象）。挂接失败（如设备不支持
    // lavfi 滤波器）时 _applyGains 内部会清空 af 以恢复声音，不会静音。
    try {
      final eqPlatform = player.platform;
      if (eqPlatform is NativePlayer) {
        await _eqService.attach(eqPlatform);
        final savedEq = PreferencesService.getAudioEqPreset();
        _eqPreset = EqPresetExtension.fromKey(savedEq);
        await _eqService.applyPreset(_eqPreset);
      }
    } catch (eqErr) {
      debugPrint('切换解码后均衡器初始化失败: $eqErr');
    }
    await player.open(Media(uri), play: false);
    if (pos > Duration.zero) {
      try {
        await player.seek(pos);
      } catch (_) {}
    }
    if (wasPlaying) player.play();
    await PreferencesService.saveUseHardwareDecode(useHardware);
    if (mounted) {
      setState(() {
        _useHardwareDecode = useHardware;
        _isBuffering = false;
      });
    }
    // 换完 player 重新挂回通知栏（内部会 markForegroundHolds(新 player)）。
    // silent：这是内部重建，不是用户主动开启后台播放，不弹「已进入后台播放」。
    if (wasBackgroundMode && mounted) {
      unawaited(_attachToBackgroundHandler(silent: true));
    }
  }

  Future<void> _restorePlaybackPosition() async {
    if (_hasRestoredPosition) return;
    if (_currentFilePath != null) {
      // 「记住播放位置」关闭时从头播放（不恢复保存的位置）
      final savedMs = PreferencesService.getRememberVideoPosition()
          ? PreferencesService.getVideoPlaybackPosition(_currentFilePath!)
          : null;
      if (savedMs != null && savedMs > 0) {
        final savedPosition = Duration(milliseconds: savedMs);
        if (savedPosition < _duration - const Duration(seconds: 5)) {
          await player.seek(savedPosition);
        }
      }
      _startProgressSaveTimer();
    }
    // startPaused=true（仅分类页「继续播放」卡片）进场保持暂停、停在记忆进度；
    // 默认入口（点文件/卡片即播）或本会话已开播过（切下一集 / 完播连播 /
    // 后台接管）都自动起播。
    if (!widget.startPaused || _everPlayed) {
      await player.play();
    }
    _hasRestoredPosition = true;
  }

  void _startProgressSaveTimer() {
    _progressSaveTimer?.cancel();
    _progressSaveTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted) return;
      _saveCurrentPlaybackPosition();
    });
  }

  /// 视频输出缩放质量。与解码方式无关——走的是 vo=gpu 的 shader，硬解/软解同样受益。
  /// mpv 默认 scale=bilinear，480p/720p 全屏放大时明显发软，这是「糊」的第二来源。
  Future<void> _applyVideoOutputQuality(
    NativePlayer platform, {
    required bool highQuality,
  }) async {
    // 2026-09-15 黑屏根因修复：spline36/mitchell 高质量着色器在部分机型 GPU
    // 驱动上编译失败 → vo=gpu 渲染器初始化失败 → 「黑屏有声音」（解码/音频正常、
    // 无错误事件、软解硬解同样黑屏）。1.1.41 及之前硬解不设置该着色器（正常），
    // 1.1.42 起硬解也应用 spline36 → 黑屏自此出现，与用户反馈时间点完全吻合。
    // 现一律使用 mpv 默认 bilinear（所有设备兼容）；spline36 在手机屏幕上的
    // 观感增益很小，不值得冒黑屏风险。highQuality 参数保留以兼容现有调用点。
    try {
      await platform.setProperty('scale', 'bilinear');
      await platform.setProperty('cscale', 'bilinear');
      await platform.setProperty('dscale', 'bilinear');
    } catch (e) {
      debugPrint('视频缩放质量设置失败: $e');
    }
  }

  /// 软解模式性能优化：**画质优先起步 + 运行时自适应降质**。
  ///
  /// 仅供 hwdec=no 时调用，硬解模式下不需要（GPU 已高效处理）。
  Future<void> _applySoftwareDecodeOptimizations(NativePlayer platform) async {
    try {
      // 多线程解码：0=自动根据 CPU 核心数分配线程
      await platform.setProperty('vd-lavc-threads', '0');
      // 解码队列：让解码在独立线程提前预解码，软解吞吐与平稳度提升明显
      await platform.setProperty('vd-queue-enable', 'yes');
      // 允许丢帧保持音画同步：解码跟不上时优先保音频连续。
      // ⚠️ 属性名是 framedrop（无连字符）。此前写成 frame-drop，mpv 静默忽略、
      //    异常被 try/catch 吞掉，这条「保流畅」的设置从未真正生效；而为了流畅
      //    又无条件跳滤波牺牲画质，结果「糊」和「不流畅」两头都占。
      await platform.setProperty('framedrop', 'decoder');
      // 解复用缓冲 / 缓存：与初始化段落**同一口径** —— 只有远程/代理源才放大。
      // ⚠️ 这里曾经无条件写 300M/60s，而它被初始化的软解分支直接调用 ⇒ 本地软解
      // 播放照样会把 native RSS 顶高几百 MB（本地磁盘预读 20s 早已足够）。
      if (_isRemoteSource) {
        await platform.setProperty('demuxer-max-bytes', '300M');
        await platform.setProperty('demuxer-readahead-secs', '60');
        await platform.setProperty('cache-secs', '60');
      }
      // 画质优先档位起步（不跳滤波 + spline36）
      _swQualityTier = 0;
      _cleanWindowsInARow = 0;
      await _applyQualityTier(platform);
      // 启动丢帧监测，卡顿时自动降质、恢复后自动升回
      await _startFrameDropWatch(platform);
    } catch (e) {
      debugPrint('软解性能优化设置失败: $e');
    }
  }

  /// 按当前档位应用「画质 ↔ 性能」相关属性。
  /// tier: 0=不跳滤波（最清晰）1=跳非参考帧 2=跳双向帧 3=全跳（最快）
  Future<void> _applyQualityTier(NativePlayer platform) async {
    const skiploopfilter = ['none', 'nonref', 'bidir', 'all'];
    final tier = _swQualityTier.clamp(0, 3);
    try {
      await platform.setProperty(
        'vd-lavc-skiploopfilter',
        skiploopfilter[tier],
      );
      // fast 会牺牲少量解码精度，仅在已经很吃力的最高档才启用
      await platform.setProperty('vd-lavc-fast', tier >= 3 ? '1' : '0');
      await _applyVideoOutputQuality(platform, highQuality: tier < 3);
    } catch (e) {
      debugPrint('画质档位($tier)应用失败: $e');
    }
  }

  /// 观察 mpv 的解码器丢帧计数，按时间窗口自动升降画质档位。
  Future<void> _startFrameDropWatch(NativePlayer platform) async {
    _stopFrameDropWatch();
    try {
      _frameDropCount = 0;
      _frameDropBaseline = 0;
      _renderDropCount = 0;
      _delayedFrameCount = 0;
      _decDropWatchOk = false;
      _renderDropWatchOk = false;
      _delayedDropWatchOk = false;
      await platform.observeProperty('decoder-frame-drop-count', (value) async {
        final n = int.tryParse(value.trim()) ?? 0;
        // 打开新片源时计数会归零，此时重置基线并回到画质优先，不误判为「流畅」
        if (n < _frameDropCount) {
          _frameDropBaseline = 0;
          _swQualityTier = 0;
          _cleanWindowsInARow = 0;
        }
        _frameDropCount = n;
      });
      _decDropWatchOk = true;
      // 诊断专用（见字段注释）。两个属性只要有一个在某个 mpv 版本/渲染后端上不存在，
      // 就会抛异常把后面的注册一起带走，所以各自独立 try，互不牵连。
      await _observeDiagnosticCounter(
        platform,
        'frame-drop-count',
        (v) => _renderDropCount = v,
        onRegister: (ok) => _renderDropWatchOk = ok,
      );
      await _observeDiagnosticCounter(
        platform,
        'vo-delayed-frame-count',
        (v) => _delayedFrameCount = v,
        onRegister: (ok) => _delayedDropWatchOk = ok,
      );
      _frameDropWatchTimer = Timer.periodic(
        _frameDropWindow,
        (_) => unawaited(_onFrameDropWindow()),
      );
    } catch (e) {
      debugPrint('解码丢帧监测启动失败: $e');
    }
  }

  /// 注册一个「只读诊断计数」观察属性，失败只写调试日志、不向上抛。
  ///
  /// 这些属性名是 mpv 版本/渲染后端相关的（有的只在特定 vo 下存在），注册失败
  /// 不应该影响播放，更不应该连带影响其它观察属性的注册。
  ///
  /// [onRegister] 上报注册结果：注册失败时计数会一直停在 0，若不告诉调用方，
  /// 「播放信息」会把「采集不到」显示成「零丢帧」（假绿）。
  Future<void> _observeDiagnosticCounter(
    NativePlayer platform,
    String property,
    void Function(int) assign, {
    void Function(bool ok)? onRegister,
  }) async {
    try {
      await platform.observeProperty(property, (value) async {
        final n = int.tryParse(value.trim());
        if (n != null) assign(n);
      });
      onRegister?.call(true);
    } catch (e) {
      onRegister?.call(false);
      debugPrint('诊断计数 $property 注册失败（不影响播放）: $e');
    }
  }

  void _stopFrameDropWatch() {
    _frameDropWatchTimer?.cancel();
    _frameDropWatchTimer = null;
  }

  /// 一个监测窗口结束：根据丢帧增量决定升档/降档。
  ///
  /// 硬解模式下本方法只更新基线（帧数在「播放信息」里给用户看），不做任何降质：
  /// 画质档位调的是 `vd-lavc-*` 这一组属性，硬解路径不走 libavcodec，改了也没用。
  Future<void> _onFrameDropWindow() async {
    if (!mounted) return;
    final platform = player.platform;
    if (platform is! NativePlayer) return;
    final delta = _frameDropCount - _frameDropBaseline;
    _frameDropBaseline = _frameDropCount;
    if (_useHardwareDecode) return;
    if (delta >= _frameDropDowngradeThreshold) {
      // 解码持续跟不上：降一级画质换流畅
      _cleanWindowsInARow = 0;
      if (_swQualityTier < 3) {
        _swQualityTier++;
        await _applyQualityTier(platform);
      }
    } else if (delta == 0 && _frameDropCount > 0) {
      // 完全不丢帧：连续多个窗口后才升回，避免在阈值附近反复横跳
      _cleanWindowsInARow++;
      if (_cleanWindowsInARow >= _cleanWindowsToUpgrade && _swQualityTier > 0) {
        _swQualityTier--;
        _cleanWindowsInARow = 0;
        await _applyQualityTier(platform);
      }
    } else {
      _cleanWindowsInARow = 0;
    }
  }

  void _saveCurrentPlaybackPosition() {
    if (_currentFilePath == null) return;
    if (_position.inSeconds < 5) return;
    if (_position >= _duration - const Duration(seconds: 3)) return;
    // 「记住播放位置」关闭时不写入
    if (!PreferencesService.getRememberVideoPosition()) return;
    PreferencesService.saveVideoPlaybackPosition(
      _currentFilePath!,
      _position.inMilliseconds,
    );
    PreferencesService.saveLastPlayedVideo(_currentFilePath!, _fileName);
  }

  void _clearPlaybackPosition() {
    if (_currentFilePath != null) {
      PreferencesService.clearVideoPlaybackPosition(_currentFilePath!);
    }
  }

  /// 累计 Flutter UI 帧耗时（「播放信息」诊断用，只读时机统计、零副作用）。
  ///
  /// 阈值 33ms ≈ 两帧（60fps 下一帧 16.7ms）：超过即这一帧明显迟到，用户能感知为
  /// 顿挫。⚠️ 视频画面本身走 Texture，不产生 Flutter frame ⇒ `frames` 几乎不涨时
  /// **不要把「没统计」误读成「很流畅」**（那恰恰说明卡顿不在 UI 层）。
  void _onFrameTimings(List<FrameTiming> timings) {
    for (final t in timings) {
      _uiFrameCount++;
      final ms = t.totalSpan.inMilliseconds;
      if (ms > _uiWorstFrameMs) _uiWorstFrameMs = ms;
      if (ms > 33) _uiJankyFrames++;
    }
  }

  /// 计数行格式化：未采集到该属性时显示 n/a，**不显示 0**。
  ///
  /// 计数属性注册失败时会一直停在 0，直接显示会和「真的零丢帧」混淆 ——
  /// 用户回报「clean」，我们手里却是一个根本没采到数的结论。
  static String _fmtDrop(int value, bool tracked) =>
      tracked ? '$value' : 'n/a (not tracked)';

  /// 「播放信息」里的 `size` 行：文件大小 + 平均码率。
  ///
  /// 码率是卡顿的第一嫌疑 —— 同为 720p，1.5 Mbps 与 20 Mbps 对解码器与总线的
  /// 压力差一个量级，而它只能从「文件大小 ÷ 时长」估算。远程源在播放页拿不到
  /// 可靠大小（`_currentFilePath` 为空），直说 n/a，不猜。
  Future<String> _describeMediaSize() async {
    final path = _currentFilePath;
    if (path == null || _isRemoteSource) return 'n/a (remote)';
    try {
      final bytes = await File(path).length();
      if (bytes <= 0) return 'n/a';
      final mb = bytes / (1024 * 1024);
      final secs = _duration.inSeconds;
      if (secs <= 0) return '${mb.toStringAsFixed(1)} MB';
      final mbps = (bytes * 8 / secs) / 1000000;
      return '${mb.toStringAsFixed(1)} MB (~${mbps.toStringAsFixed(1)} Mbps)';
    } catch (_) {
      return 'n/a';
    }
  }

  /// `verdict` 行：把丢帧计数收敛成一句可执行的结论。
  ///
  /// 用户只会说「卡」，不会说「哪一类卡」。解码丢帧 = 解码器/CPU/GPU 跟不上，
  /// 渲染丢帧 = vo/合成器来不及（两条链路的修复方向完全不同）。mpv 这三个计数
  /// 是**累计值**，所以「卡过」会一直留痕，不必掐着卡的那一刻来截图。
  String _diagnosePlayback() {
    final dec = _frameDropCount;
    final renderSide = _renderDropCount + _delayedFrameCount;
    if (player.state.buffering) {
      return _isRemoteSource
          ? 'starved: network (buffering)'
          : 'starved: storage (buffering)';
    }
    if (!_decDropWatchOk) return 'drop counters unavailable';
    if (dec == 0 && renderSide == 0) {
      // 视频管线全绿、Flutter 侧却明显卡：别报 clean，直接把方向指过去
      if (_uiJankyFrames >= 5) {
        return 'pipeline clean but Flutter UI janky '
            '($_uiJankyFrames frames)';
      }
      final renderTracked = _renderDropWatchOk || _delayedDropWatchOk;
      return renderTracked
          ? 'clean (no drops in ${_position.inSeconds}s)'
          : 'no decode drops in ${_position.inSeconds}s';
    }
    if (renderSide > dec) {
      return 'render-side drops > decode drops (vo/compositor)';
    }
    return 'decode drops >= render drops (decoder bound)';
  }

  /// 「播放信息」：把「卡顿」这类没法复现的反馈，换成一串能抄下来发给开发者的数字。
  ///
  /// 全部是只读状态（**刻意不读裸原生属性** —— 用户手动触发时 player 可能正在退役，
  /// 裸 `getProperty` 撞上 use-after-free 是抓不住的崩溃），因此看多少次都不会改变
  /// 播放行为。字段名沿用 mpv 的术语，方便对照官方文档。
  Future<void> _showPlaybackInfo() async {
    final vp = player.state.videoParams;
    final ap = player.state.audioParams;
    final hasVideo = vp.w != null || vp.pixelformat != null;
    final video = hasVideo
        ? '${vp.w}x${vp.h} ${vp.pixelformat ?? '?'}'
              '${vp.hwPixelformat != null ? ' hw=${vp.hwPixelformat}' : ''}'
        : 'n/a';
    final hasAudio = ap.sampleRate != null || ap.format != null;
    final audio = hasAudio
        ? '${ap.sampleRate ?? '?'}Hz ${ap.channelCount ?? '?'}ch '
              '${ap.format ?? '?'}'
        : 'n/a';
    final decode = _useHardwareDecode
        ? 'hardware (hwdec=auto-safe)'
        : 'software (hwdec=no)';
    // 本地文件的 `buffer` 是**伪指标**：mpv 读本地盘比播放快得多，demuxer 会一路把
    // 整个文件读进来，这个数字随之涨到接近片长（实测 720p/650s 显示 389760 ms）。
    // 它不代表「缓冲很充足」，只有远程/代理源才是真信号。
    final buffer = _isRemoteSource
        ? '${player.state.buffer.inMilliseconds} ms'
        : 'n/a (local file)';
    // 本页写死的缓冲参数：回报时不用再追问「装的是哪一版」。
    final buffers = _isRemoteSource
        ? 'cache=60s demuxer=300M readahead=60s'
        : 'demuxer=64M readahead=20s';
    final text = <String>[
      'source      : $_sourceKind',
      'decode      : $decode',
      'video       : $video',
      'audio       : $audio',
      'color       : ${vp.primaries ?? '?'} / ${vp.colormatrix ?? '?'}',
      'size        : ${await _describeMediaSize()}',
      // 三个计数分开列：dec=解码跟不上、render=来不及显示、delayed=被延后显示。
      // 「卡顿」到底是哪一类，看这三行就能定，不用再猜。
      'dec drops   : ${_fmtDrop(_frameDropCount, _decDropWatchOk)}',
      'render drops: ${_fmtDrop(_renderDropCount, _renderDropWatchOk)}',
      'delayed frm : ${_fmtDrop(_delayedFrameCount, _delayedDropWatchOk)}',
      'buffer      : $buffer',
      'buffering   : ${player.state.buffering}',
      'playing     : ${player.state.playing}',
      'quality tier: $_swQualityTier (voCompat=$_voCompatMode)',
      'ui frames   : $_uiFrameCount '
          '(janky $_uiJankyFrames, worst ${_uiWorstFrameMs}ms)',
      'position    : ${_position.inSeconds}s / ${_duration.inSeconds}s',
      'buffers cfg : $buffers',
      'verdict     : ${_diagnosePlayback()}',
    ].join('\n');

    if (!mounted) return;
    final l10n = L10n.of(context);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.video_playback_info),
        content: SingleChildScrollView(
          child: SelectableText(
            text,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: text));
              Navigator.pop(ctx);
            },
            child: Text(l10n.ui_copy),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.ui_close),
          ),
        ],
      ),
    );
  }

  void _startHideTimer() {
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(seconds: 4), () {
      if (mounted && _isPlaying && !_isSeeking) {
        _hideControls();
      }
    });
  }

  void _hideControls() {
    if (!mounted) return;
    _controlsAnimController.reverse();
    setState(() => _controlsVisible = false);
    _syncShellImmersive();
  }

  void _showControls() {
    if (!mounted) return;
    _controlsAnimController.forward();
    setState(() => _controlsVisible = true);
    _startHideTimer();
    _syncShellImmersive();
  }

  /// 把「本页是否沉浸」上报给壳层：视频播放器整页沉浸，导航栏全程收起
  /// （#110 / 用户 2026-12-17 要求：视频播放器界面不显示导航栏）。
  ///
  /// 因此这里恒为 true，不再随控制条显隐切换 —— 避免控制条唤出时底部 4-tab
  /// 又冒出来与控制条重叠。锁定时同理。
  void _syncShellImmersive() {
    ShellNavigator.setChildImmersive(true);
  }

  void _toggleControls() {
    // 锁定时点击屏幕同样切换显隐：唤出的仅是解锁按钮，
    // 控制条本体由 AnimatedOpacity(opacity: _controlsVisible && !_isLocked) 保持隐藏，
    // 避免锁定状态下的误触，点击解锁按钮后恢复完整控制条。
    if (_controlsVisible) {
      _hideControls();
    } else {
      _showControls();
    }
  }

  Future<void> _playAtIndex(int index) async {
    if (_effectivePlaylist == null && widget.assetPlaylist == null) return;
    final playlistLength =
        _effectivePlaylist?.length ?? widget.assetPlaylist?.length ?? 0;
    if (index < 0 || index >= playlistLength) return;

    _saveCurrentPlaybackPosition();
    _progressSaveTimer?.cancel();
    _hasRestoredPosition = false;

    // 重置上一视频的字幕状态：清空外挂字幕 overlay 避免跨视频残留显示，
    // 字幕轨恢复 auto 让 mpv 按新视频的默认轨道重新选择。
    _externalCues = const [];
    _activeCueIndex = -1;
    _subtitlePath = null;
    _subtitleEnabled = false;
    _currentSubtitleTrack = const SubtitleTrack('auto', null, null);
    try {
      final platform = player.platform;
      if (platform is NativePlayer) {
        // 关闭上一视频可能遗留的 mpv 原生字幕渲染（位图字幕开启过）
        await platform.setProperty('sub-visibility', 'no');
      }
    } catch (_) {}

    setState(() {
      _currentIndex = index;
      _position = Duration.zero;
      _duration = Duration.zero;
      _sliderValue = 0;
      _isBuffering = true;
      // 切换视频：还原双指缩放，避免上一集的缩放/平移残留到新视频
      _videoTransform = Matrix4.identity();
      _isVideoZoomed = false;
      _pinchActive = false;
      // 切集：清空上一集的元数据标题与副行编码/分辨率信息（新文件
      // duration 事件后重新读取）
      _mediaTitle = null;
      _mediaInfoLine = '';
    });

    // 清理上一次的远程流式会话
    await _stopCurrentStream();

    String? newPath;

    if (_effectivePlaylist != null) {
      final item = _effectivePlaylist![index];
      String playPath;
      if (item is String) {
        playPath = item;
      } else if (item is FileSystemEntity) {
        playPath = item.path;
      } else {
        playPath = '';
      }

      // 处理 remote:// 路径
      if (playPath.startsWith('remote://')) {
        final resolved = await _resolveRemotePath(playPath);
        if (resolved == null) {
          debugPrint('远程路径解析失败: $playPath');
          if (mounted) setState(() => _isBuffering = false);
          return;
        }
        _currentStreamUrl = resolved;
        playPath = resolved;
      }

      newPath = playPath;

      if (item is AssetEntity) {
        setState(() => _isResolvingAsset = true);
        try {
          final file = await item.file;
          if (file != null && mounted) {
            newPath = file.path;
            player.open(Media(file.path), play: false);
          }
        } catch (e) {
          debugPrint('Error resolving video asset: $e');
        } finally {
          if (mounted) setState(() => _isResolvingAsset = false);
        }
      } else {
        player.open(Media(playPath), play: false);
      }
    } else if (widget.assetPlaylist != null) {
      setState(() => _isResolvingAsset = true);
      try {
        final asset = widget.assetPlaylist![index];
        final file = await asset.file;
        if (file != null && mounted) {
          newPath = file.path;
          player.open(Media(file.path), play: false);
        }
      } catch (e) {
        debugPrint('Error resolving video asset: $e');
      } finally {
        if (mounted) setState(() => _isResolvingAsset = false);
      }
    }

    // 更新最后播放记录和当前文件路径
    if (newPath != null && newPath.isNotEmpty) {
      if (!newPath.startsWith('http://') && !newPath.startsWith('https://')) {
        _currentFilePath = newPath;
        final fileName = newPath.split(RegExp(r'[/\\]')).last;
        // 最后播放文件始终记录（不受「记住播放位置」影响）
        PreferencesService.saveLastPlayedVideo(newPath, fileName);
      }
      if (mounted) setState(() {});
    }

    _startHideTimer();
  }

  /// 停止当前远程流式播放会话
  Future<void> _stopCurrentStream() async {
    if (_currentStreamUrl != null) {
      await RemoteStreamingService.instance.stopStreaming(_currentStreamUrl!);
      _currentStreamUrl = null;
    }
  }

  /// 获取实际使用的播放列表（优先使用动态构建的列表）
  List<dynamic>? get _effectivePlaylist => _resolvedPlaylist ?? widget.playlist;

  /// 当 widget.playlist 为空时，自动从视频所在目录扫描视频文件构建播放列表
  Future<void> _resolvePlaylist() async {
    if (widget.playlist != null && widget.playlist!.isNotEmpty) {
      _resolvedPlaylist = widget.playlist;
      return;
    }
    if (widget.assetPlaylist != null && widget.assetPlaylist!.isNotEmpty) {
      return;
    }

    final currentPath = _getCurrentPlayPath();
    if (currentPath == null) return;
    // 远程路径不构建本地播放列表
    if (currentPath.startsWith('http://') ||
        currentPath.startsWith('https://') ||
        currentPath.startsWith('remote://')) {
      return;
    }

    try {
      final dir = File(currentPath).parent;
      if (!await dir.exists()) return;

      const videoExts = {
        '.mp4',
        '.mkv',
        '.avi',
        '.mov',
        '.wmv',
        '.flv',
        '.webm',
        '.m4v',
        '.3gp',
        '.ts',
        '.mpeg',
        '.mpg',
      };
      final entities = await dir.list().toList();
      final videos = entities.whereType<File>().where((f) {
        final ext = p.extension(f.path).toLowerCase();
        return videoExts.contains(ext);
      }).toList()..sort((a, b) => a.path.compareTo(b.path));

      if (videos.length > 1 && mounted) {
        final idx = videos.indexWhere((f) => f.path == currentPath);
        setState(() {
          _resolvedPlaylist = videos;
          if (idx >= 0) _currentIndex = idx;
        });
      }
    } catch (e) {
      debugPrint('构建播放列表失败: $e');
    }
  }

  /// 获取当前播放路径（不包含 remote:// 等协议前缀）
  String? _getCurrentPlayPath() {
    if (widget.videoPath.startsWith('remote://')) {
      return null;
    }
    return widget.videoPath;
  }

  /// 解析 remote://{connectionId}|{remotePath} 为可播放的流式 URL
  Future<String?> _resolveRemotePath(String remotePathStr) async {
    try {
      final uriPart = remotePathStr.substring('remote://'.length);
      final separatorIndex = uriPart.indexOf('|');
      if (separatorIndex < 0) return null;
      final connectionId = uriPart.substring(0, separatorIndex);
      final remoteFilePath = uriPart.substring(separatorIndex + 1);
      final fileName = p.basename(remoteFilePath);

      final connections = NetworkConnectionsService.getConnections();
      final conn = connections.where((c) => c.id == connectionId).firstOrNull;
      if (conn == null) {
        debugPrint('远程连接未找到: $connectionId');
        return null;
      }

      final remoteClient = FileManagerProvider.createRemoteClient(conn);
      await remoteClient.connect();

      // 优先尝试直接流式 URL（WebDAV 支持 HTTP 流）
      final streamUrl = await remoteClient.getStreamUrl(remoteFilePath);
      if (streamUrl != null) {
        return streamUrl;
      }

      // 非 HTTP 流协议（FTP/SFTP 等）：通过本地代理服务器
      // 独立连接用于按需随机读取（拖动进度条），与后台顺序下载分开会话
      final seekClient = FileManagerProvider.createRemoteClient(conn);
      try {
        await seekClient.connect();
        // 取文件大小，让代理以 206 可 seek 方式响应：
        //   1) 进度条需要总时长才能走动；
        //   2) 拖动进度条依赖 Range 随机读取（seekClient）。
        // 不传大小时代理只能用 chunked 200（不可 seek），表现为进度条不走、
        // 拖动后卡在"正在缓存中"。
        int? fileSize;
        try {
          final size = await remoteClient
              .getFileSize(remoteFilePath)
              .timeout(const Duration(seconds: 5));
          if (size > 0) fileSize = size;
        } catch (_) {
          fileSize = null;
        }
        final proxyUrl = await RemoteStreamingService.instance.startStreaming(
          remoteClient,
          remoteFilePath,
          fileName,
          fileSize: fileSize,
          seekClient: seekClient,
        );
        return proxyUrl;
      } catch (e) {
        debugPrint('远程流式代理启动失败，回退到下载模式: $e');
        try {
          await seekClient.disconnect();
        } catch (_) {}
      }

      // 回退：完整下载后播放
      final cacheDir = Directory('/storage/emulated/0/ZenFile');
      if (!cacheDir.existsSync()) cacheDir.createSync(recursive: true);
      final cachePath = p.join(cacheDir.path, fileName);
      if (!File(cachePath).existsSync()) {
        await remoteClient.downloadFile(
          remoteFilePath,
          cachePath,
          (progress) {},
        );
      }
      await remoteClient.disconnect();
      return cachePath;
    } catch (e) {
      debugPrint('解析远程路径失败: $e');
      return null;
    }
  }

  void _onNext() {
    final len = _playlistLength;
    if (len == 0) return;
    if (_isShuffled) {
      if (_shuffleQueue.isEmpty) _buildShuffleQueue();
      _shufflePos++;
      if (_shufflePos >= _shuffleQueue.length) {
        _buildShuffleQueue();
        _shufflePos = 1;
      }
      _playAtIndex(_shuffleQueue[_shufflePos]);
    } else {
      if (_currentIndex + 1 < len) {
        _playAtIndex(_currentIndex + 1);
      } else if (_playbackMode == 1) {
        // list loop: wrap to first
        _playAtIndex(0);
      }
    }
  }

  void _onPrevious() {
    if (_isShuffled) {
      if (_shuffleQueue.isEmpty) _buildShuffleQueue();
      if (_shufflePos > 0) {
        _shufflePos--;
        _playAtIndex(_shuffleQueue[_shufflePos]);
      }
      return;
    }
    if (_currentIndex - 1 >= 0) {
      _playAtIndex(_currentIndex - 1);
    }
  }

  // ─── Playback mode (sequential / list loop / single loop / shuffle) ───

  int get _playlistLength =>
      _effectivePlaylist?.length ?? widget.assetPlaylist?.length ?? 0;

  void _buildShuffleQueue() {
    final len = _playlistLength;
    if (len == 0) return;
    _shuffleQueue = List.generate(len, (i) => i);
    _shuffleQueue.shuffle();
    // Move current video to front so it plays now, rest is shuffled
    _shuffleQueue.remove(_currentIndex);
    _shuffleQueue.insert(0, _currentIndex);
    _shufflePos = 0;
  }

  /// Map unified playback mode to _isShuffled (same scheme as audio player).
  void _applyPlaybackMode(int mode) {
    switch (mode) {
      case 0: // sequential
        _isShuffled = false;
        break;
      case 1: // list loop
        _isShuffled = false;
        break;
      case 2: // single loop
        _isShuffled = false;
        break;
      case 3: // shuffle
        _isShuffled = true;
        _buildShuffleQueue();
        break;
    }
  }

  void _cyclePlaybackMode() {
    final l10n = L10n.of(context);
    setState(() {
      _playbackMode = (_playbackMode + 1) % 4;
      _applyPlaybackMode(_playbackMode);
    });
    final String message;
    switch (_playbackMode) {
      case 0:
        message = l10n.ui_play_mode_sequential;
        break;
      case 1:
        message = l10n.ui_play_mode_list_loop;
        break;
      case 2:
        message = l10n.ui_play_mode_single_loop;
        break;
      case 3:
      default:
        message = l10n.ui_play_mode_shuffle;
        break;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: Theme.of(context).colorScheme.primary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 1),
      ),
    );
    _showControls();
  }

  /// Called when current video finishes. Decides next action based on playback mode.
  void _handlePlaybackCompleted() {
    final len = _playlistLength;
    if (len <= 1) {
      // Only one video: single loop replays, otherwise stop
      if (_playbackMode == 2) {
        player.seek(Duration.zero);
        player.play();
      }
      return;
    }

    switch (_playbackMode) {
      case 0: // sequential: play next, stop at last
        if (_currentIndex + 1 < len) {
          _playAtIndex(_currentIndex + 1);
        }
        break;
      case 1: // list loop: play next, wrap to first
        _playAtIndex((_currentIndex + 1) % len);
        break;
      case 2: // single loop: replay current
        player.seek(Duration.zero);
        player.play();
        break;
      case 3: // shuffle: play next shuffled index
        if (_shuffleQueue.isEmpty) _buildShuffleQueue();
        _shufflePos++;
        if (_shufflePos >= _shuffleQueue.length) {
          // End of shuffle queue: rebuild and start from beginning
          _buildShuffleQueue();
          _shufflePos = 1; // skip current (at index 0)
        }
        final nextIndex = _shuffleQueue[_shufflePos];
        _playAtIndex(nextIndex);
        break;
    }
  }

  void _onTogglePlayPause() {
    if (_isLocked) return;
    player.playOrPause();
    _showControls();
  }

  void _onHorizontalDragStartAt(Offset globalPosition) {
    if (_isLocked) return;
    _isHorizontalDragging = true;
    _dragStartX = globalPosition.dx;
    _dragStartPosition = _position;
    _dragSeekDelta = 0;
    _hideTimer?.cancel();
    _wasPlayingBeforeDrag = player.state.playing;
    if (_wasPlayingBeforeDrag) {
      // 播放中拖动：不暂停视频，避免拖动结束后停留在暂停状态
      setState(() {
        _isPreviewDragging = false;
        _previewImage = null;
      });
    } else {
      // 已暂停状态拖动：保持帧预览截图
      player.pause();
      setState(() {
        _isPreviewDragging = true;
        _previewImage = null;
        _previewTarget = _position;
      });
      _schedulePreviewCapture();
    }
  }

  void _onHorizontalDragUpdateAt(double globalDx) {
    if (_isLocked || !_isHorizontalDragging) return;
    final screenWidth = MediaQuery.of(context).size.width;
    if (screenWidth <= 0) return;
    // 固定速率 seek（issue #33 反馈）：与视频时长解耦，横向滑满一屏 = ±90 秒。
    // 旧实现按时长比例（满屏 = 总时长/2），两小时视频稍滑就跳 150 秒+。
    final deltaX = globalDx - _dragStartX;
    final seekSec = (deltaX / screenWidth * _fullSwipeSeekSeconds).round();
    final targetPos = _dragStartPosition + Duration(seconds: seekSec);
    final clampedMs = targetPos.inMilliseconds.clamp(
      Duration.zero.inMilliseconds,
      _duration.inMilliseconds,
    );
    final clampedTarget = Duration(milliseconds: clampedMs);
    setState(() {
      _dragSeekDelta = seekSec;
      _seekSeconds = seekSec.abs();
      _showSeekRight = seekSec > 0;
      _showSeekLeft = seekSec < 0;
      _previewTarget = clampedTarget;
    });
    _schedulePreviewCapture();
  }

  void _onHorizontalDragEnd() {
    if (_isLocked || !_isHorizontalDragging) return;
    _isHorizontalDragging = false;
    final newPos = _dragStartPosition + Duration(seconds: _dragSeekDelta);
    final clampedMs = newPos.inMilliseconds.clamp(
      Duration.zero.inMilliseconds,
      _duration.inMilliseconds,
    );
    final target = Duration(milliseconds: clampedMs);
    player.seek(target);
    _previewDebounceTimer?.cancel();
    setState(() {
      _isPreviewDragging = false;
      _previewImage = null;
    });
    // 拖动前正在播放：seek 后自动恢复播放，不再停留在暂停状态
    if (_wasPlayingBeforeDrag && !player.state.playing) {
      player.play();
    }
    _seekIndicatorTimer?.cancel();
    _seekIndicatorTimer = Timer(const Duration(milliseconds: 400), () {
      if (mounted) {
        setState(() {
          _showSeekLeft = false;
          _showSeekRight = false;
          _seekSeconds = 0;
        });
      }
    });
    _startHideTimer();
  }

  /// Debounced frame capture: seeks to [_previewTarget] and takes a screenshot,
  /// throttled so frequent drag updates don't hammer the player.
  void _schedulePreviewCapture() {
    if (!mounted || !_isPreviewDragging) return;
    _previewDebounceTimer?.cancel();
    _previewDebounceTimer = Timer(const Duration(milliseconds: 400), () async {
      if (!mounted || !_isPreviewDragging) return;
      try {
        await player.seek(_previewTarget);
        final bytes = await player.screenshot();
        if (mounted && _isPreviewDragging) {
          setState(() => _previewImage = bytes);
        }
      } catch (_) {}
    });
  }

  /// 纵向单指拖动（左侧/右侧上下滑），传入本帧焦点的 dy 增量。
  /// 亮度和音量分配在哪一侧由 [_brightnessOnLeft] 决定（可在
  /// 播放器菜单「手势设置」中配置；默认左亮度右音量，与主流播放器一致）。
  void _onVerticalDragDelta(double dyDelta, bool isLeft) {
    if (_isLocked) return;
    final delta = -dyDelta / 250.0;
    if (isLeft == _brightnessOnLeft) {
      setState(() {
        _brightness = (_brightness + delta).clamp(0.1, 1.0);
        _showBrightnessSlider = true;
        _showVolumeSlider = false;
      });
    } else {
      final newVolume = (_volume + delta).clamp(0.0, 1.0);
      _setSystemVolume(newVolume);
      PreferencesService.saveVideoVolume(newVolume);
      setState(() {
        _volume = newVolume;
        _isMuted = newVolume == 0;
        _showVolumeSlider = true;
        _showBrightnessSlider = false;
      });
    }

    _sliderTimer?.cancel();
    _sliderTimer = Timer(const Duration(milliseconds: 1200), () {
      if (mounted) {
        setState(() {
          _showVolumeSlider = false;
          _showBrightnessSlider = false;
        });
      }
    });
  }

  /// ── 双指缩放画面 + 单指手势统一入口 ──
  ///
  /// 手势分区原先分别注册横/纵 Drag 识别器；改用 Scale 识别器后可以同时
  /// 识别双指捏合（缩放画面）与单指拖动（横 seek / 纵音量亮度）：
  /// * 双指（pointerCount > 1）：进入 [_pinchActive]，缩放画面
  /// * 单指：按位移主轴路由到横向 seek 或纵向音量/亮度（与原行为一致，
  ///   先 determined 的轴独占，另一轴不响应）
  ///
  /// [verticalSide]：手势分区在屏幕的左右侧（true=左，false=右），用于
  /// 纵向滑动的亮度/音量分配（按 [_brightnessOnLeft] 配置）；null 表示
  /// 中间分区，不响应纵向滑动（参考 NextPlayer 三分区手势设计）。
  void _onScaleStart(ScaleStartDetails details, bool? verticalSide) {
    if (_isLocked) return;
    if (details.pointerCount > 1) {
      // 第二根手指落下：若单指 seek 已在进行则先按拖动结束收尾（执行 seek）
      if (_isHorizontalDragging) {
        _onHorizontalDragEnd();
      }
      _pinchActive = true;
      _singleDragAxis = 0;
      _pinchStartFocal = details.localFocalPoint;
      _pinchBaseMatrix = _videoTransform.clone();
      _hideTimer?.cancel();
      return;
    }
    // 单指：记录起点，轴向待位移超过阈值后 determined
    _singleDragAxis = 0;
    _singleDragStart = details.localFocalPoint;
  }

  void _onScaleUpdate(ScaleUpdateDetails details, bool? verticalSide) {
    if (_isLocked) return;
    if (_pinchActive || details.pointerCount > 1) {
      _applyPinch(details);
      return;
    }
    // 单指路由
    if (_singleDragAxis == 0) {
      final dx = (details.localFocalPoint.dx - _singleDragStart.dx).abs();
      final dy = (details.localFocalPoint.dy - _singleDragStart.dy).abs();
      if (dx > 10 && dx > dy) {
        _singleDragAxis = 1;
        _onHorizontalDragStartAt(_singleDragStart);
      } else if (dy > 10 && dy >= dx) {
        // 中间分区不响应纵向滑动（verticalSide == null）
        _singleDragAxis = verticalSide != null ? 2 : 0;
      }
      if (_singleDragAxis == 0) return;
    }
    if (_singleDragAxis == 1) {
      _onHorizontalDragUpdateAt(details.localFocalPoint.dx);
    } else {
      _onVerticalDragDelta(details.focalPointDelta.dy, verticalSide!);
    }
  }

  void _onScaleEnd(ScaleEndDetails details) {
    if (_pinchActive) {
      _pinchActive = false;
      _startHideTimer();
      return;
    }
    if (_singleDragAxis == 1 && _isHorizontalDragging) {
      _onHorizontalDragEnd();
    }
    _singleDragAxis = 0;
  }

  /// 双击左右区域的快进/快退（参考 NextPlayer，默认 ±10 秒）。
  /// 复用横向 seek 的指示器 UI（_showSeekLeft/_showSeekRight）。
  void _doubleTapSeek(int seconds) {
    if (_isLocked) return;
    final target = _position + Duration(seconds: seconds);
    final clampedMs = target.inMilliseconds.clamp(
      Duration.zero.inMilliseconds,
      _duration.inMilliseconds,
    );
    player.seek(Duration(milliseconds: clampedMs));
    setState(() {
      _seekSeconds = _doubleTapSeekSeconds;
      _showSeekRight = seconds > 0;
      _showSeekLeft = seconds < 0;
    });
    _seekIndicatorTimer?.cancel();
    _seekIndicatorTimer = Timer(const Duration(milliseconds: 400), () {
      if (mounted) {
        setState(() {
          _showSeekLeft = false;
          _showSeekRight = false;
          _seekSeconds = 0;
        });
      }
    });
    _showControls();
  }

  /// 「手势设置」底部弹窗：长按倍速自定义 + 上下滑亮度/音量左右侧配置。
  Future<void> _showGestureSettingsSheet() async {
    _showControls();
    await showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: StatefulBuilder(
          builder: (sheetCtx, setSheetState) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 4),
                child: Text(
                  L10n.of(context).gesture_settings,
                  style: Theme.of(sheetCtx).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: Text(
                  L10n.of(context).long_press_speed,
                  style: Theme.of(sheetCtx).textTheme.labelMedium?.copyWith(
                    color: Theme.of(sheetCtx).colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              ...[1.25, 1.5, 2.0, 3.0].map(
                (v) => RadioListTile<double>(
                  value: v,
                  groupValue: _longPressSpeed,
                  dense: true,
                  title: Text('${v}x'),
                  onChanged: (nv) {
                    if (nv == null) return;
                    setSheetState(() => _longPressSpeed = nv);
                    PreferencesService.saveVideoLongPressSpeed(nv);
                    setState(() => _longPressSpeed = nv);
                  },
                ),
              ),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: Text(
                  L10n.of(context).vertical_sides,
                  style: Theme.of(sheetCtx).textTheme.labelMedium?.copyWith(
                    color: Theme.of(sheetCtx).colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              RadioListTile<bool>(
                value: true,
                groupValue: _brightnessOnLeft,
                dense: true,
                title: Text(L10n.of(context).brightness_on_left),
                onChanged: (nv) {
                  if (nv == null) return;
                  setSheetState(() => _brightnessOnLeft = nv);
                  PreferencesService.saveVideoBrightnessOnLeft(nv);
                  setState(() => _brightnessOnLeft = nv);
                },
              ),
              RadioListTile<bool>(
                value: false,
                groupValue: _brightnessOnLeft,
                dense: true,
                title: Text(L10n.of(context).volume_on_left),
                onChanged: (nv) {
                  if (nv == null) return;
                  setSheetState(() => _brightnessOnLeft = nv);
                  PreferencesService.saveVideoBrightnessOnLeft(nv);
                  setState(() => _brightnessOnLeft = nv);
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  /// 应用捏合缩放：新矩阵 = 焦点平移 × 绕起始焦点缩放 × 基准矩阵。
  /// 缩放范围夹紧 1.0–5.0；缩放回到 1.0 时直接还原（清除残留平移）。
  void _applyPinch(ScaleUpdateDetails details) {
    final s = details.scale;
    final base = _pinchBaseMatrix;
    final baseScale = base.getMaxScaleOnAxis();
    Matrix4 m;
    if (s <= 1.001) {
      m = Matrix4.identity();
    } else {
      var effective = s;
      if (baseScale * effective > 5.0) {
        effective = 5.0 / baseScale;
      }
      final fdx = details.localFocalPoint.dx - _pinchStartFocal.dx;
      final fdy = details.localFocalPoint.dy - _pinchStartFocal.dy;
      final fx = _pinchStartFocal.dx;
      final fy = _pinchStartFocal.dy;
      m = Matrix4.identity()
        ..translateByDouble(fdx, fdy, 0, 1)
        ..translateByDouble(fx, fy, 0, 1)
        ..scaleByDouble(effective, effective, 1, 1)
        ..translateByDouble(-fx, -fy, 0, 1)
        ..multiply(base);
    }
    setState(() {
      _videoTransform = m;
      _isVideoZoomed = !m.isIdentity();
    });
  }

  /// 「还原画面」按钮：清除缩放与平移，恢复原始画面。
  void _resetVideoZoom() {
    setState(() {
      _videoTransform = Matrix4.identity();
      _isVideoZoomed = false;
      _pinchActive = false;
    });
    _showControls();
  }

  /// 从系统读取当前媒体音量并同步到 UI。
  /// 将播放器内部音量固定为 100，让系统音量成为唯一控制层。
  Future<void> _syncVolumeFromSystem({
    bool setPlayerVolume = false,
    bool showIndicator = true,
  }) async {
    try {
      final systemVolume = await _volumeChannel.invokeMethod<double>(
        'getStreamVolume',
      );
      if (systemVolume == null || !mounted) return;
      final changed = (_volume - systemVolume).abs() > 0.001;
      if (changed) {
        // 进场首次对齐（showIndicator=false）只静默采纳系统音量，不弹滑块提示，
        // 避免「一进播放页就闪一下音量条」；此后由轮询/外部按键触发的同步才提示。
        setState(() {
          _volume = systemVolume;
          _isMuted = systemVolume == 0;
          if (showIndicator) _showVolumeSlider = true;
        });
        if (showIndicator) {
          _sliderTimer?.cancel();
          _sliderTimer = Timer(const Duration(milliseconds: 1200), () {
            if (mounted) setState(() => _showVolumeSlider = false);
          });
        }
      }
      if (setPlayerVolume) {
        player.setVolume(100.0);
      }
    } catch (e) {
      debugPrint('同步系统音量失败: $e');
    }
  }

  /// 设置系统媒体音量（0.0 ~ 1.0）。
  Future<void> _setSystemVolume(double volume) async {
    try {
      await _volumeChannel.invokeMethod('setStreamVolume', {'volume': volume});
    } catch (e) {
      debugPrint('设置系统音量失败: $e');
    }
  }

  /// 启动轮询，确保通知面板等外部音量调节能实时同步到应用内滑块。
  void _startVolumePolling() {
    _volumePollTimer?.cancel();
    _volumePollTimer = Timer.periodic(const Duration(milliseconds: 300), (_) {
      _syncVolumeFromSystem();
    });
  }

  void _startLongPress() {
    if (_isLocked) return;
    _previousSpeed = _playbackSpeed;
    player.setRate(_longPressSpeed);
    setState(() => _isLongPressSpeed = true);
  }

  void _endLongPress() {
    if (!_isLongPressSpeed) return;
    player.setRate(_previousSpeed);
    setState(() => _isLongPressSpeed = false);
  }

  void _toggleFullScreen() {
    // 手动全屏按钮：切换目标全屏状态，并强制/恢复相应方向。
    // 与系统自动旋转解耦——用户明确意图优先（手动锁定/解锁横屏）。
    final newFullScreen = !_isFullScreen;
    _userLockedFullScreen = newFullScreen;
    setState(() => _isFullScreen = newFullScreen);
    if (newFullScreen) {
      // 进入全屏：锁定横屏 + 沉浸（无论当前是竖屏还是横屏，都确保横屏全屏）。
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
      // edge-to-edge：让视频画面铺满系统手势区，消除左侧固定黑边。
      _setEdgeToEdge(true);
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeRight,
        DeviceOrientation.landscapeLeft,
      ]);
    } else {
      // 退出全屏：
      // - 若当前处于横屏（多为系统自动进入全屏后再手动退出），强制转回竖屏，
      //   避免出现"横屏但非全屏"的旋转画面观感；
      // - 恢复允许横竖屏（交还系统自动旋转），按偏好显示系统栏。
      // 复位 edge-to-edge，交还系统手势区避让（由 SafeArea 处理）。
      _setEdgeToEdge(false);
      final forcePortrait = _currentOrientation == Orientation.landscape;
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
      SystemChrome.setPreferredOrientations(
        forcePortrait
            ? [DeviceOrientation.portraitUp]
            : [
                DeviceOrientation.landscapeRight,
                DeviceOrientation.landscapeLeft,
                DeviceOrientation.portraitUp,
              ],
      );
    }
    _showControls();
  }

  @override
  void dispose() {
    // 离开播放页务必复位壳层沉浸态，否则回到首页后底栏会一直藏着。
    ShellNavigator.setChildImmersive(false);
    // 崩溃定位哨兵：`dispose` 是本页释放 player 前的最后一段 Dart 代码，
    // 若日志停在这一行之后没有更多内容，则崩溃发生在释放链里（见
    // `_disposePlayerAfterEqDetach` 与 `MpvAudioOutputService.abandon`）。
    WebdavDebugLog.log('[vp] dispose 开始（bgMode=$_isBackgroundMode）');
    // 恢复远程缩略图队列（与 _startPlayback 里的 beginPlayback 成对）。
    MediaThumbnailService.endPlayback();
    _hideTimer?.cancel();
    _positionSub?.cancel();
    _tracksSub?.cancel();
    _trackSub?.cancel();
    // ⚠️ 摘掉挂在 player 上的事件订阅：后台播放模式下 player 会被保留（继续播），
    // `_switchHwdec()` 还会重建 player ⇒ 不摘掉就是永久泄漏（见 _playerSubs）。
    _cancelPlayerSubs();
    _seekIndicatorTimer?.cancel();
    _previewDebounceTimer?.cancel();
    _sliderTimer?.cancel();
    _volumePollTimer?.cancel();
    _cacheCheckTimer?.cancel();
    _aspectToastTimer?.cancel();
    _progressSaveTimer?.cancel();
    _sleepTimer?.cancel();
    _stopBlackScreenCheck();
    // ⚠️ 丢帧监测的 Timer.periodic 也必须停（此前只在 `_switchHwdec()` 里停，
    // 漏了本方法）：它每个窗口都会醒一次，虽然 `_onFrameDropWindow()` 首行
    // `if (!mounted) return` 挡住了原生调用，但**每次进出播放页都留下一个永不
    // 取消的周期定时器**，反复进出即持续累积（软解路径才启动它）。
    _stopFrameDropWatch();
    // UI 帧统计回调也要成对摘除 —— 与上面同一个因：留在 SchedulerBinding 上
    // 就是每次进出播放页累积一个永不释放的闭包（而且它持有已卸载的 State）。
    SchedulerBinding.instance.removeTimingsCallback(_onFrameTimings);
    _saveCurrentPlaybackPosition();
    _controlsAnimController.dispose();
    // 本页即将销毁、不再持有 player ⇒ 撤销登记，之后通知栏的「关闭」/换绑可以安全
    // 退役它（见 ZenFileAudioHandler._foregroundPlayer 的注释）。
    // ⚠️ 必须**带 player 身份**撤销：多播放页叠加时无条件清空会误伤另一页仍在用的
    // player，导致它被当成无主对象回收 ⇒ CRASH_NATIVE。
    getAudioHandler().clearForegroundHolds(player);
    if (_isBackgroundMode) {
      // 后台播放：保留 player、均衡器与远程流会话，由通知栏媒体控制器继续控制。
      // 不清除 skip 回调（无队列时通知栏不会触发切歌）。
      final handler = getAudioHandler();
      handler.setSkipCallback(null);
      // 挂在通知栏上的**不是**本页这个 player（例如「重复打开同一部视频」时本页
      // 新建的 player 并没有被 attach，`currentPlayer` 仍是上一部）：本页仍要负责
      // 释放它，否则每打开一次就泄漏一个 mpv 实例（原生内存 + 解码线程）。
      if (handler.currentPlayer != player) {
        _disposePlayerAfterEqDetach(player);
      }
    } else {
      // 清理远程流式会话：fire-and-forget 但确保异步执行。
      // dispose() 不能是 async（Framework 要求 void），
      // 但 stopStreaming 内部会调用 client.disconnect() 取消下载。
      _stopCurrentStream();
      // ⚠️ 先等均衡器解绑完成再销毁播放器（原因见 _disposePlayerAfterEqDetach）。
      _disposePlayerAfterEqDetach(player);
      getAudioHandler().detach();
    }
    // 离开播放页复位 edge-to-edge，避免影响其它页面布局。
    _setEdgeToEdge(false);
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
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    super.dispose();
  }

  /// 全屏时启用 edge-to-edge（视频画面延伸到系统手势导航区，消除左侧固定黑边）；
  /// 退出全屏复位，由 Flutter SafeArea 恢复正常避让。
  static const MethodChannel _edgeToEdgeChannel = MethodChannel(
    'com.sequl.zenfile/edge_to_edge',
  );

  Future<void> _setEdgeToEdge(bool enable) async {
    try {
      await _edgeToEdgeChannel.invokeMethod(enable ? 'enable' : 'disable');
    } on PlatformException catch (e) {
      debugPrint('[ZenFile] edge-to-edge failed: $e');
    }
  }

  String get _fileName {
    // 优先用调用方传入的真实文件名（加密文件解密后的名字），
    // 否则会显示流式 URL（如 decrypt.mp4?path=...）或密文名。
    final titles = widget.playlistTitles;
    if (titles != null &&
        _currentIndex < titles.length &&
        titles[_currentIndex].isNotEmpty) {
      final t = titles[_currentIndex];
      return t.length > 40 ? '${t.substring(0, 37)}...' : t;
    }
    String currentPath = widget.videoPath;
    if (_effectivePlaylist != null &&
        _currentIndex < _effectivePlaylist!.length) {
      final item = _effectivePlaylist![_currentIndex];
      if (item is String) {
        currentPath = item;
      } else if (item is FileSystemEntity) {
        currentPath = item.path;
      } else if (item is AssetEntity) {
        currentPath = item.title ?? L10n.of(context).video_fallback_title;
      }
    } else if (widget.assetPlaylist != null &&
        _currentIndex < widget.assetPlaylist!.length) {
      currentPath =
          widget.assetPlaylist![_currentIndex].title ??
          L10n.of(context).video_fallback_title;
    }
    final name = currentPath.split('/').last.split('\\').last;
    return name.length > 40 ? '${name.substring(0, 37)}...' : name;
  }

  /// 标题栏显示标题：优先容器元数据 Title（MP4/MKV 等内嵌标题），
  /// 无则回退文件名。
  String get _displayTitle {
    final t = _mediaTitle?.trim();
    if (t != null && t.isNotEmpty) return t;
    return _fileName;
  }

  /// 读取当前媒体的容器元数据 Title（经 mpv `metadata/by-key/<key>` 属性）。
  ///
  /// by-key 查找**大小写敏感**，不同容器/封装器的键名大小写不一（MP4 常见
  /// "Title"、部分封装为 "title"），`metadata/<key>` 子路径同样逐一尝试兜底。
  /// 时机：duration 事件（文件头已解析）+ playing 事件（兜底流式/晚到元数据）。
  /// 本地、远程流式、加密代理播放统一走 mpv，都能读到；失败静默保持文件名回退。
  Future<void> _updateMediaTitle() async {
    try {
      final platform = player.platform;
      if (platform is! NativePlayer) return;
      for (final key in const [
        'metadata/by-key/Title',
        'metadata/by-key/title',
        'metadata/title',
        'metadata/Title',
      ]) {
        String v;
        try {
          v = (await platform.getProperty(key)).trim();
        } catch (_) {
          continue; // 键不存在时 mpv 报错，尝试下一个写法
        }
        if (v.isNotEmpty) {
          if (v != (_mediaTitle ?? '') && mounted) {
            setState(() => _mediaTitle = v);
          }
          return;
        }
      }
    } catch (_) {
      // 元数据读取失败不提示，标题栏继续显示文件名
    }
  }

  /// codec 名归一为大写展示名（h264→H264、hevc→HEVC 等）；空返回 null。
  String? _codecLabel(String? codec) {
    final c = codec?.trim();
    if (c == null || c.isEmpty) return null;
    final up = c.toUpperCase();
    // mpv codec 名与用户习惯对齐：AVC/H264、HEVC/H265 统一
    if (up == 'H264' || up == 'AVC') return 'H264';
    if (up == 'H265' || up == 'HEVC') return 'HEVC';
    return up;
  }

  /// 分辨率档位文案：按「较短边」判断——竖拍视频（h=1920/w=1080）同样算
  /// 1080p，与播放器/图库的惯常叫法一致。
  String _resolutionLabel(int w, int h) {
    if (w <= 0 || h <= 0) return '';
    final short = w < h ? w : h;
    if (short >= 2160) return '4K';
    if (short >= 1440) return '2K';
    if (short >= 1080) return '1080p';
    if (short >= 720) return '720p';
    if (short >= 480) return '480p';
    return '${short}p';
  }

  /// 读取顶栏副行的媒体编码/分辨率信息（`_mediaInfoLine`）。
  ///
  /// 数据全部来自 `player.state`（当前选中轨道 + videoParams），**不读裸
  /// 原生属性**——与「播放信息」面板同理，任何时机调用都不会有
  /// use-after-free 风险。视频 codec 缺失（纯音频/轨道未就绪）时只拼
  /// audio 部分；全部为空则副行不渲染（overlay 侧按空串判断）。
  /// 时机：duration 事件（文件头已解析）+ playing 事件兜底晚到的轨道信息。
  Future<void> _updateMediaInfoLine() async {
    try {
      final track = player.state.track;
      final vp = player.state.videoParams;
      final videoCodec = _codecLabel(track.video.codec);
      final audioCodec = _codecLabel(track.audio.codec);
      // 实际输出宽高优先（videoParams），轨道 demux 尺寸兜底
      final w = vp.w ?? track.video.w ?? 0;
      final h = vp.h ?? track.video.h ?? 0;
      final res = _resolutionLabel(w, h);
      final parts = <String>[
        if (videoCodec != null) videoCodec,
        if (audioCodec != null) audioCodec,
      ];
      final codecs = parts.join(' / ');
      final line = res.isNotEmpty
          ? (codecs.isEmpty ? res : '$codecs • $res')
          : codecs;
      if (line != _mediaInfoLine && mounted) {
        setState(() => _mediaInfoLine = line);
      }
    } catch (_) {
      // 读取失败静默：副行保持空，overlay 不渲染
    }
  }

  // ── 视频截图（截取当前视频帧） ──────────────────────────────────────
  // mpv `screenshot-raw`（player.screenshot）取当前解码帧：只截视频画面，
  // 不含屏幕 UI；Flutter 渲染的外挂字幕 overlay 也不会被烘焙进去。
  // 截帧成功后弹出预览对话框（编辑/删除/保存），不直接落盘：
  // - 删除 / 点对话框外部或返回键关闭：丢弃，不写任何文件；
  // - 保存：直接存入系统相册截图目录（Pictures/Screenshots，MediaStore 可见）；
  // - 编辑：先存入截图目录（编辑器需要本地文件路径），再跳转图片编辑器
  //   （编辑器「保存」覆盖该截图、「另存副本」同目录）。
  Future<void> _captureFrame() async {
    final l10n = L10n.of(context);
    void toast(String msg, {bool error = false}) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          behavior: SnackBarBehavior.floating,
          backgroundColor: error ? Colors.redAccent : null,
        ),
      );
    }

    try {
      final raw = await player.screenshot();
      if (!mounted) return;
      if (raw == null || raw.isEmpty) {
        toast(l10n.video_screenshot_failed, error: true);
        return;
      }
      // 画面旋转由 Flutter 侧 RotatedBox 实现（mpv 截帧不含旋转），需烘焙进图片
      Uint8List bytes = raw;
      final turns = _rotationTurns;
      if (turns != 0) {
        bytes = await Isolate.run(() => _bakeRotation(raw, turns));
      }
      if (!mounted) return;
      // 预览对话框：null（点外部/返回键）与 'delete' 都不保存
      final action = await showDialog<String>(
        context: context,
        builder: (ctx) => Dialog(
          backgroundColor: Colors.black87,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 480,
              maxHeight: MediaQuery.of(ctx).size.height * 0.75,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: InteractiveViewer(
                      maxScale: 4,
                      child: Image.memory(bytes, fit: BoxFit.contain),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton.icon(
                        icon: const Icon(Icons.delete_outline, size: 18),
                        label: Text(L10n.of(ctx).ui_delete),
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.redAccent,
                        ),
                        onPressed: () => Navigator.pop(ctx, 'delete'),
                      ),
                      const Spacer(),
                      // 编辑与保存样式一致（普通文字按钮，无高亮填充），
                      // 两者位置互换：编辑居中、保存靠右。
                      TextButton.icon(
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: Text(L10n.of(ctx).ui_edit),
                        onPressed: () => Navigator.pop(ctx, 'edit'),
                      ),
                      const SizedBox(width: 4),
                      TextButton.icon(
                        icon: const Icon(Icons.save_outlined, size: 18),
                        label: Text(L10n.of(ctx).ui_save),
                        onPressed: () => Navigator.pop(ctx, 'save'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      if (!mounted || action == null || action == 'delete') return; // 丢弃
      final navigator = Navigator.of(context);
      final savedPath = await _saveShotToGallery(bytes, toast);
      if (!mounted || savedPath == null) return;
      if (action == 'save') {
        toast(l10n.video_screenshot_saved);
      } else if (action == 'edit') {
        unawaited(
          navigator.push(
            MaterialPageRoute(
              builder: (_) => ImageEditorScreen(imagePath: savedPath),
            ),
          ),
        );
      }
    } catch (e) {
      debugPrint('视频截图失败: $e');
      toast(l10n.video_screenshot_failed, error: true);
    }
  }

  /// 保存截图到系统相册截图目录（Pictures/Screenshots，photo_manager 插入
  /// MediaStore，系统图库「截图」集合可见）。返回落盘路径（给编辑器用）。
  Future<String?> _saveShotToGallery(
    Uint8List bytes,
    void Function(String, {bool error}) toast,
  ) async {
    final l10n = L10n.of(context);
    final ps = await PhotoManager.requestPermissionExtend();
    if (!mounted) return null;
    if (!ps.isAuth) {
      toast(l10n.msgc2790d54, error: true);
      return null;
    }
    // 标准截图命名：Screenshot_yyyyMMdd_HHmmss.jpg
    final ts = DateTime.now();
    String two(int v) => v.toString().padLeft(2, '0');
    final name = 'Screenshot_'
        '${ts.year}${two(ts.month)}${two(ts.day)}'
        '_${two(ts.hour)}${two(ts.minute)}${two(ts.second)}.jpg';
    final entity = await PhotoManager.editor.saveImage(
      bytes,
      filename: name,
      title: name,
      relativePath: 'Pictures/Screenshots',
    );
    try {
      return (await entity.originFile)?.path;
    } catch (_) {
      return null;
    }
  }

  /// 顺时针旋转 JPEG 帧（quarterTurns×90°，与 RotatedBox 语义一致）并重编码。
  /// isolate 内执行（1080p 解码+编码约百毫秒级，避免卡 UI）。
  static Uint8List _bakeRotation(Uint8List jpeg, int quarterTurns) {
    final decoded = img.decodeJpg(jpeg);
    if (decoded == null) return jpeg;
    final rotated = img.copyRotate(decoded, angle: quarterTurns * 90.0);
    return Uint8List.fromList(img.encodeJpg(rotated, quality: 92));
  }

  /// 格式化时长为 HH:MM:SS / MM:SS
  String _formatDuration(Duration d) {
    if (d < Duration.zero) d = Duration.zero;
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    final s = d.inSeconds.remainder(60);
    if (h > 0) {
      return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
    }
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  /// 水平拖拽时的帧预览画面：显示截取帧缩略图 + 时间戳
  Widget _buildFramePreview() {
    final timeStr = _formatDuration(_previewTarget);
    return Container(
      width: 200,
      height: 120,
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(8),
        boxShadow: const [
          BoxShadow(color: Colors.black54, blurRadius: 12, spreadRadius: 2),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Expanded(
            child: _previewImage != null
                ? Image.memory(
                    _previewImage!,
                    fit: BoxFit.contain,
                    gaplessPlayback: true,
                    // 帧预览截图为全屏分辨率字节，限制解码尺寸避免
                    // 低内存设备上 Java Bitmap OOM（issue #54）
                    cacheWidth: 720,
                  )
                : Container(
                    color: Colors.black87,
                    child: const Center(
                      child: SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white70,
                        ),
                      ),
                    ),
                  ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 4),
            color: Colors.black87,
            child: Text(
              timeStr,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 根据当前伸缩比例模式构建视频画面。
  /// 参照 VLC (libVLC MediaPlayer.ScaleType) 的语义实现：
  /// - 0 原始比例  = BEST_FIT   等比例适配，可能留黑边 (BoxFit.contain)
  /// - 1 拉伸填充  = FILL       拉伸填满，画面会变形   (BoxFit.fill)
  /// - 2 居中      = ORIGINAL   原始尺寸居中           (BoxFit.none)
  /// - 3 填充屏幕  = FIT_SCREEN 等比例裁剪填满，无黑边 (BoxFit.cover)
  /// - 4 16:9      = 锁定容器比例 + 视频等比例裁剪填满 (AspectRatio + cover)
  /// - 5 4:3       = 同上
  /// - 6 自定义    = 同上
  /// 关键点：固定比例旧实现用了 BoxFit.fill 导致画面被拉伸变形（与 VLC 不符）；
  /// VLC 的 SURFACE_xx 是将 Surface 容器锁定为指定比例、视频以 cover 方式填充，
  /// 因此这里固定比例统一改用 BoxFit.cover（等比例裁切，不变形、无黑边）。
  Widget _buildVideoSurface() {
    BoxFit fit;
    double? forcedRatio;
    switch (_aspectRatioMode) {
      case 1: // 拉伸填充
        fit = BoxFit.fill;
        break;
      case 2: // 居中（原始尺寸）
        fit = BoxFit.none;
        break;
      case 3: // 填充屏幕（裁剪填满，无黑边，贴合 MX/VLC 默认观感）
        fit = BoxFit.cover;
        break;
      case 4: // 16:9（锁定容器比例 + 等比例裁剪填满，不变形）
        fit = BoxFit.cover;
        forcedRatio = 16 / 9;
        break;
      case 5: // 4:3
        fit = BoxFit.cover;
        forcedRatio = 4 / 3;
        break;
      case 6: // 自定义
        fit = BoxFit.cover;
        forcedRatio = _customAspectRatio;
        break;
      default: // 0 原始比例
        fit = BoxFit.contain;
    }

    // 全屏且用户未手动切换缩放时，自动以 cover 填满屏幕，消除左右/上下黑边
    // （贴近 MX / VLC FIT_SCREEN 观感）；用户一旦手动切过缩放档，则尊重其选择。
    // 注意：此行为已被移除，因为用户期望全屏时保持原始比例（contain），
    // 而非自动裁剪填满。若需裁剪填满，可手动切换到「填充屏幕」模式。
    // 保留注释以说明历史行为。

    Widget video = Video(
      controller: controller,
      controls: NoVideoControls,
      fit: fit,
    );
    if (forcedRatio != null) {
      video = Center(
        child: AspectRatio(aspectRatio: forcedRatio, child: video),
      );
    }
    return RotatedBox(quarterTurns: _rotationTurns, child: video);
  }

  /// 获取当前伸缩比例模式的多语言提示词
  String _aspectRatioLabel() {
    final l10n = L10n.of(context);
    switch (_aspectRatioMode) {
      case 1:
        return l10n.msg_aspect_fill;
      case 2:
        return l10n.msg_aspect_center;
      case 3:
        return l10n.msg_aspect_fill_screen;
      case 4:
        return l10n.msg_aspect_16_9;
      case 5:
        return l10n.msg_aspect_4_3;
      case 6:
        return '${l10n.msg_aspect_custom} ${_customAspectRatio.toStringAsFixed(2)}';
      default:
        return l10n.msg_aspect_fit;
    }
  }

  /// 切换伸缩比例并显示提示词
  void _toggleAspectRatio() {
    setState(() {
      _aspectRatioMode = (_aspectRatioMode + 1) % 7;
      _aspectToast = _aspectRatioLabel();
    });
    _aspectToastTimer?.cancel();
    _aspectToastTimer = Timer(const Duration(milliseconds: 1500), () {
      if (mounted) setState(() => _aspectToast = null);
    });
    _showControls();
  }

  /// 显示自定义缩放比例输入对话框
  void _showCustomAspectRatioDialog() {
    final controller = TextEditingController(
      text: _customAspectRatio.toStringAsFixed(2),
    );
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(L10n.of(context).msg_custom_aspect_ratio),
        content: TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            hintText: '16:9 = 1.78, 21:9 = 2.33',
            suffixText: ':1',
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(L10n.of(context).ui_cancel),
          ),
          TextButton(
            onPressed: () {
              final value = double.tryParse(
                controller.text.replaceAll(',', '.'),
              );
              if (value != null && value > 0.1 && value < 10.0) {
                setState(() {
                  _customAspectRatio = value;
                  _aspectRatioMode = 6;
                  _aspectToast = _aspectRatioLabel();
                });
                PreferencesService.saveVideoCustomAspectRatio(value);
                _aspectToastTimer?.cancel();
                _aspectToastTimer = Timer(
                  const Duration(milliseconds: 1500),
                  () {
                    if (mounted) setState(() => _aspectToast = null);
                  },
                );
              }
              Navigator.pop(ctx);
            },
            child: Text(L10n.of(context).ui_confirm),
          ),
        ],
      ),
    );
  }

  // ─── 后台播放：复用 audio_service 通知栏媒体控制器 ────────────────────────

  /// 「后台播放」菜单项：**开关** —— 已开启则关闭，未开启则开启。
  ///
  /// 用户反馈（2026-09-27）：此前只能开不能关（`saveVideoBackgroundMode` 全库
  /// 只写 true），菜单标题因此恒高亮；且点一下就直接退出播放页。
  /// 现按要求改为「开关 + 不退出页面」。
  Future<void> _toggleBackgroundMode() async {
    if (_isBackgroundMode) {
      _stopBackgroundMode();
    } else {
      await _startBackgroundMode();
    }
  }

  /// 开启后台播放：**先申请通知权限**（安卓 13+ 未授予时系统会直接拦掉媒体
  /// 通知，attach 了也什么都不显示），再把当前视频播放器挂到 audio_service，
  /// 通知栏即可播放/暂停/拖动进度。
  ///
  /// ⚠️ **绝不 pop 播放页**（2026-09-27 用户要求）：点击后台播放只是「允许后台
  /// 播放」，页面留在原地正常观看；是否离开由用户自己按返回键决定。
  /// ⚠️ 权限申请与「通知栏是否真的生效」诊断复用 [BackgroundPlayPermission]，
  /// 与音频播放器同一套文案与判定 —— 此前视频侧是静默失败，用户只看到「开了但
  /// 通知栏没东西」（2026-09-27 用户反馈，要求参考音频播放器的提示）。
  Future<void> _startBackgroundMode() async {
    final path = _currentStreamUrl ?? widget.videoPath;
    if (path.isEmpty) return;

    // 未授予时 helper 已弹「需要通知权限…（去设置）」，直接放弃，不 attach
    final granted = await BackgroundPlayPermission.ensureGranted(context);
    if (!granted || !mounted) return;

    await _attachToBackgroundHandler();
    if (!mounted) return;

    // 诊断：部分 ROM 上 startForeground 不报错但通知不显示，主动检测并提示
    unawaited(
      BackgroundPlayPermission.diagnose(
        context,
        isActive: () => mounted,
        // 显式闭包（不直接传方法引用）：`_attachToBackgroundHandler` 现在带可选命名
        // 参数 `silent`，用闭包让类型匹配一目了然，不必依赖「带可选参数的函数可赋给
        // 参数更少的函数类型」这条子类型规则。
        // silent：用户上一步刚在 `_startBackgroundMode` 里拿到过「已进入后台播放」
        // 提示，这里只是媒体通知链路重初始化后的**补挂**，再弹一次就是重复提示。
        onReattach: () => _attachToBackgroundHandler(silent: true),
      ),
    );
  }

  /// 真正把播放器挂到通知栏媒体控制器（**不含**权限申请与诊断）。
  ///
  /// 单独拆出来是因为「媒体通知链路重初始化成功」后需要**只重新 attach**：
  /// 若再走一遍 `_startBackgroundMode()`，会重跑权限申请并重复弹提示。
  ///
  /// [silent] 为 true 时不弹「已进入后台播放」提示 —— 用于**内部重建播放器**
  /// （如切换解码方式）后的重新挂载，那不是用户主动开启后台播放，弹提示会莫名其妙。
  Future<void> _attachToBackgroundHandler({bool silent = false}) async {
    final handler = getAudioHandler();
    final currentPath = _currentStreamUrl ?? widget.videoPath;
    if (currentPath.isEmpty) return;
    // 用**源路径**取封面（流地址可能是本地代理 URL，不是真实文件）。
    // 异步生成不阻塞 attach；拿到后单独更新 mediaItem，不影响播放器挂载。
    unawaited(() async {
      final artUri = await getVideoArtworkUri(widget.videoPath);
      if (artUri == null || !mounted || !handler.videoSession) return;
      final item = handler.currentMediaItem;
      if (item == null) return;
      handler.updateCurrentItem(item.copyWith(artUri: artUri));
    }());

    // 后台播放保持当前播放状态：视频暂停着就暂停着进后台，播放中就继续播放，
    // 不再强制 player.play()（避免点击后台播放导致暂停中的视频被重新拉起）。
    handler.attach(
      player: player,
      queue: [
        MediaItem(
          id: currentPath,
          title: _displayTitle,
          // 进后台瞬间 duration 流可能还没解析完（_duration 仍是 Duration.zero），
          // 用 player.state.duration 兜底；否则通知栏进度轴拿到 0 时长会显示错乱，
          // 出现白色的异常方块、点击后播放状态错乱（报告者 issue #110 追复）。
          duration: _duration == Duration.zero
              ? (player.state.duration == Duration.zero ? null : player.state.duration)
              : _duration,
        ),
      ],
      currentIndex: 0,
      // 视频后台播放不写入音频"上次播放"记录
      persistAsAudio: false,
      // 标记本次会话属于视频：音频类别页顶部卡片据此忽略 mediaItem、退回
      // lastPlayedAudio，否则会显示视频播放记录（用户反馈 2026-09-27）。
      videoSession: true,
      // 视频会话身份 = **源路径**（不是解析后的代理流 URL）：供
      // `isPlayingSource` 判断「重复打开同一部视频」时是否已在后台播放，
      // 避免每次重进都重复 attach（见 `ZenFileAudioHandler.videoSourcePath`）。
      videoSourcePath: widget.videoPath,
    );
    // ⚠️ 必须声明「本页仍持有这个 player」：页面不再自动退出后，通知栏的
    // 「关闭」（ZenFileAudioHandler.stop）或**换绑其它播放器**（attach 回收 oldPlayer，
    // 例如「音频后台播放中再开视频后台播放」）若照旧销毁 player，而本页还在用它解码，
    // 就是 use-after-free ⇒ CRASH_NATIVE（Dart 侧拿不到任何栈）。
    // 带 player 身份登记，避免误伤其它页面正在用的 player。
    handler.markForegroundHolds(player);
    handler.setSkipCallback(null);
    if (!mounted) return;

    setState(() => _isBackgroundMode = true);
    PreferencesService.saveVideoBackgroundMode(true);
    if (silent) return;
    final l10n = L10n.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          l10n.msg_background_play_active,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: Theme.of(context).colorScheme.primary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  /// 关闭后台播放：清掉通知栏媒体控件并解除关联，但**保留 player** —— 页面还
  /// 活着，播放继续由本页负责（这正是「开关」关掉后应有的状态）。
  ///
  /// 因此复用 `stopNotification()`：它只 emit idle + `detach()`，从不 dispose；
  /// 而 `stop()` 会 dispose player —— 那是「彻底停止播放」的语义，用于页面已
  /// 销毁的音频后台场景，这里绝不能调。
  void _stopBackgroundMode() {
    final handler = getAudioHandler();
    handler.setSkipCallback(null);
    handler.stopNotification();
    PreferencesService.saveVideoBackgroundMode(false);
    if (!mounted) return;
    setState(() => _isBackgroundMode = false);
    // 关闭也要给一句反馈（用户反馈 2026-09-27：开了有提示、关了没提示，会以为
    // 没生效）。复用音频播放器同一条文案键 msg50c1b248「后台播放已停止」，
    // 10 种语言已存在 ⇒ **零新增文案**。
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(L10n.of(context).msg50c1b248),
        backgroundColor: Colors.blueGrey,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  /// 先等均衡器解绑完成，再销毁播放器。
  ///
  /// ⚠️ 顺序铁律：`AudioEqualizerService.detach()` 内部要 `setProperty('af','')`，
  /// 而 media_kit 的 `setProperty` 有内部 `await`（等待播放器初始化）且**不持锁**；
  /// 一旦与 `player.dispose()` 并发，mpv ctx 可能已被提前释放，恢复后的原生调用
  /// 就是 use-after-free ⇒ `CRASH_NATIVE`（native 段错误，Dart 侧拿不到任何栈，
  /// 崩溃取证报告因此只会写「系统未提供 trace」）。
  void _disposePlayerAfterEqDetach(Player target) {
    // ⚠️ 先把 player 声明作废，再走上「解绑均衡器 → dispose」的异步链：
    // `MpvAudioOutputService` 里的延迟诊断（3s/8s 后回读 mpv 属性）可能正持有
    // 这个 player，它们发的是**裸原生调用**，销毁后调用即 use-after-free
    // ⇒ CRASH_NATIVE（Dart 侧拿不到栈）。abandon 是它们唯一的拦阻点。
    MpvAudioOutputService.abandon(target);
    WebdavDebugLog.log(
      '[vp] disposePlayer(#${identityHashCode(target)}): abandon 完成',
    );
    unawaited(
      _eqService.detach().whenComplete(() {
        WebdavDebugLog.log(
          '[vp] disposePlayer(#${identityHashCode(target)}): eq 已解绑 → 调 dispose()',
        );
        try {
          target.dispose();
          WebdavDebugLog.log(
            '[vp] disposePlayer(#${identityHashCode(target)}): dispose() 已调用',
          );
        } catch (_) {}
      }),
    );
  }

  // ─── 定时关闭 ─────────────────────────────────────────────────────────────

  /// 设置睡眠定时器，指定分钟后暂停播放并退出播放器。
  void _setSleepTimer(int minutes) {
    _sleepTimer?.cancel();
    _sleepTimer = Timer(Duration(minutes: minutes), () {
      try {
        player.pause();
      } catch (_) {}
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              L10n.of(context).ui_sleep_timer_end,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
            backgroundColor: Colors.deepPurpleAccent,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
        // 关闭播放器界面
        Navigator.of(context).pop();
        setState(() => _sleepTimerMinutes = null);
      }
      _sleepTimer = null;
    });
    setState(() => _sleepTimerMinutes = minutes);
  }

  /// 取消已设置的睡眠定时器。
  void _cancelSleepTimer() {
    _sleepTimer?.cancel();
    _sleepTimer = null;
    if (mounted) {
      setState(() => _sleepTimerMinutes = null);
    } else {
      _sleepTimerMinutes = null;
    }
  }

  /// 显示定时关闭对话框（15/30/45/60 分钟 + 取消）
  void _showSleepTimerDialog() {
    final l10n = L10n.of(context);
    final isTimerActive = _sleepTimer != null && _sleepTimer!.isActive;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E2E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            Icon(Broken.timer, color: Colors.deepPurpleAccent),
            const SizedBox(width: 10),
            Text(
              l10n.msg47cab5ae,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ...[15, 30, 45, 60].map(
              (mins) => ListTile(
                title: Text(
                  isTimerActive && _sleepTimerMinutes == mins
                      ? '${l10n.ui_minutes_format(mins)} ✓'
                      : l10n.ui_minutes_format(mins),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                trailing: const Icon(
                  Icons.chevron_right_rounded,
                  color: Colors.white54,
                ),
                onTap: () {
                  Navigator.pop(context);
                  _setSleepTimer(mins);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        l10n.ui_sleep_timer_set(mins),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      backgroundColor: Colors.deepPurpleAccent,
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  );
                },
              ),
            ),
            const Divider(color: Colors.white24, height: 1),
            ListTile(
              leading: const Icon(Icons.edit_outlined, color: Colors.white70),
              title: Text(
                l10n.msgf1d4ff50,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w500,
                ),
              ),
              trailing: const Icon(
                Icons.chevron_right_rounded,
                color: Colors.white54,
              ),
              onTap: () {
                Navigator.pop(context);
                _showCustomSleepTimerInput();
              },
            ),
            if (isTimerActive)
              ListTile(
                leading: const Icon(
                  Icons.cancel_outlined,
                  color: Colors.redAccent,
                ),
                title: Text(
                  l10n.ui_cancel,
                  style: const TextStyle(
                    color: Colors.redAccent,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _cancelSleepTimer();
                },
              ),
          ],
        ),
      ),
    );
  }

  /// 显示自定义分钟数输入对话框（与音频播放器一致）
  Future<void> _showCustomSleepTimerInput() async {
    final l10n = L10n.of(context);
    final controller = TextEditingController();
    final minutes = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E2E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            Icon(Broken.timer, color: Colors.deepPurpleAccent),
            const SizedBox(width: 10),
            Text(
              l10n.msg47cab5ae,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
          ],
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: l10n.ui_enter_minutes,
            hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.4)),
            filled: true,
            fillColor: Colors.white.withValues(alpha: 0.05),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              l10n.ui_cancel,
              style: const TextStyle(color: Colors.white70),
            ),
          ),
          TextButton(
            onPressed: () {
              final value = int.tryParse(controller.text.trim());
              if (value != null && value > 0) {
                Navigator.pop(context, value);
              }
            },
            child: Text(
              l10n.ui_confirm,
              style: const TextStyle(
                color: Colors.deepPurpleAccent,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
    controller.dispose();
    if (minutes != null && mounted) {
      _setSleepTimer(minutes);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            l10n.ui_sleep_timer_set(minutes),
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
          backgroundColor: Colors.deepPurpleAccent,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // 系统方向变化 -> 自动同步全屏状态（系统驱动，不强制方向，由系统自动旋转决定）。
    // 用 addPostFrameCallback 避免在 build 期间直接 setState 触发断言。
    final orientation = MediaQuery.of(context).orientation;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _currentOrientation = orientation;
        _syncFullScreenWithOrientation(orientation);
      }
    });
    // 全屏时移除系统手势/导航区的 padding，确保视频画面铺满（消除左侧固定黑边）。
    // 配合原生 edge-to-edge 使用；即便 ROM 仍上报 inset，此处也把画面推到屏幕边缘。
    //
    // 双指缩放：变换矩阵应用在整个画面上（放大后配合平移可看清局部细节）。
    // ClipRect 防止放大后的画面溢出播放区域。
    final videoBody = ClipRect(
      child: Transform(
        transform: _videoTransform,
        alignment: Alignment.topLeft,
        child: _isFullScreen
            ? MediaQuery.removePadding(
                context: context,
                removeLeft: true,
                removeRight: true,
                removeTop: true,
                removeBottom: true,
                child: _buildVideoSurface(),
              )
            : _buildVideoSurface(),
      ),
    );

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Main Video Surface (支持顺时针旋转 + 伸缩比例切换)
          videoBody,

          // 外挂字幕 Flutter overlay（字号/位置由滑块控制，对所有格式 100% 生效）
          if (_subtitleEnabled &&
              _externalCues.isNotEmpty &&
              _activeCueIndex >= 0)
            Positioned.fill(
              child: IgnorePointer(
                child: Align(
                  alignment: Alignment(0.0, (_subtitlePosition / 100 * 2) - 1),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      _externalCues[_activeCueIndex].text,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: _subtitleFontSize,
                        color: Colors.white,
                        fontWeight: FontWeight.w500,
                        backgroundColor: _subtitleNoBackground
                            ? null
                            : Colors.black.withValues(alpha: 0.55),
                        shadows: const [
                          Shadow(
                            offset: Offset(1, 1),
                            blurRadius: 2,
                            color: Colors.black,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),

          // Brightness Dimming Overlay
          IgnorePointer(
            child: Container(
              color: Colors.black.withValues(alpha: 1.0 - _brightness),
            ),
          ),

          // Animated Buffering / Asset Resolution Indicator
          if (_isBuffering || _isResolvingAsset || _isWaitingForCache)
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const VideoLoadingIndicator(),
                  const SizedBox(height: 16),
                  Text(
                    (widget.isRemote && (_isWaitingForCache || _isBuffering))
                        ? L10n.of(context).ui_caching
                        : '',
                    style: const TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                ],
              ),
            ),

          // Gesture Zones — 三分区（参考 NextPlayer）：
          // 左区双击快退 / 中区双击播放暂停 / 右区双击快进；
          // 左右区上下滑调亮度/音量（哪侧调什么由「手势设置」配置），
          // 中区不响应上下滑；全区域支持横滑 seek、长按倍速、双指缩放
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onDoubleTap: () => _doubleTapSeek(-_doubleTapSeekSeconds),
                  onTap: _toggleControls,
                  onLongPressStart: (_) => _startLongPress(),
                  onLongPressEnd: (_) => _endLongPress(),
                  onScaleStart: (d) => _onScaleStart(d, true),
                  onScaleUpdate: (d) => _onScaleUpdate(d, true),
                  onScaleEnd: _onScaleEnd,
                  child: const SizedBox.expand(),
                ),
              ),
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onDoubleTap: _onTogglePlayPause,
                  onTap: _toggleControls,
                  onLongPressStart: (_) => _startLongPress(),
                  onLongPressEnd: (_) => _endLongPress(),
                  onScaleStart: (d) => _onScaleStart(d, null),
                  onScaleUpdate: (d) => _onScaleUpdate(d, null),
                  onScaleEnd: _onScaleEnd,
                  child: const SizedBox.expand(),
                ),
              ),
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onDoubleTap: () => _doubleTapSeek(_doubleTapSeekSeconds),
                  onTap: _toggleControls,
                  onLongPressStart: (_) => _startLongPress(),
                  onLongPressEnd: (_) => _endLongPress(),
                  onScaleStart: (d) => _onScaleStart(d, false),
                  onScaleUpdate: (d) => _onScaleUpdate(d, false),
                  onScaleEnd: _onScaleEnd,
                  child: const SizedBox.expand(),
                ),
              ),
            ],
          ),

          // Double Tap Seek Ripple Waves
          if (_showSeekLeft)
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: MediaQuery.of(context).size.width * 0.45,
              child: IgnorePointer(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment.centerRight,
                      radius: 1.0,
                      colors: [
                        Colors.white.withValues(alpha: 0.2),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          if (_showSeekRight)
            Positioned(
              right: 0,
              top: 0,
              bottom: 0,
              width: MediaQuery.of(context).size.width * 0.45,
              child: IgnorePointer(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment.centerLeft,
                      radius: 1.0,
                      colors: [
                        Colors.white.withValues(alpha: 0.2),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),

          // Animated Seek Badge Overlays
          if (_showSeekLeft)
            Positioned(
              left: 64,
              top: 0,
              bottom: 0,
              child: Center(
                child: VideoSeekIndicator(
                  forward: false,
                  seconds: _seekSeconds,
                ),
              ),
            ),
          if (_showSeekRight)
            Positioned(
              right: 64,
              top: 0,
              bottom: 0,
              child: Center(
                child: VideoSeekIndicator(forward: true, seconds: _seekSeconds),
              ),
            ),

          // Frame Preview overlay during horizontal drag
          if (_isPreviewDragging)
            Positioned.fill(
              child: Center(child: IgnorePointer(child: _buildFramePreview())),
            ),

          // Long Press Speed Badge
          if (_isLongPressSpeed)
            Positioned(
              left: 0,
              right: 0,
              child: SafeArea(
                top: !_isFullScreen,
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.only(top: 60),
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.75),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.2),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Broken.forward,
                            color: Colors.deepPurpleAccent.shade100,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            // 显示实际自定义倍速（手势设置可改），不再硬编码 2.0x
                            L10n.of(context).msg_long_press_speed(
                              _longPressSpeed.toString(),
                            ),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),

          // Vertical Volume & Brightness Pill Sliders
          if (_showVolumeSlider)
            Positioned(
              left: 36,
              top: 0,
              bottom: 0,
              child: Center(
                child: VerticalSliderWidget(
                  value: _isMuted ? 0.0 : _volume,
                  icon: _isMuted || _volume == 0
                      ? Broken.volume_slash
                      : _volume > 0.5
                      ? Broken.volume_high
                      : Broken.volume_low,
                  label: L10n.of(context).volume,
                ),
              ),
            ),
          if (_showBrightnessSlider)
            Positioned(
              right: 36,
              top: 0,
              bottom: 0,
              child: Center(
                child: VerticalSliderWidget(
                  value: _brightness,
                  icon: Broken.sun_1,
                  label: L10n.of(context).editor_brightness,
                ),
              ),
            ),

          // Aspect Ratio Toggle Toast
          if (_aspectToast != null)
            Positioned(
              left: 0,
              right: 0,
              child: SafeArea(
                top: !_isFullScreen,
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.only(top: 60),
                  child: Center(
                    child: IgnorePointer(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.75),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.2),
                            width: 1,
                          ),
                        ),
                        child: Text(
                          _aspectToast!,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),

          // Modular Controls Overlay
          // 锁定时控制条本体保持隐藏（仅由主页面解锁按钮负责唤出/解锁）
          AnimatedOpacity(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            opacity: (_controlsVisible && !_isLocked) ? 1.0 : 0.0,
            child: IgnorePointer(
              ignoring: !_controlsVisible || _isLocked,
              child: FadeTransition(
                opacity: _controlsOpacity,
                child: IgnorePointer(
                  ignoring: !_controlsVisible,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      VideoControlsOverlay(
                        title: _displayTitle,
                        mediaInfo: _mediaInfoLine,
                        isPlaying: _isPlaying,
                        position: _position,
                        duration: _duration,
                        sliderValue: _sliderValue,
                        playbackSpeed: _playbackSpeed,
                        isFullScreen: _isFullScreen,
                        isLocked: _isLocked,
                        isMuted: _isMuted,
                        repeatMode: _playbackMode,
                        rotationTurns: _rotationTurns,
                        aspectRatioMode: _aspectRatioMode,
                        onChanged: (v) => setState(() => _sliderValue = v),
                        onChangeStart: (_) {
                          _isSeeking = true;
                          _hideTimer?.cancel();
                        },
                        onChangeEnd: (v) {
                          _isSeeking = false;
                          player.seek(Duration(milliseconds: v.toInt()));
                          _startHideTimer();
                        },
                        onPlayPause: () => player.playOrPause(),
                        onRewind: () {
                          player.seek(_position - const Duration(seconds: 10));
                          _showControls();
                        },
                        onFastForward: () {
                          player.seek(_position + const Duration(seconds: 10));
                          _showControls();
                        },
                        onPrevious:
                            (_effectivePlaylist != null ||
                                    widget.assetPlaylist != null) &&
                                _currentIndex > 0
                            ? _onPrevious
                            : null,
                        onNext:
                            (_effectivePlaylist != null ||
                                    widget.assetPlaylist != null) &&
                                _currentIndex + 1 <
                                    (_effectivePlaylist?.length ??
                                        widget.assetPlaylist?.length ??
                                        0)
                            ? _onNext
                            : null,
                        onToggleFullScreen: _toggleFullScreen,
                        onSelectSpeed: (v) {
                          setState(() => _playbackSpeed = v);
                          player.setRate(v);
                          PreferencesService.saveVideoPlaybackSpeed(v);
                          _showControls();
                        },
                        onToggleLock: () {
                          setState(() => _isLocked = !_isLocked);
                          if (_isLocked) {
                            // 锁定后隐藏控制条，仅保留左侧中间解锁按钮
                            _hideControls();
                          } else {
                            _showControls();
                          }
                        },
                        onToggleMute: () {
                          if (_isMuted) {
                            final target = _volumeBeforeMute > 0
                                ? _volumeBeforeMute
                                : 0.5;
                            _setSystemVolume(target);
                            PreferencesService.saveVideoVolume(target);
                            setState(() {
                              _volume = target;
                              _isMuted = false;
                            });
                          } else {
                            _volumeBeforeMute = _volume > 0 ? _volume : 0.5;
                            _setSystemVolume(0);
                            setState(() {
                              _volume = 0;
                              _isMuted = true;
                            });
                          }
                          _showControls();
                        },
                        onToggleRepeat: _cyclePlaybackMode,
                        onRotate: () {
                          setState(
                            () => _rotationTurns = (_rotationTurns + 1) % 4,
                          );
                          _showControls();
                        },
                        onToggleAspectRatio: _toggleAspectRatio,
                        onCustomAspectRatio: _showCustomAspectRatioDialog,
                        onAddSubtitle: _addSubtitle,
                        onSubtitleSettings: _showSubtitleSettings,
                        onEqualizer: _showEqualizerDialog,
                        onToggleSubtitle: _toggleSubtitle,
                        onSelectAudioTrack: _showAudioTrackSelector,
                        onSelectSubtitleTrack: _showSubtitleTrackSelector,
                        onOpenPlaylist: _showPlaylist,
                        onBackground: _toggleBackgroundMode,
                        onSleepTimer: _showSleepTimerDialog,
                        subtitleEnabled: _subtitleEnabled,
                        subtitlePath: _subtitlePath,
                        hasAudioTracks: _availableAudioTracks.length > 2,
                        hasSubtitleTracks: _availableSubtitleTracks.length > 2,
                        onInteract: _showControls,
                        useHardwareDecode: _useHardwareDecode,
                        onToggleHwdec: () => _switchHwdec(!_useHardwareDecode),
                        progressAlwaysShow: _alwaysShowProgress,
                        onToggleProgressAlwaysShow: () {
                          setState(
                            () => _alwaysShowProgress = !_alwaysShowProgress,
                          );
                          PreferencesService.saveVideoProgressAlwaysShow(
                            _alwaysShowProgress,
                          );
                        },
                        isBackgroundActive: _isBackgroundMode,
                        onPlaybackInfo: _showPlaybackInfo,
                        onGestureSettings: _showGestureSettingsSheet,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // 双指缩放「还原画面」按钮：
          // 画面被缩放/平移且非沉浸式（控制条可见、未锁定）时显示，右侧居中
          if (_isVideoZoomed && _controlsVisible && !_isLocked)
            Positioned(
              right: 12,
              top: 0,
              bottom: 0,
              child: SafeArea(
                top: !_isFullScreen,
                bottom: !_isFullScreen,
                child: Center(
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: _resetVideoZoom,
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.2),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.filter_center_focus,
                              color: Colors.white,
                              size: 16,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              L10n.of(context).video_reset_zoom,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),

          // 常驻细进度条：开启"进度条常驻"且未锁定时，控制条隐藏时底部保留一条可拖动细进度条
          // 注意：Positioned 必须是 Stack 的直接子级才会参与定位；若嵌套在
          // IgnorePointer/AnimatedOpacity 内会退化为普通子项，被 Stack(fit:expand)
          // 撑满全屏，导致底部渐变蒙层拉伸成整屏半透明遮罩。
          if (_alwaysShowProgress && !_isLocked)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOut,
                opacity: _controlsVisible ? 0.0 : 1.0,
                child: IgnorePointer(
                  ignoring: _controlsVisible,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [Colors.black54, Colors.transparent],
                      ),
                    ),
                    child: SafeArea(
                      top: false,
                      bottom: !_isFullScreen,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  _formatDuration(_position),
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.9),
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  _formatDuration(_duration),
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.9),
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SliderTheme(
                            data: SliderTheme.of(context).copyWith(
                              trackHeight: 3.0,
                              thumbShape: const RoundSliderThumbShape(
                                enabledThumbRadius: 6,
                              ),
                              overlayShape: const RoundSliderOverlayShape(
                                overlayRadius: 14,
                              ),
                              activeTrackColor: Theme.of(
                                context,
                              ).colorScheme.primary,
                              inactiveTrackColor: Colors.white.withValues(
                                alpha: 0.25,
                              ),
                              thumbColor: Theme.of(context).colorScheme.primary,
                              overlayColor: Theme.of(
                                context,
                              ).colorScheme.primary.withValues(alpha: 0.3),
                            ),
                            child: Slider(
                              value: _duration.inMilliseconds > 0
                                  ? _sliderValue.clamp(
                                      0.0,
                                      _duration.inMilliseconds.toDouble(),
                                    )
                                  : 0.0,
                              max: _duration.inMilliseconds > 0
                                  ? _duration.inMilliseconds.toDouble()
                                  : 1.0,
                              onChangeStart: (_) {
                                _isSeeking = true;
                                _hideTimer?.cancel();
                              },
                              onChanged: (v) =>
                                  setState(() => _sliderValue = v),
                              onChangeEnd: (v) {
                                _isSeeking = false;
                                player.seek(Duration(milliseconds: v.toInt()));
                                _startHideTimer();
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),

          // 锁定按钮 - 左侧中间位置
          // 完全跟随控制条显隐：锁定后控制条隐藏时按钮同步隐藏，进入沉浸式播放
          // 锁定时点击屏幕唤出解锁按钮（控制条本体仍隐藏），点击解锁后恢复控制条
          Positioned(
            left: 12,
            top: 0,
            bottom: 0,
            child: SafeArea(
              top: !_isFullScreen,
              bottom: !_isFullScreen,
              child: Center(
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOut,
                  opacity: _controlsVisible ? 1.0 : 0.0,
                  child: IgnorePointer(
                    ignoring: !_controlsVisible,
                    child: GestureDetector(
                      onTap: () {
                        setState(() => _isLocked = !_isLocked);
                        if (_isLocked) {
                          _hideControls();
                        } else {
                          _showControls();
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.5),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _isLocked
                                ? Theme.of(
                                    context,
                                  ).colorScheme.primary.withValues(alpha: 0.7)
                                : Colors.white.withValues(alpha: 0.25),
                            width: 1.2,
                          ),
                        ),
                        child: Icon(
                          _isLocked ? Broken.unlock : Broken.lock,
                          color: _isLocked
                              ? Theme.of(context).colorScheme.primary
                              : Colors.white,
                          size: 19,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          // 视频截图按钮 - 右侧中间位置（与左侧锁定按钮同一水平线）
          // 不放进底部动作行：低 DPI 设备竖屏下 6 个按钮会被挤到第二行。
          // 完全跟随控制条显隐；双指缩放时下移，避让「还原画面」胶囊按钮。
          Positioned(
            right: 12,
            top: 0,
            bottom: 0,
            child: SafeArea(
              top: !_isFullScreen,
              bottom: !_isFullScreen,
              child: Center(
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOut,
                  opacity: _controlsVisible ? 1.0 : 0.0,
                  child: IgnorePointer(
                    ignoring: !_controlsVisible,
                    child: Transform.translate(
                      // 双指缩放的「还原画面」按钮同样在右侧居中，出现时下移避让
                      offset: Offset(0, _isVideoZoomed ? 56 : 0),
                      child: GestureDetector(
                        onTap: _captureFrame,
                        child: Tooltip(
                          message: L10n.of(context).video_screenshot,
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.5),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.25),
                                width: 1.2,
                              ),
                            ),
                            child: const Icon(
                              Icons.photo_camera_outlined,
                              color: Colors.white,
                              size: 19,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
