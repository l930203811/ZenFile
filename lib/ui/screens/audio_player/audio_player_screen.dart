import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:media_kit/media_kit.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:path_provider/path_provider.dart';
import 'package:audio_service/audio_service.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:path/path.dart' as p;
import '../../../core/icon_fonts/broken_icons.dart';
import '../../../core/utils.dart';
import '../../../services/audio_background_handler.dart';
import '../../../services/audio_play_queue_service.dart';
import '../../../services/audio_source/audio_source_plugin.dart';
import '../../../services/audio_source/online_audio_downloader.dart';
import '../../../services/background_play_permission.dart';
import '../../../services/desktop_lyric_service.dart';
import '../../../services/desktop_lyric_controller.dart';
import '../../../services/preferences_service.dart';
import '../../../services/lyric_animation_style.dart';
import '../../../services/embedded_lyrics_service.dart';
import '../../../services/lyric_parser.dart';
import '../../../services/lyric_search_service.dart';
import '../../../services/remote_streaming_service.dart';
import '../../../services/remote_media_text_service.dart';
import '../../../services/network_connections_service.dart';
import '../../../services/audio_equalizer_service.dart';
import '../../../services/mpv_audio_output_service.dart';
import '../../../services/audio_visualizer_service.dart';
import '../../../services/webdav_debug_log.dart';
import '../../../providers/file_manager_provider.dart';
import '../../../providers/media_provider.dart';
import '../../widgets/selection_action_bar.dart';
import '../../navigation/shell_navigator.dart';
import '../audio_source/audio_source_screen.dart';
import '../audio_source/audio_source_search_sheet.dart';
import '../internal_file_picker_screen.dart';
import 'audio_artwork_widget.dart';
import 'audio_waveform_widget.dart';
import 'marquee_text_widget.dart';
import 'audio_controls_widget.dart';
import 'audio_queue_sheet.dart';
import 'audio_particles_widget.dart';
import 'lyric_settings_page.dart';
import 'lyric_color_picker_dialog.dart';
import 'lyric_search_sheet.dart';
import 'lyric_style_dropdown.dart';
import 'lyrics_view_widget.dart';
import 'lyric_offset_swipe_area.dart';
import 'package:zenfile/l10n/generated/app_localizations.dart';

class AudioPlayerScreen extends StatefulWidget {
  final String audioPath;
  final String title;
  final String artist;
  final List<SongModel>? allSongs;
  final int initialIndex;
  final bool isRemote;
  final Player? existingPlayer;

  /// 进场时是否直接播放。默认 false（沿用旧行为：从文件列表点开即播）。
  /// 分类页「继续播放」卡片用它打开**暂停**的播放页（停在记忆进度，不自动出声）。
  final bool startPaused;

  /// 在线试听入队项：自动加入「在线试听」队列，与本地音乐队列互不覆盖。
  final PlayQueueItem? initialQueueItem;

  const AudioPlayerScreen({
    super.key,
    required this.audioPath,
    required this.title,
    this.artist = '',
    this.allSongs,
    this.initialIndex = 0,
    this.isRemote = false,
    this.existingPlayer,
    this.startPaused = false,
    this.initialQueueItem,
  });

  @override
  State<AudioPlayerScreen> createState() => _AudioPlayerScreenState();
}

/// 队列面板的 UI 快照（队列列表 + 当前播放队列 + 当前曲目路径）。
class _QueueUiState {
  final List<PlayQueue> queues;
  final String activeQueueId;
  final String currentPath;

  const _QueueUiState(this.queues, this.activeQueueId, this.currentPath);
}

class _AudioPlayerScreenState extends State<AudioPlayerScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late final Player player;

  bool isPlaying = false;
  Duration position = Duration.zero;
  Duration duration = Duration.zero;
  bool isSeeking = false;
  bool isBuffering = false;
  bool _isWaitingForCache = false;
  Timer? _cacheCheckTimer;

  // Sleep timer
  Timer? _sleepTimer;
  int? _sleepTimerMinutes;
  DateTime? _sleepTimerEndTime;

  int _currentIndex = 0;

  /// 多队列持久化：按文件夹的本地队列 / 在线试听 / 自定义队列。
  String _activeQueueId = '';
  bool _downloadingOnlineItem = false;
  final ValueNotifier<_QueueUiState> _queueUi = ValueNotifier(
    const _QueueUiState([], '', ''),
  );

  /// 本页实际使用的播放队列。
  ///
  /// 通常等于 `widget.allSongs`；但**复用后台播放会话**时会被 handler 里保存的原始
  /// 队列覆盖（见 [_adoptBackgroundQueue]）—— 因为调用方重建本页时往往拿不到当初
  /// 那个队列（从通知栏进来只给得到「当前这一首」；类别页「继续播放」给的却是
  /// 「全盘音频列表」），不校正就会出现「下一首跳到播放列表之外」+
  /// 「最大化后发现播放列表变了」（用户反馈 issue #34）。
  List<SongModel> _songs = const [];
  List<SongModel> get _allSongs => _songs;
  SongModel? get _currentSong =>
      _allSongs.isEmpty ? null : _allSongs[_currentIndex];

  String get _currentTitle => _currentSong?.title ?? widget.title;
  String get _currentArtist => _currentSong?.artist ?? widget.artist;
  int get _currentId => _currentSong?.id ?? 0;
  String get _currentPath => _currentSong?.data ?? widget.audioPath;

  /// 播放页模糊背景使用的内嵌封面字节。
  /// 只记录「已为哪个路径加载过」，切歌回来不重复读文件（字节本身在
  /// AudioArtworkCache 里按路径缓存）。
  Uint8List? _backgroundCoverBytes;
  String _backgroundCoverPath = '';

  /// 返回用于界面显示的艺术家名称，空值 / "unknown" / 界面占位文案时使用标签回退。
  String _getDisplayArtist() {
    final artist = _currentArtist;
    final unknownLabel = L10n.of(context).msg5e32276d;
    // 分类页会把缺失的 artist 替换成 l10n 占位文案再传进来（如「未知艺术家」），
    // isUnknownArtist 只认英文 unknown，必须一并识别，否则标签回退永远不触发。
    if (FileUtils.isUnknownArtist(artist) || artist.trim() == unknownLabel) {
      // MediaStore / 播放入口缺失艺术家：回退读音频文件自身标签
      //（懒触发一次，会话级缓存；解析完成 setState 后下次 build 生效）。
      final fallback = _tagArtistFallback;
      if (fallback != null) return fallback;
      _scheduleArtistTagResolve();
      return unknownLabel;
    }
    return artist;
  }

  // ── 艺术家标签回退（MediaStore 未收录 / 播放入口缺失 artist 时） ──

  /// 会话级缓存：路径 → 标签艺术家（'' 表示已查过且无标签，避免重复读文件）。
  static final Map<String, String> _artistTagCache = <String, String>{};
  bool _resolvingArtistTags = false;

  /// 当前歌曲的标签回退艺术家；缓存未命中或为空时返回 null。
  String? get _tagArtistFallback {
    final path = _currentPath;
    if (path.isEmpty) return null;
    final cached = _artistTagCache[path];
    return (cached != null && cached.isNotEmpty) ? cached : null;
  }

  /// 后台 isolate 读取当前歌曲的 ID3/Vorbis/M4A/APE 艺术家标签。
  /// 只处理本地可随机读路径；remote:// / http / content:// 直接跳过。
  void _scheduleArtistTagResolve() {
    var path = _currentPath;
    // 播放队列里的 SongModel.data 偶有为空 / 为 URI 的情况，回退到入口路径。
    if (path.isEmpty || !path.startsWith('/')) path = widget.audioPath;
    if (path.isEmpty ||
        path.startsWith('http') ||
        path.startsWith('remote://') ||
        path.startsWith('content://') ||
        _artistTagCache.containsKey(path) ||
        _resolvingArtistTags) {
      return;
    }
    _resolvingArtistTags = true;
    _resolveArtistTags(path);
  }

  Future<void> _resolveArtistTags(String path) async {
    try {
      final tags = await Isolate.run(
        () => EmbeddedLyricsService.readTagsSync(path),
      );
      _applyArtistTags(path, tags);
    } catch (e) {
      // isolate 内若因依赖图 / 平台通道差异解析失败，主 isolate 直接重试一次。
      debugPrint('[EmbeddedTags] isolate 失败，主线程重试: $e');
      try {
        _applyArtistTags(path, EmbeddedLyricsService.readTagsSync(path));
      } catch (_) {
        _artistTagCache[path] = '';
      }
    } finally {
      _resolvingArtistTags = false;
    }
  }

  /// 写入艺术家标签缓存并刷新界面；[tags] 为 null 表示确实没有标签。
  void _applyArtistTags(String path, ({String? title, String? artist})? tags) {
    _artistTagCache[path] = tags?.artist ?? '';
    debugPrint(
      '[EmbeddedTags] path=$path artist=${tags?.artist} title=${tags?.title}',
    );
    if (mounted) setState(() {});
  }

  /// 返回用于界面显示的专辑名称，空值时使用 l10n 翻译。
  String _getDisplayAlbum() {
    final album = _currentSong?.album ?? '';
    if (album.isEmpty) {
      return L10n.of(context).ui_single;
    }
    return album;
  }

  // Animations
  late AnimationController _fadeController;
  late Animation<double> _fadeAnim;

  // Modes & Audio FX
  int _repeatMode = 0; // 0=none, 1=one, 2=all
  double _playbackSpeed = 1.0;
  double _pitch = 1.0;

  // Playback mode: 0=sequential, 1=list loop, 2=single loop, 3=shuffle
  int _playbackMode = 0;

  // Shuffle
  bool _isShuffled = false;
  late List<int> _shuffleQueue; // shuffled indices of _allSongs
  int _shufflePos = 0; // current position in _shuffleQueue

  // Background playback
  bool _isBackgroundMode = false;
  // 标记用户已跳转系统设置请求通知权限，等待返回应用时复检
  bool _backgroundPlayPendingPermission = false;

  // 歌词显示模式：0=关闭, 1=单行, 2=多行内联, 3=全屏（沉浸式，本页内生效）
  // 2026-12-17：默认单行（显示封面卡片），initState 会以持久化值覆盖；
  // 无历史偏好时 PreferencesService.getLyricsDisplayMode() 也返回 1，保持一致。
  int _lyricsDisplayMode = 1;

  /// 沉浸式全屏态（显示模式 3）：**不再推独立全屏路由**，就在本页把
  /// 播放控制 / 波形 / 顶栏 / 底部按钮全部收起来，只留歌词与背景。
  ///
  /// 交互：
  /// - 系统返回键 = 退出全屏回到半屏显示（不退出播放器页，见 build 的
  ///   `PopScope`；再按一次返回才退出播放器）；
  /// - 点击空白处恢复全部 UI（可交互），再次点击或 2 秒无操作后自动重新
  ///   隐藏；这 2 秒内操作了控件（上一首/下一首/拖进度等）则推迟到 1 秒后；
  /// - 背景渐变与粒子动画始终保留。
  bool _immersive = false;

  /// 沉浸态下 UI 是否临时可见（见 [_immersive]）。
  bool _immersiveChromeVisible = false;

  /// 沉浸态 UI 的自动隐藏定时器（点空白唤出 2 秒；操作控件 1 秒）。
  Timer? _immersiveChromeTimer;

  // 歌词
  List<LyricLine>? _lyrics;
  bool _isLoadingLyrics = false;
  int _lyricsLoadGeneration = 0; // 防止歌词加载竞态
  bool _lyricsWerePlaceholder = false; // 检测歌词为占位文本时显示多语言提示

  /// 已尝试过「自动在线下载歌词」的歌曲路径：本次会话内每首歌只试一次，
  /// 避免切歌来回切时反复打搜索接口（也避免搜不到的歌每切一次都重试）。
  final Set<String> _autoLyricTried = <String>{};

  /// 生效的歌词整体偏移（毫秒）：单曲覆盖优先，否则全局值。
  /// 正值 = 歌词延后，负值 = 歌词提前；见 [_lyricPosition]。
  int _lyricOffsetMs = 0;

  /// 本次手势滑动前的「单曲偏移」：null = 当时无单曲覆盖（回落全局）。
  /// 供「重置」按钮精确恢复到滑动前状态，与歌词设置弹窗双向一致。
  int? _swipeStartSongOffsetMs;

  // 桌面歌词悬浮窗
  bool _desktopLyricEnabled = false;
  // 频谱可视化开关（三点菜单可切换，默认开启；关闭后频谱区不渲染、
  // Visualizer 随之释放）
  bool _spectrumEnabled = true;
  LyricAnimationStyle _lyricStyle = LyricAnimationStyle.mixed;
  // 标记用户已跳转系统设置请求悬浮窗权限，等待返回应用时复检
  bool _desktopLyricPendingPermission = false;
  StreamSubscription<void>? _desktopLyricClickSub;

  /// 播放器事件订阅（playing / position / duration / completed / buffering）。
  ///
  /// ⚠️ 必须显式保存、并在页面销毁时取消：**后台播放模式下本页销毁时不会销毁
  /// player**（音乐要继续播），复用的 player 会长期存活 ⇒ 反复进出播放页（从通知栏
  /// 返回、从音频类别页「继续播放」返回走的都是复用分支）会在同一个 player 上不断
  /// 叠加订阅。旧 State 的回调虽然被 `mounted` 挡住不会崩，但每个事件仍要空跑一遍，
  /// 且旧 State 连同其闭包、歌词、队列快照全部无法回收（隐性内存增长）。
  final List<StreamSubscription<dynamic>> _playerSubs =
      <StreamSubscription<dynamic>>[];

  // 远程流式播放
  String? _currentStreamUrl; // 当前远程流式播放的代理 URL

  /// 是否已经开过第一首歌。
  ///
  /// 用来区分「首次打开」与「播放列表切歌」两种进入 [_openTrack] 的时机：
  /// 首次的流由调用方（`FileManagerProvider`）预先建立并放在 `widget.audioPath`
  /// 里；切歌时才需要播放器自己按 `remote://{connId}|{path}` 建流。
  /// 不区分会导致首次也重复建流，且调用方那个会话永远不被停止（持续后台下载）。
  bool _firstTrackOpened = false;

  // 播放进度记忆
  bool _hasSeekedToSavedPosition = false;
  Timer? _positionSaveTimer;

  @override
  void initState() {
    super.initState();
    // 音频播放器是沉浸态页面：壳内导航（「导航栏常驻其他页面」开启）进入时，
    // 让 HomeScreen 收起底部 4-tab，避免导航栏挤压封面卡片。离开时复位。
    // 与视频播放器 / 图片查看器的 childImmersive 语义一致。
    ShellNavigator.setChildImmersive(true);
    WidgetsBinding.instance.addObserver(this);
    final q = _initPlayQueues();
    _songs = q.songs;
    _currentIndex = q.index;
    _isBackgroundMode = PreferencesService.getAudioBackgroundPlay();
    _desktopLyricEnabled = PreferencesService.getDesktopLyricEnabled();
    _spectrumEnabled = PreferencesService.getAudioSpectrumEnabled();
    _lyricStyle = LyricAnimationStyle.fromName(
      PreferencesService.getLyricAnimationStyleName(),
    );
    _lyricsDisplayMode = PreferencesService.getLyricsDisplayMode();

    // 桌面歌词悬浮窗：注册 MethodChannel 与单击回调
    DesktopLyricService.instance.ensureInitialized();
    _desktopLyricClickSub = DesktopLyricService.instance.onLyricClick.listen((
      _,
    ) {
      if (!mounted) return;
      if (isPlaying) {
        player.pause();
      } else {
        player.play();
      }
    });

    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _fadeAnim = CurvedAnimation(parent: _fadeController, curve: Curves.easeIn);
    _fadeController.forward();

    // MUST enable pitch in PlayerConfiguration for runtime pitch control
    // 优先复用已有播放器：widget.existingPlayer > handler 后台播放中的 player
    if (widget.existingPlayer != null) {
      // 复用后台播放中已有的播放器，保持当前播放状态不断开
      player = widget.existingPlayer!;
      // ⚠️ 必须先校正队列再生成随机序：否则 _shuffleQueue 会按错的长度/顺序生成
      _adoptBackgroundQueue();
      _shuffleQueue = List.generate(_allSongs.length, (i) => i);
      _initListeners();
      setState(() {
        isPlaying = player.state.playing;
        position = player.state.position;
        duration = player.state.duration;
      });
      _hasSeekedToSavedPosition = true; // 已在播放中，不再 seek 到记忆位置
      _loadLyrics();
      if (_isBackgroundMode) {
        getAudioHandler().setSkipCallback(_onBackgroundSkip);
        _updateBackgroundItem();
      }
      // ⚠️ 复用已有播放器**不会**走下面 else 分支的 configureBeforeOpen，
      // 档位会完全失效（从播放列表/通知栏返回正是这条路径）。补一次热应用。
      _applyAudioOutputToReusedPlayer('audio-reuse');
    } else if (_isBackgroundMode &&
        getAudioHandler().hasActivePlayer &&
        // ⚠️ 排除视频后台会话：handler 里挂的是视频的 player，拿它播音频会让
        // UI 与播放状态完全错位（用户反馈 2026-09-27 的同源问题）。
        !getAudioHandler().videoSession) {
      // 先快照「调用方请求播放的曲目路径」：下方 _adoptBackgroundQueue() 会用后台
      // 旧会话的队列与下标覆盖 _songs/_currentIndex，使 _currentPath 指向后台正在播
      // 的旧歌 A —— 「点的是否为新歌」的比较将恒为相等，新歌永远开播不了（用户反馈：
      // 开启后台播放后回文件列表点其他音频，播放器仍播旧歌）。
      // _buildMediaItem 的 id 与 SongModel.data / widget.audioPath 同源，可直接判等。
      final String requestedPath =
          (widget.allSongs != null && widget.allSongs!.isNotEmpty)
          ? widget
                .allSongs![_safeIndex(
                  widget.initialIndex,
                  widget.allSongs!.length,
                )]
                .data
          : widget.audioPath;
      final bool switchToRequested =
          getAudioHandler().currentPath != requestedPath;

      // 后台播放中从通知栏返回：复用 handler 的 player，避免新建导致 UI 与播放状态脱节
      player = getAudioHandler().currentPlayer!;
      if (switchToRequested) {
        // 用户点的是另一首：优先保留 _initPlayQueues() 已定好的持久化队列
        //（在线试听入队 / 保留用户编辑过的本地队列），仅当它未指向本次点击曲目时
        // 才回退到调用方传入的列表，避免把队列覆盖丢掉。
        final initializedMatches = _allSongs.isNotEmpty &&
            _allSongs[_safeIndex(_currentIndex, _allSongs.length)].data ==
                requestedPath;
        if (!initializedMatches) {
          final q = _sameSourceQueue(
            widget.allSongs ?? const <SongModel>[],
            widget.initialIndex,
            widget.isRemote || _isRemoteLike(widget.audioPath),
          );
          _songs = q.songs;
          _currentIndex = q.index;
        }
      } else {
        // ⚠️ 从通知栏进来时调用方**不传 allSongs**，必须用 handler 的快照补齐队列，
        // 否则播放列表是空的，切歌/下一首全乱（issue #34）。同样要早于随机序生成。
        _adoptBackgroundQueue();
      }
      _shuffleQueue = List.generate(_allSongs.length, (i) => i);
      _initListeners();
      setState(() {
        isPlaying = player.state.playing;
        // 切歌时清掉旧歌的瞬时进度，避免新歌 open 前界面闪现旧进度
        position = switchToRequested ? Duration.zero : player.state.position;
        duration = switchToRequested ? Duration.zero : player.state.duration;
      });
      _hasSeekedToSavedPosition = true;
      // 重新建立 skip 回调（dispose 时清除了），确保通知栏切歌仍能同步 UI
      getAudioHandler().setSkipCallback(_onBackgroundSkip);
      if (switchToRequested) {
        // 打开用户点的新歌（内部会加载歌词、写 lastPlayedAudio 并 open 播放）
        _openTrack(play: !widget.startPaused);
        // 以新队列重建后台会话：通知栏上一首/下一首才会按新队列切歌。
        // attach 对同一 player 重复调用是安全的（见 handler attach 注释）。
        _startBackgroundMode();
      } else {
        _loadLyrics();
        _updateBackgroundItem();
      }
      // 同上：后台 player 复用路径也必须补一次档位应用。
      _applyAudioOutputToReusedPlayer('audio-reuse-bg');
    } else {
      player = Player(
        configuration: const PlayerConfiguration(
          bufferSize: 16 * 1024 * 1024,
          pitch: true,
        ),
      );
      MpvAudioOutputService.notePlayerCreated(player, 'audio-init');
      _shuffleQueue = List.generate(_allSongs.length, (i) => i);
      _initListeners();
      // 覆盖 media_kit 硬编码的 network-timeout=5s，给远程流式播放足够时间
      () async {
        try {
          final platform = player.platform;
          if (platform is NativePlayer) {
            // 音频输出（AO 候选链 + 音频会话 id）配置：必须在 open 之前完成，
            // mpv 只在初始化音频输出链时读这些选项。⚠️ media_kit 在 Android 真机
            // 默认就把 ao 写成单值 opensles，所以「模式」决定的是候选链顺序，
            // 不是「要不要用 OpenSL ES」。细节见服务内注释。
            await MpvAudioOutputService.configureBeforeOpen(
              player,
              // issue #107：后台视频会话存活时强制 OpenSL ES，避免与视频 player
              // 交叉使用 ao_audiotrack 触发 libmpv JNI 方法缓存竞态崩溃。
              mode: _resolveAudioAoMode(),
              tag: 'audio',
            );
            await platform.setProperty('network-timeout', '60');
            await platform.setProperty('cache-secs', '10');
            // issue #110：音量键调节时「系统音量条 + 应用内音量动画」重复显示。
            // 应用内的音量反馈由底部 AudioVolumeButton 图标 + 系统音量条提供，
            // mpv 自带 OSD（osd-level 默认 1）在音量变化时会再画一条 OSD 音量条，
            // 三者叠加。彻底关掉 mpv OSD，只保留系统与图标两条反馈。
            // 幂等无副作用：OSD 只影响播放器画面上的 HUD 提示，不影响音量本身。
            await platform.setProperty('osd-level', '0');
          }
        } catch (e) {
          debugPrint('设置 audio network-timeout 失败: $e');
        }
        // 起播后采集一次音频输出诊断：回读**实际生效**的 AO（current-ao，
        // 而不是候选列表回显）+ mpv 自身日志 + 复刻 RJ 的挂音效自检。
        // 仅在诊断日志开启时产生（否则内部直接返回，零开销）。
        MpvAudioOutputService.schedulePlaybackDiagnostics(player, 'audio');
        _openTrack(play: !widget.startPaused);
      }();
      if (_isBackgroundMode) {
        _startBackgroundMode();
      }
    }

    // 恢复上次选择的播放模式
    _playbackMode = PreferencesService.getAudioPlaybackMode();
    _applyPlaybackMode(_playbackMode);

    // 定期保存播放进度（「记住播放位置」关闭时不写入）
    _positionSaveTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted &&
          position.inMilliseconds > 0 &&
          PreferencesService.getRememberAudioPosition()) {
        PreferencesService.savePlaybackPosition(
          _currentPath,
          position.inMilliseconds,
        );
      }
    });

    // 若上次会话开启了桌面歌词，恢复悬浮窗显示
    if (_desktopLyricEnabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showDesktopLyricIfEnabled();
      });
    } else if (DesktopLyricController.instance.isRunning) {
      // Controller 正在运行说明桌面歌词已开启（可能从后台播放恢复），同步开关状态
      setState(() => _desktopLyricEnabled = true);
    }
    // 复用已有 player 的分支不会走 _openTrack，这里补一次背景封面加载。
    unawaited(_loadBackgroundCover());
  }

  /// 把 [index] 收敛到 [len] 的合法区间（`_currentSong` 直接下标访问，越界会抛 RangeError）。
  int _safeIndex(int index, int len) {
    if (len <= 0 || index < 0) return 0;
    return index >= len ? len - 1 : index;
  }

  /// 路径是否属于「远程 / 流式」：`remote://` 虚拟路径，或建流得到的播放地址。
  static bool _isRemoteLike(String path) =>
      MediaProvider.isRemotePath(path) ||
      path.startsWith('http://') ||
      path.startsWith('https://');

  /// 把队列收敛成与当前曲目**同源**的一批，并保住当前曲目下标。
  ///
  /// 为什么需要：调用方给的 `allSongs` 可能是并集列表（媒体类别页的
  /// `MediaProvider.audios` 同时含本地扫描结果与自定义远程路径），直接整表当
  /// 队列就会出现「播本地歌，播放队列里却混着远程音频」——远程项要另行建流才
  /// 能播，混在本地队列里点一下就是「没反应 / 跳到别处」。
  ///
  /// ⚠️ 过滤后下标会整体前移，所以必须**按当前曲目的路径重算**，不能沿用
  /// 调用方给的下标。判定与调用方的路径形态不一致时（当前曲目被滤掉），退回
  /// 原队列——宁可放过，绝不让播放列表变空。
  ({List<SongModel> songs, int index}) _sameSourceQueue(
    List<SongModel> src,
    int index,
    bool wantRemote,
  ) {
    if (src.isEmpty) return (songs: src, index: 0);
    final safe = _safeIndex(index, src.length);
    final current = src[safe].data;
    final kept = src.where((s) => _isRemoteLike(s.data) == wantRemote).toList();
    if (kept.isEmpty) return (songs: src, index: safe);
    final i = kept.indexWhere((s) => s.data == current);
    if (i < 0) return (songs: src, index: safe);
    return (songs: kept, index: i);
  }

  /// 复用后台播放会话时，用 handler 保存的**原始队列**校正本页的队列与当前下标。
  ///
  /// 只在「本页复用的正是 handler 当前那个 player」时调用：此时后台真正在播的队列就在
  /// handler 里（`audioSongQueue`），而调用方传进来的 `widget.allSongs` 可能是**另一个
  /// 列表** —— 从通知栏进来时 `main.dart` 压根不传（`allSongs` 为 null，列表直接空掉）；
  /// 从音频类别页「继续播放」进来时传的是 `MediaProvider.audios`（**全盘**音频列表，
  /// 而不是当初那个文件夹）。不校正就会出现「最小化后下一首跑到播放列表之外」+
  /// 「最大化后发现播放列表变了」（用户反馈 issue #34）。
  void _adoptBackgroundQueue() {
    final handler = getAudioHandler();
    // 视频会话的队列与本页无关（此时 mediaItem 里装的是视频）
    if (handler.videoSession) return;
    final q = handler.audioSongQueue;
    if (q == null || q.isEmpty) return;
    final curId = handler.currentMediaItem?.id;
    if (curId == null) return;
    final idx = q.indexWhere((s) => s.data == curId);
    // 当前播放项不在这个队列里（例如远程流的代理地址与队列项对不上）时不强行替换，
    // 保留调用方给的列表，避免把播放位置弄丢。
    if (idx < 0) return;
    // 同样做一次同源收敛：这份快照可能来自「并集列表」时代的旧会话，直接采用会
    // 把远程音频混回本地曲目的播放队列（见 [_sameSourceQueue]）。
    final same = _sameSourceQueue(q, idx, _isRemoteLike(curId));
    _songs = same.songs;
    _currentIndex = same.index;
    // 后台会话队列归属哪个持久化队列，就同步到哪个队列，
    // 避免把本地队列写进「在线试听」或反之。
    final svc = AudioPlayQueueService.instance;
    final active = svc.queueOf(_activeQueueId);
    final belongsToActive =
        active != null && active.items.any((e) => e.path == curId);
    if (!belongsToActive) {
      final wantOnline = PlayQueueItem.isOnlinePath(curId);
      final match = svc.queues.firstWhere(
        (item) => item.items.any((e) => e.path == curId),
        orElse: () {
          final folder = AudioPlayQueueService.folderOf(curId);
          final fallbackId = wantOnline || folder.isEmpty
              ? AudioPlayQueueService.kOnlineId
              : AudioPlayQueueService.folderQueueId(folder);
          if (svc.queueOf(fallbackId) == null && folder.isNotEmpty) {
            svc.ensureFolderQueue(folder);
          }
          return svc.queueOf(fallbackId) ?? svc.queues.first;
        },
      );
      _activeQueueId = match.id;
    }
    unawaited(_persistActiveQueue());
  }

  /// 初始化多队列并决定本页的当前队列与当前下标。
  ///
  /// 本地曲目按所在文件夹拆分为独立队列（队列标题显示文件夹名），在线试听进入
  /// 「在线试听」队列，二者互不覆盖。若对应文件夹队列已持久化且包含本次点击曲目，
  /// 则保留用户编辑后的队列（含删除/排序）。
  ({List<SongModel> songs, int index}) _initPlayQueues() {
    final svc = AudioPlayQueueService.instance;
    svc.load();

    final onlineEntry = widget.initialQueueItem ??
        (widget.isRemote && PlayQueueItem.isOnlinePath(widget.audioPath)
            ? PlayQueueItem(
                path: widget.audioPath,
                title: widget.title,
                artist: widget.artist,
                online: true,
              )
            : null);
    if (onlineEntry != null) {
      return _activateOnlineEntry(svc, onlineEntry);
    }

    final incoming = widget.allSongs ?? const <SongModel>[];
    final currentPath = widget.audioPath.isNotEmpty
        ? widget.audioPath
        : (incoming.isNotEmpty
            ? incoming[_safeIndex(widget.initialIndex, incoming.length)].data
            : '');
    final folder = AudioPlayQueueService.folderOf(currentPath);
    if (folder.isEmpty) {
      // 远程 / 流式路径：归入「在线试听」队列，避免混入本地文件夹队列。
      return _activateOnlineEntry(
        svc,
        PlayQueueItem(
          path: currentPath,
          title: widget.title,
          artist: widget.artist,
          online: true,
        ),
      );
    }

    _activeQueueId = AudioPlayQueueService.folderQueueId(folder);
    final folderQueue = svc.ensureFolderQueue(folder);
    List<PlayQueueItem> items;
    int index;
    if (folderQueue.items.isNotEmpty &&
        folderQueue.items.any((e) => e.path == currentPath)) {
      // 已存在且包含当前曲目：保留用户编辑后的队列（含删除/排序）
      items = folderQueue.items;
      index = items.indexWhere((e) => e.path == currentPath);
    } else {
      // 只取同文件夹的曲目入队，避免调用方的跨目录列表混入其它文件夹队列
      final sameFolder = incoming
          .where((s) => AudioPlayQueueService.folderOf(s.data) == folder)
          .toList();
      if (sameFolder.isEmpty) {
        final start = incoming.isNotEmpty
            ? incoming[_safeIndex(widget.initialIndex, incoming.length)]
            : null;
        items = [
          PlayQueueItem.fromSongModel(
            start ??
                SongModel({
                  '_id': 0,
                  '_data': currentPath,
                  'title': widget.title,
                  'artist': widget.artist,
                }),
          ),
        ];
      } else {
        items = sameFolder.map((s) => PlayQueueItem.fromSongModel(s)).toList();
      }
      index = items.indexWhere((e) => e.path == currentPath);
      if (index < 0) index = 0;
      unawaited(svc.replaceQueueItems(_activeQueueId, items));
    }
    final songs = items.map((e) => e.toSongModel()).toList();
    final same = _sameSourceQueue(songs, index, false);
    final playingPath = songs.isNotEmpty
        ? songs[_safeIndex(same.index, songs.length)].data
        : null;
    unawaited(svc.setActiveQueue(_activeQueueId));
    unawaited(svc.setCurrentPath(playingPath));
    _refreshQueueUi(playingPath);
    return same;
  }

  ({List<SongModel> songs, int index}) _activateOnlineEntry(
    AudioPlayQueueService svc,
    PlayQueueItem entry,
  ) {
    _activeQueueId = AudioPlayQueueService.kOnlineId;
    final idx = svc.enqueueOnlineItem(entry);
    final q = svc.queueOf(_activeQueueId);
    final songs = (q?.items ?? [entry]).map((e) => e.toSongModel()).toList();
    final same = _sameSourceQueue(songs, idx, true);
    final currentPath = songs.isNotEmpty
        ? songs[_safeIndex(same.index, songs.length)].data
        : null;
    unawaited(svc.setActiveQueue(_activeQueueId));
    unawaited(svc.setCurrentPath(currentPath));
    _refreshQueueUi(currentPath);
    return same;
  }

  /// 刷新队列面板快照。传入 [currentPath] 时避免依赖本页 `_songs`（initState 期间尚未赋值）。
  void _refreshQueueUi([String? currentPath]) {
    if (!mounted) return;
    _queueUi.value = _QueueUiState(
      AudioPlayQueueService.instance.queues,
      _activeQueueId,
      currentPath ?? _currentPath,
    );
  }

  /// 将当前播放队列内容与当前曲目写盘持久化。
  Future<void> _persistActiveQueue() async {
    final svc = AudioPlayQueueService.instance;
    final items = _allSongs
        .map((s) => PlayQueueItem.fromSongModel(
              s,
              online: PlayQueueItem.isOnlinePath(s.data) ||
                  _activeQueueId == AudioPlayQueueService.kOnlineId,
            ))
        .toList();
    await svc.replaceQueueItems(_activeQueueId, items);
    await svc.setActiveQueue(_activeQueueId);
    await svc.setCurrentPath(_allSongs.isNotEmpty
        ? _allSongs[_safeIndex(_currentIndex, _allSongs.length)].data
        : null);
    _refreshQueueUi();
  }

  /// 删除当前播放队列后切换到另一个队列继续播放（队列面板的左右滑不调用本方法）。
  Future<void> _switchPlayQueue(String id) async {
    final svc = AudioPlayQueueService.instance;
    final q = svc.queueOf(id);
    if (q == null || q.items.isEmpty || id == _activeQueueId) return;
    _activeQueueId = id;
    final songs = q.items.map((e) => e.toSongModel()).toList();
    final savedPath = svc.currentPath;
    var idx = savedPath != null ? songs.indexWhere((s) => s.data == savedPath) : -1;
    if (idx < 0) idx = 0;
    setState(() {
      _songs = songs;
      _currentIndex = idx;
      position = Duration.zero;
      duration = Duration.zero;
    });
    _shuffleQueue = List.generate(_allSongs.length, (i) => i);
    _shufflePos = 0;
    await _persistActiveQueue();
    _openTrack();
    if (_isBackgroundMode) _startBackgroundMode();
  }

  Future<void> _handleSelectSong(String queueId, int index) async {
    final svc = AudioPlayQueueService.instance;
    final q = svc.queueOf(queueId);
    if (q == null || index < 0 || index >= q.items.length) return;
    if (queueId != _activeQueueId) {
      _activeQueueId = queueId;
      _songs = q.items.map((e) => e.toSongModel()).toList();
      _shuffleQueue = List.generate(_allSongs.length, (i) => i);
      await svc.setActiveQueue(queueId);
    }
    _currentIndex = index;
    setState(() {
      position = Duration.zero;
      duration = Duration.zero;
    });
    await _persistActiveQueue();
    _openTrack();
    if (_isBackgroundMode) _startBackgroundMode();
  }

  Future<void> _handleRemoveSong(String queueId, int index) async {
    final svc = AudioPlayQueueService.instance;
    final q = svc.queueOf(queueId);
    if (q == null || index < 0 || index >= q.items.length) return;
    final removedCurrent = queueId == _activeQueueId && index == _currentIndex;
    final items = [...q.items]..removeAt(index);
    await svc.replaceQueueItems(queueId, items);
    if (queueId != _activeQueueId) {
      _refreshQueueUi();
      return;
    }
    final songs = items.map((e) => e.toSongModel()).toList();
    var newIndex = _currentIndex;
    if (songs.isEmpty) {
      newIndex = 0;
    } else if (index < _currentIndex) {
      newIndex = _currentIndex - 1;
    } else if (index == _currentIndex) {
      newIndex = index >= songs.length ? songs.length - 1 : index;
    }
    setState(() {
      _songs = songs;
      _currentIndex = newIndex;
      if (removedCurrent) {
        position = Duration.zero;
        duration = Duration.zero;
      }
    });
    _shuffleQueue = List.generate(_allSongs.length, (i) => i);
    await _persistActiveQueue();
    if (songs.isEmpty) {
      // 当前播放队列被清空：立即停止播放并清除后台通知
      _stopPlaybackForEmptyQueue();
      return;
    }
    if (removedCurrent && _allSongs.isNotEmpty) {
      _openTrack();
      if (_isBackgroundMode) _startBackgroundMode();
    } else if (_isBackgroundMode) {
      _startBackgroundMode();
    }
  }

  /// 当前播放队列被清空时立即停止播放（保留前台 player 实例，仅清后台通知）。
  void _stopPlaybackForEmptyQueue() {
    unawaited(player.stop());
    if (_isBackgroundMode) {
      getAudioHandler().stopNotification();
    }
  }

  Future<void> _handleCreateQueue(String name, List<PlayQueueItem> items) async {
    await AudioPlayQueueService.instance.createQueue(name, items: items);
    _refreshQueueUi();
  }

  Future<bool> _handleAddSongToQueue(String targetId, PlayQueueItem item) async {
    final ok = await AudioPlayQueueService.instance.addItemToQueue(targetId, item);
    if (ok) _refreshQueueUi();
    return ok;
  }

  Future<void> _handleRenameQueue(String id, String name) async {
    await AudioPlayQueueService.instance.renameQueue(id, name);
    _refreshQueueUi();
  }

  Future<void> _handleDeleteQueue(String id) async {
    final svc = AudioPlayQueueService.instance;
    await svc.deleteQueue(id);
    if (id == _activeQueueId) {
      final visible = svc.queues;
      final next = visible.isNotEmpty
          ? visible.firstWhere(
              (q) => q.items.isNotEmpty,
              orElse: () => visible.first,
            )
          : const PlayQueue(id: AudioPlayQueueService.kOnlineId, builtIn: true);
      if (next.items.isNotEmpty) {
        await _switchPlayQueue(next.id);
      } else {
        _activeQueueId = next.id;
        setState(() {
          _songs = [];
          _currentIndex = 0;
        });
        await _persistActiveQueue();
        _stopPlaybackForEmptyQueue();
      }
    }
    _refreshQueueUi();
  }

  /// 在线试听队列曲目下载：按当前播放地址流式写盘到「下载保存位置」。
  ///
  /// mpv 在线试听只使用内存缓冲（cache-secs=10），不在应用私有目录落盘音频文件，
  /// 因此保存时重新请求同一 URL 写入下载目录，而非从私有目录移动。
  Future<bool> _handleDownloadOnlineSong(String queueId, int index) async {
    if (_downloadingOnlineItem) return false;
    final q = AudioPlayQueueService.instance.queueOf(queueId);
    if (q == null || index < 0 || index >= q.items.length) return false;
    final item = q.items[index];
    if (!item.online) return false;
    final l10n = L10n.of(context);
    final dir = PreferencesService.getAudioSourceDownloadDir();
    final track = OnlineAudioTrack(
      id: item.path,
      title: item.title,
      artist: item.artist,
      album: item.album,
      sourceKey: '',
      sourceName: item.sourceName ?? '',
      qualityTag: item.qualityTag ?? '',
    );
    _downloadingOnlineItem = true;
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.audioSourceDownloading),
          duration: const Duration(seconds: 1),
        ),
      );
    }
    try {
      final file = await OnlineAudioDownloader.instance.download(
        item.path,
        dir,
        track: track,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${l10n.audioSourceDownloadDone}: ${file.path}')),
        );
      }
      return true;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
      return false;
    } finally {
      _downloadingOnlineItem = false;
    }
  }

  void _initListeners() {
    // 幂等：同一 State 重复调用（或复用了另一个 player）时先摘掉旧订阅，避免叠加。
    _cancelPlayerSubs();
    _playerSubs.add(
      player.stream.playing.listen((playing) {
        if (!mounted) return;
        setState(() => isPlaying = playing);
        // 频谱可视化：播放时把 Visualizer 挂到本 player 的会话上取 FFT，
        // 暂停即释放（见 AudioVisualizerService 注释）。
        _syncAudioVisualizer(playing);
      }),
    );
    // 初始同步一次：复用 player（通知栏返回 / 继续播放）时页面打开即处于
    // 播放态，stream 不一定补发当前值。
    _syncAudioVisualizer(player.state.playing);
    _playerSubs.add(
      player.stream.position.listen((p) {
        if (!mounted || isSeeking) return;
        setState(() => position = p);
        // 桌面歌词由 DesktopLyricController 独立监听更新，此处仅更新内联歌词
        _updateDesktopLyric();
      }),
    );
    _playerSubs.add(
      player.stream.duration.listen((d) {
        if (!mounted) return;
        setState(() => duration = d);
        // 首次获取到时长后，恢复上次播放进度
        if (!_hasSeekedToSavedPosition && d > Duration.zero) {
          _hasSeekedToSavedPosition = true;
          // 「记住播放位置」关闭时从头播放（不恢复保存的位置）
          final savedMs = PreferencesService.getRememberAudioPosition()
              ? PreferencesService.getPlaybackPosition(_currentPath)
              : null;
          if (savedMs != null && savedMs > 1000) {
            final savedPos = Duration(milliseconds: savedMs);
            // 确保保存的进度不超过总时长，且距离结尾至少3秒
            if (savedPos < d - const Duration(seconds: 3)) {
              player.seek(savedPos);
            }
          }
        }
        if (_isBackgroundMode) {
          _updateBackgroundItem();
        }
      }),
    );
    _playerSubs.add(
      player.stream.completed.listen((completed) {
        if (!completed || !mounted) return;
        _onTrackComplete();
      }),
    );
    _playerSubs.add(
      player.stream.buffering.listen((buffering) {
        if (!mounted) return;
        setState(() => isBuffering = buffering);
      }),
    );
  }

  /// 同步频谱可视化状态：播放 → 挂 Visualizer（幂等），暂停 → 释放。
  ///
  /// 会话号来自 [MpvAudioOutputService.sessionIdOf]（`audiotrack-session-id`
  /// 固定的会话，Visualizer 挂同一个会话才拿得到 FFT）。复用 player 的路径上
  /// 档位是**异步热应用**的，会话号可能还没写入，此时延迟重试一次；仍拿不到
  /// 或非 Android → 服务保持不可用，波形组件自动回落伪波形，无任何副作用。
  void _syncAudioVisualizer(bool playing) {
    if (!Platform.isAndroid) return;
    // 开关关闭：不挂载 / 释放已有 Visualizer（省电 + 无原生采集回调）。
    if (!_spectrumEnabled) {
      _vizEnsureGeneration++;
      unawaited(AudioVisualizerService.instance.stop());
      return;
    }
    // 诊断：确认播放/暂停钩子真的触发了（落盘 webdav_debug.log，无 adb 可取）。
    WebdavDebugLog.log('[viz] sync playing=$playing');
    final viz = AudioVisualizerService.instance;
    if (!playing) {
      _vizEnsureGeneration++;
      unawaited(viz.stop());
      return;
    }
    unawaited(_ensureVisualizerStarted(viz));
  }

  int _vizEnsureGeneration = 0;

  Future<void> _ensureVisualizerStarted(AudioVisualizerService viz) async {
    final gen = ++_vizEnsureGeneration;
    // 新 player 的会话号由 configureBeforeOpen 异步写入，退出播放器再打开同一曲目
    // 时 playing=true 往往先于 sid 就绪（#125）。此前用 1.5s 递增退避且 sid=0 也
    // 直接试挂（必被原生拒绝），容易在 AudioTrack 出现前耗尽重试 ⇒ 频谱消失。
    // 现在短间隔等待 sid 就绪后再挂，并用 generation 防止多次 sync 并发抢挂。
    for (var attempt = 0; attempt < 24; attempt++) {
      if (attempt > 0) {
        await Future<void>.delayed(const Duration(milliseconds: 400));
      }
      // ⚠️ 用 player.state.playing（实时真值）而不是 isPlaying 状态字段：
      // 复用 player 的路径（后台播放返回 / existingPlayer）里 _initListeners()
      // 在 setState(isPlaying) **之前**执行，初始 sync 时状态字段还是默认的
      // false —— 若在这里读它，重进页面时频谱永远不会启动（用户反馈
      // 2026-10-29：退出页面再进频谱消失，切歌才恢复）。
      if (!mounted || !player.state.playing || gen != _vizEnsureGeneration) {
        return;
      }
      final sid = MpvAudioOutputService.sessionIdOf(player) ?? 0;
      if (sid <= 0) {
        if (attempt == 0 || attempt % 10 == 0) {
          WebdavDebugLog.log('[viz] 等待音频会话号就绪 #${attempt + 1}');
        }
        continue;
      }
      if (attempt == 0 || attempt % 10 == 0) {
        WebdavDebugLog.log(
          '[viz] ensure attempt#${attempt + 1} sid=$sid '
          'ao=${PreferencesService.getAudioOutputMode().key} '
          'alreadyRunning=${viz.available}',
        );
      }
      if (await viz.start(sid)) return;
    }
    WebdavDebugLog.log('[viz] 多次重试后仍挂载失败，本轮放弃（回落伪波形）');
  }

  /// 频谱可视化开关切换（三点菜单）：持久化 + 即时生效。
  ///
  /// 开启且正在播放 → 立即挂载 Visualizer；关闭 → 释放（频谱区随
  /// [AudioWaveformWidget.showSpectrum] 不再渲染）。
  void _handleSpectrumToggle(void Function(void Function()) setSheet) {
    final nv = !_spectrumEnabled;
    setSheet(() {});
    if (!mounted) return;
    setState(() => _spectrumEnabled = nv);
    unawaited(PreferencesService.saveAudioSpectrumEnabled(nv));
    final viz = AudioVisualizerService.instance;
    if (nv && Platform.isAndroid && player.state.playing) {
      unawaited(_ensureVisualizerStarted(viz));
    } else if (!nv) {
      unawaited(viz.stop());
    }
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

  void _onTrackComplete() {
    if (_repeatMode == 1) {
      // 单曲循环
      player.seek(Duration.zero);
      player.play();
    } else if (_repeatMode == 2 || _isShuffled) {
      // 列表循环 / 随机播放：一直播下去
      _playNext();
    } else if (_allSongs.isNotEmpty) {
      // 列表播放：顺序播放到最后一首后停止
      if (_currentIndex < _allSongs.length - 1) {
        _playNext();
      } else {
        player.seek(Duration.zero);
        player.pause();
      }
    }
  }

  void _openTrack({bool play = true}) async {
    // 重置进度恢复标记
    _hasSeekedToSavedPosition = false;
    // 异步加载内嵌封面作为模糊背景；不阻塞起播，切歌/后台切歌都会走到这里。
    unawaited(_loadBackgroundCover());
    // 保存当前播放的音频信息（用于从分类页恢复播放；不受「记住播放位置」影响）
    PreferencesService.saveLastPlayedAudio(
      _currentPath,
      _currentTitle,
      _currentArtist,
    );

    // 加载歌词
    _loadLyrics();

    // 处理 remote:// 路径：解析为流式播放 URL
    String playPath = _currentPath;
    if (_currentPath.startsWith('remote://')) {
      // 首次打开时，调用方（FileManagerProvider）已经为当前这首建好了流，地址就在
      // widget.audioPath 里。此时若再按 remote:// 解析一次会**重复建流**，而且调用方
      // 建的那个会话永远不会被 stop —— 表现为每打开一首歌就多一个后台下载在跑。
      // 所以首次直接复用调用方的流；只有切歌（或调用方未提供流）才在这里新建。
      final canReuseInitialStream =
          !_firstTrackOpened &&
          widget.audioPath.isNotEmpty &&
          !widget.audioPath.startsWith('remote://');
      if (canReuseInitialStream) {
        playPath = widget.audioPath;
        // 记下来，dispose / 切歌时能停掉这个由调用方建立、交给本页接管的会话
        _currentStreamUrl = playPath;
      } else {
        // 清理上一次的远程流式会话
        await _stopCurrentStream();
        final resolved = await _resolveRemotePath(_currentPath);
        if (resolved == null) {
          debugPrint('远程路径解析失败: $_currentPath');
          return;
        }
        playPath = resolved;
        _currentStreamUrl = playPath;
      }
    }
    _firstTrackOpened = true;

    // For remote files that are being cached, wait until the download completes
    // (download goes to .partial file, then renames to the actual file)
    if (widget.isRemote &&
        !playPath.startsWith('http') &&
        !_currentPath.startsWith('remote://')) {
      final file = File(playPath);
      final initialSize = file.existsSync() ? file.lengthSync() : 0;
      if (initialSize < 1024) {
        // less than 1KB = placeholder file
        setState(() => _isWaitingForCache = true);
        _cacheCheckTimer = Timer.periodic(const Duration(milliseconds: 500), (
          timer,
        ) async {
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
                // 均衡器在 open 之前挂接（与视频播放器一致，af 随音频链初始化生效）
                _initEqualizer();
                await _openMediaSafe(Media(playPath), play: play);
                player.setRate(_playbackSpeed);
                player.setPitch(_pitch);
                _resetFade();
                _loadLyrics();
                _initEqualizer();
              }
            }
          } catch (_) {}
        });
        return;
      }
    }
    // 均衡器在 open 之前挂接：与视频播放器一致，mpv 初始化音频链时即应用 af 滤镜，
    // 避免 Android 上播放中动态修改 af 不生效的问题。
    _initEqualizer();
    if (!await _openMediaSafe(Media(playPath), play: play)) return;
    player.setRate(_playbackSpeed);
    player.setPitch(_pitch);
    _resetFade();
    // 音频打开成功后再次应用预设（覆盖 open 后 af 被重置的边界情况）
    _initEqualizer();
  }

  /// 停止当前远程流式播放会话
  Future<void> _stopCurrentStream() async {
    if (_currentStreamUrl != null) {
      await RemoteStreamingService.instance.stopStreaming(_currentStreamUrl!);
      _currentStreamUrl = null;
    }
  }

  /// 打开音频文件；若底层文件访问失败（典型为「所有文件管理」权限在清除数据后
  /// 处于幽灵授权状态，media_kit 直接 open 失败），不再让未捕获异常导致应用闪退，
  /// 而是弹出引导对话框，请用户前往设置「关闭并重新开启所有文件管理权限」后重试。
  /// 返回 true 表示已成功发起播放，false 表示失败并已引导用户重新授权。
  Future<bool> _openMediaSafe(Media media, {bool play = true}) async {
    try {
      await player.open(media, play: play);
      return true;
    } catch (e) {
      debugPrint('[ZenFile] audio open failed (likely storage permission): $e');
      if (mounted) _showStoragePermissionDialog();
      return false;
    }
  }

  /// 音频访问失败时的引导：提示重新授予「所有文件管理」权限（与清除数据后
  /// 手动「关闭再开启」该权限即可恢复的行为一致），避免直接闪退。
  void _showStoragePermissionDialog() {
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Text(L10n.of(context).msg_grant_full_storage_permission),
        content: const Text(
          '无法访问该音频文件，可能是「所有文件管理」权限未完全生效。\n'
          '请前往系统设置中先关闭、再重新开启该权限后重试。',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(L10n.of(context).ui_cancel),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              const channel = MethodChannel('com.sequl.zenfile/permissions');
              channel
                  .invokeMethod('openManageExternalStorageSettings')
                  .catchError((_) => openAppSettings());
            },
            child: Text(L10n.of(context).ui_open_settings),
          ),
        ],
      ),
    );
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
        // WebDAV 流式播放：保持连接（由 GC 清理）
        return streamUrl;
      }

      // 非 HTTP 流协议（FTP/SFTP 等）：通过本地代理服务器
      // 独立连接用于按需随机读取（拖动进度条），与后台顺序下载分开会话
      final seekClient = FileManagerProvider.createRemoteClient(conn);
      try {
        await seekClient.connect();
        // 取文件大小以支持可 seek 流式（进度条/拖动进度条所需）。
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

  void _resetFade() {
    _fadeController.forward(from: 0);
  }

  void _selectTrack(int index) {
    if (index == _currentIndex) return;
    _currentIndex = index;
    setState(() {
      position = Duration.zero;
      duration = Duration.zero;
    });
    _openTrack();
    // 与 _playNext/_playPrevious 对齐：后台会话下必须同步通知栏与 handler 的队列下标，
    // 否则从队列面板点歌后，通知栏显示的还是上一首，后台切歌也从旧位置算起。
    if (_isBackgroundMode) _updateBackgroundItem();
    unawaited(_persistActiveQueue());
  }

  void _playNext() {
    if (_allSongs.isEmpty) return;
    if (_isShuffled) {
      _shufflePos = (_shufflePos + 1) % _shuffleQueue.length;
      _currentIndex = _shuffleQueue[_shufflePos];
    } else {
      _currentIndex = (_currentIndex + 1) % _allSongs.length;
    }
    setState(() {
      position = Duration.zero;
      duration = Duration.zero;
    });
    _openTrack();
    if (_isBackgroundMode) _updateBackgroundItem();
    unawaited(_persistActiveQueue());
  }

  void _playPrevious() {
    if (_allSongs.isEmpty) return;
    if (_isShuffled) {
      _shufflePos =
          (_shufflePos - 1 + _shuffleQueue.length) % _shuffleQueue.length;
      _currentIndex = _shuffleQueue[_shufflePos];
    } else {
      _currentIndex = (_currentIndex - 1 + _allSongs.length) % _allSongs.length;
    }
    setState(() {
      position = Duration.zero;
      duration = Duration.zero;
    });
    _openTrack();
    if (_isBackgroundMode) _updateBackgroundItem();
    unawaited(_persistActiveQueue());
  }

  @override
  void dispose() {
    // 离开播放页复位壳层沉浸态，否则回到首页后底栏会一直藏着。
    ShellNavigator.setChildImmersive(false);
    WidgetsBinding.instance.removeObserver(this);
    // 本页即将销毁、不再持有 player ⇒ 撤销登记（**带 player 身份**）。之后通知栏
    // 的「关闭」或换绑其它播放器才可以安全退役它；若还留着登记，player 会被当成
    // 「有人持有」而永远不回收（泄漏一个 mpv 实例 + 解码线程）。
    getAudioHandler().clearForegroundHolds(player);
    // 保存当前播放进度（「记住播放位置」关闭时不写入）
    if (position.inMilliseconds > 0 &&
        PreferencesService.getRememberAudioPosition()) {
      PreferencesService.savePlaybackPosition(
        _currentPath,
        position.inMilliseconds,
      );
    }
    _positionSaveTimer?.cancel();
    _cacheCheckTimer?.cancel();
    _sleepTimer?.cancel();
    _immersiveChromeTimer?.cancel();
    _queueUi.dispose();
    _fadeController.dispose();
    // 清理桌面歌词悬浮窗
    _desktopLyricClickSub?.cancel();
    _desktopLyricClickSub = null;
    // ⚠️ 摘掉挂在 player 上的事件订阅：后台播放模式下 player 会被保留（音乐继续
    // 播），不摘掉就会在复用的 player 上越堆越多（见 _playerSubs 声明处）。
    _cancelPlayerSubs();
    // 频谱可视化随页面销毁释放：FFT 已无消费者，留着只浪费原生回调。
    unawaited(AudioVisualizerService.instance.stop());
    // 清理远程流式会话
    _stopCurrentStream();
    if (_isBackgroundMode) {
      // Let audio keep playing in background — don't dispose player
      // 桌面歌词也应保持显示，不随页面关闭而消失
      // DesktopLyricController 继续运行，独立于 widget 生命周期更新歌词
      // issue #110：页面关闭后已无播放页内联歌词，解除挂起恢复悬浮窗
      if (_desktopLyricEnabled) {
        DesktopLyricController.instance.resumeDisplay();
      }
      getAudioHandler().setSkipCallback(null);
      // 后台模式：保留均衡器（player 仍在后台播放），不 detach，
      // 否则切后台后 af 被清空、预设失效变回 Flat
    } else {
      // 非后台模式：停止控制器并隐藏悬浮窗
      DesktopLyricController.instance.stop();
      DesktopLyricService.instance.hide();
      // 同时清掉 skip 回调：后台会话已结束，残留的回调会指向已销毁的 State，
      // 且会让 handler 的 completed 监听误判为「有页面接管」而不自动切歌。
      getAudioHandler().setSkipCallback(null);
      // ⚠️ 先解绑均衡器、等它完成后再销毁播放器（见 _disposePlayerAfterEqDetach）。
      _disposePlayerAfterEqDetach();
      getAudioHandler().detach();
    }
    super.dispose();
  }

  // ─── Shuffle helpers ────────────────────────────────────────────────────

  void _buildShuffleQueue() {
    _shuffleQueue = List.generate(_allSongs.length, (i) => i);
    _shuffleQueue.shuffle();
    // Move current song to front so it plays now, rest is shuffled
    _shuffleQueue.remove(_currentIndex);
    _shuffleQueue.insert(0, _currentIndex);
    _shufflePos = 0;
  }

  /// 将统一的播放模式映射到 _repeatMode / _isShuffled
  void _applyPlaybackMode(int mode) {
    switch (mode) {
      case 0: // 列表播放
        _repeatMode = 0;
        _isShuffled = false;
        break;
      case 1: // 列表循环
        _repeatMode = 2;
        _isShuffled = false;
        break;
      case 2: // 单曲循环
        _repeatMode = 1;
        _isShuffled = false;
        break;
      case 3: // 随机播放
        _repeatMode = 0;
        _isShuffled = true;
        _buildShuffleQueue();
        break;
    }
  }

  /// 从弹出菜单选定播放模式（0=列表播放 1=列表循环 2=单曲循环 3=随机）。
  void _selectPlaybackMode(int mode) {
    if (mode == _playbackMode) return;
    final l10n = L10n.of(context);
    setState(() {
      _playbackMode = mode;
      _applyPlaybackMode(_playbackMode);
    });
    PreferencesService.saveAudioPlaybackMode(_playbackMode);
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
  }

  void _showQueueSheet(Color accentColor) {
    _refreshQueueUi();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      // 队列内部 PageView + ListView 已有横向/纵向手势，关闭外层模态拖拽避免抢手势。
      enableDrag: false,
      isDismissible: true,
      backgroundColor: Colors.transparent,
      builder: (context) => ValueListenableBuilder<_QueueUiState>(
        valueListenable: _queueUi,
        builder: (_, ui, __) => AudioQueueSheet(
          queues: ui.queues,
          activeQueueId: ui.activeQueueId,
          currentPath: ui.currentPath,
          accentColor: accentColor,
          onSelectSong: _handleSelectSong,
          onRemoveSong: _handleRemoveSong,
          onCreateQueue: _handleCreateQueue,
          onAddSongToQueue: _handleAddSongToQueue,
          onDeleteQueue: _handleDeleteQueue,
          onRenameQueue: _handleRenameQueue,
          onDownloadSong: _handleDownloadOnlineSong,
        ),
      ),
    );
  }

  /// 检测歌词是否只是占位文本（如第三方歌词源返回的“无歌词/纯音乐”提示）。
  /// 如果是，则视为无歌词，让 UI 显示多语言提示。
  List<LyricLine>? _sanitizeLyrics(List<LyricLine>? lyrics) {
    if (lyrics == null || lyrics.isEmpty) return lyrics;
    // 只针对单行占位文本
    if (lyrics.length > 1) return lyrics;
    final text = lyrics.first.text.trim();
    const placeholderSubstrings = {
      '此歌曲为没有填词的纯音乐',
      '此歌曲為沒有填詞的純音樂',
      '请您欣赏',
      '請您欣賞',
      '没有填词',
      '沒有填詞',
      '纯音乐',
      '純音樂',
      'This track has no lyrics',
      'No lyrics',
    };
    final lower = text.toLowerCase();
    for (final p in placeholderSubstrings) {
      if (lower.contains(p.toLowerCase())) {
        _lyricsWerePlaceholder = true;
        return null;
      }
    }
    return lyrics;
  }

  /// 歌词用的播放位置：整体偏移后的位置。
  ///
  /// 偏移为「歌词时间轴整体平移量」：把播放位置减去偏移再交给歌词视图，
  /// 正值让歌词出现得更晚（歌词慢了），负值让歌词更早（歌词快了）。
  /// `findCurrentLineIndex` / `graphemeFillAt` 对负值均安全（无当前行）。
  Duration get _lyricPosition =>
      Duration(milliseconds: position.inMilliseconds - _lyricOffsetMs);

  /// 刷新生效的歌词偏移：单曲覆盖优先，否则全局；同步给桌面歌词。
  void _refreshLyricOffset() {
    final ms =
        PreferencesService.getLyricOffsetForSong(_currentPath) ??
        PreferencesService.getLyricOffsetGlobal();
    DesktopLyricController.instance.setOffsetMs(ms);
    if (!mounted) return;
    if (ms != _lyricOffsetMs) {
      setState(() => _lyricOffsetMs = ms);
    }
  }

  /// 开始歌词区左右滑动：记下滑动前的单曲覆盖，供「重置」恢复。
  void _noteLyricOffsetSwipeStart() {
    _swipeStartSongOffsetMs = PreferencesService.getLyricOffsetForSong(
      _currentPath,
    );
  }

  /// 歌词区左右滑动结束：与歌词设置弹窗一致，手势调整落在「当前歌曲」作用域，
  /// 这样打开设置弹窗（默认编辑当前歌曲）即可看到并继续微调同一数值。
  Future<void> _commitLyricOffsetFromSwipe(int ms) async {
    await PreferencesService.saveLyricOffsetForSong(_currentPath, ms);
    _refreshLyricOffset();
  }

  /// 滑动后的「重置」按钮：恢复到本次滑动前的偏移（保留原有单曲/全局配置）。
  Future<void> _resetLyricOffsetFromSwipe() async {
    final before = _swipeStartSongOffsetMs;
    if (before == null) {
      await PreferencesService.removeLyricOffsetForSong(_currentPath);
    } else {
      await PreferencesService.saveLyricOffsetForSong(_currentPath, before);
    }
    _swipeStartSongOffsetMs = null;
    _refreshLyricOffset();
  }

  /// 远程音频内嵌歌词：按 remote://{connectionId}|{path} 解析出连接，
  /// 经 [RemoteClient.downloadRange] 取文件头部 2MB 到临时文件，再用
  /// [EmbeddedLyricsService] 解析。失败静默返回 null，不影响后续在线搜索。
  Future<List<LyricLine>?> _extractRemoteEmbeddedLyrics(
    String remotePath,
  ) async {
    File? tmp;
    try {
      final uriPart = remotePath.substring('remote://'.length);
      final separatorIndex = uriPart.indexOf('|');
      if (separatorIndex < 0) return null;
      final connectionId = uriPart.substring(0, separatorIndex);
      final remoteFilePath = uriPart.substring(separatorIndex + 1);

      final conn = NetworkConnectionsService.getConnections()
          .where((c) => c.id == connectionId)
          .firstOrNull;
      if (conn == null) return null;

      final client = FileManagerProvider.createRemoteClient(conn);
      await client.connect();
      final tempDir = await getTemporaryDirectory();
      tmp = File(p.join(tempDir.path, 'zenfile_embedded_lyrics_head'));
      try {
        await client.downloadRange(
          remoteFilePath,
          tmp.path,
          0,
          2 * 1024 * 1024,
        );
      } finally {
        try {
          await client.disconnect();
        } catch (_) {}
      }

      final snapshot = tmp;
      return await _extractEmbeddedIsolate(snapshot.path);
    } catch (_) {
      return null;
    } finally {
      try {
        if (tmp != null && await tmp.exists()) await tmp.delete();
      } catch (_) {}
    }
  }

  /// 远程音频（remote://）的同名 .lrc / 已映射歌词文件加载。
  /// 远程文件无法被 dart:io 直接读取，先下载到临时缓存再交给 LyricParser。
  Future<List<LyricLine>?> _loadRemoteLrc(String remoteAudioUri) async {
    try {
      final parsed = RemoteMediaTextService.parse(remoteAudioUri);
      if (parsed == null) return null;
      final base = p.posix
          .basenameWithoutExtension(parsed.remoteFilePath)
          .toLowerCase();

      // 用户手动映射优先（可指向 remote:// 或本地文件）
      final saved = PreferencesService.getLyricMapping(remoteAudioUri);
      if (saved != null) {
        String? localPath;
        if (saved.startsWith('remote://')) {
          localPath = await RemoteMediaTextService.downloadToCache(saved);
        } else if (await File(saved).exists()) {
          localPath = saved;
        }
        if (localPath != null) {
          final lyrics = LyricParser.loadFromFile(localPath);
          if (lyrics != null && lyrics.isNotEmpty) return lyrics;
        }
      }

      // 同目录同名 .lrc / .lrcx 自动匹配
      const lrcExtensions = {'.lrc', '.lrcx'};
      final siblings = await RemoteMediaTextService.listSiblingFiles(
        remoteAudioUri,
        extensions: lrcExtensions,
      );
      for (final ext in const ['.lrc', '.lrcx']) {
        for (final s in siblings) {
          if (p.posix.extension(s.name).toLowerCase() != ext) continue;
          if (p.posix.basenameWithoutExtension(s.name).toLowerCase() != base) {
            continue;
          }
          final local = await RemoteMediaTextService.downloadToCache(
            s.remoteUri,
            expectedSize: s.size > 0 ? s.size : null,
          );
          if (local == null) continue;
          final lyrics = LyricParser.loadFromFile(local);
          if (lyrics != null && lyrics.isNotEmpty) return lyrics;
        }
      }
    } catch (e) {
      debugPrint('[ZenFile] 远程歌词加载失败: $e');
    }
    return null;
  }

  /// 内嵌歌词的 isolate 提取入口。必须经由静态方法转发：在 async 闭包里
  /// 直接写 `Isolate.run(() => ...extractSync(path))` 时，闭包的 context
  /// 父链会连到外层 async 闭包捕获的 State（State 持有 Timer 等
  /// dart:isolate 不可发送对象），发送即抛「object is unsendable」，
  /// 随后每次都静默回退主线程解析。静态方法的闭包只捕获 path 参数，
  /// context 链干净，可安全跨 isolate 发送。
  static Future<List<LyricLine>?> _extractEmbeddedIsolate(String path) =>
      Isolate.run(() => EmbeddedLyricsService.extractSync(path));

  /// 自动加载当前歌曲的歌词
  void _loadLyrics() {
    final audioPath = _currentPath;
    final generation = ++_lyricsLoadGeneration;
    final title = _currentTitle;
    final artist = _getDisplayArtist();
    // 在线搜索用的歌名 / 歌手（有艺术家元数据就用，没有则按文件名拆分）。
    // 在异步之前算好：里面用到了 context（L10n），跨 await 后再取就不安全了。
    final searchMeta = _lyricSearchMeta();

    // 切歌：按新歌曲重算歌词整体偏移（单曲覆盖 / 全局）。
    _refreshLyricOffset();

    setState(() {
      _lyrics = null;
      _isLoadingLyrics = true;
      _lyricsWerePlaceholder = false;
    });

    // 异步加载歌词
    Future(() async {
      // 内嵌 / 本地 .lrc 的读取顺序由「歌词显示优先级」决定：
      // - embedded（默认）：内嵌优先，避免自动下载残留的 stale .lrc 盖掉内嵌歌词；
      // - local：本地优先，同名 .lrc 更可控（WAV 等格式内嵌歌词兼容性弱，#125 建议）。
      // 任一来源命中真实歌词即显示；两者都未命中且非「纯音乐占位」时才在线搜索。
      final isHttpStream = audioPath.startsWith('http');
      final isRemoteVirtual = audioPath.startsWith('remote://');
      // 内嵌歌词被判定为纯音乐占位时记下，后续跳过在线搜索。
      bool hasPlaceholder = false;

      bool applyLyrics(List<LyricLine>? raw) {
        if (generation != _lyricsLoadGeneration) return true;
        final sanitized = _sanitizeLyrics(raw);
        if (sanitized == null) {
          if (_lyricsWerePlaceholder) hasPlaceholder = true;
          return false;
        }
        if (mounted) {
          setState(() {
            _isLoadingLyrics = false;
            _lyrics = sanitized;
          });
          if (_desktopLyricEnabled) {
            DesktopLyricController.instance.setLyrics(sanitized);
          }
        }
        return true;
      }

      // 纯 http 流式地址无法按字节随机读，跳过；remote:// 虚拟路径走
      // RemoteClient.downloadRange 取头部标签区。
      Future<bool> tryEmbedded() async {
        if (isHttpStream) return false;
        List<LyricLine>? embedded;
        String diag = '';
        try {
          if (isRemoteVirtual) {
            embedded = await _extractRemoteEmbeddedLyrics(audioPath);
          } else {
            embedded = await _extractEmbeddedIsolate(audioPath);
            if (embedded == null || embedded.isEmpty) {
              // isolate 内若因依赖图 / 平台通道差异解析失败，主 isolate 直接重试一次。
              diag = 'isolate 未命中';
              debugPrint('[EmbeddedLyrics] isolate 未命中，主线程重试: $audioPath');
              embedded = EmbeddedLyricsService.extractSync(audioPath);
            }
          }
        } catch (e) {
          diag = '异常: $e';
          debugPrint('[EmbeddedLyrics] 提取异常: $e ($audioPath)');
          if (!isRemoteVirtual) {
            try {
              embedded = EmbeddedLyricsService.extractSync(audioPath);
            } catch (_) {}
          }
        }
        debugPrint(
          '[EmbeddedLyrics] path=$audioPath lines=${embedded?.length} $diag',
        );
        if (generation != _lyricsLoadGeneration) return true;
        if (embedded == null || embedded.isEmpty) return false;
        return applyLyrics(embedded);
      }

      // 同名 .lrc / 已保存的映射。
      Future<bool> tryLocal() async {
        if (isRemoteVirtual) {
          final lyrics = await _loadRemoteLrc(audioPath);
          if (generation != _lyricsLoadGeneration) return true;
          if (lyrics == null || lyrics.isEmpty) return false;
          return applyLyrics(lyrics);
        }
        final loaded = LyricParser.loadLyricForAudio(audioPath);
        if (generation != _lyricsLoadGeneration) return true;
        if (loaded == null) return false;
        return applyLyrics(loaded.lyrics);
      }

      final localFirst =
          PreferencesService.getLyricPriority() ==
          PreferencesService.lyricPriorityLocal;
      final sources = <Future<bool> Function()>[
        if (localFirst) tryLocal else tryEmbedded,
        if (localFirst) tryEmbedded else tryLocal,
      ];
      for (final source in sources) {
        if (generation != _lyricsLoadGeneration) return;
        // 占位判定只属于当前来源，不跨来源传播。
        _lyricsWerePlaceholder = false;
        if (await source()) return;
      }

      // 3. 任一来源为纯音乐占位：跳过在线搜索，保持无歌词状态（用户仍可手动搜）。
      if (hasPlaceholder) {
        if (mounted && generation == _lyricsLoadGeneration) {
          setState(() {
            _lyricsWerePlaceholder = true;
            _lyrics = null;
            _isLoadingLyrics = false;
          });
          if (_desktopLyricEnabled) {
            DesktopLyricController.instance.setLyrics(null);
          }
        }
        return;
      }

      // 4. 本地未找到歌词：「自动下载歌词」开关打开时在线搜索（逐字优先）。
      //    每首歌本次会话只试一次；关闭开关则保持无歌词状态（用户仍可手动搜）。
      //    入场时艺术家缺失的话，标签回退此刻可能已解析完成——补一次真实
      //    艺术家（不用 _lyricSearchMeta 重算：其内部走 context，跨 await 不安全）。
      var effectiveMeta = searchMeta;
      if (searchMeta.artist.isEmpty) {
        final cachedArtist = _artistTagCache[audioPath];
        if (cachedArtist != null && cachedArtist.isNotEmpty) {
          effectiveMeta = (title: searchMeta.title, artist: cachedArtist);
        }
      }
      final canAutoDownload =
          PreferencesService.getAutoDownloadLyrics() &&
          audioPath.startsWith('/') &&
          effectiveMeta.title.isNotEmpty &&
          _autoLyricTried.add(audioPath);

      if (canAutoDownload) {
        debugPrint(
          '[LyricSearch] 本地无歌词，自动在线搜索: ${effectiveMeta.title} - ${effectiveMeta.artist}',
        );
        // 时长来源：优先媒体库元数据（入场即有，不依赖播放器加载完成），
        // 回退播放器已加载的时长；都拿不到传 null（评分中性 + 跳过内容校验）。
        final songDurMs = _currentSong?.duration ?? 0;
        final autoSongDuration = songDurMs > 0
            ? Duration(milliseconds: songDurMs)
            : (duration != Duration.zero ? duration : null);
        final auto = await LyricSearchService.searchAndDownload(
          title: effectiveMeta.title,
          artist: effectiveMeta.artist,
          audioPath: audioPath,
          songDuration: autoSongDuration,
        );
        if (auto != null && mounted && generation == _lyricsLoadGeneration) {
          final sanitized = _sanitizeLyrics(auto.lyrics);
          setState(() {
            _lyrics = sanitized;
            _isLoadingLyrics = false;
          });
          if (_desktopLyricEnabled) {
            DesktopLyricController.instance.setLyrics(sanitized);
          }
          _showAutoLyricToast();
          return;
        }
      } else {
        debugPrint('[LyricSearch] 本地未找到歌词，跳过自动在线搜索: $title - $artist');
      }

      if (mounted && generation == _lyricsLoadGeneration) {
        setState(() {
          _lyrics = null;
          _isLoadingLyrics = false;
        });
        if (_desktopLyricEnabled) {
          DesktopLyricController.instance.setLyrics(null);
        }
      }
    });
  }

  /// 自动下载到歌词时给一句轻提示，否则用户不知道歌词是哪来的。
  void _showAutoLyricToast() {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          L10n.of(context).ui_lyrics_auto_downloaded,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: Colors.deepPurpleAccent,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  /// 手动选择歌词文件：远程音频额外提供同目录远程歌词列表。
  Future<void> _selectLyricFile() async {
    if (_currentPath.startsWith('remote://')) {
      await _showRemoteLyricPicker();
      return;
    }
    await _selectLocalLyricFile();
  }

  /// 远程音频的「导入歌词」面板：列出远程同目录的 .lrc/.lrcx 供选择，
  /// 另提供「导入本地歌词」入口沿用原有本地选择器。
  Future<void> _showRemoteLyricPicker() async {
    final siblings = await RemoteMediaTextService.listSiblingFiles(
      _currentPath,
      extensions: const {'.lrc', '.lrcx'},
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
                    const Icon(Icons.subtitles_rounded, color: Colors.deepPurpleAccent),
                    const SizedBox(width: 10),
                    Text(
                      l10n.ui_lyrics_menu,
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
                  l10n.ui_select_lyrics_file,
                  style: const TextStyle(color: Colors.white),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _selectLocalLyricFile();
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
                    l10n.ui_no_lyrics_found,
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
                          color: Colors.deepPurpleAccent,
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
                              await RemoteMediaTextService.downloadToCache(
                                s.remoteUri,
                                expectedSize: s.size > 0 ? s.size : null,
                              );
                          final lyrics = local == null
                              ? null
                              : LyricParser.loadFromFile(local);
                          if (!mounted) return;
                          if (lyrics != null) {
                            await PreferencesService.saveLyricMapping(
                              _currentPath,
                              s.remoteUri,
                            );
                            setState(() {
                              _lyrics = lyrics;
                              _lyricsDisplayMode = 2;
                            });
                            PreferencesService.saveLyricsDisplayMode(2);
                            if (_desktopLyricEnabled) {
                              DesktopLyricController.instance.setLyrics(lyrics);
                            }
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  L10n.of(context).ui_lyrics_loaded,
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
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  L10n.of(context).ui_lyrics_load_failed,
                                  style: const TextStyle(color: Colors.white),
                                ),
                                backgroundColor: Colors.redAccent,
                                behavior: SnackBarBehavior.floating,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            );
                          }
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

  /// 手动选择本地歌词文件
  Future<void> _selectLocalLyricFile() async {
    try {
      final fileManager = context.read<FileManagerProvider>();
      final rootPath = fileManager.rootPath;
      final pickedPaths = await InternalFilePickerScreen.show(
        context,
        rootPath: rootPath,
      );
      if (pickedPaths == null || pickedPaths.isEmpty) return;

      final lrcPath = pickedPaths.first;
      final lyrics = LyricParser.loadFromFile(lrcPath);
      if (lyrics != null && mounted) {
        // 保存映射关系，以便切歌再切回来时自动加载
        await PreferencesService.saveLyricMapping(_currentPath, lrcPath);
        setState(() {
          _lyrics = lyrics;
          _lyricsDisplayMode = 2;
        });
        // 用户手动指定了歌词文件：切到半屏展示，并记住该模式。
        PreferencesService.saveLyricsDisplayMode(2);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              L10n.of(context).ui_lyrics_loaded,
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
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              L10n.of(context).ui_lyrics_load_failed,
              style: const TextStyle(color: Colors.white),
            ),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    } catch (e) {
      debugPrint('[ZenFile] 选择歌词文件失败: $e');
    }
  }

  /// 「歌名 + 分隔符 + 歌手」这类命名里用于切分的分隔符（按优先级排列）。
  ///
  /// 带空格的破折号优先（"歌名 - 歌手" 是最常见写法），其次各种破折号变体，
  /// 最后是下划线 / 竖线 —— 用户约定：**歌名后面只要出现符号，后面一律视作
  /// 歌手名**。每种分隔符取**最后一次**出现（"歌名 - 歌手 - 专辑" 也能正确）。
  static const List<String> _kTitleArtistSeparators = <String>[
    ' - ',
    ' – ',
    ' — ',
    ' -',
    '- ',
    '-',
    '–',
    '—',
    '−',
    '－',
    '‐',
    '_',
    '丨',
    '｜',
    '|',
  ];

  /// 音质/格式标签：出现在分隔符后面时**不是**歌手名（"歌名_320k" 之类），
  /// 命中则不切分，避免把 "320k" 当歌手填进搜索框。
  static const Set<String> _kNotArtistTokens = <String>{
    'mp3',
    'flac',
    'wav',
    'ape',
    'aac',
    'm4a',
    'ogg',
    'opus',
    'wma',
    'dsd',
    '320k',
    '192k',
    '128k',
    '256k',
    'hq',
    'sq',
    '无损',
    '标准',
    '高品质',
  };

  /// 从完整文件名（或标题）中智能分离歌曲名和歌手名，返回 null 表示无法分离。
  List<String>? _trySplitTitleAndArtist(String raw) {
    if (raw.isEmpty) return null;
    for (final sep in _kTitleArtistSeparators) {
      final idx = raw.lastIndexOf(sep);
      if (idx <= 0 || idx >= raw.length - sep.length) continue;
      final title = raw.substring(0, idx).trim();
      final artist = raw.substring(idx + sep.length).trim();
      // 去除文件名中常见的后缀/标签
      final cleanArtist = artist
          .replaceAll(RegExp(r'\s*[（(][^)）]*[)）]\s*$'), '')
          .replaceAll(RegExp(r'\s*\[[^\]]*\]\s*$'), '')
          .trim();
      if (title.isEmpty || cleanArtist.length <= 1) continue;
      // 纯数字（"歌名_01" 的曲目号）与音质标签都不是歌手
      if (RegExp(r'^\d+$').hasMatch(cleanArtist)) continue;
      if (_kNotArtistTokens.contains(cleanArtist.toLowerCase())) continue;
      return [title, cleanArtist];
    }
    return null;
  }

  /// 本地音频的文件名（不含扩展名）；远程路径（非 '/' 开头）返回 null。
  String? get _localBaseName {
    final path = _currentPath;
    if (!path.startsWith('/')) return null;
    return p.basenameWithoutExtension(path);
  }

  /// 在线歌词搜索用的「歌名 / 歌手」。
  ///
  /// 规则：
  ///  · 音频自带艺术家信息 ⇒ 歌手框用它（不再填「未知艺术家」这类占位文案）；
  ///  · 没有艺术家信息 ⇒ 歌手框**留空**，改用文件名里拆出来的歌手
  ///    （"歌名-歌手" / "歌名 - 歌手"）；拆不出来就真的留空，让用户自己填；
  ///  · 标题里带分隔符时，**歌名框只留前半段**（否则会把整串「歌名-歌手」
  ///    当成歌名去搜，基本搜不到）。
  ({String title, String artist}) _lyricSearchMeta() {
    var rawArtist = _currentArtist.trim();
    // 从类别页进来时 artist 可能已被替换成界面占位文案，这里一并识别为「无」。
    final unknownLabel = L10n.of(context).msg5e32276d;
    // MediaStore 缺失艺术家时，若标签回退已解析出真实艺术家则优先使用，
    // 在线歌词搜索命中率更高。
    if (FileUtils.isUnknownArtist(rawArtist) || rawArtist == unknownLabel) {
      final fallback = _tagArtistFallback;
      if (fallback != null) rawArtist = fallback;
    }
    final artistKnown =
        !FileUtils.isUnknownArtist(rawArtist) && rawArtist != unknownLabel;

    var title = _currentTitle.trim();
    // MediaStore 标题偶尔带扩展名，去掉再参与拆分。
    title = title
        .replaceAll(
          RegExp(
            r'\.(mp3|flac|wav|m4a|aac|ogg|opus|ape|wma)$',
            caseSensitive: false,
          ),
          '',
        )
        .trim();

    final fromTitle = _trySplitTitleAndArtist(title);
    final base = _localBaseName;
    final fromName = base == null ? null : _trySplitTitleAndArtist(base);

    return (
      title: fromTitle != null ? fromTitle[0] : title,
      artist: artistKnown ? rawArtist : (fromTitle?[1] ?? fromName?[1] ?? ''),
    );
  }

  /// 弹出在线歌词搜索对话框：先搜索，列出候选结果，由用户手动选择，
  /// 避免同名不同歌手时自动匹配错误。
  /// 在线搜索歌词：底部弹窗（对齐「在线搜索歌曲」样式）。
  ///
  /// 搜索框、音源与结果同屏显示，打开即按当前曲目自动搜索；
  /// 下载成功后弹窗以 true 关闭，本方法随后 reload 歌词。
  Future<void> _showLyricSearchDialog() async {
    // 歌名 / 歌手统一由 [_lyricSearchMeta] 决定：有艺术家元数据就用它，
    // 没有则按文件名「歌名-歌手」拆分；两者都没有时歌手框留空。
    final meta = _lyricSearchMeta();
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      // 内容含搜索结果列表，禁用拖拽避免列表滚动与下拉收缩手势冲突。
      enableDrag: false,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SizedBox(
        height: MediaQuery.of(context).size.height * 0.85,
        child: LyricSearchSheet(
          initialTitle: meta.title,
          initialArtist: meta.artist,
          audioPath: _currentPath,
        ),
      ),
    );

    // 返回 true 表示下载成功，reload lyrics
    if (!mounted || result != true) return;
    _loadLyrics();
  }

  /// 歌词显示模式菜单（歌词按钮点击后向上弹出）：
  /// 显示模式（关闭 / 单行 / 半屏 / 全屏）与动画风格均为下拉框，收起态只显示
  /// 当前选中项；下方提供「在线搜索歌词」「本地导入歌词」入口（与歌词设置页同源）。
  void _showLyricModeMenu() {
    final l10n = L10n.of(context);
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      // 动画风格下拉框展开时最高 380dp ⇒ 放开默认高度限制 + 内部滚动兜底
      // （小屏 / 横屏）。
      isScrollControlled: true,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        final isDark = theme.brightness == Brightness.dark;
        final surface = isDark
            ? const Color(0xFF1E1E2E)
            : theme.colorScheme.surface;
        final titleColor = isDark ? Colors.white : theme.colorScheme.onSurface;
        const accent = Colors.deepPurpleAccent;
        const modeValues = [0, 1, 2, 3];

        IconData modeIcon(int mode) => switch (mode) {
          0 => Icons.block_flipped,
          1 => Icons.short_text_rounded,
          2 => Icons.view_agenda_outlined,
          _ => Icons.fullscreen_rounded,
        };
        String modeLabel(int mode) => switch (mode) {
          0 => l10n.lyric_mode_off,
          1 => l10n.lyric_mode_single,
          2 => l10n.lyric_mode_half,
          _ => l10n.lyric_mode_full,
        };

        Widget divider() => Container(
          height: 1,
          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          color: titleColor.withValues(alpha: 0.08),
        );

        Widget action({
          required IconData icon,
          required String title,
          required VoidCallback onTap,
        }) {
          return ListTile(
            leading: Icon(icon, color: titleColor.withValues(alpha: 0.75)),
            title: Text(
              title,
              style: TextStyle(color: titleColor, fontWeight: FontWeight.w600),
            ),
            trailing: Icon(
              Icons.chevron_right_rounded,
              color: titleColor.withValues(alpha: 0.5),
            ),
            onTap: onTap,
          );
        }

        // 用 StatefulBuilder 承载「下拉框选中即生效」的局部刷新：弹窗保持
        // 打开，收起态立刻显示新风格、说明文字同步更新。
        Widget buildSheet(StateSetter setSheet) => SafeArea(
          child: Container(
            decoration: BoxDecoration(
              color: surface,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                    child: Row(
                      children: [
                        const Icon(
                          Broken.document,
                          color: accent,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          l10n.lyric_display,
                          style: TextStyle(
                            color: titleColor,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // ── 显示模式：下拉框（与下方动画风格同一套观感） ──────────
                  // 用 PopupMenuButton 而非 DropdownButton：沉浸态下再次选
                  // 「全屏显示」= 退出沉浸，DropdownButton 选同值不会回调。
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                    child: PopupMenuButton<int>(
                      color: isDark ? const Color(0xFF2A2A3E) : surface,
                      surfaceTintColor: Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      padding: EdgeInsets.zero,
                      onSelected: (mode) =>
                          _setLyricDisplayMode(ctx, mode),
                      itemBuilder: (_) => [
                        for (final mode in modeValues)
                          PopupMenuItem<int>(
                            value: mode,
                            child: Row(
                              children: [
                                Icon(
                                  modeIcon(mode),
                                  size: 18,
                                  color: _lyricsDisplayMode == mode
                                      ? accent
                                      : titleColor.withValues(alpha: 0.6),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    modeLabel(mode),
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      color: _lyricsDisplayMode == mode
                                          ? accent
                                          : titleColor,
                                      fontWeight: _lyricsDisplayMode == mode
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                    ),
                                  ),
                                ),
                                if (_lyricsDisplayMode == mode)
                                  const Icon(
                                    Icons.check_rounded,
                                    size: 18,
                                    color: accent,
                                  ),
                              ],
                            ),
                          ),
                      ],
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 11,
                        ),
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF2A2A3E)
                              : const Color(0x14000000),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              modeIcon(_lyricsDisplayMode),
                              size: 18,
                              color: accent,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                modeLabel(_lyricsDisplayMode),
                                style: TextStyle(
                                  fontSize: 13.5,
                                  color: titleColor,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 20,
                              color: titleColor.withValues(alpha: 0.7),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  divider(),
                  // ── 动画风格：下拉框（收起态只显示当前选中的风格） ────────
                  // 与「音效与均衡器」页同一套观感。11 种风格平铺在任何手机上都
                  // 会溢出（新增的 5 种被挤到屏幕外、根本点不到），下拉框固定
                  // 只占一行，选中后自动收起并同步下方说明文字。
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.animation_rounded,
                          color: accent,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          l10n.lyric_animation_style,
                          style: TextStyle(
                            color: titleColor.withValues(alpha: 0.75),
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                    child: LyricStyleDropdown(
                      value: _lyricStyle,
                      isDark: isDark,
                      foreground: titleColor,
                      onChanged: (style) =>
                          _applyLyricStyleInline(style, setSheet),
                    ),
                  ),
                  divider(),
                  // ── 在线搜索歌词 / 本地导入歌词：与歌词设置页同源入口 ────
                  action(
                    icon: Icons.search_rounded,
                    title: l10n.ui_search_lyrics_online,
                    onTap: () {
                      Navigator.pop(ctx);
                      _showLyricSearchDialog();
                    },
                  ),
                  action(
                    icon: Icons.folder_open_rounded,
                    title: l10n.ui_select_lyrics_file,
                    onTap: () {
                      Navigator.pop(ctx);
                      _selectLyricFile();
                    },
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        );

        return StatefulBuilder(
          builder: (ctx, setSheet) => buildSheet(setSheet),
        );
      },
    );
  }

  /// 应用选中的歌词显示模式（0=关闭 / 1=单行 / 2=半屏 / 3=全屏）。
  /// 0~2 持久化，下次进入播放页恢复；3 为**本页内的沉浸态**、不落盘——
  /// 选中即收起播放控制与波形，退出沉浸后回落到之前持久化的模式。
  ///
  /// 沉浸态下再次选「全屏」= 退出沉浸（与「点击空白处唤出 UI 后再选一次」
  /// 是同一个动作），不必先记住之前是哪个模式。
  void _setLyricDisplayMode(BuildContext ctx, int mode) {
    Navigator.pop(ctx);
    if (mode == 3) {
      if (_immersive) {
        _exitImmersive();
        return;
      }
      setState(() {
        _lyricsDisplayMode = 3;
        _immersive = true;
        // 先进来时让 UI 露一下脸（2s 后自动收起），用户才知道「点空白能唤出」。
        _immersiveChromeVisible = true;
      });
      _armImmersiveChromeHideTimer();
      return;
    }
    // 选 0/1/2 时若正沉浸，一并退出沉浸（否则歌词被 UI 藏住看不出效果）。
    if (_immersive) _exitImmersive();
    setState(() => _lyricsDisplayMode = mode);
    PreferencesService.saveLyricsDisplayMode(mode);
  }

  // ─── 沉浸式全屏（显示模式 3，本页内生效，不推独立路由） ────────────────

  /// 进入沉浸态：收起播放控制 / 波形 / 顶栏 / 底部按钮，只留歌词与背景。
  void _enterImmersive() {
    if (_immersive) return;
    setState(() {
      _lyricsDisplayMode = 3;
      _immersive = true;
      _immersiveChromeVisible = true;
    });
    _armImmersiveChromeHideTimer();
  }

  /// 退出沉浸态：UI 全部恢复，显示模式回落到用户之前持久化的 0/1/2。
  void _exitImmersive() {
    _immersiveChromeTimer?.cancel();
    _immersiveChromeTimer = null;
    setState(() {
      _immersive = false;
      _immersiveChromeVisible = false;
      _lyricsDisplayMode = PreferencesService.getLyricsDisplayMode().clamp(
        0,
        2,
      );
    });
  }

  /// 沉浸态下点击空白处：显示则立即收起，隐藏则显示并重新计时 2 秒。
  void _toggleImmersiveChrome() {
    if (!_immersive) return;
    if (_immersiveChromeVisible) {
      _immersiveChromeTimer?.cancel();
      setState(() => _immersiveChromeVisible = false);
      return;
    }
    setState(() => _immersiveChromeVisible = true);
    _armImmersiveChromeHideTimer();
  }

  /// 2 秒无操作自动收起沉浸态 UI。
  ///
  /// - [delay] 默认 2 秒（点空白处唤出 UI 的基准）；用户操作控件时按 1 秒
  ///   重新计时，见 [_noteImmersiveInteraction]。
  /// - 底部弹窗 / 对话框 / 子页面是压在播放页之上的独立路由：开着的时候
  ///   本页路由不是 current，此时不收起、隔 500ms 复检，等它关掉再收
  ///   （否则用户在弹窗里挑歌，UI 在背后被抢收，关掉弹窗会莫名消失）。
  void _armImmersiveChromeHideTimer([
    Duration delay = const Duration(seconds: 2),
  ]) {
    _immersiveChromeTimer?.cancel();
    _immersiveChromeTimer = Timer(delay, () {
      if (!mounted || !_immersive) return;
      if (ModalRoute.of(context)?.isCurrent == false) {
        _armImmersiveChromeHideTimer(const Duration(milliseconds: 500));
        return;
      }
      setState(() => _immersiveChromeVisible = false);
    });
  }

  /// 沉浸态 UI 可见期间用户操作了控件（上一首/下一首/播放暂停/拖进度等）：
  /// 把自动收起推迟到 1 秒后。
  ///
  /// 点空白处唤出 UI 的基准是 2 秒，但「点控件」说明用户还在用这套 UI——
  /// 刚点完上一首就把 UI 抢收，切歌结果都看不全，所以按 1 秒重新计时。
  void _noteImmersiveInteraction() {
    if (!_immersive || !_immersiveChromeVisible) return;
    _armImmersiveChromeHideTimer(const Duration(seconds: 1));
  }

  /// 从下拉框选择动画风格：**不关闭弹窗**，按「当前显示模式」应用——
  /// 单行 / 半屏 / 全屏各自生效，不再强制拉全屏。当前为关闭时回落到
  /// 半屏，让所选风格立即可见。
  ///
  /// [setSheet] 只用于刷新弹窗内那一份 [_lyricStyle]：下拉框收起态与说明
  /// 文字都读它。留窗的用意是让用户能连续比较几种风格（风格是即时生效
  /// 的视觉偏好），点空白处即可关闭。
  void _applyLyricStyleInline(LyricAnimationStyle style, StateSetter setSheet) {
    final int base = _lyricsDisplayMode == 0 ? 2 : _lyricsDisplayMode;
    setState(() {
      _lyricStyle = style;
      _lyricsDisplayMode = base;
    });
    // 弹窗是独立的 StatefulBuilder 子树，页面 setState 刷不到它 ⇒ 必须
    // 显式刷新一次，否则下拉框收起态仍显示旧风格、说明文字也不更新。
    setSheet(() {});
    PreferencesService.saveLyricAnimationStyleName(style.name);
    // base 理论上只可能是 1/2（3 时全屏路由已遮挡本页菜单）；防御性 clamp，
    // 避免把瞬时态 3 写进持久化（读取端会被裁成 0）。
    PreferencesService.saveLyricsDisplayMode(base.clamp(0, 2));
  }

  // ─── 桌面歌词悬浮窗 ────────────────────────────────────────────────────

  /// 获取桌面歌词颜色（ARGB int 格式，用于原生层渲染）
  /// 返回 [highlightColor, normalColor]。
  ///
  /// ⚠️ 配色口径与屏幕歌词一致，**不跟随主题色**：已唱部分用「当前播放」
  /// 色，未唱部分用「未播放」色（压到 65% 不透明度，保留层次）。
  /// 早前取 `colorScheme.primary`，换主题就把桌面歌词染成主题色，与用户在
  /// 歌词设置里选的配色完全脱节。
  List<int> _getDesktopLyricColors() {
    final current =
        PreferencesService.getLyricColorCurrent() ?? kLyricColorCurrentDefault;
    final unplayed =
        PreferencesService.getLyricColorUnplayed() ??
        kLyricColorUnplayedDefault;
    return [current.toARGB32(), unplayed.withValues(alpha: 0.65).toARGB32()];
  }

  /// 若用户上次开启了桌面歌词，恢复显示（带权限校验）
  void _showDesktopLyricIfEnabled() async {
    if (!_desktopLyricEnabled) return;
    final granted = await DesktopLyricService.instance.checkPermission();
    if (!granted) {
      // 权限已被撤销，关闭本地开关
      setState(() => _desktopLyricEnabled = false);
      await PreferencesService.saveDesktopLyricEnabled(false);
      return;
    }
    if (!mounted) return;
    final colors = _getDesktopLyricColors();
    DesktopLyricController.instance.setColors(
      highlightColor: colors[0],
      normalColor: colors[1],
    );
    DesktopLyricController.instance.setLyrics(_lyrics);
    DesktopLyricController.instance.start(player);
    // issue #110：进入播放页即挂起悬浮窗（开关仍开着，退出/退后台自动恢复）
    DesktopLyricController.instance.suspendDisplay();
  }

  /// 切换桌面歌词悬浮窗开关
  Future<void> _toggleDesktopLyric() async {
    if (_desktopLyricEnabled) {
      DesktopLyricController.instance.stop();
      await DesktopLyricService.instance.hide();
      setState(() => _desktopLyricEnabled = false);
      await PreferencesService.saveDesktopLyricEnabled(false);
      return;
    }
    // 开启：先检查权限
    final granted = await DesktopLyricService.instance.checkPermission();
    if (!granted) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(L10n.of(context).msg_overlay_permission_required),
          duration: const Duration(seconds: 3),
        ),
      );
      // 标记等待权限授予；用户从系统设置返回后会复检并自动开启
      _desktopLyricPendingPermission = true;
      await DesktopLyricService.instance.requestPermission();
      return;
    }
    await _enableDesktopLyric();
  }

  /// 实际开启桌面歌词悬浮窗（权限已授予的前提下调用）
  Future<void> _enableDesktopLyric() async {
    final colors = _getDesktopLyricColors();
    DesktopLyricController.instance.setColors(
      highlightColor: colors[0],
      normalColor: colors[1],
    );
    DesktopLyricController.instance.setLyrics(_lyrics);
    DesktopLyricController.instance.start(player);
    // 用户在播放页内开启：保持挂起，退出播放页 / 退后台后才显示悬浮窗
    DesktopLyricController.instance.suspendDisplay();
    setState(() => _desktopLyricEnabled = true);
    await PreferencesService.saveDesktopLyricEnabled(true);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // issue #110：播放页退到后台（切 App / 锁屏）时恢复桌面歌词悬浮窗——
    // 播放页已不可见，悬浮窗与内联歌词不再重复。仅在用户开关开着且处于
    // 挂起态时生效（Controller 内部判断），不影响主动关闭的用户。
    //
    // issue #129：不要包含 AppLifecycleState.inactive —— 下拉通知栏/控制中心
    // 拖动进度条时 Android 会触发 inactive（此时播放页依然可见），若据此恢复
    // 悬浮窗，桌面歌词会与播放页内联歌词同时出现、突然弹出。只在真正退到后台
    // （paused / detached）时恢复。
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      DesktopLyricController.instance.resumeDisplay();
      return;
    }
    if (state != AppLifecycleState.resumed) return;

    // 回到前台：播放页重新可见，桌面歌词再次挂起（开关仍保持）
    if (_desktopLyricEnabled) {
      DesktopLyricController.instance.suspendDisplay();
    }

    // 从通知栏点击返回前台：同步 UI 与后台播放器的状态
    // （通知栏切歌/暂停后，handler 的 player 状态可能与 UI 显示不一致）
    // ⚠️ `player` 是 late 非空字段，`!= null` 恒真（未初始化时访问是抛
    // LateInitializationError 而不是返回 null），所以这里不再做空判断。
    if (_isBackgroundMode) {
      setState(() {
        isPlaying = player.state.playing;
        position = player.state.position;
        duration = player.state.duration;
      });
      _updateBackgroundItem();
    }

    // 后台播放：用户从系统设置返回，复检通知权限；若已授予则自动开启
    if (_backgroundPlayPendingPermission) {
      _backgroundPlayPendingPermission = false;
      _resumeBackgroundPlayPermissionCheck();
    }

    // 桌面歌词：权限复检或状态同步
    if (_desktopLyricPendingPermission) {
      _desktopLyricPendingPermission = false;
      _resumeDesktopLyricPermissionCheck();
    } else {
      // 同步开关状态与原生层实际显示状态，避免状态不一致
      _syncDesktopLyricState();
    }
  }

  Future<void> _resumeBackgroundPlayPermissionCheck() async {
    bool granted = false;
    try {
      final status = await Permission.notification.status;
      granted = status.isGranted;
    } catch (e) {
      granted = false;
    }
    if (!granted) return;
    if (!mounted) return;
    await _enableBackgroundMode();
  }

  Future<void> _resumeDesktopLyricPermissionCheck() async {
    final granted = await DesktopLyricService.instance.checkPermission();
    if (!granted) return;
    if (!mounted) return;
    await _enableDesktopLyric();
  }

  /// 同步本地开关状态与原生层悬浮窗实际显示状态
  ///
  /// 关键修复：当本地开关为 ON 但原生层悬浮窗被系统回收（isShowing=false）时，
  /// 自动重新创建悬浮窗并推送当前歌词，避免「开启后无故消失」。
  Future<void> _syncDesktopLyricState() async {
    if (!mounted) return;
    // issue #110：播放页可见且开关开着时悬浮窗是「主动挂起」的（isShowing=false
    // 属预期），不能当成「被系统回收」而重新拉起，否则桌面歌词又和内联歌词重叠。
    // 挂起态由 Controller 统一维护，这里直接跳过同步。
    if (_desktopLyricEnabled &&
        DesktopLyricController.instance.isRunning &&
        DesktopLyricController.instance.isSuspended) {
      return;
    }
    final actuallyShowing = await DesktopLyricService.instance.isShowing();
    if (!mounted) return;
    if (_desktopLyricEnabled && !actuallyShowing) {
      // 开关为 ON 但悬浮窗被系统回收 → 自动恢复
      await _enableDesktopLyric();
    } else if (!_desktopLyricEnabled && actuallyShowing) {
      // 开关为 OFF 但悬浮窗仍在显示 → 主动关闭
      await DesktopLyricService.instance.hide();
    }
  }

  /// 同步当前歌词行到悬浮窗（由 DesktopLyricController 独立管理更新，此处仅做状态同步）
  void _updateDesktopLyric() {
    // 桌面歌词更新已由 DesktopLyricController 独立管理
    // 此方法保留用于向后兼容，未来可移除
  }

  /// 获取当前应显示的歌词行
  LyricLine? _getCurrentLyricLine() {
    if (_lyrics == null || _lyrics!.isEmpty) return null;
    final index = LyricParser.findCurrentLineIndex(_lyrics!, _lyricPosition);
    if (index < 0 || index >= _lyrics!.length) return null;
    return _lyrics![index];
  }

  /// 构建单行歌词显示（支持逐字高亮）
  Widget _buildSingleLineLyrics(Color accent, ThemeData theme, bool isDark) {
    if (_lyricsDisplayMode != 1) return const SizedBox.shrink();
    final line = _getCurrentLyricLine();
    return GestureDetector(
      onTap: _showLyricsPanel,
      child: SizedBox(
        width: double.infinity,
        height: 44,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          // 单行歌词的 PV/ECHO 唱字特效要向上穿越封面卡片显示：默认
          // layoutBuilder 的 Stack 与 SizeTransition 自带裁剪都会把溢出
          // 特效裁掉——这里自定义不裁剪的 Stack，过渡改为淡入 + 轻微
          // 上移（Transform 不裁剪，观感与原来的尺寸过渡接近）。
          layoutBuilder: (currentChild, previousChildren) => Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: <Widget>[...previousChildren, ?currentChild],
          ),
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: Transform.translate(
              offset: Offset(0, 8 * (1 - animation.value)),
              child: child,
            ),
          ),
          child: line != null
              ? SizedBox(
                  key: ValueKey<String>(line.text),
                  width: double.infinity,
                  height: 44,
                  child: Center(
                    child: SingleLineLyricSweep(
                      lyrics: _lyrics!,
                      position: _lyricPosition,
                      accentColor: accent,
                      style: _lyricStyle,
                      isPlaying: isPlaying,
                    ),
                  ),
                )
              : _isLoadingLyrics
              ? SizedBox(
                  key: const ValueKey('loading'),
                  width: double.infinity,
                  child: Center(
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: accent,
                      ),
                    ),
                  ),
                )
              : SizedBox(
                  key: const ValueKey('empty'),
                  width: double.infinity,
                  child: Text(
                    _lyricsWerePlaceholder
                        ? L10n.of(context).ui_instrumental_track_hint
                        : L10n.of(context).ui_no_lyrics_found,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color:
                          (isDark ? Colors.white : theme.colorScheme.onSurface)
                              .withValues(alpha: 0.35),
                    ),
                  ),
                ),
        ),
      ),
    );
  }

  /// 构建 artwork 或完整内联歌词视图
  ///
  /// [artworkMaxSize] 仅在「显示封面」（模式 0/1）时生效：把父级视口扣除
  /// 歌词槽、标题行后的可用高度传给封面，避免滚动视图的无界高度约束让封面
  /// 恒按宽度取 360dp 而向下溢出、压住歌手名/音质徽标（#110 2026-12-17）。
  Widget _buildArtworkOrLyrics(
    Color accent,
    ThemeData theme,
    bool isDark, {
    double? artworkMaxSize,
    bool fillArtworkWidth = false,
  }) {
    if (_lyricsDisplayMode == 2 || _lyricsDisplayMode == 3) {
      // 沉浸态（模式 3）：歌词铺满整块区域，不带卡片底色与高度上限——
      // 半屏那一套是「嵌在播放页里的一格」，沉浸态要的是只有歌词和背景。
      final immersive = _lyricsDisplayMode == 3;
      final lyricsChild = _isLoadingLyrics
          ? const Center(child: CircularProgressIndicator())
          : (_lyrics != null && _lyrics!.isNotEmpty
                ? LyricsViewWidget(
                    lyrics: _lyrics!,
                    position: _lyricPosition,
                    accentColor: accent,
                    style: _lyricStyle,
                    isPlaying: isPlaying,
                    onSeek: (d) => player.seek(d),
                  )
                : _buildInlineNoLyrics(theme, isDark, accent));
      final Widget lyricView;
      if (immersive) {
        // 沉浸态：点击空白处唤出/收起 UI（歌词行自身的点击跳转由
        // LyricsViewWidget 内部处理，不会与外层手势冲突）。
        //
        // ⚠️ 这里**不能**再包 SizedBox.expand：调用方在沉浸态是直接把本 widget
        // 挂到 Expanded 下（见 _buildNormalScreenLayout），高度已经有限；而半屏
        // 那条路是 SingleChildScrollView 里无界高度的 Column，强制 expand 会撞
        // 「unbounded height」。
        lyricView = GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: _toggleImmersiveChrome,
          child: lyricsChild,
        );
      } else {
        lyricView = GestureDetector(
          onDoubleTap: _showLyricsPanel,
          onLongPress: _showEqualizerSheet,
          child: Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.35,
            ),
            decoration: BoxDecoration(
              color: (isDark ? Colors.white : Colors.black).withValues(
                alpha: 0.03,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: lyricsChild,
          ),
        );
      }
      // 左右滑动调整歌词偏移只包住歌词显示区（上半区），与下半区波形进度条
      // 隔离，避免调偏移时误触 seek；歌词行点击跳转与纵向滚动不受影响。
      return LyricOffsetSwipeArea(
        songPath: _currentPath,
        offsetMs: _lyricOffsetMs,
        onDragStart: _noteLyricOffsetSwipeStart,
        onPreview: _previewLyricOffset,
        onCommit: _commitLyricOffsetFromSwipe,
        onReset: _resetLyricOffsetFromSwipe,
        child: lyricView,
      );
    }

    // 显示封面（模式 0 / 1）
    return Stack(
      alignment: Alignment.center,
      children: [
        AudioArtworkWidget(
          audioId: _currentId,
          audioPath: _currentPath,
          accentColor: accent,
          isPlaying: isPlaying,
          onDoubleTap: _showLyricsPanel,
          onLongPress: _showEqualizerSheet,
          maxSize: artworkMaxSize,
          fillWidth: fillArtworkWidth,
        ),
        if ((isBuffering || _isWaitingForCache) && widget.isRemote)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.black54,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  L10n.of(context).ui_caching,
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                ),
              ],
            ),
          ),
      ],
    );
  }

  /// 内联模式下的"无歌词"提示
  Widget _buildInlineNoLyrics(ThemeData theme, bool isDark, Color accent) {
    // LayoutBuilder + 滚动兜底：半屏模式下本视图被外层 Container 的
    // maxHeight（屏幕 35%）约束，内容一旦超高（提示文案较多 / 大字号时），
    // Column 会溢出容器边界——溢出部分虽然可见但不可命中，下方两个按钮
    // 就会「看得见点不动」。改为「放得下就居中、放不下就内部滚动」，
    // 按钮永远可点。
    return LayoutBuilder(
      builder: (context, viewport) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: viewport.maxHeight),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Broken.document,
                  size: 48,
                  color:
                      (isDark ? Colors.white : theme.colorScheme.onSurface)
                          .withValues(alpha: 0.2),
                ),
                const SizedBox(height: 12),
                Text(
                  _lyricsWerePlaceholder
                      ? L10n.of(context).ui_instrumental_track_hint
                      : L10n.of(context).ui_no_lyrics_found,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color:
                        (isDark ? Colors.white : theme.colorScheme.onSurface)
                            .withValues(alpha: 0.5),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  L10n.of(context).ui_lyrics_auto_load_hint,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.5,
                    color:
                        (isDark ? Colors.white : theme.colorScheme.onSurface)
                            .withValues(alpha: 0.35),
                  ),
                ),
                const SizedBox(height: 16),
                TextButton.icon(
                  onPressed: _showLyricSearchDialog,
                  icon: const Icon(Icons.search_rounded, size: 18),
                  label: Text(
                    L10n.of(context).ui_search_lyrics_online,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor: accent,
                    backgroundColor: accent.withValues(alpha: 0.1),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextButton.icon(
                  onPressed: _selectLyricFile,
                  icon: const Icon(Icons.folder_open_rounded, size: 18),
                  label: Text(
                    L10n.of(context).ui_select_lyrics_file,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor: accent,
                    backgroundColor: accent.withValues(alpha: 0.1),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// current lyric animation style localized name (more-menu subtitle).
  String _lyricStyleLabel() {
    final l10n = L10n.of(context);
    switch (_lyricStyle) {
      case LyricAnimationStyle.classic:
        return l10n.lyric_style_classic;
      case LyricAnimationStyle.typewriter:
        return l10n.lyric_style_typewriter;
      case LyricAnimationStyle.meteor:
        return l10n.lyric_style_meteor;
      case LyricAnimationStyle.pv:
        return l10n.lyric_style_pv;
      case LyricAnimationStyle.echo:
        return l10n.lyric_style_echo;
      case LyricAnimationStyle.drop:
        return l10n.lyric_style_drop;
      case LyricAnimationStyle.burst:
        return l10n.lyric_style_burst;
      case LyricAnimationStyle.cube:
        return l10n.lyric_style_cube;
      case LyricAnimationStyle.punch:
        return l10n.lyric_style_punch;
      case LyricAnimationStyle.wave:
        return l10n.lyric_style_wave;
      case LyricAnimationStyle.mixed:
        return l10n.lyric_style_mixed;
    }
  }

  /// 歌词偏移弹窗的实时预览：只改内存（不落盘），单行/内联/全屏歌词
  /// 立即按新偏移渲染；取消时弹窗会以原值回调恢复。
  void _previewLyricOffset(int ms) {
    DesktopLyricController.instance.setOffsetMs(ms);
    if (!mounted || ms == _lyricOffsetMs) return;
    setState(() => _lyricOffsetMs = ms);
  }

  /// 打开歌词设置页（桌面歌词 / 歌词优先级 / 歌词颜色 / 歌词偏移 / 在线搜索 / 本地导入）。
  void _showLyricSettingsPage() {
    final priorityBefore = PreferencesService.getLyricPriority();
    Navigator.of(context)
        .push(
          MaterialPageRoute(
            builder: (_) => LyricSettingsPage(
              desktopLyricEnabled: _desktopLyricEnabled,
              onToggleDesktopLyric: _toggleDesktopLyric,
              onSearchOnlineLyrics: _showLyricSearchDialog,
              onImportLocalLyrics: _selectLyricFile,
              songPath: _currentPath,
              songTitle: _currentTitle,
              onPreviewLyricOffset: _previewLyricOffset,
            ),
          ),
        )
        .then((_) {
          // 设置页可改桌面歌词开关 / 歌词偏移 / 动画风格，返回后同步本地状态。
          if (!mounted) return;
          setState(() {
            _desktopLyricEnabled = PreferencesService.getDesktopLyricEnabled();
            _lyricStyle = LyricAnimationStyle.fromName(
              PreferencesService.getLyricAnimationStyleName(),
            );
          });
          _refreshLyricOffset();
          // 设置页可改「歌词显示优先级」：变化时立即按新顺序重新加载歌词。
          if (PreferencesService.getLyricPriority() != priorityBefore) {
            _loadLyrics();
          }
          // 设置页还能改「三色」：桌面歌词正在显示时必须把新配色推给
          // 原生层，否则要等下次重开桌面歌词才变色（看着像没生效）。
          if (_desktopLyricEnabled &&
              DesktopLyricController.instance.isRunning) {
            final colors = _getDesktopLyricColors();
            DesktopLyricController.instance.setColors(
              highlightColor: colors[0],
              normalColor: colors[1],
            );
          }
        });
  }

  /// 「全屏显示」入口（双击封面 / 点击单行歌词 / 菜单选「全屏」共用）。
  ///
  /// 早期实现是推一个真正的全屏路由；现在改为**本页内的沉浸态**：收起播放
  /// 控制与波形、只留歌词和背景，点空白处可唤出 UI，2 秒后自动收起。
  /// 背景渐变与粒子动画始终保留（沉浸只藏控件，不藏背景）。
  void _showLyricsPanel() {
    _enterImmersive();
  }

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
        setState(() {
          _sleepTimerMinutes = null;
          _sleepTimerEndTime = null;
        });
      }
      _sleepTimer = null;
    });
    setState(() {
      _sleepTimerMinutes = minutes;
      _sleepTimerEndTime = DateTime.now().add(Duration(minutes: minutes));
    });
  }

  /// 取消已设置的睡眠定时器。
  void _cancelSleepTimer() {
    _sleepTimer?.cancel();
    _sleepTimer = null;
    if (mounted) {
      setState(() {
        _sleepTimerMinutes = null;
        _sleepTimerEndTime = null;
      });
    } else {
      _sleepTimerMinutes = null;
      _sleepTimerEndTime = null;
    }
  }

  /// 显示自定义分钟数输入底部面板。
  Future<void> _showCustomSleepTimerInput() async {
    final controller = TextEditingController();
    final minutes = await showModalBottomSheet<int>(
      context: context,
      // ⚠️ 首页 ShellMetricsStable 冻结了 viewInsets（避免键盘动画卡顿），
      // showModalBottomSheet 默认 useRootNavigator=false 会挂在该冻结层之下，
      // 导致 MediaQuery.viewInsets.bottom 恒为 0、输入框被软键盘遮挡。
      // 挂到根 Navigator 才能拿到真实键盘 insets。
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1E1E2E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => AnimatedPadding(
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 12, 4),
                child: Row(
                  children: [
                    Icon(Broken.timer, color: Colors.deepPurpleAccent),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        L10n.of(ctx).msg47cab5ae,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, color: Colors.white70),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: TextField(
                  controller: controller,
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (text) {
                    final value = int.tryParse(text.trim());
                    if (value != null && value > 0) {
                      Navigator.pop(ctx, value);
                    }
                  },
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: L10n.of(ctx).ui_enter_minutes,
                    hintStyle:
                        TextStyle(color: Colors.white.withValues(alpha: 0.4)),
                    filled: true,
                    fillColor: Colors.white.withValues(alpha: 0.05),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                child: Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: Text(
                          L10n.of(ctx).ui_cancel,
                          style: const TextStyle(color: Colors.white70),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextButton(
                        onPressed: () {
                          final value = int.tryParse(controller.text.trim());
                          if (value != null && value > 0) {
                            Navigator.pop(ctx, value);
                          }
                        },
                        child: Text(
                          L10n.of(ctx).ui_confirm,
                          style: const TextStyle(
                            color: Colors.deepPurpleAccent,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    controller.dispose();
    if (minutes != null && mounted) {
      _setSleepTimer(minutes);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            L10n.of(context).ui_sleep_timer_set(minutes),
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

  void _showSleepTimerSheet() {
    final l10n = L10n.of(context);
    final isTimerActive = _sleepTimer != null && _sleepTimer!.isActive;
    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      backgroundColor: const Color(0xFF1E1E2E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.25),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 12, 4),
              child: Row(
                children: [
                  Icon(Broken.timer, color: Colors.deepPurpleAccent),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      l10n.msg47cab5ae,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: Colors.white70),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
            ),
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
                  Navigator.pop(ctx);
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
            ListTile(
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
                Navigator.pop(ctx);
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
                  Navigator.pop(ctx);
                  _cancelSleepTimer();
                },
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  // ─── 均衡器状态（mpv 内置 equalizer 滤波器）──────────────────────────
  final AudioEqualizerService _eqService = AudioEqualizerService();
  int _eqRetryCount = 0;
  EqPreset _eqPreset = EqPreset.flat;

  /// 应用已保存的均衡器预设（每次打开音频前/后调用）。
  /// 使用 mpv 内置 equalizer 音频滤波器，直接在 libmpv 管线内处理，全设备通用。
  ///
  /// 修复（反馈 #1）：此前仅在首次 _initEqualizer 时尝试 attach，若当时
  /// player.platform 尚未就绪（非 NativePlayer）则整段跳过、_eqReady 永久为
  /// false，导致之后点预设也因 _nativePlayer 为 null 而静默失败（需重启才生效）。
  ///
  /// 修复（反馈 #2）：均衡器在音频播放器不生效。视频播放器在 open 之前 attach
  /// af 滤镜，mpv 初始化音频链时即应用，故生效；而本播放器此前在 open 成功之后
  /// 才 attach，Android 上播放中动态修改 af 经常不生效。现改为：
  /// ① 每次播放都重新 attach 到当前 platform（防止 player 实例变化导致旧引用）；
  /// ② attach 时机前移到 open 之前（与视频播放器一致，af 随音频链初始化生效）；
  /// ③ platform 未就绪时有限重试（最多 3 次），避免无限递归。
  Future<void> _initEqualizer() async {
    try {
      final platform = player.platform;
      if (platform is NativePlayer) {
        _eqRetryCount = 0;
        // 每次播放都重新 attach 到当前 platform
        await _eqService.attach(platform);
        // 每次播放都恢复上次使用的预设（覆盖 open 后 af 被重置的边界情况）
        final savedKey = PreferencesService.getAudioEqPreset();
        _eqPreset = savedKey.isNotEmpty
            ? EqPresetExtension.fromKey(savedKey)
            : EqPreset.flat;
        await _eqService.applyPreset(_eqPreset);
      } else {
        // platform 尚未就绪：有限重试，避免无限递归
        if (_eqRetryCount < 3) {
          _eqRetryCount++;
          await Future.delayed(const Duration(milliseconds: 300));
          if (mounted) _initEqualizer();
        } else {
          debugPrint('[EQ] 均衡器初始化重试耗尽，跳过');
        }
      }
    } catch (e) {
      debugPrint('[EQ] 初始化失败: $e');
    }
  }

  /// 释放均衡器资源并销毁播放器（仅完全停止播放时调用，后台模式保留以免变回 Flat）。
  ///
  /// ⚠️ 顺序铁律：必须**先等均衡器解绑完成**再 `player.dispose()`。
  /// `detach()` 内部要 `setProperty('af','')`，而 media_kit 的 `setProperty` 有内部
  /// `await`（等待播放器初始化）且**不持锁**；旧实现是 `player.dispose()` 之后才调
  /// detach ⇒ 对着已被释放的 mpv ctx 发原生调用 = use-after-free
  /// ⇒ CRASH_NATIVE（Dart 侧拿不到栈，报告只写「系统未提供 trace」）。
  void _disposePlayerAfterEqDetach() {
    final target = player;
    // ⚠️ 先声明作废再异步销毁：`MpvAudioOutputService` 的延迟诊断（3s/8s 后回读
    // mpv 属性）可能正持有这个 player，销毁后它发的**裸原生调用**就是
    // use-after-free ⇒ CRASH_NATIVE（Dart 侧无栈，报告只写「系统未提供 trace」）。
    MpvAudioOutputService.abandon(target);
    unawaited(
      _eqService.detach().whenComplete(() {
        try {
          target.dispose();
        } catch (_) {}
      }),
    );
  }

  /// 音效与均衡器面板：与歌词显示按钮一致，从底部弹出（showModalBottomSheet）。
  ///
  /// 「音频输出（AO）模式」与「均衡器预设」用下拉框呈现：点击展开全部选项、
  /// 选择后自动收起，收起态只显示当前选中项。
  ///
  /// 播放器页面 tune 按钮（`onShowEqualizer`）与三点菜单都走本方法，状态源
  /// 同一（[_eqPreset] + `PreferencesService`），两处入口天然双向同步。
  void _showEqualizerSheet() {
    final mediaQuery = MediaQuery.of(context);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1E1E2E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setModalState) {
          return DefaultTextStyle(
            style: const TextStyle(color: Colors.white),
            child: Padding(
              padding: EdgeInsets.only(
                top: 20,
                bottom: 20 + mediaQuery.padding.bottom,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: mediaQuery.size.height * 0.75,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ── 标题 ──
                      Row(
                        children: [
                          const Icon(
                            Icons.equalizer_rounded,
                            color: Colors.deepPurpleAccent,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              L10n.of(context).msgb7c87215,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      // ── 音频输出（AO）兼容模式（兼容免 Root 音效软件） ──
                      Text(
                        L10n.of(dialogContext).audio_opensles_title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        L10n.of(dialogContext).audio_opensles_desc,
                        style: const TextStyle(
                          color: Colors.white54,
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(height: 8),
                      // 档位名（Auto / AudioTrack / OpenSL ES）是产品/技术名，
                      // 各语言不译，故刻意不进 l10n；下拉框收起态只显示当前
                      // 档位，切换后对**正在播放的**播放器立即生效（见
                      // _applyAudioOutputToReusedPlayer）。
                      _aoModeDropdown(setModalState),
                      const SizedBox(height: 12),
                      // ── 均衡器预设（实时生效） ──
                      Text(
                        L10n.of(dialogContext).eq_presets,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _eqPresetDropdown(setModalState),
                      const SizedBox(height: 16),
                      // ── 播放速度 ──
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            L10n.of(dialogContext).msgc16eed0e,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 15,
                            ),
                          ),
                          Text(
                            '${_playbackSpeed.toStringAsFixed(2)}x',
                            style: const TextStyle(
                              color: Colors.deepPurpleAccent,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                      Slider(
                        value: _playbackSpeed,
                        min: 0.5,
                        max: 2.0,
                        divisions: 15,
                        activeColor: Colors.deepPurpleAccent,
                        onChanged: (v) {
                          setModalState(() => _playbackSpeed = v);
                          setState(() {});
                          player.setRate(v);
                        },
                      ),
                      const SizedBox(height: 8),
                      // ── 音调 ──
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            L10n.of(dialogContext).ui_pitch_adjustment,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 15,
                            ),
                          ),
                          Text(
                            '${_pitch.toStringAsFixed(2)}x',
                            style: const TextStyle(
                              color: Colors.deepPurpleAccent,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                      Slider(
                        value: _pitch,
                        min: 0.5,
                        max: 1.5,
                        divisions: 10,
                        activeColor: Colors.deepPurpleAccent,
                        onChanged: (v) {
                          setModalState(() => _pitch = v);
                          setState(() {});
                          player.setPitch(v);
                        },
                      ),
                      const SizedBox(height: 12),
                      // ── 重置 ──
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
                            setModalState(() {
                              _playbackSpeed = 1.0;
                              _pitch = 1.0;
                              _eqPreset = EqPreset.flat;
                            });
                            setState(() {});
                            player.setRate(1.0);
                            player.setPitch(1.0);
                            _eqService.reset();
                            PreferencesService.saveAudioEqPreset('flat');
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  /// 音频输出（AO）档位热应用。
  ///
  /// 标签用技术名（`AudioTrack` / `OpenSL ES`），各语言不译，所以不进 l10n。
  /// 对**当前正在播放的** Player 立即应用 AO 档位。
  ///
  /// 两个必须走它的场景：
  /// 1. 用户在均衡器面板切档位 —— 只存偏好不会有任何听感变化（AO 是音频
  ///    输出路径、不是音质），必须热应用才谈得上"生效"；
  /// 2. 复用已有 Player（`existingPlayer` / 后台 player）进入本页 —— 该路径
  ///    **不经过** `configureBeforeOpen`，档位此前完全失效。
  ///
  /// 全程吞异常：档位应用**绝不能**影响正常播放；诊断日志由服务内部负责。
  void _applyAudioOutputToReusedPlayer(String tag) {
    try {
      // issue #110：复用后台 player 时也关掉 mpv OSD 音量条（新建分支在
      // configureBeforeOpen 里已关），两条路径都要覆盖，否则从后台恢复播放后
      // 「系统音量条 + mpv OSD」又重复出现。
      final platform = player.platform;
      if (platform is NativePlayer) {
        unawaited(platform.setProperty('osd-level', '0').catchError((_) {}));
      }
      unawaited(
        MpvAudioOutputService.applyToRunningPlayer(
          player,
          mode: _resolveAudioAoMode(),
          tag: tag,
        ).then((_) {
          // 频谱可视化：复用后台 player 时 _initListeners() 里的 _syncAudioVisualizer
          // 可能早于 AO 热应用执行。AO 应用完成后再同步一次，用 sessionIdOf 的会话号
          // 补挂/确认 Visualizer（applyToRunningPlayer 已改为复用旧会话号，故此处读到
          // 的必然是真正出声的会话；viz.start 幂等，已挂对则早退，零副作用）。
          if (mounted && _spectrumEnabled && player.state.playing) {
            _syncAudioVisualizer(true);
          }
        }).catchError((_) {}),
      );
    } catch (_) {
      // 忽略：档位应用失败不应影响播放
    }
  }

  /// 音频页 AO 档位决策（issue #107，与视频页 [_resolveVideoAoMode] 对称）。
  ///
  /// ## 为什么后台视频会话存活时要强制 OpenSL ES
  ///
  /// `ao_audiotrack` 的 JNI 方法缓存（mpv `jni_audiotrack` / `ao_audiotrack`）是
  /// **libmpv 进程级 static + 引用计数**：第一个 AO 实例 init 时 GetMethodID 缓存，
  /// 最后一个实例 uninit 时把缓存清成 null。若同一进程里两个 mpv 实例交叉使用
  /// audiotrack（后台视频 player + 前台音频 player），当一个实例销毁令引用计数
  /// 归零、而另一实例的音频线程仍持有 mid 去调 `CallIntMethod`，ART 检测到
  /// `mid == null` ⇒ SIGABRT（issue #107 tombstone 实锤，Android 16 / Boltt Evo，
  /// 栈上同时出现 dav1d-worker 视频解码线程与 mpv 音频线程）。
  ///
  /// 视频页早有单向保护：后台放音乐时视频强制 OpenSL ES。但反向缺失——后台放
  /// 视频时音频页仍按用户档位（默认 Auto=audiotrack）新建 player，于是两个
  /// audiotrack AO 并存 ⇒ 崩溃。这里补上对称保护：后台会话来自视频时，本页
  /// 强制 OpenSL ES（已知取舍：此场景下音效软件无法接管音频，但比崩溃便宜）。
  ///
  /// 无后台视频会话 ⇒ 跟随用户档位，功能与听感均不受影响。
  MpvAoMode _resolveAudioAoMode() {
    final handler = getAudioHandler();
    if (handler.hasActivePlayer && handler.videoSession) {
      return MpvAoMode.openSlEs;
    }
    // issue #110 追复：libmpv 的 ao_audiotrack 在进程级共享 JNI 方法缓存
    // （static + 引用计数），两个及以上 mpv 实例同时用 audiotrack 时，
    // 一方销毁把计数清到 0、另一方还在 CallIntMethod ⇒ ART abort
    // （JNI mid==null）。handler 的 videoSession 判断只覆盖「一音一视频」这一种
    // 交叉；切歌/切视频瞬间还可能有多个实例并存，这里按活跃实例数兜底。
    if (MpvAudioOutputService.livePlayers > 1) {
      return MpvAoMode.openSlEs;
    }
    return PreferencesService.getAudioOutputMode();
  }

  /// 语义（真机实测定稿，见 [MpvAoMode]）：`Auto (AudioTrack)` / `AudioTrack 16-bit`
  /// = 链 `audiotrack,opensles` + 固定会话号 + 会话广播 ⇒ 免 Root 音效软件能接管；
  /// `OpenSL ES` = 链 `opensles,audiotrack`，会话号由系统分配 ⇒ **无法**被音效软件
  /// 接管（仅作 audiotrack 建不起来时的兜底）。
  /// 下拉框形态：收起态只显示当前档位，点击展开全部档位、选择后自动收起
  /// （DropdownButton 默认行为），替代原先铺满两行的档位芯片。
  Widget _aoModeDropdown(StateSetter setModalState) {
    final current = PreferencesService.getAudioOutputMode();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF2A2A3E),
        borderRadius: BorderRadius.circular(12),
      ),
      child: DropdownButton<MpvAoMode>(
        value: current,
        isExpanded: true,
        underline: const SizedBox.shrink(),
        dropdownColor: const Color(0xFF2A2A3E),
        iconEnabledColor: Colors.white70,
        style: const TextStyle(color: Colors.white, fontSize: 13),
        items: [
          for (final mode in MpvAoMode.values)
            DropdownMenuItem(
              value: mode,
              child: Text(
                mode.label,
                style: const TextStyle(fontSize: 13, color: Colors.white),
              ),
            ),
        ],
        onChanged: (mode) {
          if (mode == null || mode == current) return;
          setModalState(() {});
          PreferencesService.saveAudioOutputMode(mode);
          // ⚠️ 必须**立即**对正在播放的播放器热应用：档位改的是 AO（音频输出
          // 路径），只有音频输出重建时才生效。只存偏好而不应用，「切档位」在
          // 听感上会毫无变化（AO 不是音质），体感等同功能失效 —— 真机反馈
          // 「切换了 4 个模式没有任何效果」。热切换会有极短暂音。
          _applyAudioOutputToReusedPlayer('audio-switch');
          // 同步页面侧状态：下一次从任一入口（tune 按钮 / 三点菜单）打开
          // 面板都读同一偏好，双向一致。
          setState(() {});
        },
      ),
    );
  }

  /// 均衡器预设下拉框：收起态只显示当前预设，点击展开全部、选择后自动收起；
  /// 选择即实时应用到 mpv 内置均衡器并落盘偏好。
  Widget _eqPresetDropdown(StateSetter setModalState) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF2A2A3E),
        borderRadius: BorderRadius.circular(12),
      ),
      child: DropdownButton<EqPreset>(
        value: _eqPreset,
        isExpanded: true,
        underline: const SizedBox.shrink(),
        dropdownColor: const Color(0xFF2A2A3E),
        iconEnabledColor: Colors.white70,
        style: const TextStyle(color: Colors.white, fontSize: 13),
        items: [
          for (final preset in EqPreset.values)
            DropdownMenuItem(
              value: preset,
              child: Text(
                preset.labelL10n(L10n.of(context)),
                style: const TextStyle(fontSize: 13, color: Colors.white),
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
        onChanged: (preset) {
          if (preset == null || preset == _eqPreset) return;
          setModalState(() => _eqPreset = preset);
          setState(() {});
          // mpv 内置均衡器实时应用
          _eqService.applyPreset(preset);
          PreferencesService.saveAudioEqPreset(preset.key);
        },
      ),
    );
  }

  // ─── Background mode ─────────────────────────────────────────────────────

  /// Build MediaItem for the current song for the notification.
  MediaItem _buildMediaItem(int index, {Uri? artUri}) {
    final song = _allSongs.isNotEmpty ? _allSongs[index] : null;
    Duration? songDuration;
    final durationMs = song?.duration;
    if (durationMs != null && durationMs > 0) {
      songDuration = Duration(milliseconds: durationMs);
    } else if (index == _currentIndex) {
      // FLAC 等文件的 MediaStore 时长可能为 null/0，Android 通知栏因此不渲染
      // 可拖进度条（#125）；用播放器实时时长兜底。
      final live = duration > Duration.zero ? duration : player.state.duration;
      if (live > Duration.zero) songDuration = live;
    }
    final rawArtist = song?.artist ?? widget.artist;
    final rawAlbum = song?.album ?? '';
    final unknownLabel = L10n.of(context).msg5e32276d;
    final displayArtist =
        (FileUtils.isUnknownArtist(rawArtist) ||
            rawArtist.trim() == unknownLabel)
        ? (_tagArtistFallback ?? unknownLabel)
        : rawArtist;
    return MediaItem(
      id: song?.data ?? widget.audioPath,
      title: song?.title ?? widget.title,
      artist: displayArtist,
      album: rawAlbum.isEmpty ? L10n.of(context).ui_single : rawAlbum,
      artUri: artUri,
      duration: songDuration,
    );
  }

  void _updateBackgroundItem() async {
    final baseItem = _buildMediaItem(_currentIndex);
    // ⚠️ 必须带上队列下标：后台自动切歌靠它定位（不能靠 MediaItem 相等性，见 handler）
    getAudioHandler().updateCurrentItem(baseItem, index: _currentIndex);

    // Asynchronously fetch high-fidelity artwork and update notification once ready
    final song = _allSongs.isNotEmpty ? _allSongs[_currentIndex] : null;
    if (song != null || _currentPath.isNotEmpty) {
      try {
        final artUri = await getArtworkUri(
          song?.id ?? 0,
          audioPath: song?.data ?? _currentPath,
        );
        if (artUri != null && mounted) {
          final updatedItem = _buildMediaItem(_currentIndex, artUri: artUri);
          getAudioHandler().updateCurrentItem(
            updatedItem,
            index: _currentIndex,
          );
        }
      } catch (e) {
        debugPrint('[ZenFile] Failed to load background artwork: $e');
      }
    }
  }

  void _startBackgroundMode() async {
    final queue = _allSongs.isNotEmpty
        ? List.generate(_allSongs.length, (i) => _buildMediaItem(i))
        : [_buildMediaItem(0)];

    final handler = getAudioHandler();
    handler.attach(
      player: player,
      queue: queue,
      currentIndex: _currentIndex,
      // 存一份原始队列快照：从通知栏 / 类别页重新进入本页时用它恢复播放列表，
      // 避免「下一首跑到播放列表之外」（issue #34）
      songQueue: _allSongs,
    );
    // ⚠️ 必须登记「本页仍持有这个 player」。音频页此前从不登记（只有视频页登记），
    // 于是视频侧开启后台播放时 attach 换绑旧 player 会把它当成「无主对象」直接销毁，
    // 而音频页 / 桌面歌词仍在用它 ⇒ use-after-free ⇒ CRASH_NATIVE
    // （用户反馈 2026-09-27：「音频和视频都开启后台播放后，播放视频会崩溃闪退」）。
    handler.markForegroundHolds(player);
    // Skip callback so notification controls update the screen's index
    handler.setSkipCallback(_onBackgroundSkip);

    _updateBackgroundItem();
  }

  void _onBackgroundSkip(int idx) {
    if (!mounted) return;
    setState(() {
      _currentIndex = idx;
      position = Duration.zero;
      duration = Duration.zero;
    });
    _openTrack();
    _updateBackgroundItem();
    unawaited(_persistActiveQueue());
  }

  void _handleBackgroundToggle(BuildContext ctx, [VoidCallback? onSheetState]) {
    if (_isBackgroundMode) {
      _toggleBackgroundMode();
      // 关闭后台播放时弹窗仍保持打开，需主动刷新弹窗内的开关状态
      onSheetState?.call();
    } else {
      Navigator.pop(ctx);
      _toggleBackgroundMode();
    }
  }

  Future<void> _toggleBackgroundMode() async {
    if (_isBackgroundMode) {
      // Turn off — stop background handler to completely clear the notification,
      // but do NOT dispose the player because we want it to keep playing in the foreground!
      // 注意：不要暂停 player，保持当前播放状态不变
      getAudioHandler().stopNotification();
      setState(() => _isBackgroundMode = false);
      await PreferencesService.saveAudioBackgroundPlay(false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(L10n.of(context).msg50c1b248),
            backgroundColor: Colors.blueGrey,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
      return;
    }

    // Turn on — request notification permission dynamically on Android 13+
    // 与视频播放器共用 [BackgroundPlayPermission]（权限申请 + 未授予提示），
    // 保证两端文案与判定一致。
    final notifGranted = await BackgroundPlayPermission.ensureGranted(context);
    if (!notifGranted) {
      // 标记等待权限授予；用户从系统设置返回后会复检并自动开启
      _backgroundPlayPendingPermission = true;
      return;
    }

    // Android 13+ 权限授予后需要额外等待系统注册完成
    // 否则 audio_service 调用 startForegroundService 可能因权限未生效而失败
    if (Platform.isAndroid) {
      await Future.delayed(const Duration(milliseconds: 500));
    }

    await _enableBackgroundMode();
  }

  /// 实际开启后台播放（通知权限已授予的前提下调用）
  Future<void> _enableBackgroundMode() async {
    // 仅清除旧的订阅和 player 引用，不调用 stopNotification()。
    // stopNotification() 会 emit idle 状态导致 audio_service 调用 stopForeground()，
    // 随后 attach() emit ready 状态需要重新 startForeground()。
    // 在某些 ROM 上 stop→start 竞态会导致前台服务通知不显示。
    // detach() 只清除 Dart 端状态，不通知系统层停止，避免竞态。
    getAudioHandler().detach();

    // A small delay to ensure the OS registers the permission before we display the notification
    await Future.delayed(const Duration(milliseconds: 300));

    if (!mounted) return;

    _startBackgroundMode();
    setState(() => _isBackgroundMode = true);
    await PreferencesService.saveAudioBackgroundPlay(true);

    // 安全网：延迟 800ms 后重新 emit 一次 playbackState。
    // 首次 attach() 的 emit 可能因 startForeground 竞态/权限延迟而未成功创建通知，
    // 重新 emit 会触发原生侧 retry enterPlayingState()。
    Future.delayed(const Duration(milliseconds: 800), () {
      if (mounted && _isBackgroundMode) {
        getAudioHandler().reattachState();
      }
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(L10n.of(context).msg6d16d396),
          backgroundColor: Colors.deepPurpleAccent,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    }

    // 诊断检测：延迟 1.5 秒后检查通知栏是否真的生效
    // audio_service 在某些设备上可能因 ROM 限制（电池优化、通知渠道禁用）导致
    // 前台服务无法显示通知，但代码不会抛错。主动检测并提示用户。
    _diagnoseNotificationEffectiveness();
  }

  /// 诊断通知栏是否实际生效。
  ///
  /// 实现见 [BackgroundPlayPermission.diagnose]（与视频播放器共用同一套检测），
  /// 确保两端在「通知权限被拒 / 通知渠道被禁用 / 前台服务没起来」时的提示一致。
  Future<void> _diagnoseNotificationEffectiveness() async {
    await BackgroundPlayPermission.diagnose(
      context,
      isActive: () => mounted,
      onReattach: () async {
        if (mounted) _startBackgroundMode();
      },
    );
  }

  /// 在线搜索（音源插件）：底部弹窗搜索在线歌曲（原音量按钮位置）。
  ///
  /// enableDrag: false —— 内容是可滚动列表，保留拖拽会让列表滚动
  /// 与「下拉收缩弹窗」手势冲突（时而列表滚不动、时而整窗被拖走）。
  void _showOnlineSearchSheet() {
    final mediaQuery = MediaQuery.of(context);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      enableDrag: false,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SizedBox(
        height: mediaQuery.size.height * 0.85,
        child: const AudioSourceSearchSheet(),
      ),
    );
  }

  void _showMoreMenu() {
    final mediaQuery = MediaQuery.of(context);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1E1E2E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.only(
            top: 20,
            bottom: 20 + mediaQuery.padding.bottom,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: mediaQuery.size.height * 0.75,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // ── Play in Background ────────────────────────────────────────────
                  ListTile(
                    leading: Icon(
                      Icons.headphones_rounded,
                      color: _isBackgroundMode
                          ? Colors.greenAccent
                          : Colors.white,
                    ),
                    title: Text(
                      L10n.of(context).msg29eed1da,
                      style: TextStyle(
                        color: _isBackgroundMode
                            ? Colors.greenAccent
                            : Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    trailing: Switch(
                      value: _isBackgroundMode,
                      activeColor: Colors.greenAccent,
                      onChanged: (_) {
                        _handleBackgroundToggle(ctx, () => setSheet(() {}));
                      },
                    ),
                    onTap: () {
                      _handleBackgroundToggle(ctx, () => setSheet(() {}));
                    },
                  ),
                  // ── 频谱可视化开关 ─────────────────────────────────────────────
                  ListTile(
                    leading: Icon(
                      Icons.graphic_eq_rounded,
                      color: _spectrumEnabled
                          ? Colors.greenAccent
                          : Colors.white,
                    ),
                    title: Text(
                      L10n.of(context).audioSpectrumToggle,
                      style: TextStyle(
                        color: _spectrumEnabled
                            ? Colors.greenAccent
                            : Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    trailing: Switch(
                      value: _spectrumEnabled,
                      activeColor: Colors.greenAccent,
                      onChanged: (_) => _handleSpectrumToggle(setSheet),
                    ),
                    onTap: () => _handleSpectrumToggle(setSheet),
                  ),
                  // ── 歌词设置（桌面歌词 / 动画风格 / 搜索 / 导入统一入口） ──────
                  ListTile(
                    leading: const Icon(
                      Icons.music_note_rounded,
                      color: Colors.white,
                    ),
                    title: Text(
                      L10n.of(context).lyric_settings,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      _lyricStyleLabel(),
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 12,
                      ),
                    ),
                    trailing: const Icon(
                      Icons.chevron_right_rounded,
                      color: Colors.white54,
                    ),
                    onTap: () {
                      Navigator.pop(ctx);
                      _showLyricSettingsPage();
                    },
                  ),
                  // ── 音源插件（用户自定义 JS 音源，搜索 / 播放 / 下载） ──────
                  ListTile(
                    leading: const Icon(
                      Icons.extension_rounded,
                      color: Colors.white,
                    ),
                    title: Text(
                      L10n.of(context).audioSourceTitle,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      L10n.of(context).audioSourceSubtitle,
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 12,
                      ),
                    ),
                    trailing: const Icon(
                      Icons.chevron_right_rounded,
                      color: Colors.white54,
                    ),
                    onTap: () {
                      Navigator.pop(ctx);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const AudioSourceScreen(),
                        ),
                      );
                    },
                  ),
                  ListTile(
                    leading: const Icon(
                      Icons.tune_rounded,
                      color: Colors.white,
                    ),
                    title: Text(
                      L10n.of(context).msgb7c87215,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onTap: () {
                      Navigator.pop(ctx);
                      _showEqualizerSheet();
                    },
                  ),
                  ListTile(
                    leading: Icon(
                      Broken.timer,
                      color: _sleepTimer != null && _sleepTimer!.isActive
                          ? Colors.deepPurpleAccent
                          : Colors.white,
                    ),
                    title: Text(
                      L10n.of(context).msg47cab5ae,
                      style: TextStyle(
                        color: _sleepTimer != null && _sleepTimer!.isActive
                            ? Colors.deepPurpleAccent
                            : Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle:
                        (_sleepTimer != null &&
                            _sleepTimer!.isActive &&
                            _sleepTimerEndTime != null)
                        ? Text(
                            L10n.of(context).ui_minutes_format(
                              _sleepTimerEndTime!
                                  .difference(DateTime.now())
                                  .inMinutes
                                  .clamp(0, 9999),
                            ),
                            style: const TextStyle(
                              color: Colors.white54,
                              fontSize: 12,
                            ),
                          )
                        : null,
                    onTap: () {
                      Navigator.pop(ctx);
                      _showSleepTimerSheet();
                    },
                  ),
                  ListTile(
                    leading: const Icon(
                      Icons.info_outline_rounded,
                      color: Colors.white,
                    ),
                    title: Text(
                      L10n.of(context).msgfc449780,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    // 不再显示路径 subtitle（2026-12-24 用户反馈：菜单项下方
                    // 的地址栏影响美观；属性面板内的「路径」行也已隐藏）。
                    onTap: () {
                      Navigator.pop(ctx);
                      // 改用通用属性面板（与其他文件入口一致，词条已更名「属性」）。
                      final path = _currentPath;
                      if (path.isEmpty) return;
                      showDialog(
                        context: this.context,
                        builder: (dialogCtx) => PropertiesModalDialog(
                          selectedPaths: [path],
                          provider: this.context
                              .read<FileManagerProvider>(),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// 读取当前曲目的内嵌封面作为播放页模糊背景。
  /// 本地真实文件才处理；remote:// / http / content:// 回退到渐变背景。
  Future<void> _loadBackgroundCover() async {
    final path = _currentPath;
    if (path.isEmpty || path == _backgroundCoverPath) return;
    _backgroundCoverPath = path;
    final bytes = await AudioArtworkCache.getArtworkByPath(path);
    // 切歌竞态：加载期间用户已切到别的曲目，丢弃这次结果。
    if (!mounted || _currentPath != path) return;
    if (bytes != _backgroundCoverBytes) {
      setState(() => _backgroundCoverBytes = bytes);
    }
  }

  /// 播放页背景：歌词关闭/单行时内嵌封面（模糊铺底）+ 渐变蒙层；
  /// 半屏/全屏歌词时只保留渐变，避免不同封面改变整页观感。
  /// 无封面时保留原来的渐变，不改变旧观感；有封面时蒙层改为半透明，
  /// 让封面透出来，同时保证标题/控件文字仍可读。
  /// ⚠️ 只影响播放页背景；锁屏/通知栏封面由 audio_background_handler 独立提供。
  Widget _buildBackdrop(ThemeData theme, bool isDark, Color accent) {
    // 半屏(2)/全屏(3)歌词模式下封面卡片本就隐藏，但模糊封面仍会随曲目
    // 改变整页底色与文字可读性（不同封面显示效果不一样）。这里只保留
    // 渐变 + 粒子；关闭(0)/单行(1)仍照常显示封面。
    // ⚠️ _backgroundCoverBytes 仅用于本播放页，锁屏/通知封面不受影响。
    final cover = _lyricsDisplayMode <= 1 ? _backgroundCoverBytes : null;
    final scaffold = theme.scaffoldBackgroundColor;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (cover != null)
          Opacity(
            opacity: isDark ? 0.9 : 0.55,
            child: RepaintBoundary(
              child: ImageFiltered(
                // 模糊适中（原 48 会把封面糊成一片均匀色块，看起来像蒙层），
                // 保持封面轮廓/色块可辨，同时不抢前景内容的视觉焦点。
                imageFilter: ui.ImageFilter.blur(sigmaX: 32, sigmaY: 32),
                // 放大 1.25 倍，避免模糊后四边出现透明收边。
                child: Transform.scale(
                  scale: 1.25,
                  child: Image.memory(
                    cover,
                    fit: BoxFit.cover,
                    width: double.infinity,
                    height: double.infinity,
                    gaplessPlayback: true,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                  ),
                ),
              ),
            ),
          ),
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: cover == null
                  ? (isDark
                      ? [accent.withValues(alpha: 0.2), scaffold, scaffold]
                      : [accent.withValues(alpha: 0.12), scaffold, scaffold])
                  : (isDark
                      ? [
                          // 顶部压深保证状态栏/标题可读，中部大幅透出封面，
                          // 底部再压深保证进度条/控件可读——不再用背景色
                          // 整片覆盖（那会把封面衬成一层灰雾）。
                          Colors.black.withValues(alpha: 0.42),
                          Colors.black.withValues(alpha: 0.15),
                          Colors.black.withValues(alpha: 0.52),
                        ]
                      : [
                          Colors.white.withValues(alpha: 0.30),
                          Colors.white.withValues(alpha: 0.55),
                          Colors.white.withValues(alpha: 0.78),
                        ]),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = theme.colorScheme.primary;

    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
      ),
    );

    // ⚠️ 用局部变量承接 Scaffold 再套 PopScope（而非直接
    // `return PopScope(child: Scaffold(...))`）：后者要把整个 Scaffold 子树
    // 重排 +2 缩进，diff 膨胀，还会把 LayoutBuilder 里的
    // `return _buildXxxLayout(...)` 顶过 80 列、逼出额外换行 hunk。
    final scaffold = Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Background: embedded cover art (blurred) + scrim, or plain glow.
          _buildBackdrop(theme, isDark, accent),
          // Floating Particles
          AudioParticlesWidget(isPlaying: isPlaying, accentColor: accent),
          // Main Layout Matching Screenshot 2
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final screenWidth = constraints.maxWidth;
                final screenHeight = constraints.maxHeight;
                final aspectRatio = screenWidth / screenHeight;
                final isWideScreen = aspectRatio > 1.8;

                if (isWideScreen) {
                  return _buildWideScreenLayout(context, accent, theme, isDark);
                } else {
                  return _buildNormalScreenLayout(
                    context,
                    accent,
                    theme,
                    isDark,
                  );
                }
              },
            ),
          ),
        ],
      ),
    );
    return PopScope(
      // 沉浸态下系统返回键先退出全屏（回到半屏显示），而不是退出播放器页；
      // 退出后再按一次返回才正常 pop。非沉浸态行为不变。
      canPop: !_immersive,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _immersive) _exitImmersive();
      },
      child: scaffold,
    );
  }

  /// 沉浸态下把一段 UI 收起来：渐隐 + 高度收缩（父级布局跟着让位，歌词区
  /// 自动铺满）。非沉浸态原样返回，不引入任何额外开销。
  ///
  /// ⚠️ 不用 `Opacity + IgnorePointer` 常驻占位：那会让歌词区永远被压在原来
  /// 的高度上，「全屏」只是变透明而不是真的全屏。
  Widget _immersiveChrome(Widget child) {
    if (!_immersive) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: _immersiveChromeVisible ? 1 : 0),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      builder: (context, v, c) => Opacity(opacity: v, child: c),
      child: AnimatedSize(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        child: _immersiveChromeVisible
            // 用户操作控件期间不抢收 UI：控件区任意指针活动（点按钮、拖进度
            // 条）都把自动收起推迟到 1 秒后。Listener 只观测指针、不参与手势
            // 竞争，不会影响按钮/拖拽本身。
            ? Listener(
                onPointerDown: (_) => _noteImmersiveInteraction(),
                onPointerMove: (_) => _noteImmersiveInteraction(),
                onPointerUp: (_) => _noteImmersiveInteraction(),
                child: child,
              )
            : const SizedBox.shrink(),
      ),
    );
  }

  Widget _buildNormalScreenLayout(
    BuildContext context,
    Color accent,
    ThemeData theme,
    bool isDark,
  ) {
    return Column(
      children: [
        _immersiveChrome(
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                IconButton(
                  icon: Icon(Broken.arrow_down_2, size: 28),
                  onPressed: () => Navigator.pop(context),
                ),
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        _allSongs.isNotEmpty
                            ? '${_currentIndex + 1} / ${_allSongs.length}'
                            : '1 / 1',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                          color: accent,
                          letterSpacing: 1.0,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _getDisplayAlbum(),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: theme.colorScheme.onSurface.withValues(
                            alpha: 0.9,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.08),
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.more_horiz_rounded, size: 22),
                    onPressed: _showMoreMenu,
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: FadeTransition(
            opacity: _fadeAnim,
            // 沉浸态：歌词直接占满整块（不再套 SingleChildScrollView + 居中
            // Column）——ListView 系列需要有限高度，而无界的滚动列会给它
            // unbounded height；挂在 Expanded 下高度天然有限。
            child: _immersive
                ? _buildArtworkOrLyrics(accent, theme, isDark)
                : Column(
                    children: [
                      Expanded(
                        // 视口高度下传（LayoutBuilder + ConstrainedBox）：
                        // 滚动视图内封面组件拿到的可用高度原本是无限的，恒按
                        // 宽度取 360dp —— 封面 360 + 歌词槽 44 超出视口时，
                        // 单行歌词正好卡在分界线上被下方信息区挡住一半。把
                        // maxHeight 钳到视口后，封面组件自身的按高度自适应
                        // 逻辑会在空间不足时等比缩小封面，歌词保持完整可见。
                        child: LayoutBuilder(
                          builder: (context, viewport) => SingleChildScrollView(
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                minHeight: viewport.maxHeight,
                                maxHeight: viewport.maxHeight,
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  // 封面尺寸上限 = 上半区视口高 − 单行歌词槽(44)
                                  // − 封面自身投影余量，杜绝滚动视图无界高度下
                                  // 封面恒 360dp、连同歌词槽一起压住下方标题行。
                                  _buildArtworkOrLyrics(
                                    accent,
                                    theme,
                                    isDark,
                                    artworkMaxSize: (viewport.maxHeight - 66)
                                        .clamp(120.0, 360.0),
                                    // 单行/关闭歌词模式：封面横向铺满可用宽度，
                                    // 消除左右留白（高度仍受 maxSize 约束防重叠）。
                                    fillArtworkWidth: true,
                                  ),
                                  _buildSingleLineLyrics(
                                    accent,
                                    theme,
                                    isDark,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      // 歌曲信息 + 波形 + 播控整体 pinned 到导航栏上方：三者间距
                      // 均匀（14dp），底部再留 20dp 呼吸空间，不紧贴导航栏。
                      // 沉浸态整块收起（见 [_immersiveChrome]）。
                      _immersiveChrome(
                        Padding(
                          // 2026-12-15：底部留白 20→12，给单行歌词槽位让出
                          // 空间（配合上方视口高度下传，避免歌词被裁）。
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // 标题 / 歌手；音质徽标并入本行右缘、与文件名垂直
                              // 对齐（2026-10-30：移除无效收藏爱心；徽标自底部
                              // 工具行 → 爱心行 → 此处，不再把标题往下挤）。
                              // 2026-12-17：歌名 + 歌手同一行（歌手在右），两者
                              // 超长都用 MarqueeText 循环滚动、不省略号截断；
                              // 文件格式徽标移到第二行 = 原歌手名所在位置，不再
                              // 卡在「标题+歌手」两行整体的右侧垂直中间。
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 28,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.center,
                                      children: [
                                        // 歌名占 3/4，超长循环滚动
                                        Expanded(
                                          flex: 3,
                                          child: MarqueeText(
                                            text: _currentTitle,
                                            textAlign: TextAlign.left,
                                            active: isPlaying,
                                            scrollWhenPaused: true,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w800,
                                              fontSize: 24,
                                              letterSpacing: 0.2,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        // 歌手占 1/4，超长同样滚动；右对齐贴本行
                                        // 右缘，flex 固定比例 ⇒ 与歌名不重叠/不挤压
                                        Expanded(
                                          flex: 1,
                                          child: MarqueeText(
                                            text: _getDisplayArtist(),
                                            textAlign: TextAlign.right,
                                            active: isPlaying,
                                            scrollWhenPaused: true,
                                            style: TextStyle(
                                              fontSize: 15,
                                              color: theme.colorScheme.onSurface
                                                  .withValues(alpha: 0.6),
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    AudioQualityBadge(
                                      audioPath: _currentPath,
                                      accentColor: accent,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 10),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 24,
                                ),
                                child: AudioWaveformWidget(
                                  position: position,
                                  duration: duration,
                                  isPlaying: isPlaying,
                                  accentColor: accent,
                                  visualizer: AudioVisualizerService.instance,
                                  showSpectrum: _spectrumEnabled,
                                  onSeekStart: () => isSeeking = true,
                                  onSeekCancel: () => isSeeking = false,
                                  onSeek: (d) {
                                    isSeeking = false;
                                    setState(() => position = d);
                                    player.seek(d);
                                  },
                                ),
                              ),
                              const SizedBox(height: 10),
                              AudioControlsWidget(
                                isPlaying: isPlaying,
                                onPlayPause: () => player.playOrPause(),
                                onPrevious: _allSongs.length > 1
                                    ? _playPrevious
                                    : null,
                                onNext: _allSongs.length > 1 ? _playNext : null,
                                onShowLyrics: _showLyricModeMenu,
                                onShowSleepTimer: _showSleepTimerSheet,
                                onShowEqualizer: _showEqualizerSheet,
                                onShowQueue: () => _showQueueSheet(accent),
                                onShowOnlineSearch: _showOnlineSearchSheet,
                                playbackMode: _playbackMode,
                                onPlaybackModeSelected: _selectPlaybackMode,
                                accentColor: accent,
                                lyricsDisplayMode: _lyricsDisplayMode,
                                audioPath: _currentPath,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildWideScreenLayout(
    BuildContext context,
    Color accent,
    ThemeData theme,
    bool isDark,
  ) {
    return Row(
      children: [
        Expanded(
          flex: 1,
          child: Column(
            children: [
              _immersiveChrome(
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        icon: Icon(Broken.arrow_down_2, size: 24),
                        onPressed: () => Navigator.pop(context),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: theme.colorScheme.onSurface.withValues(
                            alpha: 0.08,
                          ),
                        ),
                        child: IconButton(
                          icon: const Icon(Icons.more_horiz_rounded, size: 20),
                          onPressed: _showMoreMenu,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: FadeTransition(
                  opacity: _fadeAnim,
                  // 横屏左列除顶部按钮外全是封面区（下方没有标题/播控），
                  // 把列高作为封面上限 + 铺满列宽，让封面尽量放大（#110）。
                  child: LayoutBuilder(
                    builder: (context, artBox) => Center(
                      child: _buildArtworkOrLyrics(
                        accent,
                        theme,
                        isDark,
                        artworkMaxSize: artBox.maxHeight,
                        fillArtworkWidth: true,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          flex: 1,
          child: Column(
            children: [
              _immersiveChrome(
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Text(
                    _allSongs.isNotEmpty
                        ? '${_currentIndex + 1} / ${_allSongs.length}'
                        : '1 / 1',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      color: accent,
                      letterSpacing: 1.0,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: FadeTransition(
                  opacity: _fadeAnim,
                  // 横屏矮视口兜底（部分机型大字体缩放/大刘海+导航条仍会溢出），
                  // 三层保险：① 右列文本缩放钳制 ≤1.2；② pinned 块 maxHeight =
                  // 右列总高，超出即整块内部滚动（正常机型滚不到）；③ 空间不足
                  // 优先压缩上方歌词区，播放控制必须完整可见。
                  child: LayoutBuilder(
                    builder: (context, colBox) {
                      return Column(
                        children: [
                          Expanded(
                            child: SingleChildScrollView(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  _buildSingleLineLyrics(accent, theme, isDark),
                                ],
                              ),
                            ),
                          ),
                          _immersiveChrome(
                            ConstrainedBox(
                              constraints: BoxConstraints(
                                maxHeight: colBox.maxHeight,
                              ),
                              child: MediaQuery.withClampedTextScaling(
                                maxScaleFactor: 1.2,
                                child: SingleChildScrollView(
                                  physics: const ClampingScrollPhysics(),
                                  child: Padding(
                                    padding: const EdgeInsets.only(bottom: 6),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        // 标题（居中）+ 歌手；音质徽标并入本行右缘、
                                        // 与文件名垂直对齐（2026-10-30：移除无效收藏
                                        // 爱心；徽标自底部工具行 → 爱心行 → 此处，
                                        // 为底部工具行腾出一整行高度）。
                                        // 2026-12-17：与竖屏一致 —— 歌名+歌手同行
                                        // （居中、均跑马灯），文件格式徽标移到第二行。
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 24,
                                          ),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.center,
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Row(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.center,
                                                children: [
                                                  Expanded(
                                                    flex: 3,
                                                    child: MarqueeText(
                                                      text: _currentTitle,
                                                      textAlign:
                                                          TextAlign.center,
                                                      active: isPlaying,
                                                      scrollWhenPaused: true,
                                                      style: const TextStyle(
                                                        fontWeight:
                                                            FontWeight.w800,
                                                        fontSize: 18,
                                                        letterSpacing: 0.2,
                                                      ),
                                                    ),
                                                  ),
                                                  const SizedBox(width: 8),
                                                  Expanded(
                                                    flex: 1,
                                                    child: MarqueeText(
                                                      text: _getDisplayArtist(),
                                                      textAlign:
                                                          TextAlign.left,
                                                      active: isPlaying,
                                                      scrollWhenPaused: true,
                                                      style: TextStyle(
                                                        fontSize: 13,
                                                        color: theme
                                                            .colorScheme
                                                            .onSurface
                                                            .withValues(
                                                              alpha: 0.6,
                                                            ),
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 4),
                                              AudioQualityBadge(
                                                audioPath: _currentPath,
                                                accentColor: accent,
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 24,
                                          ),
                                          child: AudioWaveformWidget(
                                            position: position,
                                            duration: duration,
                                            isPlaying: isPlaying,
                                            accentColor: accent,
                                            visualizer:
                                                AudioVisualizerService.instance,
                                            showSpectrum: _spectrumEnabled,
                                            compact: true,
                                            onSeekStart: () => isSeeking = true,
                                            onSeekCancel: () =>
                                                isSeeking = false,
                                            onSeek: (d) {
                                              isSeeking = false;
                                              setState(() => position = d);
                                              player.seek(d);
                                            },
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        AudioControlsWidget(
                                          isPlaying: isPlaying,
                                          compact: true,
                                          onPlayPause: () =>
                                              player.playOrPause(),
                                          onPrevious: _allSongs.length > 1
                                              ? _playPrevious
                                              : null,
                                          onNext: _allSongs.length > 1
                                              ? _playNext
                                              : null,
                                          onShowLyrics: _showLyricModeMenu,
                                          onShowSleepTimer:
                                              _showSleepTimerSheet,
                                          onShowEqualizer: _showEqualizerSheet,
                                          onShowQueue: () =>
                                              _showQueueSheet(accent),
                                          onShowOnlineSearch:
                                              _showOnlineSearchSheet,
                                          playbackMode: _playbackMode,
                                          onPlaybackModeSelected:
                                              _selectPlaybackMode,
                                          accentColor: accent,
                                          lyricsDisplayMode: _lyricsDisplayMode,
                                          audioPath: _currentPath,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
