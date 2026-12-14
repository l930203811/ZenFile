import '../../services/remote/smart_fallback_client.dart';
import 'dart:async';
import 'dart:io' show Platform;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../services/webdav_debug_log.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../providers/file_manager_provider.dart';
import '../../models/network_connection_model.dart';
import '../../services/network_connections_service.dart';
import '../../services/remote_guard_service.dart';
import '../../providers/media_provider.dart';
import '../../core/icon_fonts/broken_icons.dart';
import '../widgets/quick_categories_grid.dart';
import '../widgets/circled_back_button.dart';
import '../widgets/liquid_bottom_bar.dart'
    show kLiquidBarHeight, kLiquidNavBottomGap, kLiquidNavTopGap;
import '../widgets/liquid_pressable.dart';
import '../widgets/shell_metrics_stable.dart';
import '../widgets/zenfile_bottom_nav_bar.dart';
import 'all_recent_files_screen.dart';
import '../../services/preferences_service.dart';
import '../../services/build_trigger_counter.dart';
import '../../services/share_intent_service.dart';
import '../../services/startup_gate.dart';
import '../../services/intent_handler_service.dart';
import '../widgets/zenfile_drawer.dart';
import '../widgets/favorites_sheet.dart';
import '../widgets/sort_modal.dart';
import 'directory_screen.dart';
import 'transfers_screen.dart';
import 'more_settings_screen.dart';
import 'toolbox_screen.dart';
import 'global_search_screen.dart';
import '../navigation/shell_navigator.dart';
import 'package:zenfile/l10n/generated/app_localizations.dart';

class HomeScreen extends StatefulWidget {
  final VoidCallback toggleTheme;

  /// 当前主题模式（跟随系统/浅色/深色）：顶栏主题按钮按它决定图标与提示，
  /// 三态循环由 main.dart 的 toggleTheme 驱动，本组件只做展示。
  final ThemeMode themeMode;
  const HomeScreen({
    super.key,
    required this.toggleTheme,
    required this.themeMode,
  });

  // —— 跨路由 tab 切换请求（「导航栏常驻其他页面」）——
  //
  // 常驻底栏（PersistentNavBarScope）随设置重组的子页面一起落在**全屏路由**里，
  // 其上没有本页的 IndexedStack，底栏点击只能经静态通知器转交宿主：State 里的
  // 监听回调先 popUntil 回首页根路由，再执行既有的切页 / 槽位打开逻辑（见
  // _onPendingTabSwitch）。编码：0-3 = 内置 tab 序号；
  // pendingSlotTabBase + 槽位号 = 自定义槽位 tab；-1 = 无请求。
  static final ValueNotifier<int> pendingTabSwitch = ValueNotifier<int>(-1);
  static const int pendingSlotTabBase = 100;

  /// 常驻底栏点击**内置 tab**（PersistentNavBarScope 回调，跨路由转交宿主）。
  static void requestCrossRouteTabSwitch(int tabIndex) {
    pendingTabSwitch.value = tabIndex;
  }

  /// 常驻底栏点击**自定义槽位 tab**（PersistentNavBarScope 回调，跨路由转交宿主）。
  static void requestCrossRouteSlotEntry(int slot) {
    pendingTabSwitch.value = pendingSlotTabBase + slot;
  }

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  int _currentIndex = 0;
  // 当前高亮的「自定义底部槽位」（承载页面的槽位，如最近页 / 分类入口页）；-1 = 无。
  // 内置 tab 的高亮由 _currentIndex 决定；两者互斥 —— 只要 _activeBottomSlot != -1，
  // 内置 tab 一律不高亮（见 _buildTabItem），避免同时出现两个高亮 tab。
  int _activeBottomSlot = -1;
  // 由底部槽位打开的壳内页面栈（存槽位号）：打开时入栈、返回时出栈，高亮始终等于栈顶
  // 槽位。用于「从槽位 A 的页面里再打开槽位 B 的页面」时把高亮让给 B，B 退出后再还给 A。
  final List<int> _slotPageStack = <int>[];
  DateTime? _lastBackPressTime;
  bool _isRefreshing = false;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  // 缓存屏幕宽度，仅在尺寸真正变化时更新；build 不再读取 MediaQuery，
  // 避免键盘弹起时 viewInsets 逐帧变化触发整个 home_screen 重建。
  double _screenW = 0;
  // 双指滑动检测
  final Map<int, Offset> _activePointers = {};
  Offset? _dualFingerStartCenter;
  // 单指滑动追踪（用 Listener 而非 GestureDetector，避免手势竞技场冲突）
  Offset? _singleFingerStart;
  Offset? _singleFingerLast;
  DateTime? _singleFingerStartTime;
  DateTime? _singleFingerLastTime;
  // 本次手势期间是否真的发生过「文件长按拖拽」。v1.1.41 用 fileDragInteracting
  // 在 down 阶段就掐断追踪，而该标志在任一文件项按下时即置位，导致落在文件上的
  // 正常滑动永远不触发切页（浏览页绝大部分面积都被文件项覆盖）。改为只在拖拽
  // 真正开始后才抑制，既保留防误触又恢复灵敏度。
  bool _dragStartedDuringGesture = false;
  // 内嵌设置页（第 4 页）是否处于搜索态。嵌套 PopScope 的 onPopInvoked 会被**全部**
  // 调用，设置页在搜索中处理返回（退出搜索）的同时，本页也会被调用一次 —— 这里据此
  // 让行，否则会在退出搜索时又弹出「再按一次退出」的提示。
  bool _settingsSearching = false;
  // 内嵌设置页是否已首次显示（惰性构建）。IndexedStack 会构建并布局**全部**子页，
  // 而设置页有 75 个卡片、build 里还 watch 了 FileManagerProvider —— 若一进 App 就
  // 建出来，分类页首帧和之后每次 provider 刷新都要白算一遍。首次切到第 4 页才创建。
  bool _settingsTabBuilt = false;
  // 浏览页（第 2 页）是否已首次显示（惰性构建）。IndexedStack 会构建并布局
  // **全部**子页，而浏览页是整棵树里最重的一页（标签栏 + 地址栏 + 文件列表
  // + 操作栏 + 多选栏）。解锁那一刻把它一起建出来，等于让 IME 收起动画和
  // 上千个 widget 的 build/layout 抢同一批帧 —— 实测就是「键盘慢慢缩回去」。
  bool _browseTabBuilt = false;
  static const int _browseTabIndex = 1;
  // 全局搜索「在设置中搜索」注入的查询词与请求序号：序号变化即要求设置页重新进入
  // 搜索态（用户可能在设置页手动退出过搜索，再点同一条结果也要能重新过滤）。
  String? _settingsTabQuery;
  int _settingsTabQueryId = 0;
  // 功能入口请求监听是否已注册（didChangeDependencies 可能被多次调用）。
  bool _featureRequestListenersAttached = false;
  // provider 引用：dispose 时要用它移除监听（那时不宜再用 context.read）。
  FileManagerProvider? _fmRef;
  static const double _dualFingerSwipeThreshold = 30.0;
  // 单指切页阈值：最小水平位移 / 免速度门槛的长位移 / 最小速度 / 边缘保护
  static const double _swipeMinDistance = 64.0;
  static const double _swipeLongDistance = 110.0;
  static const double _swipeMinVelocity = 260.0;
  static const double _swipeEdgeGuard = 36.0;
  // 底部导航第 1/2 个（分类/浏览）固定为滑动轴心；第 2/3 槽位可被自定义快捷方式页中的
  // 任意入口替换（长按槽位或该页配置区选择）。滑动切页仅保留 左抽屉→分类→浏览→右抽屉：
  // 左滑 分类→浏览、浏览→右抽屉；右滑 浏览→分类、分类→左抽屉；自定义槽位点击进入
  // （push 页面），不参与滑动。
  // 序号唯一定义在 zenfile_bottom_nav_bar.dart（底栏槽位映射与常驻底栏高亮共用）。
  static const int _settingsTabIndex = kZenFileSettingsTabIndex;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // 桌面快捷方式 / Intent 冷启动：直接落到远程 tab（1），浏览页不构建，
    // 由连接建立期间转圈占位——避免先建浏览页再切远程时的白屏闪烁。
    final hasPendingShortcut = RemoteShortcutGate.pending.value != null;
    if (hasPendingShortcut) {
      _launchingRemoteShortcut = true;
    }
    _currentIndex =
        (hasPendingShortcut ||
            context.read<FileManagerProvider>().defaultToBrowseScreen)
        ? 1
        : 0;
    // 默认停在浏览页时（设置里的开关）必须当帧就构建，否则首帧是空白。
    _browseTabBuilt = _currentIndex == _browseTabIndex;
    // 浏览操作栏折叠/展开时，4-tab 的顶角要在「方角（与操作栏拼成整块）」和
    // 「圆角（胶囊独立悬浮）」之间切换，同时本页要把它透传给 DirectoryScreen
    // 决定操作栏自己的下沿圆角 —— 两处必须同一帧改，所以监听放在这里。
    DirectoryScreen.browseBarExpanded.addListener(_onBrowseBarExpandedChanged);
    // 常驻底栏的跨路由切换请求：设置重组子页面（PersistentNavBarScope 包装）盖在
    // 首页之上时，底栏点击经静态通知器转回本页消费（dispose 时移除）。
    HomeScreen.pendingTabSwitch.addListener(_onPendingTabSwitch);
    // 外部分享（第三方「用其他应用打开」）：main.dart 只把原始 URI 投到闸门，
    // 由首页用**自己的 context** 处理 —— 这样 Navigator / provider / 切 tab
    // 通道都在，冷启动也不会「只停在分类页」。
    ShareIntentGate.pending.addListener(_onPendingShareIntent);
    RemoteShortcutGate.pending.addListener(_onPendingRemoteShortcut);
    if (RemoteShortcutGate.pending.value != null) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _onPendingRemoteShortcut(),
      );
    }
    if (ShareIntentGate.pending.value != null) {
      // 冷启动：闸门在首页挂载前就置位了（权限闸门 / 应用锁之后才轮到首页），
      // 挂载完成后立刻消费，用户不用再触发任何操作。
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _onPendingShareIntent(),
      );
    }
    // 应用级一次性初始化（恢复标签页 / 探测存储卷 / 载入首个目录）原先挂在
    // DirectoryScreen.initState 里。浏览页改成惰性构建后它未必会被创建，而
    // `FileManagerProvider.init()` 全项目只有那一个调用点，所以上移到这里。
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        debugPrint('[ZenFile] HomeScreen postFrame: enter');
        // 先取 provider：下面要跨 await，之后不能再碰 context。
        final fileManager = context.read<FileManagerProvider>();
        final mediaProvider = context.read<MediaProvider>();
        debugPrint('[ZenFile] HomeScreen postFrame: providers read ok');
        // ⚠️ manageExternalStorage 是 Android 专属权限：桌面端不支持会抛
        // MissingPluginException/UnsupportedError，之前它和 init() 同处一个
        // try 块且被 catch(_) 吞掉，导致桌面端 init() 从未执行 ⇒ 首页空白。
        // 因此：权限检查只在 Android 上做、单独隔离，init() 必须无条件执行。
        var hasFullPermission = false;
        if (Platform.isAndroid) {
          try {
            hasFullPermission =
                await Permission.manageExternalStorage.isGranted;
          } catch (_) {}
        }
        // 冷启动解锁瞬间先让输入法收完（详见 [StartupGate]）：init() 末尾会
        // 穷举首个目录、loadMedia() 会扫全量索引，与 IME 收起动画抢帧就是
        // 「密码输完进分类页，键盘慢慢缩回去」。
        await StartupGate.instance.waitIfSettling();
        await StartupGate.instance.waitForColdStartIdle();
        if (!mounted) return;
        debugPrint(
          '[ZenFile] HomeScreen postFrame: calling fileManager.init()',
        );
        await fileManager.init();
        _fileManagerReady = true;
        debugPrint('[ZenFile] HomeScreen postFrame: init() done');
        // ⚠️ 桌面端没有存储权限闸门：loadMedia 必须无条件执行（媒体/文档等
        // 分类数据全靠它触发的文件系统扫描）。Android 保持原语义——仅有
        // 「所有文件管理」权限才扫，避免无权限时白扫一遍。
        if (hasFullPermission || !Platform.isAndroid) {
          mediaProvider.loadMedia();
        }
      } catch (_) {}
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 缓存屏幕宽度。必须用**按 aspect 订阅**的 MediaQuery.sizeOf：
    // 旧的 MediaQuery.of(context) 会订阅整份 MediaQueryData —— 键盘 Insets
    // 动画期间每一帧都触发 didChangeDependencies + build，整个首页
    // （IndexedStack 里全部 tab + 底栏）跟着每帧重建；大存储多文件的设备上
    // 每帧重建要上百毫秒，软键盘就表现为「像幻灯片一样慢慢弹出」。
    // sizeOf 只在窗口尺寸真正变化（旋转 / 分屏）时才重新触发。
    _screenW = MediaQuery.sizeOf(context).width;
    final fileManager = context.read<FileManagerProvider>();
    // 全局搜索功能入口请求（在设置中搜索 / 刷新 / 排序 / 主题 / 自定义快捷方式）：
    // 注册一次即可，通过 provider 通道把请求转成首页已有的实现。
    _fmRef = fileManager;
    if (!_featureRequestListenersAttached) {
      _featureRequestListenersAttached = true;
      fileManager.settingsSearchRequestNotifier.addListener(
        _onSettingsSearchRequested,
      );
      fileManager.quickActionRequestNotifier.addListener(
        _onQuickActionRequested,
      );
    }
    // 检查是否需要从设置页面跳转到浏览标签。
    // ⚠️ 不要在这里复位布尔：ValueListenableBuilder 那条链才是唯一会消费
    // pending 目标目录的通道（这里复位后，本帧 build 读到 false，就变成
    // 「切了 tab 但没加载目标目录」）。只补一次强制通知，让监听器一定被触发。
    if (fileManager.navigateToBrowseTab) {
      fileManager.setNavigateToBrowseTab(true);
    }
  }

  @override
  void dispose() {
    DirectoryScreen.browseBarExpanded.removeListener(
      _onBrowseBarExpandedChanged,
    );
    HomeScreen.pendingTabSwitch.removeListener(_onPendingTabSwitch);
    ShareIntentGate.pending.removeListener(_onPendingShareIntent);
    RemoteShortcutGate.pending.removeListener(_onPendingRemoteShortcut);
    _fmRef?.settingsSearchRequestNotifier.removeListener(
      _onSettingsSearchRequested,
    );
    _fmRef?.quickActionRequestNotifier.removeListener(_onQuickActionRequested);
    WidgetsBinding.instance.removeObserver(this);
    // 回前台的媒体刷新延时定时器（见 didChangeAppLifecycleState）。
    _resumeRefreshTimer?.cancel();
    _resumeRefreshTimer = null;
    super.dispose();
  }

  /// 浏览操作栏折叠态变化：只影响 4-tab / 操作栏的**形状**，重建一次首页即可
  /// （滚动方向翻转时才触发，不是逐帧），由 [_navBarAttached] 统一判定。
  void _onBrowseBarExpandedChanged() {
    if (mounted) setState(() {});
  }

  /// 浏览操作栏与 4-tab 此刻是否「拼成一整块」（形状 / 描边 / 间距的唯一判定）。
  ///
  /// 必须与「4-tab 到底有没有落在底部、操作栏到底显不显示」严格对齐：
  /// 壳内页盖在上面、导航栏关掉、导航栏放在顶部、操作栏开关关闭、操作栏被
  /// 列表滚到折叠 —— 这些情况都不能拼，否则会剩一只「平顶胶囊」或两侧缺口。
  bool _navBarAttached({
    required bool showFloatingAddButton,
    required bool bottomNavBarEnabled,
    required bool persistentTabBar,
    required bool showBottomActionBar,
  }) =>
      _currentIndex == 1 &&
      !ShellNavigator.hasPages &&
      DirectoryScreen.browseBarExpanded.value &&
      showFloatingAddButton &&
      bottomNavBarEnabled &&
      persistentTabBar &&
      showBottomActionBar;

  String? _lastLocalTabId;
  final Map<String, String> _lastRemoteTabIdByConn = {};

  void _switchTab(int index) {
    // 壳内有页面（媒体分类页 / 最近页等）时，先收起它们再切页，
    // 避免「底栏已切 tab、内容区还停在壳内页面」的错位。
    if (ShellNavigator.hasPages) ShellNavigator.popAll();
    // 边界保护：IndexedStack 共 4 页（分类/文件/传输/设置），越界 index 直接忽略，
    // 避免 IndexedStack index 越界崩溃。
    if (index < 0 || index > _settingsTabIndex) return;
    // 标记设置页已激活：让 IndexedStack 在该槽位换成真正的设置页（惰性构建）。
    if (index == _settingsTabIndex) _settingsTabBuilt = true;
    // 浏览页同理（惰性构建）：第一次切过去时才真正创建，避免解锁那一帧
    // 把整页 build/layout 一起做完，和 IME 收起动画抢帧。
    if (index == _browseTabIndex) {
      _browseTabBuilt = true;
      if (mounted) {
        final provider = context.read<FileManagerProvider>();
        // 程序化「打开/复用远程连接后跳浏览页」：应落在远程目录上，跳过下面的
        // 「activeTab 是远程 → 强切本地 tab」逻辑。1.5s 窗口自动失效，
        // 不影响用户点底栏浏览 nav 时的既有行为（#83：显示本地 tab）。
        final justOpened = provider.isRemoteTabJustOpened;
        if (!justOpened && provider.activeTab.isRemote) {
          final rConnId = provider.activeTab.remoteConnection?.id;
          if (rConnId != null) {
            _lastRemoteTabIdByConn[rConnId] = provider.activeTab.id;
          }
          int targetIdx = -1;
          if (_lastLocalTabId != null) {
            targetIdx = provider.tabs.indexWhere(
              (t) => !t.isRemote && t.id == _lastLocalTabId,
            );
          }
          if (targetIdx == -1) {
            targetIdx = provider.tabs.indexWhere((t) => !t.isRemote);
          }
          if (targetIdx != -1) {
            provider.setActiveTab(targetIdx);
          } else {
            provider.addTab('/storage/emulated/0');
          }
        }
      }
    }
    if (_currentIndex == index) {
      // 同一内置页：仍要清掉「自定义槽位页面」的残留高亮（壳内页面已在上方 popAll 收起），
      // 否则会出现内置 tab 与自定义槽位同时高亮。
      if (_activeBottomSlot != -1 || _slotPageStack.isNotEmpty) {
        _slotPageStack.clear();
        setState(() => _activeBottomSlot = -1);
      }
      return;
    }
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    // 切到内置页：清空「槽位页面栈」与自定义槽位高亮，高亮交还内置 tab。
    _slotPageStack.clear();
    _activeBottomSlot = -1;
    setState(() => _currentIndex = index);
  }

  /// 消费常驻底栏的跨路由切换请求：回到首页根路由后再执行切换。
  ///
  /// 请求由 PersistentNavBarScope 里的底栏点击发出（内置 tab → 序号；自定义槽位
  /// → 100+槽位号）。先 popUntil 收起首页之上的全部全屏路由（设置重组页等），
  /// 再走既有的 [_switchTab] / [_openBottomTabEntry]，保证内置 tab 与自定义
  /// 槽位 tab 的行为与首页底栏点击**完全一致**。
  void _onPendingTabSwitch() {
    final code = HomeScreen.pendingTabSwitch.value;
    if (code < 0) return;
    // 先复位再执行：同一目标连续点击第二次也要能再次触发
    // （ValueNotifier 同值不通知，不复位就只会响应一次）。
    HomeScreen.pendingTabSwitch.value = -1;
    if (!mounted) return;
    // 收起首页之上的全屏路由，露出 HomeScreen（首页即根路由）。
    Navigator.of(
      context,
      rootNavigator: true,
    ).popUntil((route) => route.isFirst);
    if (code >= HomeScreen.pendingSlotTabBase) {
      final slot = code - HomeScreen.pendingSlotTabBase;
      // 与 _switchTab 同款收尾：壳内页面与槽位高亮先清空，再打开目标槽位。
      // （内置页型槽位配置会转 _switchTab；页面型槽位在首页内开壳内页并占高亮，
      //  动作型 / 弹窗型入口的后续跳转也都在首页上下文里完成。）
      if (ShellNavigator.hasPages) ShellNavigator.popAll();
      if (_activeBottomSlot != -1 || _slotPageStack.isNotEmpty) {
        _slotPageStack.clear();
        setState(() => _activeBottomSlot = -1);
      }
      _openBottomTabEntry(slot);
    } else {
      _switchTab(code);
    }
  }

  /// 消费外部分享（第三方「用其他应用打开」）。
  ///
  /// 只在这里处理、而且必须用**本页的 context**：
  ///  · main.dart 那边的 navigatorKey context 是 Navigator 自己，
  ///    `Navigator.of(它)`（非 root）取不到 NavigatorState，处理链会断在
  ///    popUntil（release 下空指针）—— 压缩包被加载进了浏览页、界面却停在
  ///    分类页，就是这个原因；
  ///  · 本页挂载后才有「切 tab / 定位目录」通道，分享处理完才能落到该去的页面。
  void _onPendingShareIntent() {
    final uri = ShareIntentGate.take();
    final action = ShareIntentGate.pendingAction;
    ShareIntentGate.pendingAction = null;
    if (uri == null || !mounted) return;
    unawaited(
      IntentHandlerService.handleIncomingIntent(
        context,
        uri,
        // VIEW（第三方「用其他应用打开」）免确认直接定位；SEND 仍弹选择框。
        fromView: action == 'android.intent.action.VIEW',
      ),
    );
  }

  bool _fileManagerReady = false;

  /// 快捷方式 / Intent 正在建立连接：浏览页区域显示转圈占位（冷启动直达远程
  /// 时不构建浏览页，避免白屏）。
  bool _launchingRemoteShortcut = false;

  void _onPendingRemoteShortcut() {
    final payload = RemoteShortcutGate.take();
    if (payload == null || !mounted) return;
    unawaited(_executeRemoteShortcut(payload));
  }

  Future<void> _executeRemoteShortcut(Map<String, String> payload) async {
    final query = (payload['connectionId'] ?? '').trim();
    if (query.isEmpty || !mounted) {
      if (mounted && _launchingRemoteShortcut) {
        setState(() => _launchingRemoteShortcut = false);
      }
      return;
    }
    if (mounted && !_launchingRemoteShortcut) {
      setState(() => _launchingRemoteShortcut = true);
    }
    final customPath = (payload['remotePath'] ?? '').trim();

    await NetworkConnectionsService.init();
    final all = NetworkConnectionsService.getConnections();
    final conn =
        all.where((c) => c.id == query).firstOrNull ??
        all
            .where((c) => c.name.trim().toLowerCase() == query.toLowerCase())
            .firstOrNull;
    if (conn == null || !mounted) {
      if (mounted && _launchingRemoteShortcut) {
        setState(() => _launchingRemoteShortcut = false);
      }
      return;
    }

    int waited = 0;
    while (!_fileManagerReady && waited < 5000 && mounted) {
      await Future.delayed(const Duration(milliseconds: 50));
      waited += 50;
    }
    if (!mounted) return;

    final normalizedPath = customPath.isNotEmpty
        ? (customPath.startsWith('/') ? customPath : '/$customPath')
        : '';

    final targetConn = normalizedPath.isNotEmpty
        ? NetworkConnectionModel(
            id: conn.id,
            name: conn.name,
            type: conn.type,
            host: conn.host,
            port: conn.port,
            username: conn.username,
            password: conn.password,
            rootPath: normalizedPath,
            protocol: conn.protocol,
            sshKeyPath: conn.sshKeyPath,
            sshKeyPassword: conn.sshKeyPassword,
            authMethod: conn.authMethod,
            proxyType: conn.proxyType,
            proxyHost: conn.proxyHost,
            proxyPort: conn.proxyPort,
            proxyUsername: conn.proxyUsername,
            proxyPassword: conn.proxyPassword,
            fallbackHost: conn.fallbackHost,
            fallbackPort: conn.fallbackPort,
            fallbackUseProxy: conn.fallbackUseProxy,
            showRouteIndicator: conn.showRouteIndicator,
            routePingIntervalSec: conn.routePingIntervalSec,
            showVpnIndicator: conn.showVpnIndicator,
          )
        : conn;

    // 冷启动后网络栈可能还没就绪（Wi-Fi 尚在关联 / VPN 拉起中），瞬态错误
    // （拒绝连接 / DNS 未解析 / 网络不可达）按递增退避重试，最多 4 次；
    // 非瞬态错误（认证失败等）立即终止。
    final shortcutProvider = context.read<FileManagerProvider>();
    if (!shortcutProvider.activeTab.isRemote) {
      _lastLocalTabId = shortcutProvider.activeTab.id;
    }
    final lastTabId = _lastRemoteTabIdByConn[conn.id];
    int existingIdx = -1;
    if (lastTabId != null) {
      existingIdx = shortcutProvider.tabs.indexWhere(
        (t) => t.isRemote && t.remoteConnection?.id == conn.id && t.id == lastTabId,
      );
    }
    if (existingIdx == -1) {
      existingIdx = shortcutProvider.tabs.lastIndexWhere(
        (t) => t.isRemote && t.remoteConnection?.id == conn.id,
      );
    }
    if (existingIdx != -1) {
      shortcutProvider.setActiveTab(existingIdx);
      // 复用远程 tab：随后的 _switchTab(1) 要落在远程目录上，
      // 豁免「activeTab 是远程 → 强切本地」逻辑。
      shortcutProvider.markRemoteTabJustOpened();
      if (mounted && _launchingRemoteShortcut) {
        setState(() => _launchingRemoteShortcut = false);
      }
      if (mounted) {
        if (_currentIndex != _browseTabIndex) {
          _switchTab(1);
        } else if (_activeBottomSlot != -1 || _slotPageStack.isNotEmpty) {
          _slotPageStack.clear();
          setState(() => _activeBottomSlot = -1);
        }
      }
      if (normalizedPath.isNotEmpty &&
          shortcutProvider.tabs[existingIdx].currentPath != normalizedPath) {
        await shortcutProvider.loadDirectory(normalizedPath);
      }
      return;
    }

    dynamic client;
    Object? lastError;
    for (int attempt = 0; attempt < 4; attempt++) {
      final candidate = NetworkConnectionsService.buildRemoteClient(targetConn);
      try {
        await candidate.connect();
        if (!mounted) {
          try {
            await candidate.disconnect();
          } catch (_) {}
          return;
        }
        await context.read<FileManagerProvider>().openRemoteTab(
          candidate,
          targetConn,
        );
        client = candidate;
        lastError = null;
        break;
      } catch (e) {
        lastError = e;
        try {
          await candidate.disconnect();
        } catch (_) {}
        final msg = e.toString().toLowerCase();
        final isTransient =
            msg.contains('connection refused') ||
            msg.contains('socketexception') ||
            msg.contains('failed host lookup') ||
            msg.contains('network is unreachable');
        if (!isTransient || attempt == 3 || !mounted) break;
        await Future.delayed(Duration(milliseconds: 500 * (attempt + 1)));
      }
    }

    if (mounted && _launchingRemoteShortcut) {
      setState(() => _launchingRemoteShortcut = false);
    }
    if (client != null && lastError == null) {
      if (mounted) {
        if (_currentIndex != _browseTabIndex) {
          _switchTab(1);
        } else if (_activeBottomSlot != -1 || _slotPageStack.isNotEmpty) {
          _slotPageStack.clear();
          setState(() => _activeBottomSlot = -1);
        }
      }
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            L10n.of(context).remote_shortcut_open_failed(
              conn.name,
              (lastError ?? 'Unknown error').toString(),
            ),
          ),
        ),
      );
    }
  }

  /// 全局搜索「在设置中搜索」：切到设置页并把查询词交给它过滤显示。
  void _onSettingsSearchRequested() {
    if (!mounted) return;
    final provider = context.read<FileManagerProvider>();
    final query = provider.pendingSettingsQuery;
    if (query == null || query.isEmpty) return;
    setState(() {
      _settingsTabQuery = query;
      _settingsTabQueryId = provider.settingsSearchRequestId;
    });
    _switchTab(_settingsTabIndex);
  }

  /// 全局搜索命中「刷新 / 排序 / 深色模式 / 自定义快捷方式」这类依赖当前浏览页
  /// 状态的入口时，复用本页已有实现执行（避免在搜索页里复制一份逻辑）。
  void _onQuickActionRequested() {
    if (!mounted) return;
    final provider = _fmRef;
    if (provider == null) return;
    switch (provider.pendingQuickAction) {
      case 'refresh':
        _handleRefresh();
        break;
      case 'sort':
        _switchTab(1);
        Future.delayed(const Duration(milliseconds: 300), () {
          if (!mounted) return;
          SortModal.show(context, provider);
        });
        break;
      case 'customize':
        _switchTab(0);
        Future.delayed(const Duration(milliseconds: 300), () {
          if (!mounted) return;
          QuickCategoriesGrid.showCustomizeDialog(
            context,
            (index) => _switchTab(index),
          );
        });
        break;
      case 'toggle_theme':
        widget.toggleTheme();
        break;
      default:
        break;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // ⚠️⚠️ **回前台的媒体刷新必须延后**（2026-11-27 修复）⚠️⚠️
      //
      // 真机日志（华为畅享 e20）实测：
      //   `[tap] 掉帧 1724ms (build 0ms, raster 6ms, vsync等待 1717ms, ...)`
      // ⇒ 回前台后 **UI 线程被整整占住 1.7 秒**；build 0ms / raster 6ms 说明
      // 这 1.7 秒**根本不在 Flutter 的构建/光栅里**，而是媒体刷新链路里的
      // 重活（MediaStore 全量查询 + 分类大小统计 + 全盘遍历）占住了主 isolate。
      // 那 1.7 秒里 Android 主线程不派发 MotionEvent、不处理 IME 按键
      // ⇒ **用户点任意按钮、点任意输入框都要点两次才响应**。
      //
      // 延后的目的：用户切回应用后的**第一次点击**必须落在完全空闲的界面上，
      // 不能正好撞上这段后台刷新。延后不影响功能——刷新的目的只是捡回
      // 在后台被改动的文件，晚 1.2 秒无感。
      _resumeRefreshTimer?.cancel();
      _resumeRefreshTimer = Timer(const Duration(milliseconds: 1200), () {
        _resumeRefreshTimer = null;
        if (!mounted) return;
        WebdavDebugLog.logAlways('[tap] 回到前台，触发媒体后台刷新');
        try {
          Permission.manageExternalStorage.isGranted.then((hasFullPermission) {
            if (hasFullPermission) {
              try {
                context.read<MediaProvider>().refreshMediaBackground();
              } catch (_) {}
            }
          });
        } catch (_) {}
      });
      // 回到前台时顺手给当前远程会话做一次体检：切后台期间底层 socket 常被
      // 系统/服务器回收（Dart 侧仍以为自己连着），不体检的话用户回来第一次
      // 操作必然失败、只能退出连接重进。fire-and-forget，内部自带超时。
      try {
        unawaited(
          context.read<FileManagerProvider>().checkActiveRemoteSession(),
        );
      } catch (_) {}
    }
  }

  /// 回前台的媒体刷新延时定时器（见 [didChangeAppLifecycleState]）。
  Timer? _resumeRefreshTimer;

  Future<void> _handleRefresh() async {
    if (_isRefreshing) return;
    _isRefreshing = true;
    try {
      await Future.wait([
        context.read<FileManagerProvider>().updateStorageSpace(),
        context.read<MediaProvider>().loadMedia(forceRefresh: true),
      ]);
    } catch (_) {
    } finally {
      if (mounted) {
        _isRefreshing = false;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(L10n.of(context).msge109d1ea),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 1),
          ),
        );
      }
    }
  }

  void _handleBackPress(BuildContext context) {
    final now = DateTime.now();
    if (_lastBackPressTime != null &&
        now.difference(_lastBackPressTime!) < const Duration(seconds: 2)) {
      _lastBackPressTime = null;
      SystemNavigator.pop();
    } else {
      _lastBackPressTime = now;
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            L10n.of(context).msg05cea075,
            style: TextStyle(fontSize: 14),
          ),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // 诊断计数（2026-11-27）：见 services/build_trigger_counter.dart。
    BuildTriggerCounter.homePageBuilds++;
    // ⚠️ 这里**必须**是 `context.select` 而不是 `context.watch`（2026-11-27 修复）。
    //
    // FileManagerProvider 里有 185 处 notifyListeners()，而 `context.watch` 会让
    // **每一次**通知都重建整个 HomeScreen（Scaffold + 抽屉 + 底栏 + body）。
    // 首页的**布局**真正依赖的只有下面 4 个布尔量；其余 provider 状态由各页面
    // 自己的 context.watch / Consumer 订阅（body 内那两个 Consumer 仍然订阅
    // 全量 provider，行为不变）。
    //
    // 旧写法让「选中了几个文件」「剪贴板里有什么」这类与首页布局无关的变化，
    // 也能把整棵首页重跑一遍 build —— 真机日志实测 build 侧就要 56ms。
    final navState = context
        .select<
          FileManagerProvider,
          ({
            bool showFloatingAddButton,
            bool bottomNavBarEnabled,
            bool persistentTabBar,
            bool showBottomActionBar,
          })
        >(
          (fm) => (
            showFloatingAddButton: fm.showFloatingAddButton,
            bottomNavBarEnabled: fm.bottomNavBarEnabled,
            persistentTabBar: fm.persistentTabBar,
            showBottomActionBar: fm.showBottomActionBar,
          ),
        );
    // 「底部控制台是否拼成整块」的唯一判定：4-tab 的顶角与本页操作栏的下沿
    // 圆角/描边都从这里取值，保证同帧一致（各算一遍必然错一帧）。
    final navAttached = _navBarAttached(
      showFloatingAddButton: navState.showFloatingAddButton,
      bottomNavBarEnabled: navState.bottomNavBarEnabled,
      persistentTabBar: navState.persistentTabBar,
      showBottomActionBar: navState.showBottomActionBar,
    );
    // 浏览页内的返回（返回上一级 / 远程根→本地根）由内部 directory_screen /
    // pane_browser 的 PopScope 与 provider.goBack 处理；home 层绝不在此弹出
    // 路由，否则会直接跳到分类页。分类页等非浏览 tab 的返回仍走下方 onPopInvoked。
    return PopScope(
      // 编辑路径态下禁止路由返回，交由下方 onPopInvoked 取消编辑并停留在浏览页
      canPop: false,
      onPopInvoked: (didPop) {
        if (didPop) return;
        // 壳内页面（媒体分类页 / 最近页等）优先：返回键先收起一层壳内页面，
        // 而不是直接切标签页或退出应用。
        if (ShellNavigator.hasPages) {
          ShellNavigator.popOne();
          return;
        }
        // 抽屉打开时优先关闭抽屉
        if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
          _scaffoldKey.currentState?.closeDrawer();
          return;
        }
        // 右侧菜单打开时优先关闭
        if (_scaffoldKey.currentState?.isEndDrawerOpen ?? false) {
          _scaffoldKey.currentState?.closeEndDrawer();
          return;
        }
        // 内嵌设置页搜索中：返回键只用于退出搜索（由设置页自己的 PopScope 处理），
        // 本层必须让行，否则会同时弹出「再按一次退出」。
        if (_currentIndex == _settingsTabIndex && _settingsSearching) return;
        // 浏览页路径栏处于编辑态时，返回键仅退出编辑并停留在浏览页（不切换标签页/不导航）
        if (_currentIndex == 1 &&
            context.read<FileManagerProvider>().isPathEditing) {
          context.read<FileManagerProvider>().exitPathEditing();
          return;
        }
        // 浏览页有选中状态时，清除选中而非切换页面
        if (_currentIndex == 1 &&
            context.read<FileManagerProvider>().isSelectionMode) {
          context.read<FileManagerProvider>().clearSelection();
          return;
        }
        if (_currentIndex == 1) {
          // 浏览页的返回（返回上一级 / 远程根→本地根 / 本地根→分类页）由内部
          // directory_screen 的 PopScope 与 provider.goBack 统一处理。home 层
          // 在此不再切换标签页或弹出路由，避免双 PopScope 叠加导致返回键跳到
          // 分类页。抽屉/编辑态/选中态已在上方单独处理。
          return;
        }
        // 非浏览 tab 的返回键处理：
        //  · 分类页（首页, index 0）→ 触发「再按一次退出应用」提示；
        //  · 其余 tab（设置 / 传输 / 自定义槽位承载的内置页等）→ 先回到分类页，
        //    而不是直接退出应用。符合底部 tab 应用的惯例：从任意次级页返回首页，
        //    仅首页按返回才退出。
        if (_currentIndex == 0) {
          _handleBackPress(context);
        } else {
          _switchTab(0);
        }
      },
      child: ShellMetricsStable(
        child: Scaffold(
          key: _scaffoldKey,
          // 键盘弹起时不再逐帧重排背后的重界面（文件列表/抽屉），避免"幻灯片式"
          // 慢弹与输入延迟。对话框(AlertDialog)自带 AnimatedPadding+viewInsets 会上移，
          // 底部弹窗同理，交互不受影响。
          resizeToAvoidBottomInset: false,
          // 内容延伸到底栏（4-tab / 浏览操作栏）后面：底栏不再是一条无内容的
          // 「空带」，列表从胶囊底下穿过、在两侧留白处可见 —— 消除「底板」观感。
          // Scaffold 会把 body 的 MediaQuery.padding.bottom 抬升到底栏总高，
          // 各页面按 paddingOf(context).bottom 留白即可不被永久遮挡。
          extendBody: true,
          drawer: ZenFileDrawer(
            toggleTheme: widget.toggleTheme,
            onNavigateTab: (index) => _switchTab(index),
            // 0.75 宽度：容纳「共 X GB，剩余 Y GB」容量副标题不被截断。
            width: _screenW * 0.75,
            // 左抽屉「收藏夹」一项：先收起抽屉，等关闭动画走完再弹底部面板。
            onOpenFavorites: _openFavoritesFromDrawer,
          ),
          // 右侧抽屉（endDrawer）已下线：收藏夹改为底部半屏面板。入口为
          // 左抽屉「收藏夹」一项 / 底部导航栏上滑（导航栏开启时）/
          // 浏览页底部操作栏上滑，统一走 FavoritesSheet.show。
          // 订阅「导航栏该不该藏」的两个来源：
          //  1) childSelectionMode —— 媒体分类页等进入多选，让页面自身操作栏贴底
          //     （而不是叠在 4-tab 上方）；
          //  2) childImmersive     —— 视频控制条 / 图片操作按钮被隐藏的沉浸态，
          //     整条收起把屏幕让给内容，控制条唤出时再显示。
          bottomNavigationBar: ListenableBuilder(
            listenable: ShellNavigator.navBarHidden,
            builder: (_, __) =>
                _buildNavBottomBar(navState.showBottomActionBar, navAttached),
          ),
          body: ShellBody(
            // ⚠️ 这里刻意**不再**套 Consumer<FileManagerProvider>（2026-11-27 修复）。
            //
            // 旧写法让 FileManagerProvider 的**每一次** notifyListeners()（本项目共
            // 185 处）都重建整个 body —— 也就是同时重建顶栏 + 全部 4 个 tab。
            // 真机日志实测 build 侧一次就要 56ms（掉帧 402ms = build 56 + raster 328）。
            //
            // 这层 Consumer 里**只有一个 build 期读取**：顶栏的 showBottomActionBar，
            // 它已经在上面的 context.select 里取到（navState.showBottomActionBar）。
            // 其余对 provider 的访问都在**指针回调 / microtask** 里，属于运行时调用，
            // 用 context.read 即可，不需要订阅。
            //
            // 各 tab 本来就自己订阅（详见下面 IndexedStack 处的逐条注释），所以去掉
            // 这层订阅后**刷新行为完全不变**，只是不再牵连与本次变化无关的界面。
            child: Builder(
              builder: (context) {
                return Listener(
                  onPointerDown: (event) {
                    final fileProvider = context.read<FileManagerProvider>();
                    // 地址栏（面包屑）或分类网格的交互不触发页面左右滑动切换：
                    // 起点落在面包屑/类别图标上时，内层 Listener 已先置位对应标志，
                    // 此处跳过本次手势追踪（仅登记指针以便 up 时正常清理）。
                    // 注意：此处刻意不拦截 fileDragInteracting。该标志在任一文件项
                    // 按下时即置位，若在此 return，落在文件上的滑动（浏览页绝大部分
                    // 面积）将永远拿不到起始点，表现为「左右滑动切页失效/极不灵敏」。
                    // 真正的拖拽抑制下移到 move/up 阶段按「拖拽是否真的开始」判定。
                    if (fileProvider.breadcrumbInteracting ||
                        fileProvider.categoryReorderInteracting ||
                        fileProvider.tabBarInteracting) {
                      _activePointers[event.pointer] = event.position;
                      return;
                    }
                    _activePointers[event.pointer] = event.position;
                    if (_activePointers.length == 1) {
                      // 单指开始追踪
                      _dragStartedDuringGesture = false;
                      _singleFingerStart = event.position;
                      _singleFingerLast = event.position;
                      _singleFingerStartTime = DateTime.now();
                      _singleFingerLastTime = DateTime.now();
                    } else if (_activePointers.length == 2) {
                      // 双指开始追踪
                      _singleFingerStart = null;
                      _singleFingerLast = null;
                      final positions = _activePointers.values.toList();
                      _dualFingerStartCenter = Offset(
                        (positions[0].dx + positions[1].dx) / 2,
                        (positions[0].dy + positions[1].dy) / 2,
                      );
                    }
                  },
                  onPointerMove: (event) {
                    if (_activePointers.containsKey(event.pointer)) {
                      _activePointers[event.pointer] = event.position;
                    }
                    final fp = context.read<FileManagerProvider>();
                    // 分类页拖拽排序期间：放弃本次单指滑动追踪，避免误触切页
                    if (fp.categoryReorderInteracting) {
                      _singleFingerStart = null;
                      _singleFingerLast = null;
                      return;
                    }
                    // 文件长按拖拽「真正开始」后：放弃本次滑动追踪。仅凭
                    // fileDragInteracting 不够——它在任一文件项按下时就置位，
                    // 会把正常滑动一并误杀（v1.1.41 切页迟钝的根因）。
                    if (fp.isDragging) {
                      _dragStartedDuringGesture = true;
                      _singleFingerStart = null;
                      _singleFingerLast = null;
                      return;
                    }
                    if (_activePointers.length == 1 &&
                        _singleFingerLast != null) {
                      _singleFingerLast = event.position;
                      _singleFingerLastTime = DateTime.now();
                    }
                  },
                  onPointerUp: (event) {
                    // 双指滑动处理
                    if (_activePointers.length == 2 &&
                        _dualFingerStartCenter != null) {
                      final fileProvider = context.read<FileManagerProvider>();
                      if (fileProvider.enableDualFingerSwipe) {
                        final positions = _activePointers.values.toList();
                        final endCenter = Offset(
                          (positions[0].dx + positions[1].dx) / 2,
                          (positions[0].dy + positions[1].dy) / 2,
                        );
                        final deltaX =
                            endCenter.dx - _dualFingerStartCenter!.dx;
                        if (deltaX < -_dualFingerSwipeThreshold) {
                          // 向左滑动：分类→浏览（滑动仅三态：左抽屉→分类→浏览，传输/设置
                          // 等自定义槽位不参与滑动）。浏览页再左滑不动作 —— 右侧抽屉已下线，
                          // 收藏夹改由「底部导航栏 / 浏览页底部操作栏」上滑唤起。
                          if (_currentIndex < 1) {
                            _switchTab(_currentIndex + 1);
                          }
                        } else if (deltaX > _dualFingerSwipeThreshold) {
                          // 向右滑动：分类页开左抽屉，浏览页切回分类
                          if (_currentIndex == 0) {
                            _scaffoldKey.currentState?.openDrawer();
                          } else {
                            if (!fileProvider.isSelectionMode) {
                              _switchTab(0);
                              context
                                  .read<MediaProvider>()
                                  .refreshMediaBackground();
                            }
                          }
                        }
                      }
                    }
                    // 单指滑动处理（Listener 级别，不进入手势竞技场）
                    if (_activePointers.length == 1 &&
                        _singleFingerStart != null) {
                      final fileProvider = context.read<FileManagerProvider>();
                      // 本次手势真的拖拽过文件 / 正在拖拽 / 分类排序拖拽：不切页
                      if (_dragStartedDuringGesture ||
                          fileProvider.isDragging ||
                          fileProvider.categoryReorderInteracting) {
                        _singleFingerStart = null;
                        _singleFingerLast = null;
                      } else if (fileProvider.enableSingleFingerSwipe) {
                        // 用缓存的 _screenW：在事件回调里调 MediaQuery.of 同样会注册
                        // 整份依赖（didChangeDependencies 所在的 element），后果同上。
                        final screenWidth = _screenW;
                        final startX = _singleFingerStart!.dx;
                        // 屏幕边缘留给系统返回手势，不处理
                        if (startX >= _swipeEdgeGuard &&
                            startX <= screenWidth - _swipeEdgeGuard) {
                          final endPos = _singleFingerLast ?? event.position;
                          final dx = endPos.dx - _singleFingerStart!.dx;
                          final dy = endPos.dy - _singleFingerStart!.dy;
                          // 明显竖向滚动不切页；给 1.2 倍斜向容差，避免斜划被吞掉
                          final horizontalDominant = dy.abs() <= dx.abs() * 1.2;
                          // 最小水平位移 64px（v1.1.41 为 80px，偏迟钝）
                          if (horizontalDominant &&
                              dx.abs() >= _swipeMinDistance) {
                            // 速度按「整段手势时长」计算。v1.1.41 用的是「最后一次
                            // move 到抬手」的间隔，抬手前稍作停顿速度就趋近 0，
                            // 导致明明滑了很远也不切页——这是迟钝的第二大来源。
                            final startT =
                                _singleFingerStartTime ?? DateTime.now();
                            final lastT =
                                _singleFingerLastTime ?? DateTime.now();
                            final totalMs = lastT
                                .difference(startT)
                                .inMilliseconds;
                            final velocity = totalMs > 0
                                ? (dx / totalMs) * 1000
                                : 0.0; // px/s
                            // 快速轻扫 或 慢速长划（位移够大即忽略速度门槛）
                            if (velocity.abs() >= _swipeMinVelocity ||
                                dx.abs() >= _swipeLongDistance) {
                              if (dx < 0) {
                                // 向左滑动：分类→浏览（滑动仅三态：左抽屉→分类→浏览，传输/
                                // 设置等自定义槽位不参与滑动）。浏览页再左滑不动作。
                                if (_currentIndex < 1) {
                                  _switchTab(_currentIndex + 1);
                                }
                              } else {
                                // 向右滑动：分类页开左抽屉，浏览页切回分类
                                if (_currentIndex == 0) {
                                  _scaffoldKey.currentState?.openDrawer();
                                } else {
                                  if (!fileProvider.isSelectionMode) {
                                    _switchTab(0);
                                    context
                                        .read<MediaProvider>()
                                        .refreshMediaBackground();
                                  }
                                }
                              }
                            }
                          }
                        }
                      }
                    }
                    _activePointers.remove(event.pointer);
                    if (_activePointers.length < 2) {
                      _dualFingerStartCenter = null;
                    }
                    if (_activePointers.isEmpty) {
                      _singleFingerStart = null;
                      _singleFingerLast = null;
                      _singleFingerStartTime = null;
                      _dragStartedDuringGesture = false;
                      // 分类拖拽排序结束：恢复左右滑动切页能力。
                      // 必须在 home 手势处理完（含切页判定）后才清，否则会与 onReorderEnd
                      // 竞争，导致抬起瞬间标志已 false 而被误判为「非拖拽」触发切页。
                      context
                          .read<FileManagerProvider>()
                          .setCategoryReorderInteracting(false);
                    }
                  },
                  onPointerCancel: (event) {
                    _activePointers.remove(event.pointer);
                    if (_activePointers.length < 2) {
                      _dualFingerStartCenter = null;
                    }
                    if (_activePointers.isEmpty) {
                      _singleFingerStart = null;
                      _singleFingerLast = null;
                      _singleFingerStartTime = null;
                      _dragStartedDuringGesture = false;
                      // 分类拖拽排序结束：恢复左右滑动切页能力。
                      // 必须在 home 手势处理完（含切页判定）后才清，否则会与 onReorderEnd
                      // 竞争，导致抬起瞬间标志已 false 而被误判为「非拖拽」触发切页。
                      context
                          .read<FileManagerProvider>()
                          .setCategoryReorderInteracting(false);
                    }
                  },
                  child: Column(
                    children: [
                      ListenableBuilder(
                        listenable: ShellNavigator.navBarHidden,
                        builder: (_, __) =>
                            _buildNavTopBar(navState.showBottomActionBar),
                      ),
                      Expanded(
                        // ⚠️ 这里刻意**不再**套 Consumer<FileManagerProvider>（2026-11-27 修复）。
                        //
                        // 旧写法让 FileManagerProvider 的**每一次** notifyListeners()（共 185 处）
                        // 都重建整个 IndexedStack —— 也就是**同时重建全部 4 个 tab**
                        // （分类网格 / 浏览页文件列表 / 传输页 / 设置页）。真机日志实测
                        // build 侧一次就要 56ms。
                        //
                        // 而每个 tab 本来就自己订阅了：
                        // · DirectoryScreen.build → Consumer<FileManagerProvider>（directory_screen.dart:1549）
                        // · QuickCategoriesGrid → Consumer + watch（quick_categories_grid.dart:2430 / 3138，
                        //   后者注释明写「自身订阅 provider，不依赖祖先是否 watch」）
                        // · MoreSettingsScreen → context.watch（more_settings_screen.dart:196）
                        // · TransfersScreen → 根本不读 FileManagerProvider
                        // 所以去掉这层订阅，各 tab 的刷新行为**完全不变**，只是不再牵连
                        // 与本次变化无关的另外 3 个 tab。
                        child: Builder(
                          builder: (context) {
                            // 这里只取实例做**运行时**调用（microtask 里读 pendingBrowsePath 等），
                            // 不订阅 —— 订阅交给各自的 tab。
                            final provider = context
                                .read<FileManagerProvider>();
                            return ValueListenableBuilder<bool>(
                              valueListenable:
                                  provider.navigateToBrowseTabNotifier,
                              builder: (context, shouldNavigate, __) {
                                if (shouldNavigate) {
                                  // 使用 microtask 确保在当前 build 完成后立即切换。
                                  // 注意：无论当前是否已在浏览标签都执行——若已在该标签，
                                  // _switchTab(1) 为 no-op，但仍会消费 pending 导航（加载目录 + 高亮），
                                  // 使“分类页/最近页/浏览页”任意入口的定位行为完全一致。
                                  scheduleMicrotask(() {
                                    if (mounted) {
                                      _switchTab(1);
                                      provider.setNavigateToBrowseTab(false);
                                      // 消费 pending 浏览导航。
                                      // ⚠️ pending 目录的加载必须放进 addPostFrameCallback：
                                      // 浏览 tab 是惰性构建的，首次进入时 _switchTab(1) 触发的
                                      // 本帧重建里 DirectoryScreen 才真正 mount。若在 microtask
                                      // 里同步 loadDirectory（zip:// 虚拟路径等异步加载），目录
                                      // 加载与浏览页首帧构建时序交叠——加载完成晚于首帧时页面
                                      // 仍显示 remembered/默认目录，表现为「点了压缩包却停在
                                      // 普通目录」。postFrame 保证加载发生在 DirectoryScreen
                                      // 完成首次 build 之后，任何入口（分类页/浏览页/所在位置）
                                      // 的定位行为都一致。
                                      // 先在 microtask 内取值并闭环 pending 状态（防残留被后续
                                      // 导航串台），postFrame 只负责执行加载（纯 provider 调用，
                                      // 不碰 context；mounted 仅作防御）。
                                      if (provider.pendingBrowsePath != null) {
                                        final targetPath =
                                            provider.pendingBrowsePath!;
                                        final highlightPaths =
                                            provider.pendingHighlightedPaths;
                                        provider.clearPendingBrowseNavigation();
                                        WidgetsBinding.instance
                                            .addPostFrameCallback((_) {
                                              if (!mounted) return;
                                              provider.loadDirectory(
                                                targetPath,
                                              );
                                              provider.setHighlightedPaths(
                                                highlightPaths,
                                              );
                                            });
                                      }
                                    }
                                  });
                                }
                                return IndexedStack(
                                  index: _currentIndex,
                                  children: [
                                    _buildHomeTab(),
                                    if (!_browseTabBuilt)
                                      const SizedBox.shrink()
                                    else if (_launchingRemoteShortcut)
                                      // 快捷方式 / Intent 冷启动：连接建立期间转圈占位，
                                      // 不构建整个浏览页（避免白屏闪烁）。
                                      const Center(
                                        child: CircularProgressIndicator(),
                                      )
                                    else
                                      DirectoryScreen(
                                        toggleTheme: widget.toggleTheme,
                                        onNavigateTab: (index) =>
                                            _switchTab(index),
                                        onOpenDrawer: () => _scaffoldKey
                                            .currentState
                                            ?.openDrawer(),
                                        onRefresh: () => _handleRefresh(),
                                        // IndexedStack 会构建全部子页，浏览页的 PopScope 也会注册到
                                        // 本页同一个 route 上并被返回键触发；必须告诉它「现在是不是
                                        // 当前显示页」，否则在分类页按返回时它会把壳内页面的返回当作
                                        // 浏览页后退，走到 _switchTab(0) → ShellNavigator.popAll()，
                                        // 直接清空壳内栈（从查看器返回却跳回分类页）。
                                        isActive: _currentIndex == 1,
                                        // 与 4-tab 拼成整块时，本页操作栏只圆上角、不画底边描边。
                                        navBarAttached: navAttached,
                                      ),
                                    TransfersScreen(
                                      onNavigateTab: (index) =>
                                          _switchTab(index),
                                    ),
                                    // 第 4 页「设置」：内嵌渲染（不再 push 全屏路由）。
                                    // embedded=true 才会隐藏返回箭头并关掉 Scaffold/AppBar 的 primary
                                    // 状态栏占位；onSearchActiveChanged 供返回键去重（见 _settingsSearching）。
                                    // 未首次进入时用占位：避免一启动就构建/布局这 75 个卡片（惰性构建）。
                                    if (!_settingsTabBuilt)
                                      const SizedBox.shrink()
                                    else
                                      MoreSettingsScreen(
                                        embedded: true,
                                        // 由全局搜索「在设置中搜索」注入的查询词与请求序号。
                                        initialQuery: _settingsTabQuery,
                                        searchRequestId: _settingsTabQueryId,
                                        onSearchActiveChanged: (v) =>
                                            _settingsSearching = v,
                                      ),
                                  ],
                                );
                              },
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  /// 连接 / 设置页处于「全屏显示」：这两页不是文件浏览页，顶栏
  /// （抽屉 / 搜索 / 常用功能的工具按钮行）整条隐藏，观感对齐它们的子页面
  /// 进入全屏时的状态。返回分类页靠系统返回键（_currentIndex != 0 → _switchTab(0)），
  /// 搜索 / 抽屉回到分类页后仍可用。
  ///
  /// 注意只针对**工具按钮行**：4-tab（无论落在顶栏还是底栏）的显隐仍由
  /// 「导航栏总开关 + 导航栏常驻其他页面」两条规则管辖（见 _buildNav*Bar 其余分支）。
  bool get _fullScreenChromeHidden =>
      _currentIndex == 2 || _currentIndex == _settingsTabIndex;

  /// 连接 / 设置页的全屏头部：圆圈返回按钮（回分类页）+ 页面标题。
  ///
  /// 样式对齐设置子页面的 AppBar：标题位置与字号取全局 [appBarTheme] 的
  /// titleTextStyle（20 / w600），返回按钮为带圆形底的 [CircledBackButton]
  /// ——设置子页面里仍以裸 IconButton 呈现的，统一替换为同款组件。
  /// 本头部挂在顶栏槽位（或 4-tab 上方），状态栏安全区在这里自己吃掉。
  Widget _buildFullScreenHeader() {
    final title = _currentIndex == _settingsTabIndex
        ? L10n.of(context).ui_personalize_settings
        : L10n.of(context).ui_transfers;
    final titleStyle =
        Theme.of(context).appBarTheme.titleTextStyle ??
        TextStyle(
          color: Theme.of(context).colorScheme.onSurface,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        );
    return Padding(
      padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
      child: SizedBox(
        height: kToolbarHeight,
        child: Row(
          children: [
            CircledBackButton(onPressed: () => _switchTab(0)),
            const SizedBox(width: 8),
            Expanded(child: Text(title, style: titleStyle)),
            const SizedBox(width: 16),
          ],
        ),
      ),
    );
  }

  /// 顶栏：位置=底部时显示工具按钮行（左抽屉 / 全局搜索 / 常用功能 5 项 / 设置），
  /// 位置=顶部时显示 4-tab 导航。
  ///
  /// 「导航栏」总开关只隐藏 **4-tab 那条** —— 工具按钮行永远保留，它是抽屉 /
  /// 搜索 / 刷新等操作的唯一入口。原实现只按底栏判开关，于是「位置=顶部 + 关闭
  /// 导航栏」会把底栏的工具按钮行藏掉、4-tab 反而留在顶部。
  /// （例外：连接 / 设置页全屏显示，工具按钮行也隐藏，见 [_fullScreenChromeHidden]。）
  Widget _buildNavTopBar(bool bottomTabs) {
    // atTop：本栏落在顶栏槽位 —— 不能吃底部安全区（body 在 extendBody 下的
    // padding.bottom 等于底栏总高，吃掉会在栏底多铺一条同色空带）。
    if (bottomTabs) {
      // 连接 / 设置页全屏显示：工具按钮行整条隐藏，替换为「圆圈返回 + 页面标题」
      // 头部（样式对齐设置子页面的 AppBar，见 [_buildFullScreenHeader]）。
      if (_fullScreenChromeHidden) {
        return _buildFullScreenHeader();
      }
      return _buildTopBarRow(atTop: true);
    }
    // 多选操作栏覆盖 4-tab：选择模式（长按多选）时隐藏顶栏 4-tab，
    // 与底栏行为保持一致；壳内页面（媒体分类页等）的局部多选态同理。
    // ⚠️ 本方法由 ListenableBuilder 的 builder 闭包调用（build L702），
    // 此刻 HomeScreen 元素不在 build ⇒ 禁用 context.select（provider 断言会炸，
    // Windows debug 红屏）。响应性由 build() 顶部的 context.watch 整体订阅兜住。
    if (ShellNavigator.childSelectionMode.value ||
        ShellNavigator.childImmersive.value ||
        context.read<FileManagerProvider>().isSelectionMode) {
      return SizedBox(height: MediaQuery.paddingOf(context).top);
    }
    // 4-tab 在顶栏：关闭时整条收起，只留状态栏高度的空白，
    // 免得下面的内容被状态栏压住。
    if (!context.read<FileManagerProvider>().bottomNavBarEnabled) {
      return SizedBox(height: MediaQuery.paddingOf(context).top);
    }
    // 「导航栏常驻其他页面」关闭时，除分类页（index 0）外的所有 home tab
    // （浏览 / 连接 / 设置）作为「其他页面」不显示导航栏（4-tab），与深层 /
    // 全屏页一致，呈全屏显示；仅分类页始终显示（无论常驻开关）。
    if (_currentIndex != 0 &&
        !context.read<FileManagerProvider>().persistentTabBar) {
      // 连接 / 设置页：4-tab 隐藏 ⇒ 顶部只放全屏头部。
      if (_fullScreenChromeHidden) {
        return _buildFullScreenHeader();
      }
      return SizedBox(height: MediaQuery.paddingOf(context).top);
    }
    // 4-tab 在顶栏 + 常驻开：连接 / 设置页在 4-tab 下方再补全屏头部
    // （返回 + 标题），分类页维持原样。
    if (_fullScreenChromeHidden) {
      return Column(
        children: [_buildFullScreenHeader(), _buildBottomTabs(atTop: true)],
      );
    }
    return _buildBottomTabs(atTop: true);
  }

  /// 分类页网格的底部预留高度：底栏胶囊总高与 Scaffold 注入的 body 底部
  /// inset 取**较大者**——注入生效的机型按注入值留白（不双重叠加），
  /// 注入不生效的机型（半透明底栏）按显式总高留白（不再遮挡）。
  double _categoryGridBottomReserve(BuildContext context) {
    final mqBottom = MediaQuery.paddingOf(context).bottom;
    final gestureBar = MediaQuery.viewPaddingOf(context).bottom;
    final reserve =
        gestureBar + kLiquidNavTopGap + kLiquidBarHeight + kLiquidNavBottomGap;
    return mqBottom > reserve ? mqBottom : reserve;
  }

  /// 底栏：与顶部栏按「导航栏位置」设置互换。
  /// 导航栏开启且 4-tab 落在底栏时，整条栏支持**上滑**唤起收藏夹面板
  /// （对齐 MT / NP 管理器书签的手势）。
  ///
  /// 导航栏关闭时**不再补那条「贴底透明上滑热区」**：它正好落在系统手势导航的
  /// 底部边缘识别区里，上滑会被系统抢走（真机实测：收藏夹弹不出来，还会误触系统
  /// 手势）。收藏夹入口因此改为：
  ///   · 分类页 → 只保留左抽屉「收藏夹」一项；
  ///   · 浏览页 → 底部操作栏上滑（见 DirectoryScreen._buildCollapsibleBrowseActionBar）。
  /// 这里只留「系统手势条高度」的空白，避免浏览操作栏被系统手势条压住。
  Widget _buildNavBottomBar(bool bottomTabs, bool attachedTop) {
    // ⚠️ 本方法由 ListenableBuilder 的 builder 闭包调用（build L518），
    // 此刻 HomeScreen 元素不在 build ⇒ 禁用 context.select（provider 断言会炸，
    // Windows debug 红屏）。响应性由 build() 顶部的 context.watch 整体订阅兜住。
    final navEnabled = context.read<FileManagerProvider>().bottomNavBarEnabled;
    // 多选操作栏覆盖 4-tab：任一页面进入选择模式（长按多选）时隐藏整条底栏
    // （4-tab 或工具按钮行），让页面自身 bottomNavigationBar 的多选操作栏落到
    // 屏幕最底部，而不是悬在导航栏上方。
    final selecting = context.read<FileManagerProvider>().isSelectionMode;
    if (selecting ||
        ShellNavigator.childSelectionMode.value ||
        ShellNavigator.childImmersive.value) {
      return SizedBox(height: MediaQuery.paddingOf(context).bottom);
    }
    // 位置=顶部：4-tab 在顶栏，底栏固定是工具按钮行。它不受总开关影响，
    // 否则「关掉导航栏」会把工具按钮行一起藏掉（它没有第二入口）。
    if (!bottomTabs) {
      // 连接 / 设置页全屏显示：工具按钮行（此刻挂在底栏槽位）同样整条隐藏，
      // 只留系统手势条高度，与顶栏槽位的处理对齐。
      if (_fullScreenChromeHidden) {
        return SizedBox(height: MediaQuery.paddingOf(context).bottom);
      }
      final bar = _buildTopBarRow(atTop: false);
      if (!navEnabled) return bar;
      return GestureDetector(
        behavior: HitTestBehavior.translucent,
        onVerticalDragEnd: _handleSwipeUpForFavorites,
        child: bar,
      );
    }
    if (!navEnabled) {
      return SizedBox(height: MediaQuery.paddingOf(context).bottom);
    }
    // 「导航栏常驻其他页面」关闭时，除分类页（index 0）外的所有 home tab
    // （浏览 / 连接 / 设置）作为「其他页面」不显示导航栏（4-tab），与深层 /
    // 全屏页一致，呈全屏显示；仅分类页始终显示（无论常驻开关）。这些页返回到
    // 分类页靠返回键逻辑（_currentIndex != 0 → _switchTab(0)），不靠底栏切回。
    if (_currentIndex != 0 &&
        !context.read<FileManagerProvider>().persistentTabBar) {
      return SizedBox(height: MediaQuery.paddingOf(context).bottom);
    }
    // 浏览页的操作栏与 4-tab 拼成一整块「底部控制台」：操作栏由 DirectoryScreen
    // 在自己的 bottomNavigationBar 里垫一段「本栏总高 − kLiquidNavTopGap」，顶到
    // 胶囊正上方**零间距**；两边在同帧切换圆角（本栏顶角收方、操作栏下沿收直）
    // 与描边，视觉上是一条从底部弹出来的整体。
    final tabBar = _buildBottomTabs(attachedTop: attachedTop);
    // 这里**不再**给 4-tab 槽位铺任何底色。
    //
    // 曾经为了消掉「胶囊左右多出一块更亮的底板」，在浏览页把槽位涂成纯黑去迁就
    // DirectoryScreen；代价是浏览页的 4-tab 比其他 tab 页更黑（深色模式下一眼可见），
    // 反而更像两套底栏。根因在背景色本身，不在槽位：DirectoryScreen 曾按
    // `brightness == dark` 无条件取纯黑，而外层 Scaffold 用的是
    // `theme.scaffoldBackgroundColor`（未开 AMOLED 时是深灰）。
    // 现在浏览页背景改回 `scaffoldBackgroundColor`（AMOLED 开关打开时它本身就是
    // 纯黑，见 AppTheme.getAmoledScaffoldBackground），内外层同色：
    //   · 4-tab 在**任何** tab 页都落在同一个底色上；
    //   · 操作栏的玻璃层底下也是它，两块半透明玻璃叠同一个底色 → 结果完全一致。
    return GestureDetector(
      // translucent：不拦截子级命中测试，图标 / 标签仍可正常点按。
      behavior: HitTestBehavior.translucent,
      onVerticalDragEnd: _handleSwipeUpForFavorites,
      child: tabBar,
    );
  }

  /// 底部导航栏上滑唤起收藏夹：
  /// 只认「向上」的快速滑动 —— 向下滑、慢速拖都不触发，避免和点按、横向切页抢手势。
  /// issue #85：用户可在收藏夹说明栏关闭该手势，避免系统手势导航误触。
  void _handleSwipeUpForFavorites(DragEndDetails details) {
    if (!PreferencesService.getSwipeUpToFavorites()) return;
    final velocity = details.primaryVelocity ?? 0;
    if (velocity < -260) _openFavoritesSheet();
  }

  /// 从左抽屉打开收藏夹：先收起抽屉，等关闭动画走完再弹面板，
  /// 否则抽屉收起与面板弹出两段动画会叠在一起。
  void _openFavoritesFromDrawer() {
    _scaffoldKey.currentState?.closeDrawer();
    Future.delayed(const Duration(milliseconds: 220), () {
      if (!mounted) return;
      _openFavoritesSheet();
    });
  }

  /// 弹出收藏夹面板（左抽屉「收藏夹」一项 / 底部导航栏上滑手势共用）。
  void _openFavoritesSheet() {
    if (!mounted) return;
    FavoritesSheet.show(
      context,
      provider: context.read<FileManagerProvider>(),
      onNavigateToBrowse: () => _switchTab(1),
    );
  }

  /// 顶部图标行：左抽屉 / 全局搜索 / 常用功能 5 项(刷新/排序/主题/单双窗口) / 设置。
  /// 全部只显示图标（紧凑按钮），文案以 tooltip 呈现。
  ///
  /// [atTop] 标明本栏当前挂在顶栏还是底栏槽位（导航栏位置可切换）：
  /// · 顶栏 → 只吃状态栏高度；底栏高度由各页自己留白；
  /// · 底栏 → 只吃手势条高度，不吃状态栏高度。
  Widget _buildTopBarRow({bool atTop = true}) {
    final theme = Theme.of(context);
    return Material(
      color: theme.appBarTheme.backgroundColor ?? theme.colorScheme.surface,
      elevation: 0,
      // ⚠️ 顶栏必须 `bottom: false`：本栏位于外层 Scaffold 的 body 里，而 body
      // 在 `extendBody: true` 下的 `MediaQuery.padding.bottom` 已被抬升为底栏
      // 总高（约 80dp）。SafeArea 默认连 bottom 一起吃，于是顶栏 Material 会在
      // 图标行下方多铺一条 80dp 的同色空带 —— 就是「顶部背景多出一层」。
      // 反过来，挂到底栏槽位时要吃的是底部手势条高度。
      child: SafeArea(
        top: atTop,
        bottom: !atTop,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 48,
              // 2026-10-30：三段式布局 —— 抽屉贴左屏幕边缘、设置贴右屏幕
              // 边缘，中间功能按钮在 Expanded 内均匀分布（原 spaceEvenly
              // 整行均分导致两侧留白过大）。
              child: Row(
                children: [
                  // 抽屉入口：三横线图标（Broken.menu）。与顶栏其它按钮同一套
                  // 风格——Broken 图标集的断线描边字形 + 主题高亮色，不再自绘。
                  LiquidPressable(
                    pressScale: 1.12,
                    child: IconButton(
                      icon: Icon(Broken.menu, color: theme.colorScheme.primary),
                      onPressed: () => _scaffoldKey.currentState?.openDrawer(),
                    ),
                  ),
                  // 中间功能按钮组：均匀分布
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        // 全局搜索：图标样式，点击进入全局搜索页
                        IconButton(
                          icon: Icon(
                            Broken.search_normal,
                            color: theme.colorScheme.primary,
                          ),
                          tooltip: L10n.of(context).ui_global_search_hint,
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const GlobalSearchScreen(),
                              ),
                            );
                          },
                        ),
                        // 常用功能：排序
                        IconButton(
                          icon: Icon(
                            Broken.filter_edit,
                            color: theme.colorScheme.primary,
                          ),
                          tooltip: L10n.of(context).msg97301f64,
                          onPressed: () {
                            _switchTab(1);
                            Future.delayed(
                              const Duration(milliseconds: 300),
                              () {
                                final provider = context
                                    .read<FileManagerProvider>();
                                SortModal.show(context, provider);
                              },
                            );
                          },
                        ),
                        // 常用功能：切换主题（三态：跟随系统 → 浅色 → 深色 → 循环）
                        // 图标展示**当前**模式：跟随系统=monitor、浅色=sun、深色=moon，
                        // 点按由 main.dart 循环切到下一态。
                        IconButton(
                          icon: Icon(switch (widget.themeMode) {
                            ThemeMode.system => Broken.monitor,
                            ThemeMode.light => Broken.sun_1,
                            ThemeMode.dark => Broken.moon,
                          }, color: theme.colorScheme.primary),
                          tooltip: switch (widget.themeMode) {
                            ThemeMode.system => L10n.of(
                              context,
                            ).ui_follow_system,
                            ThemeMode.light => L10n.of(context).msg8755e992,
                            ThemeMode.dark => L10n.of(context).ui_dark_mode,
                          },
                          onPressed: widget.toggleTheme,
                        ),
                        // 常用功能：单/双窗口（语义为「显示切换目标」：单窗模式 → 图标
                        // 数字 2 + 长按提示「双窗口」；双窗模式 → 数字 1 + 提示「单窗口」）
                        //
                        // ⚠️ 必须用 Broken 图标字体：顶栏其它按钮（抽屉 / 搜索 / 刷新 /
                        // 排序 / 主题 / 设置）全是这套「断线描边」风格，换成 Material 的
                        // outlined 图标笔触偏实、圆角也不一样，一眼能看出是外来户。
                        // 单/双窗统一用 Broken.stop 圆角方框（无中间竖线），仅靠数字区分。
                        //
                        // ⚠️ 这里必须用 Selector 单独订阅 enableSplitScreen（2026-12-03 修复）：
                        // 本方法由 ListenableBuilder 的 builder 闭包调用，HomeScreen 自己的
                        // build 只 select 了 4 个布局布尔量（见 build()），不含分屏状态；
                        // 之前的 context.read 只取值不订阅，导致浏览页点按后图标/tooltip
                        // 不变（只有分类页碰巧伴随整页重建才刷新）。Selector 让这一个
                        // 按钮在分屏状态变化时单独重建，不牵连顶栏和 4 个 tab。
                        Selector<FileManagerProvider, bool>(
                          selector: (_, fm) => fm.enableSplitScreen,
                          builder: (context, isDual, _) => IconButton(
                            // 单/双窗口：在圆角方框底子上叠一个数字徽标——单窗显「2」、
                            // 双窗显「1」，表示点按后将切换到的目标模式。纯图形在 24dp 下
                            // 几乎分不出差别，数字一眼可辨，且不破坏顶栏的断线描边风格。
                            icon: _SplitWindowBadge(
                              isDual: isDual,
                              color: theme.colorScheme.primary,
                              background:
                                  theme.appBarTheme.backgroundColor ??
                                  theme.colorScheme.surface,
                            ),
                            tooltip: isDual
                                ? L10n.of(context).ui_single_window
                                : L10n.of(context).ui_dual_window,
                            onPressed: () {
                              // 切换单/双窗口前先跳到文件浏览页，方便用户直接看到布局
                              // 变化（参考排序按钮：_switchTab(1) 切到浏览页）。
                              _switchTab(1);
                              context
                                  .read<FileManagerProvider>()
                                  .toggleSplitScreen();
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                  // 设置（贴右屏幕边缘）：顶栏最右一格（原收藏夹的位置）。
                  // 收藏夹已移出顶栏，改由左抽屉「收藏夹」一项 + 上滑手势唤起
                  // （导航栏开启时滑底栏，导航栏关闭时滑浏览页底部操作栏）。
                  LiquidPressable(
                    pressScale: 1.12,
                    child: IconButton(
                      icon: Icon(
                        Broken.setting_2,
                        color: theme.colorScheme.primary,
                      ),
                      tooltip: L10n.of(context).ui_personalize_settings,
                      onPressed: () => _switchTab(_settingsTabIndex),
                    ),
                  ),
                ],
              ),
            ),
            Divider(
              height: 0.5,
              thickness: 0.5,
              color: theme.dividerColor.withValues(alpha: 0.08),
            ),
          ],
        ),
      ),
    );
  }

  /// 底部导航 4-tab（液态胶囊底栏）：构建已提取为可复用组件
  /// [ZenFileBottomNavBar] —— 设置重组子页面开启「导航栏常驻其他页面」时，
  /// PersistentNavBarScope 用同一组件渲染与首页完全同款的底栏。
  ///
  /// 本页保留的只有**状态与动作**：高亮由 [_currentIndex] / [_activeBottomSlot]
  /// 决定，点击（切页 / 开槽位入口）与长按替换沿用既有方法，经回调委托 ——
  /// 槽位解析、标签显隐订阅、胶囊样式全部内聚在组件里，行为与提取前一致。
  /// 滑动切页与底部 tab 解耦：IndexedStack 第 0/1 页恒为分类页/浏览页（滑动轴心），
  /// 滑动链路固定为 左抽屉→分类页→浏览页，即使底部 tab 被替换也始终可达。
  Widget _buildBottomTabs({bool atTop = false, bool attachedTop = false}) {
    return ZenFileBottomNavBar(
      currentIndex: _currentIndex,
      activeBottomSlot: _activeBottomSlot,
      atTop: atTop,
      attachedTop: attachedTop,
      onSwitchTab: _switchTab,
      onOpenSlotEntry: _openBottomTabEntry,
      onSlotLongPress: _showBottomTabPicker,
    );
  }

  /// 打开由底部槽位承载的**页面**（最近页 / 分类·快捷入口页）。
  ///
  /// 先高亮该槽位并入栈；页面退出后出栈，把高亮还给栈顶槽位（栈空则清除）。
  /// 用栈是为了保证任意时刻只有一个槽位高亮：从槽位 A 的页面里再打开槽位 B 的页面时，
  /// A 让位给 B；B 退出后高亮回到 A。
  void _pushSlotPage(int slot, Widget Function() builder) {
    setState(() {
      _slotPageStack.add(slot);
      _activeBottomSlot = slot;
    });
    ShellNavigator.push<void>(
      context,
      MaterialPageRoute<void>(builder: (_) => builder()),
    ).then((_) {
      if (!mounted) return;
      setState(() {
        _slotPageStack.remove(slot);
        _activeBottomSlot = _slotPageStack.isEmpty ? -1 : _slotPageStack.last;
      });
    });
  }

  /// 打开被自定义的底部槽位：内置页切 IndexedStack；快捷入口执行与分类页网格一致的 action。
  void _openBottomTabEntry(int slot) {
    final cfg = PreferencesService.getBottomTabSlotConfig(slot);
    if (cfg == null) {
      // 默认槽位：第 4 槽默认「最近」（v3.4b2 起替换设置）
      if (slot == 3) {
        // 「最近」页走壳内导航：保留底部 4-tab（与分类页入口一致）。
        _pushSlotPage(
          slot,
          () => AllRecentFilesScreen(onNavigateTab: (i) => _switchTab(i)),
        );
      }
      // 第 5 槽默认「工具箱」：壳内页面 + 占槽位高亮。
      if (slot == 4) {
        _pushSlotPage(slot, () => const ToolboxScreen());
      }
      return;
    }
    final type = cfg['type'];
    final key = cfg['key'];
    if (type == 'builtin') {
      // 内置页：切 IndexedStack 即可，高亮由 _currentIndex 决定（不占用槽位高亮）。
      switch (key) {
        case 'tab_categories':
          _switchTab(0);
          return;
        case 'tab_files':
          _switchTab(1);
          return;
        case 'tab_settings':
          _settingsTabBuilt = true;
          _switchTab(_settingsTabIndex);
          return;
        case 'tab_recent':
          // 最近页走壳内导航（与默认 slot3 一致）。
          _pushSlotPage(
            slot,
            () => AllRecentFilesScreen(onNavigateTab: (i) => _switchTab(i)),
          );
          return;
        default:
          _switchTab(2);
          return;
      }
    }
    // issue #83：底栏槽位直接指向 Remote 侧栏的保存连接。
    if (type == 'remote') {
      unawaited(_openRemoteSlotEntry(key));
      return;
    }
    if (type == 'custom_entry') {
      _switchTab(0);
      Future.delayed(const Duration(milliseconds: 300), () {
        QuickCategoriesGrid.showCustomizeDialog(context, (index) {
          if (!mounted) return;
          _switchTab(index);
        });
      });
      return;
    }
    final map = QuickCategoriesGrid.getAllCategoriesMap(
      context,
      Theme.of(context).brightness == Brightness.dark,
      (i) => _switchTab(i),
    );
    final entry = map[key];
    if (entry == null) return;
    // 页面型入口（图片 / 视频 / 压缩包等分类）：打开壳内页面并高亮本槽位。
    final pageBuilder = entry['pageBuilder'];
    if (pageBuilder is Widget Function()) {
      _pushSlotPage(slot, pageBuilder);
      return;
    }
    // 动作型入口（系统 / 存储跳浏览页、文件 / 文件夹快捷方式）：不占用槽位高亮，
    // 最终高亮由 action 自身的 _switchTab / openFile 决定，避免与内置 tab 双高亮。
    final action = entry['action'] as VoidCallback?;
    if (action != null) action();
  }

  /// 打开指向保存远程连接的底栏槽位：与抽屉/网络分类页同等安全语义
  /// （RemoteGuard PIN 校验 → 连接 → 打开远程 tab → 切浏览页）。
  Future<void> _openRemoteSlotEntry(String? connectionId) async {
    NetworkConnectionModel? conn;
    for (final c in NetworkConnectionsService.getConnections()) {
      if (c.id == connectionId) {
        conn = c;
        break;
      }
    }
    if (conn == null) return; // 连接已删除：静默兜底
    if (!await RemoteGuardService.guard(context)) return;
    if (!mounted) return;
    final provider = context.read<FileManagerProvider>();
    if (!provider.activeTab.isRemote) {
      _lastLocalTabId = provider.activeTab.id;
    }
    final lastTabId = _lastRemoteTabIdByConn[conn!.id];
    int existingIdx = -1;
    if (lastTabId != null) {
      existingIdx = provider.tabs.indexWhere(
        (t) => t.isRemote && t.remoteConnection?.id == conn!.id && t.id == lastTabId,
      );
    }
    if (existingIdx == -1) {
      existingIdx = provider.tabs.lastIndexWhere(
        (t) => t.isRemote && t.remoteConnection?.id == conn!.id,
      );
    }
    if (existingIdx != -1) {
      if (ShellNavigator.hasPages) ShellNavigator.popAll();
      provider.setActiveTab(existingIdx);
      _slotPageStack.clear();
      _activeBottomSlot = -1;
      if (_currentIndex != _browseTabIndex) {
        _browseTabBuilt = true;
        setState(() => _currentIndex = _browseTabIndex);
      } else {
        setState(() {});
      }
      return;
    }
    final client = FileManagerProvider.createRemoteClient(conn);
    try {
      await client.connect();
      if (!mounted) return;
      await context.read<FileManagerProvider>().openRemoteTab(client, conn);
      if (mounted) {
        if (ShellNavigator.hasPages) ShellNavigator.popAll();
        _slotPageStack.clear();
        _activeBottomSlot = -1;
        if (_currentIndex != _browseTabIndex) {
          _browseTabBuilt = true;
          setState(() => _currentIndex = _browseTabIndex);
        } else {
          setState(() {});
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(L10n.of(context).e13(e)),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  /// 底部槽位长按选择器：不进自定义快捷方式页即可替换任意槽位。
  Future<void> _showBottomTabPicker(int slot) async {
    final current = PreferencesService.getBottomTabSlotConfig(slot);
    final cfg = await QuickCategoriesGrid.showBottomTabPicker(
      context,
      slot: slot,
      current: current,
    );
    if (cfg == null) return;
    if (cfg['type'] == 'disabled') {
      // 关闭：只隐藏槽位，原配置保留（重新选择页面即恢复显示）。
      await PreferencesService.saveBottomTabSlotEnabled(slot, false);
    } else if (cfg['type'] == 'reset') {
      await PreferencesService.saveBottomTabSlotConfig(slot, null);
      // 恢复默认同时清掉开关的自定义值（1-4 默认开、5 默认关）。
      await PreferencesService.clearBottomTabSlotEnabled(slot);
    } else {
      await PreferencesService.saveBottomTabSlotConfig(slot, cfg);
      // 选择具体页面 = 重新开启该槽位。
      await PreferencesService.saveBottomTabSlotEnabled(slot, true);
    }
    // setState 只重建 HomeScreen；底栏是 StatelessWidget 且 select 不含槽位
    // 配置，必须额外发专用版本号让底栏也重建（拿到最新槽位可见性/入口）。
    if (mounted) {
      context.read<FileManagerProvider>().refreshBottomTabSlots();
      setState(() {});
    }
  }

  /// 分类页（快捷操作页）：分类网格 + 自定义快捷方式，顶部/底部由 HomeScreen 统一提供。
  ///
  /// ⚠️ 这里的 `SingleChildScrollView` 是分类页**唯一**的滚动层，而且必须放在
  /// **高度有界**的位置（`LayoutBuilder` 的 `constraints.maxHeight`）。
  /// 踩过的坑：`QuickCategoriesGrid` 顶层是 `Padding > Column`，若把滚动视图塞进
  /// 它内部（Column 的普通子项），它会拿到 maxHeight=∞ ⇒ 可视区高度等于内容高度
  /// ⇒ **永远滚不动**，超出部分被裁掉（表现为「每行 2 列 / 加了更多自定义快捷方式后
  /// 底部卡片看不到、也拉不上来」）。所以滚动与「顶部呼吸位」都由本方法负责，
  /// 网格只按列数输出固定比例的卡片行高。
  ///
  /// 三点约定：
  /// ① 不用 `initialScrollOffset` 去「凑」位置——从 0 开始，顶部只留 4dp 呼吸位，
  ///    卡片紧贴顶部栏（换列数/加减快捷方式都不会再跑偏）；
  /// ② `ClampingScrollPhysics`：安卓原生手感，不回弹就不会把内容画到可视区之外；
  /// ③ 内容不足一屏时没有任何可滚动区间 ⇒ 完全拖不动，不会把卡片拉下来。
  Widget _buildHomeTab() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final grid = QuickCategoriesGrid(
          onNavigateTab: (index) => _switchTab(index),
          showTitle: false,
        );
        // 高度无界（极端嵌套场景）时不套滚动，避免不必要的布局约束冲突。
        if (!constraints.hasBoundedHeight) return grid;
        // 分类页下拉刷新「仪表盘」（存储空间 + 各分类计数）：
        // AlwaysScrollableScrollPhysics 保证内容不满一屏时也能触发下拉，
        // 否则 RefreshIndicator 等不到 overscroll 通知、下拉毫无反应。
        return RefreshIndicator(
          onRefresh: _handleRefresh,
          color: Theme.of(context).colorScheme.primary,
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          child: SizedBox(
            height: constraints.maxHeight,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              // extendBody 后底栏悬浮在内容上：底部留白必须 ≥ 底栏总高
              // （手势条 + kLiquidNavTopGap + 胶囊 64 + kLiquidNavBottomGap）
              // + 呼吸空间，否则最后一行分类会被胶囊盖住。
              // ⚠️ 旧写法只垫 `MediaQuery.paddingOf.bottom + 4`，赌的是
              // Scaffold 会把底栏总高抬升进 body 的 MediaQuery —— 该抬升在
              // 半透明底栏 + 部分机型上不生效，留白只剩 4dp，分类最后一行
              // 被胶囊永久遮挡（用户反馈 2026-10-30）。改为显式预留，并取
              // 两者较大值兼容抬升生效的机型（避免双重留白）。
              padding: EdgeInsets.only(
                top: 4,
                bottom: _categoryGridBottomReserve(context) + 12,
              ),
              child: grid,
            ),
          ),
        );
      },
    );
  }
}

/// 单 / 双窗口切换按钮：圆角方框底 + 数字徽标（语义为「显示切换目标」）。
///
/// 单 / 双窗统一用 Broken.stop（单个圆角方框，无中间竖线）：
/// 单窗口模式中央一个 2（点按切到双窗）；双窗口模式中央一个 1（点按切回单窗）。
///
/// 数字必须带一圈与顶栏同色的描边阴影：方框的笔触会从数字上穿过，
/// 直接叠字会被线条切花。
class _SplitWindowBadge extends StatelessWidget {
  final bool isDual;
  final Color color;

  /// 顶栏背景色（数字描边用，必须与按钮背后的颜色一致）。
  final Color background;

  const _SplitWindowBadge({
    required this.isDual,
    required this.color,
    required this.background,
  });

  @override
  Widget build(BuildContext context) {
    // 八向同色阴影 = 给数字描一圈背景色的边，把压在笔画上的方框/竖线切断。
    // 只做四向会在斜角留下毛刺。
    final outline = <Shadow>[
      for (final d in const [
        Offset(-1, 0),
        Offset(1, 0),
        Offset(0, -1),
        Offset(0, 1),
        Offset(-0.8, -0.8),
        Offset(0.8, -0.8),
        Offset(-0.8, 0.8),
        Offset(0.8, 0.8),
      ])
        Shadow(color: background, offset: d),
    ];
    return SizedBox(
      width: 24,
      height: 24,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // 单/双窗统一用 Broken.stop（圆角矩形轮廓）：去掉 grid_4 的中间竖线，
          // 两种模式底子一致，仅靠中间数字区分（与顶栏其它断线描边按钮同风格）。
          Icon(Broken.stop, size: 24, color: color),
          // 语义为「显示切换目标」：单窗模式下数字 2（点按切到双窗），
          // 双窗模式下数字 1（点按切回单窗），与长按 tooltip 的目标态文案一致。
          Text(
            isDual ? '1' : '2',
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              height: 1.0,
              shadows: outline,
            ),
          ),
        ],
      ),
    );
  }
}
