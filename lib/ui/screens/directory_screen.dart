import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';
import 'package:path/path.dart' as p;
import '../../core/path_alias.dart';
import '../../providers/file_manager_provider.dart';
import '../../models/file_filter_type.dart';
import '../../models/file_item_model.dart';
import '../../models/drag_payload.dart';
import '../widgets/file_item.dart';
import '../widgets/fast_scroll_thumb.dart';
import '../widgets/folder_item.dart';
import '../widgets/file_grid_item.dart';
import '../widgets/folder_grid_item.dart';
import '../widgets/drag_drop_handler.dart';
import '../widgets/browse_item_menu.dart';
import '../widgets/file_action_dialogs.dart';
import '../widgets/split_window_toggle.dart';
import 'app_clone_manager_screen.dart';
import '../../services/crypt/crypt.dart';
import 'crypt_mount_edit_screen.dart';
import 'vault_session_unlock_dialog.dart';
import '../widgets/drag_drop_action_dialog.dart';
import '../widgets/create_archive_dialog.dart';
import '../widgets/batch_rename_dialog.dart';
import '../widgets/selection_action_bar.dart';
import '../widgets/multi_select_action_bar.dart';
import '../widgets/bulk_crypt_actions.dart';
import '../../core/icon_fonts/broken_icons.dart';
import '../../core/file_name_validation.dart';
import '../../core/utils.dart';
import 'internal_file_picker_screen.dart';
import '../widgets/restricted_folder_banner.dart';
import '../widgets/directory_tab_bar.dart';
import '../../services/folder_share_service.dart';
import '../../services/preferences_service.dart';
import '../../services/build_trigger_counter.dart';
import '../widgets/pane_browser.dart';
import '../widgets/file_operation_progress_dialog.dart';
import '../../services/network_connections_service.dart';
import 'network_connection_wizard_screen.dart';
import '../../core/theme.dart';
import 'package:zenfile/l10n/generated/app_localizations.dart';
import '../widgets/crypt_progress_dialog.dart';
import '../widgets/clipboard_menu_sheet.dart';
import '../widgets/clipboard_fab.dart';
import '../widgets/cut_destination_sheet.dart';
import '../widgets/favorites_sheet.dart';
import '../widgets/liquid_glass_panel.dart' show kLiquidGlassBlurSigma;
import '../widgets/liquid_bottom_bar.dart'
    show kLiquidNavTopGap, LiquidBarSurface;

class DirectoryScreen extends StatefulWidget {
  final VoidCallback toggleTheme;
  final Function(int)? onNavigateTab;
  final VoidCallback? onRefresh;
  final VoidCallback? onOpenDrawer;

  /// 本页是否为 HomeScreen 的 IndexedStack 中**当前显示**的那一页。
  ///
  /// ⚠️ 必须区分：IndexedStack 会构建**全部**子页，它们的 `PopScope` 都注册在
  /// HomeScreen 所属的同一个 route 上，而 Flutter 处理返回键时会**依次调用该 route
  /// 内所有 PopScope 的回调**（`routes.dart` 中 `ModalRoute.onPopInvokedWithResult`
  /// 遍历 `_popEntries`）。所以停留在分类页/设置页时，本页的 PopScope 同样会被触发。
  /// 不加这道闸，就会把「壳内页面（媒体分类页 / 图片·视频·音频查看器）的返回」
  /// 误当成「浏览页后退」：在本地根目录时一路走到 `onNavigateTab(0)` →
  /// `home_screen._switchTab(0)` → `ShellNavigator.popAll()`，一次性清空整个壳内栈
  /// —— 表现为「从查看器按返回却直接跳回分类页」。
  /// 非当前显示页一律让行，返回交由 home_screen 统一处理。
  final bool isActive;

  /// 底部 4-tab 此刻是否与浏览操作栏「拼成一整块」。
  ///
  /// 由 HomeScreen 统一判定后传进来（它同时决定 4-tab 的顶角形状），保证两条栏
  /// 对「拼 / 不拼」的认知**永远一致** —— 各自算一遍迟早会差一帧，接缝处就会
  /// 露出直角 + 圆角并存的缺口。
  ///
  /// 为 true 时本页操作栏只圆上角、不画底边描边，与下方 4-tab 连成一体。
  final bool navBarAttached;

  const DirectoryScreen({
    super.key,
    required this.toggleTheme,
    this.onNavigateTab,
    this.onRefresh,
    this.onOpenDrawer,
    this.isActive = true,
    this.navBarAttached = false,
  });

  /// 浏览操作栏当前是否展开（被列表滚动折叠时为 false）。
  ///
  /// 4-tab 底栏不在本页的 widget 树里（它属于 HomeScreen 外层 Scaffold 的
  /// `bottomNavigationBar`），拿不到本页的 `setState`，只能通过这个静态通道同步：
  /// 操作栏折叠后若底栏顶角仍是方角，就会露出一只「平顶胶囊」悬在列表下方。
  static final ValueNotifier<bool> browseBarExpanded = ValueNotifier<bool>(
    true,
  );

  /// 浏览页文件列表**正在滚动**（issue #42 性能降级开关）。
  ///
  /// 静态而非实例字段：与 [browseBarExpanded] 同一套做法，底栏控制台的组成
  /// 部件（4-tab 底栏渲染在 HomeScreen）不与本页列表同属一个 State，滚动状态
  /// 需要跨组件共享。滚动期间冻结底栏玻璃层的背景模糊 —— BackdropFilter 压在
  /// 滚动列表上要为它的区域逐帧保存并重算背景，大目录 / 低端机上与列表光栅化
  /// 叠加就会掉帧；滚动静止后恢复。底色 / 描边保留，只是暂时失去「透出模糊
  /// 背景」的玻璃感，与系统级「滚动时暂停实时模糊」的降级策略一致。
  static final ValueNotifier<bool> browseListScrolling = ValueNotifier(false);

  @override
  State<DirectoryScreen> createState() => _DirectoryScreenState();
}

class _DirectoryScreenState extends State<DirectoryScreen> {
  final ScrollController _scrollController = ScrollController();
  final ScrollController _breadcrumbController = ScrollController();
  final ScrollController _tabScrollController = ScrollController();
  // 单窗口剪切板胶囊悬浮边界：指向文件列表内容区（见 build 中 Expanded 的 key）。
  final GlobalKey _clipboardBoundaryKey = GlobalKey();
  // 浏览操作栏是否可见（列表滚动方向驱动自动折叠/展开）
  bool _browseBarVisible = true;
  // 上一次构建时的「分屏」状态。单窗口↔双窗口切换时把操作栏重置为展开：
  // 折叠状态只由单窗口那个 CustomScrollView 的滚动驱动，双窗口的列表在 PaneBrowser 内，
  // 若切入双窗口时恰好停在折叠态，就会看起来「双窗口下操作栏不显示」。
  bool? _lastSplitScreen;
  // 上一次构建时的「固定操作栏」状态：从关→开时强制展开一次（issue #86）。
  bool? _lastPinBrowseActionBar;
  // 折叠/展开判定的同方向累计位移（px）：抵消手指微动与弹性回弹造成的抖动切换。
  double _browseBarDragAccum = 0;

  @override
  void initState() {
    super.initState();
    // 本页可能是重建出来的（旧实例已销毁），而静态 notifier 会保留上一状态。
    // 进来先对齐一次，避免底栏顶角与本页操作栏形状不一致。
    DirectoryScreen.browseBarExpanded.value = _browseBarVisible;
    // 应用级初始化（`FileManagerProvider.init()`）已上移到 HomeScreen：
    // 本页现在是惰性构建的，未必会在解锁那一帧被创建，而 init 只有那一个
    // 调用点。这里只剩「对齐一次静态状态」。
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _breadcrumbController.dispose();
    _tabScrollController.dispose();
    super.dispose();
  }

  void _openFolder(FileManagerProvider provider, String path) {
    if (_scrollController.hasClients) {
      provider.saveScrollOffset(provider.currentPath, _scrollController.offset);
    }
    provider.loadDirectory(path).then((_) {
      if (_scrollController.hasClients) {
        final savedOffset = provider.getSavedScrollOffset(path);
        _scrollController.jumpTo(savedOffset);
      }
    });
  }

  /// 打开「跳转」弹窗：预填当前路径并**自动全选**，用户可直接输入覆盖
  /// 或粘贴新路径；点「确定」立即跳转，点「取消」放弃。
  ///
  /// 面包屑本体保持原样（不进入 inline 编辑态），因此这里用独立弹窗承载
  /// 输入；`provider.setPathEditing(true)` 仅为让 home_screen 的返回键
  /// 在弹窗打开期间不触发切标签/返回上一级（见 home_screen 的 PopScope）。
  Future<void> _showJumpDialog(FileManagerProvider provider) async {
    final l10n = L10n.of(context);
    final controller = TextEditingController(text: provider.currentPath);
    // 打开即全选：用户可直接输入覆盖，不需要先手动清空。
    controller.selection = TextSelection(
      baseOffset: 0,
      extentOffset: controller.text.length,
    );

    provider.setPathEditing(true);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) {
        // autofocus 拿到焦点后 Flutter 会把选区落到光标处（末尾），
        // 覆盖掉预设的全选。这里在首帧之后再全选一次，保证「打开即全选」。
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!controller.text.isEmpty) {
            controller.selection = TextSelection(
              baseOffset: 0,
              extentOffset: controller.text.length,
            );
          }
        });
        return AlertDialog(
          title: Text(l10n.go_to_path),
          content: TextField(
            controller: controller,
            autofocus: true,
            style: const TextStyle(fontSize: 14),
            decoration: InputDecoration(
              hintText: l10n.enter_path_hint,
              isDense: true,
            ),
            onSubmitted: (v) => Navigator.pop(ctx, v),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(l10n.ui_cancel),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, controller.text),
              child: Text(l10n.ui_confirm),
            ),
          ],
        );
      },
    );
    provider.setPathEditing(false);
    controller.dispose();

    if (!mounted) return;
    final path = (result ?? '').trim();
    if (path.isEmpty) return;
    _navigateToPath(provider, path);
  }

  /// 跳转到指定路径。
  ///
  /// 若路径指向具体文件（如从文件属性复制的完整地址，含文件名），
  /// 则跳转到其所在目录并滚动定位 + 高亮该文件（复用「查看文件所在位置」的
  /// showFileInLocation 机制，与分类页行为一致）。
  ///
  /// 路径别名映射：第三方应用复制出来的路径常带别名前缀（/data/user/0、
  /// /data/data、/sdcard 等），直接交给 Dart IO 会被 FUSE 拒绝而弹「受限」。
  /// 这里先映射为标准路径（如 /storage/emulated/0/Android/data/<包名>/...，
  /// 走浏览页已有的受限目录通道）再跳转，并以 SnackBar 告知映射结果。
  void _navigateToPath(FileManagerProvider provider, String rawPath) {
    var path = stripFileUriPrefix(rawPath);

    // 别名映射：仅当路径带已知别名前缀时触发（普通路径原样放行）。
    final mapped = mapAliasToStandard(path);
    if (mapped != null && mapped != path) {
      if (mounted) {
        // 内部私有目录（/data/data、/data/user/<n>）与 Android/data 不是同一份
        // 存储：映射只是尝试外部视图，外部没有对应路径时任何第三方应用都读
        // 不到 —— 文案里说清楚，避免用户以为映射失败是权限开关问题。
        final msg = isOtherAppInternalDir(rawPath)
            ? L10n.of(context).path_alias_internal_mapped
            : L10n.of(context).path_alias_mapped;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('$msg\n$mapped'),
          duration: const Duration(seconds: 4),
        ));
      }
      path = mapped;
    }
    // 仅本地路径做「文件级跳转」判断：远程路径（remote://）与不存在的路径
    // 保持原有目录导航行为（loadDirectory 自行处理报错）。
    var isFile = false;
    if (!path.startsWith('remote://')) {
      try {
        isFile = FileSystemEntity.typeSync(path) == FileSystemEntityType.file;
      } catch (_) {
        isFile = false;
      }
    }
    if (isFile) {
      provider.showFileInLocation(path);
    } else {
      provider.loadDirectory(path);
    }
  }

  /// 构建当前路径面包屑导航（层叠式）
  ///
  /// 用 Row + 负边距实现层叠，避免旧实现里手动计算 Stack Positioned 宽度时
  /// 在部分字体/路径组合下出现段丢失或整栏空白的问题。
  Widget _buildPathBreadcrumb(
    BuildContext context,
    FileManagerProvider provider,
  ) {
    final theme = Theme.of(context);
    final currentPath = provider.currentPath;
    // 面包屑标签与对应「可导航路径」成对出现。
    // 远程/远程加密目录必须用 `remote://{connId}|{path}` 形式：若按 '/' 切分，
    // 会得到 '/remote:'、'/cryptremote:' 这类畸形路径——点进去要么被静默吞掉，
    // 要么被误路由进加密分支用垃圾服务端路径列目录而挂起（页面冻结）。
    // 见 WORKLOG「远程加解密后导航冻结」修复。
    // 面包屑标签与「可导航路径」成对出现，由 provider 的纯函数统一计算：
    //  - 远程/远程加密目录用 `remote://{connId}|{path}` 形式（按 '/' 切分会得到
    //    '/remote:'、'/cryptremote:' 这类畸形路径 → 点进去被吞掉或误路由而挂起）；
    //  - 远程连接的**根可能不是 `/`**（WebDAV 可配 `/dav` 子路径），必须用连接根，
    //    否则点根段会请求到连接范围之外 → 回不去（用户反馈：点面包屑 dav 无反应）。
    final bc = FileManagerProvider.breadcrumbPaths(
      currentPath: currentPath,
      isRemoteTab: provider.activeTab.isRemote,
      remoteRoot: provider.activeRootPath,
      connName: provider.activeTab.remoteConnection?.name ?? '',
      rootLabel: L10n.of(context).msgc2b9f4b9,
      // 冲突期间 currentPath 可能是密文物理路径（plainNameClash 直达），
      // labels 用解密后的虚拟路径显示；targets 仍由 currentPath 计算
      // （导航必须走物理路径，虚拟路径会被同名明文目录短路劫持）。
      displayPath: provider.activeTab.isRemote
          ? null
          : provider.cryptDisplayPath(currentPath),
    );
    final labels = bc.labels;
    final targets = bc.targets;

    // 自动滚动到末尾
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_breadcrumbController.hasClients) {
        _breadcrumbController.animateTo(
          _breadcrumbController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });

    // overlap 必须与 _buildBreadcrumbItem 中的 arrowWidth 一致（8.0），
    // 这样左项的右箭头凸出恰好填入右项的左凹陷，无缝隙也无覆盖。
    const overlap = 8.0;

    return Listener(
      // 面包屑水平滑动不触发 home 的页面左右切换：按下瞬间置位，home 据此跳过本次手势追踪
      onPointerDown: (_) => provider.setBreadcrumbInteracting(true),
      onPointerUp: (_) => provider.setBreadcrumbInteracting(false),
      onPointerCancel: (_) => provider.setBreadcrumbInteracting(false),
      child: SingleChildScrollView(
        controller: _breadcrumbController,
        scrollDirection: Axis.horizontal,
        child: Padding(
          // 为最右项的右箭头凸出留出空间，避免被 ScrollView 裁剪。
          padding: const EdgeInsets.only(right: overlap),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: List.generate(labels.length, (index) {
              final isFirst = index == 0;
              final isLast = index == labels.length - 1;
              final targetPath = targets[index];
              // 负边距的合法等价物：Container 的负 margin 触发 `margin.isNonNegative`
              // 断言（debug 红屏；Android release 被剥离所以从未暴露）。_OverlapLeft
              // 让子项按自然宽度布局与绘制、本盒只占 child.width - shift，Row 中后续
              // 兄弟整体左移，实现与负 margin 完全一致的视觉重叠与命中区域。
              return _OverlapLeft(
                shift: isFirst ? 0 : overlap,
                child: GestureDetector(
                  onTap: () {
                    if (targetPath != currentPath)
                      provider.loadDirectory(targetPath);
                  },
                  child: _buildBreadcrumbItem(
                    context,
                    theme,
                    label: labels[index],
                    isFirst: isFirst,
                    isActive: isLast,
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }

  /// 构建锥形箭头面包屑项（层叠式，所有非首项左侧凹陷、右侧凸出）
  /// 使用 CustomPaint 的 foregroundPainter 沿 V 形路径描边，
  /// 确保斜边（箭头凹陷/凸出）也有完整边框，而非被 ClipPath 裁掉。
  Widget _buildBreadcrumbItem(
    BuildContext context,
    ThemeData theme, {
    required String label,
    required bool isFirst,
    required bool isActive,
  }) {
    final bgColor = isActive
        ? theme.colorScheme.primary.withValues(alpha: 0.15)
        : theme.colorScheme.surfaceVariant.withValues(alpha: 0.5);
    final textColor = isActive
        ? theme.colorScheme.primary
        : theme.colorScheme.onSurface.withValues(alpha: 0.75);
    final fontWeight = isActive ? FontWeight.bold : FontWeight.w500;
    const arrowWidth = 8.0;
    final borderColor = isActive
        ? theme.colorScheme.primary.withValues(alpha: 0.4)
        : theme.colorScheme.onSurface.withValues(alpha: 0.12);
    final clipper = _BreadcrumbClipper(
      hasLeftIndent: !isFirst,
      hasRightArrow: true,
      arrowWidth: arrowWidth,
    );
    return CustomPaint(
      foregroundPainter: _BreadcrumbBorderPainter(
        clipper: clipper,
        color: borderColor,
        width: 1.0,
      ),
      child: ClipPath(
        clipper: clipper,
        child: Container(
          height: 22,
          padding: EdgeInsets.only(
            left: isFirst ? 6 : arrowWidth + 3,
            right: arrowWidth + 3,
          ),
          decoration: BoxDecoration(color: bgColor),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: fontWeight,
              color: textColor,
            ),
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
          ),
        ),
      ),
    );
  }

  /// 构建顶部固定区域（标签页 + 路径面包屑）
  Widget _buildFixedTopArea(
    BuildContext context,
    FileManagerProvider provider,
  ) {
    final theme = Theme.of(context);
    // 标签页栏是否显示由「启用多标签页」开关及其适用范围共同决定：
    // 单窗口下看是否允许单窗口多标签，双窗口下看是否允许双窗口多标签。
    // 双窗口且不在适用范围内时隐藏，下方面包屑栏和文件列表会自然上移，充分利用屏幕空间。
    // 浏览操作栏已迁移到底部 4-tab 上方（见 _buildCollapsibleBrowseActionBar），顶部不再显示。
    final hasTabs = provider.showTabBar;
    final hasAddressBar = provider.showAddressBar;
    if (!hasTabs && !hasAddressBar) {
      return const SizedBox.shrink();
    }
    // 注意（勿删）：此处只能用 hasTabs 判断，不要再加「单标签时隐藏标签页栏」之类的条件。
    // 原因：顶部多出的那一层背景与标签页栏无关（真根因是内层 Scaffold 的 AppBar primary
    // 状态栏占位，见下方 Scaffold 处注释）；隐藏标签页栏只会连带隐藏 +/×/长按菜单等入口。
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (hasTabs)
          DirectoryTabBar(
            provider: provider,
            scrollController: _tabScrollController,
          ),
        if (hasAddressBar)
          Padding(
            padding: const EdgeInsets.only(left: 4, right: 4),
            child: SizedBox(
              height: 22,
              child: Row(
                children: [
                  // 存储卷/网络连接导航按钮（左侧靠左对齐，所有模式一致）
                  GestureDetector(
                    onTap: () => _showStorageVolumeModal(context, provider),
                    child: Container(
                      height: 22,
                      width: 22,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary.withValues(
                          alpha: 0.10,
                        ),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(
                          color: theme.colorScheme.primary.withValues(
                            alpha: 0.25,
                          ),
                          width: 1,
                        ),
                      ),
                      child: Icon(
                        Broken.arrow_down_2,
                        size: 14,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // 路径栏：浏览态显示面包屑。
                  // 长按路径栏 → 弹出「跳转」弹窗（预填当前路径并自动全选，
                  // 点确定即跳转）；面包屑本体保持原样，不再切换为 inline 输入框，
                  // 右侧也不再保留箭头跳转按钮。
                  Expanded(
                    child: GestureDetector(
                      onLongPress: () => _showJumpDialog(provider),
                      child: _buildPathBreadcrumb(context, provider),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  /// 可折叠的浏览操作栏：显示在底部 4-tab 导航上方，
  /// 列表向下滚动时自动折叠；向上滚动、回到顶部、或滚到列表底部时自动展开。
  /// 上滑唤起收藏夹：手势**挂在浏览操作栏这一层**，不能挂到屏幕最底边。
  ///
  /// 最底边属于系统手势导航的边缘识别区，上滑会被系统抢走（导航栏关闭时用「贴底透明
  /// 热区」实测：收藏夹弹不出来，还会误触系统手势）。这里让手势贴着 44dp 的操作栏，
  /// 与 MT / NP 管理器在文件浏览页底部操作栏上滑弹书签的做法一致。
  ///
  /// 折叠态（高度 0）没有热区：列表往回拖一下操作栏会自动展开，属预期。
  Widget _buildCollapsibleBrowseActionBar(
    BuildContext context,
    FileManagerProvider provider,
  ) {
    return GestureDetector(
      // translucent：不拦截子级命中测试，栏内 5 个按钮仍可正常点按。
      behavior: HitTestBehavior.translucent,
      onVerticalDragEnd: _handleSwipeUpForFavorites,
      // issue #83：折叠/展开只重建这一小块（ValueNotifier 驱动），
      // 不再经整页 setState 重建全部可见列表项。
      child: ValueListenableBuilder<bool>(
        valueListenable: DirectoryScreen.browseBarExpanded,
        builder: (context, expanded, child) {
          return AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeInOut,
            height: expanded ? 44 : 0,
            child: child,
          );
        },
        child: ClipRect(child: _buildBrowseActionBar(context, provider)),
      ),
    );
  }

  /// 操作栏上滑唤起收藏夹：只认「向上」的快速滑动；
  /// 向下滑、慢速拖都不触发，避免和按钮点按、列表滚动抢手势。
  /// issue #85：用户可在收藏夹说明栏关闭该手势，避免系统手势导航误触。
  void _handleSwipeUpForFavorites(DragEndDetails details) {
    if (!PreferencesService.getSwipeUpToFavorites()) return;
    final velocity = details.primaryVelocity ?? 0;
    if (velocity < -260) _openFavoritesSheet();
  }

  /// 弹出收藏夹面板（浏览页底部操作栏上滑手势）。
  /// 面板挂在 Navigator 之上，与调用所在页面无关；已在浏览页，这里保留
  /// onNavigateToBrowse 只为沿用「点收藏统一走浏览页」的语义（含 pending 导航消费）。
  void _openFavoritesSheet() {
    FavoritesSheet.show(
      context,
      provider: context.read<FileManagerProvider>(),
      onNavigateToBrowse: () => widget.onNavigateTab?.call(1),
    );
  }

  /// 统一的折叠/展开入口：只更新 ValueNotifier + 同步给 HomeScreen 的底栏形状。
  ///
  /// issue #83：滚动中折叠/展开不再 setState 整页——操作栏经
  /// [DirectoryScreen.browseBarExpanded] 的 ValueListenableBuilder 局部重建，
  /// 避免每次滚动触发全列表可见项重建（低端机掉帧的主因之一）。
  /// 底栏顶角是否方角依赖这个状态，漏同步会让底栏与操作栏在折叠瞬间「错形」。
  void _setBrowseBarVisible(bool value) {
    if (_browseBarVisible == value) return;
    _browseBarVisible = value;
    DirectoryScreen.browseBarExpanded.value = value;
  }

  /// 用户拖动文件列表时驱动浏览操作栏折叠/展开。
  /// [maxExtent] 为该列表的 maxScrollExtent（双窗口下由各 pane 的滚动通知冒泡上来）。
  void _onBrowseListDrag(double delta, double offset, double maxExtent) {
    // issue #86：固定操作栏开启时，滚动不再折叠；若此前已折叠则立即展开，
    // 这样用户在滚动中途打开开关也能马上看到效果，不用回拉一下。
    if (context.read<FileManagerProvider>().pinBrowseActionBar) {
      _browseBarDragAccum = 0;
      _setBrowseBarVisible(true);
      return;
    }
    // 同方向累计位移（换方向即清零），避免手指微动/弹性回弹导致来回折叠。
    final sameDir =
        (delta > 0 && _browseBarDragAccum > 0) ||
        (delta < 0 && _browseBarDragAccum < 0);
    _browseBarDragAccum = sameDir ? _browseBarDragAccum + delta : delta;

    // 顶/底两端一律展开。到底部也展开的原因：到底后不可能再向下滚，
    // 若维持折叠会让人以为操作栏消失了（用户反馈：滚到最后一条还得回拉一下才出现）。
    final atEdge = offset < 40 || (maxExtent > 0 && offset >= maxExtent - 40);
    if (atEdge) {
      _browseBarDragAccum = 0;
      _setBrowseBarVisible(true);
      return;
    }

    const double threshold = 10.0;
    if (_browseBarDragAccum > threshold && _browseBarVisible) {
      // 向下滚动（内容上移）：折叠
      _setBrowseBarVisible(false);
      _browseBarDragAccum = 0;
    } else if (_browseBarDragAccum < -threshold && !_browseBarVisible) {
      // 向上滚动（内容下移）：展开
      _setBrowseBarVisible(true);
      _browseBarDragAccum = 0;
    }
  }

  /// 浏览页操作栏：后退 / 前进 / 新建 / 互换左右窗口（双窗口）/ 向上
  ///
  /// 「复制标签页」已并入标签栏右侧加号的弹出菜单（见 [DirectoryTabBar]），
  /// 腾出的槽位给了双窗口的「互换左右窗口」。
  ///
  /// 位置规则：显示在底部 4-tab 导航上方（bottomNavigationBar 区域），
  /// 由 [_buildCollapsibleBrowseActionBar] 包裹，随列表滚动自动折叠/展开。
  ///
  /// 形状：左右各让出 16dp；与 4-tab 拼成一整块时**只圆上角**（下沿贴着 4-tab，
  /// 圆角会在两侧各露一个三角形缺口，反而更零碎），单独悬浮时是完整胶囊。
  ///
  /// 底色走 [LiquidBarSurface] —— 与 4-tab 共用同一份配方（深色纯黑、浅色主题色
  /// 混白），拼接处两段颜色逐位相同，深色模式下不会出现「上面一块灰玻璃」。
  Widget _buildBrowseActionBar(
    BuildContext context,
    FileManagerProvider provider,
  ) {
    final theme = Theme.of(context);
    final attached = widget.navBarAttached;
    return Padding(
      // 必须与 HomeScreen 里 4-tab 的 horizontal 16 保持一致，否则两条栏会错开。
      padding: const EdgeInsets.symmetric(horizontal: 16),
      // issue #42 性能优化：文件列表滚动期间冻结本栏的背景模糊 —— BackdropFilter
      // 压在滚动列表上要为它的区域逐帧保存并重算背景，大目录 / 低端机上与列表
      // 光栅化叠加就会掉帧。静止后恢复；这里只重建玻璃层，不整栏 setState。
      child: ValueListenableBuilder<bool>(
        valueListenable: DirectoryScreen.browseListScrolling,
        builder: (context, scrolling, _) => LiquidBarSurface(
          borderRadius: attached
              ? const BorderRadius.vertical(top: Radius.circular(22))
              : BorderRadius.circular(22),
          // 拼成整块时不画底边描边：接缝处下方 4-tab 也没有顶边描边，两侧都不画
          // 才不会合成一道 1.2px 的亮线。
          bottomBorderOpacity: attached ? 0 : 1,
          // 本栏正压在文件列表上（外层 extendBody），底色只有 42% 黑：
          // 不模糊的话深色模式下列表里的白字会以灰影透出来。
          blurSigma: kLiquidGlassBlurSigma,
          // 滚动期间关掉模糊（issue #42）：底色 / 描边 / 高光保留，
          // 只是暂时失去「透出模糊背景」的玻璃感。
          blurEnabled: !scrolling,
          // issue #42：与 4-tab 共用同一个不透明度设置。**必须同源** ——
          // 两条栏在浏览页上下紧贴、拼成一个整体，透明度只要差一档，
          // 接缝处立刻显出色差（正是当初把玻璃层抽成唯一实现的原因）。
          // 调到 100% 时本行会连同 blurSigma 一起被跳过（实底无需模糊）。
          opacity: context.select<FileManagerProvider, double>(
            (p) => p.navBarOpacityFor(theme.brightness),
          ),
          child: SizedBox(
            height: 44,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                // 后退
                IconButton(
                  icon: Icon(
                    Broken.arrow_left_2,
                    color: provider.canGoBack
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurface.withValues(alpha: 0.3),
                  ),
                  tooltip: L10n.of(context).ui_nav_back,
                  onPressed: provider.canGoBack
                      ? () => _goBack(provider)
                      : null,
                ),
                // 前进
                IconButton(
                  icon: Icon(
                    Broken.arrow_right_3,
                    color: provider.canGoForward
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurface.withValues(alpha: 0.3),
                  ),
                  tooltip: L10n.of(context).ui_nav_forward,
                  onPressed: provider.canGoForward
                      ? () => _goForward(provider)
                      : null,
                ),
                // 新建（复刻 AppBar 右上角的 PopupMenuButton）
                PopupMenuButton<String>(
                  icon: Icon(
                    Broken.add_square,
                    size: 26,
                    color: theme.colorScheme.primary,
                  ),
                  tooltip: L10n.of(context).ui_new,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  position: PopupMenuPosition.under,
                  elevation: 8,
                  onSelected: (val) =>
                      _handleMenuAction(context, val, provider),
                  // 远程加密目录：只暴露该场景支持的操作（加密上传 / 新建文件夹）。
                  // 「新建文件」「压缩包」「新建收藏」依赖本地写入或本地路径解析，
                  // 在 cryptremote:// 虚拟路径下不可用，故隐藏。
                  itemBuilder: (context) => provider.activeTab.isCryptRemote
                      ? [
                          PopupMenuItem(
                            value: 'encrypt_upload',
                            child: Row(
                              children: [
                                Icon(Icons.upload_outlined, size: 20),
                                SizedBox(width: 12),
                                Text(
                                  L10n.of(context).crypt_remote_upload,
                                  style: TextStyle(fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ),
                          PopupMenuItem(
                            value: 'folder',
                            child: Row(
                              children: [
                                Icon(Broken.folder, size: 20),
                                SizedBox(width: 12),
                                Text(
                                  L10n.of(context).msgf3a485df,
                                  style: TextStyle(fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ),
                        ]
                      : [
                          PopupMenuItem(
                            value: 'file',
                            child: Row(
                              children: [
                                Icon(Broken.document, size: 20),
                                SizedBox(width: 12),
                                Text(
                                  L10n.of(context).msge48a7157,
                                  style: TextStyle(fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ),
                          PopupMenuItem(
                            value: 'folder',
                            child: Row(
                              children: [
                                Icon(Broken.folder, size: 20),
                                SizedBox(width: 12),
                                Text(
                                  L10n.of(context).msgf3a485df,
                                  style: TextStyle(fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ),
                          PopupMenuItem(
                            value: 'archive',
                            child: Row(
                              children: [
                                Icon(Broken.archive, size: 20),
                                SizedBox(width: 12),
                                Text(
                                  L10n.of(context).msg68ac91eb,
                                  style: TextStyle(fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ),
                          PopupMenuItem(
                            value: 'favorite',
                            child: Row(
                              children: [
                                Icon(Broken.folder_favorite, size: 20),
                                SizedBox(width: 12),
                                Text(
                                  L10n.of(context).ui_bookmark_this_page,
                                  style: TextStyle(fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ),
                        ],
                ),
                // 互换左右窗口：入口从双窗口中缝的悬浮按钮迁移到这里。
                //
                // 中缝那点宽度属于「两个窗口紧贴」本身，任何压在上面的按钮都会
                // 遮住一点点状态条；这里只有双窗口且至少两个标签页时才有意义
                //（与 provider.swapPanes 的守卫条件一致），单窗口直接不占位。
                if (provider.enableSplitScreen && provider.tabs.length >= 2)
                  IconButton(
                    icon: Icon(
                      Broken.arrow_swap_horizontal,
                      color: theme.colorScheme.primary,
                    ),
                    tooltip: L10n.of(context).ui_swap_panes,
                    onPressed: provider.swapPanes,
                  ),
                // 向上（进入父目录，记录到历史栈）
                IconButton(
                  icon: Icon(
                    Broken.arrow_up_1,
                    color: provider.canGoUp
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurface.withValues(alpha: 0.3),
                  ),
                  tooltip: L10n.of(context).ui_go_up,
                  onPressed: provider.canGoUp ? () => _goUp(provider) : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _clipboardLabel(FileManagerProvider provider) {
    final prefix = provider.isCut
        ? L10n.of(context).ui_cut
        : L10n.of(context).ui_copy;
    if (provider.isRemoteClipboard) {
      final items = provider.remoteClipboardItems;
      if (items.isEmpty) return prefix;
      final name = p.basename(items.first.path);
      return items.length > 1
          ? '$prefix: $name +${items.length - 1}'
          : '$prefix: $name';
    }
    final paths = provider.clipboardPaths;
    if (paths.isEmpty) return prefix;
    final name = p.basename(paths.first);
    return paths.length > 1
        ? '$prefix: $name +${paths.length - 1}'
        : '$prefix: $name';
  }

  /// 打开剪贴板面板（单窗口）。
  ///
  /// UI、按钮语义（清除 / 粘贴 / 粘贴并清除）与条目图标全部统一在
  /// [showClipboardMenuSheet] 里，这里只负责把「粘贴到当前页」这件事交出去，
  /// 避免单窗口与双窗口两份实现再次漂移。
  void _showClipboardMenuSheet(
    BuildContext context,
    FileManagerProvider provider,
  ) {
    showClipboardMenuSheet(
      context,
      provider: provider,
      onPaste: (taskIndex, {required bool clearAfterPaste}) =>
          provider.pasteClipboardTask(
            context,
            taskIndex: taskIndex,
            clearAfterPaste: clearAfterPaste,
          ),
    );
  }

  void _goBack(FileManagerProvider provider) async {
    if (_scrollController.hasClients) {
      provider.saveScrollOffset(provider.currentPath, _scrollController.offset);
    }
    // 历史栈后退：目标路径是历史栈中的上一个位置，而非父目录
    final tab = provider.activeTab;
    final prevPath = tab.historyIndex > 0
        ? tab.pathHistory[tab.historyIndex - 1]
        : p.posix.dirname(provider.currentPath);
    final handled = await provider.goBack();
    if (!handled) {
      // 已无可后退位置（本地根目录且历史栈为空）：切到分类页。
      widget.onNavigateTab?.call(0);
    } else if (_scrollController.hasClients) {
      final savedOffset = provider.getSavedScrollOffset(prevPath);
      _scrollController.jumpTo(savedOffset);
    }
  }

  void _goForward(FileManagerProvider provider) async {
    if (_scrollController.hasClients) {
      provider.saveScrollOffset(provider.currentPath, _scrollController.offset);
    }
    final tab = provider.activeTab;
    final nextPath = (tab.historyIndex + 1 < tab.pathHistory.length)
        ? tab.pathHistory[tab.historyIndex + 1]
        : '';
    final ok = await provider.goForward();
    if (ok && nextPath.isNotEmpty && _scrollController.hasClients) {
      _scrollController.jumpTo(provider.getSavedScrollOffset(nextPath));
    }
  }

  void _goUp(FileManagerProvider provider) async {
    if (_scrollController.hasClients) {
      provider.saveScrollOffset(provider.currentPath, _scrollController.offset);
    }
    final parentPath = p.posix.dirname(provider.currentPath);
    final handled = await provider.goUp();
    if (handled && _scrollController.hasClients) {
      final savedOffset = provider.getSavedScrollOffset(parentPath);
      _scrollController.jumpTo(savedOffset);
    }
  }

  /// 构造表示「返回父目录」的虚拟文件夹项（MT 管理器风格的 `...`）。
  FileItemModel _parentDirectoryItem(FileManagerProvider provider) {
    // zip://（压缩包内浏览）路径不能直接 p.dirname —— 会切坏虚拟路径
    //（丢 `|` 后的内部目录/破坏尾斜杠），必须走 provider 的 zip 感知父路径。
    final parentPath = provider.navigationParentPath(provider.currentPath);
    return FileItemModel(
      entity: Directory(parentPath),
      name: '...',
      path: parentPath,
      isDirectory: true,
      size: 0,
      modified: DateTime.now(),
    );
  }

  /// 渲染顶部「返回父目录」项。非选择模式且存在父目录时作为列表第 0 项。
  Widget _buildParentDirectoryItem(
    BuildContext context,
    FileManagerProvider provider, {
    required bool isGrid,
  }) {
    final folder = _parentDirectoryItem(provider);
    // 多选态下点击父目录项 = 先退出多选，再返回上级。
    void onTap() {
      if (provider.isSelectionMode) provider.clearSelection();
      _goUp(provider);
    }

    final Widget tile;
    if (isGrid) {
      tile = FolderGridItem(
        folder: folder,
        isSelected: false,
        iconScale: provider.iconScale,
        itemPaddingMultiplier: provider.itemPaddingMultiplier,
        onTap: onTap,
        onLongPress: null,
        onIconTap: null,
        onAction: (_) {},
      );
    } else {
      tile = FolderItem(
        folder: folder,
        isSelected: false,
        iconScale: provider.iconScale,
        itemPaddingMultiplier: provider.itemPaddingMultiplier,
        onTap: onTap,
        onLongPress: null,
        onIconTap: null,
        onAction: (_) {},
      );
    }
    // MT 式拖拽走位：拖到 `...` 悬停即返回父目录，松手才把文件落到当前目录；
    // 仅作落点/导航区，父目录项本身不参与拖拽与多选。
    return DragDropHandler(
      key: ValueKey('parent_nav_${folder.path}'),
      path: folder.path,
      isDirectory: true,
      parentNavPath: folder.path,
      enabled: provider.enableDragDrop,
      child: tile,
    );
  }

  void _handleAction(BuildContext context, String action, String path) async {
    final provider = context.read<FileManagerProvider>();
    // zip://（压缩包内浏览）v2：放行写操作（copy/cut/delete/rename/extract），
    // 由 provider 层的 zip 重写链路处理；其余动作（archive/encrypt/...）仍拦截，
    // 避免 UI 对虚拟路径做真实文件系统/加密操作。
    if (path.startsWith('zip://') &&
        !const [
          'extract',
          'copy',
          'cut',
          'delete',
          'rename',
        ].contains(action)) {
      return;
    }
    switch (action) {
      case 'archive':
        final res = await CreateArchiveDialog.show(
          context,
          initialName: p.posix.basename(path),
          isMultiSelection: false,
        );
        if (res != null) {
          await provider.createArchive(
            archiveName: res.archiveName,
            format: res.format,
            compressionLevel: res.compressionLevel,
            password: res.password,
            splitSizeMB: res.splitSizeMB,
            deleteSource: res.deleteSource,
            separateArchives: res.separateArchives,
            targetPaths: [path],
            context: context,
          );
        }
        break;
      case 'extract':
        // zip:// 条目（压缩包内浏览）：解压到 zip 所在真实父目录并刷新；
        // 普通压缩包仍走原直接解压对话框。
        if (path.startsWith('zip://')) {
          await provider.extractZipEntriesToParent([path]);
          break;
        }
        await provider.extractArchiveDirectly(context, path);
        break;
      case 'copy':
        await handleCopyWithDestination(
          context,
          provider,
          paths: [path],
          defaultCopy: () async => provider.copyFile(path),
        );
        // ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(L10n.of(context).msg4fb42e6e)));
        break;
      case 'cut':
        await handleCutWithDestination(
          context,
          provider,
          paths: [path],
          defaultCut: () async => provider.cutFile(path),
        );
        // ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(L10n.of(context).msge5212c58)));
        break;
      case 'rename':
        final isMulti =
            provider.selectedPaths.isNotEmpty &&
            provider.selectedPaths.contains(path);
        if (isMulti && provider.selectedPaths.length > 1) {
          await BatchRenameDialog.show(context, provider);
        } else {
          // zip:// 条目（目录带尾斜杠）用虚拟路径感知的显示名，p.basename 会拿到空串
          final currentName =
              FileUtils.zipEntryDisplayName(path) ?? p.posix.basename(path);
          final newName = await FileActionDialogs.showRenameDialog(
            context,
            currentName: currentName,
            title: L10n.of(context).msgc8ce4b36,
            hint: L10n.of(context).msgf139c5cf,
            actionText: L10n.of(context).msgc8ce4b36,
            sourcePath: path,
          );
          if (newName != null && newName.isNotEmpty) {
            try {
              await provider.renameFile(path, newName, context);
            } catch (e) {
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(L10n.of(context).e25(e))),
                );
              }
              return;
            }
            if (isMulti) {
              provider.clearSelection();
            }
          }
        }
        break;
      case 'delete':
        final isMulti =
            provider.selectedPaths.isNotEmpty &&
            provider.selectedPaths.contains(path);
        final (
          confirm,
          toTrash,
        ) = await FileActionDialogs.showDeleteConfirmDialog(
          context,
          content: isMulti
              ? L10n.of(context).count1(provider.selectedPaths.length)
              : L10n.of(context).msgee14ee27,
          items: FileActionDialogs.itemsFromPaths(
            isMulti ? provider.selectedPaths : [path],
          ),
          // 远程 / 加密远程标签页里的条目是纯服务器路径（无 remote:// 前缀，
          // 路径自动判定不了），按当前标签页状态显式传入：这些删除不经过
          // 回收站，弹窗「移入回收站」勾选框灰色禁用。
          recycleBinSupported:
              !(provider.activeTab.isRemote ||
                  provider.activeTab.isCryptRemote),
        );
        if (confirm) {
          try {
            if (isMulti) {
              await provider.deleteSelected(toTrash: toTrash);
            } else {
              await provider.deleteFile(path, toTrash: toTrash);
            }
          } catch (e) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(L10n.of(context).msg_delete_failed(e)),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            }
          }
        }
        break;
      case 'share':
        final paths =
            (provider.selectedPaths.isNotEmpty &&
                provider.selectedPaths.contains(path))
            ? provider.selectedPaths.toList()
            : [path];
        await FolderShareService.sharePaths(context, paths);
        break;
      case 'favorite':
        final isRemote = provider.currIsRemote;
        final connectionId = provider.activeTab.remoteConnection?.id;
        // 远程根目录 basename 为 "/" 或空：预填已保存的远程客户端名称
        //（用户反馈：根目录收藏名称显示为内部路径 "/"，多服务器无法区分）。
        final conn = provider.activeTab.remoteConnection;
        final baseName = p.posix.basename(path);
        final name = isRemote && (baseName.isEmpty || baseName == '/')
            ? ((conn?.name.isNotEmpty ?? false) ? conn!.name : baseName)
            : baseName;
        final isDir = isRemote ? true : await Directory(path).exists();
        // 与「编辑收藏」同一编辑器（路径/名称/分组），标题「添加收藏」。
        final result = await FileActionDialogs.showFavoriteEditor(
          context,
          existingGroups: provider.getFavoriteGroups(),
          initialPath: path,
          initialName: name,
          title: L10n.of(context).ui_add_favorite,
        );
        if (!context.mounted) break;
        if (result == null) break; // 用户取消
        if (provider.isFavorite(result.path) && result.path != path) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(L10n.of(context).msg_favorite_exists),
              behavior: SnackBarBehavior.floating,
            ),
          );
          break;
        }
        // addFavorite 返回 false = 同服务器同路径已有收藏（远程根目录
        // 多服务器场景，isFavorite 的 path-only 预检查不出来），必须提示，
        // 不能静默丢弃。
        final added = provider.addFavorite(
          result.path,
          result.name,
          isDir,
          isRemote: isRemote,
          connectionId: connectionId,
          group: (result.group ?? '').isEmpty ? null : result.group,
        );
        if (!context.mounted) break;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(added
                ? L10n.of(context).msg_favorited(result.name)
                : L10n.of(context).msg_favorite_exists),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 2),
          ),
        );
        break;
      case 'open_with':
        provider.showOpenWithSheet(context, path);
        break;
      case 'pin':
      case 'pin_to_top':
      case 'unpin':
        await provider.togglePinPath(path);
        break;
      case 'set_as_home':
        await provider.setAsHomeDirectory(path);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(L10n.of(context).ui_set_as_home),
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 2),
            ),
          );
        }
        break;
      case 'clear_home':
        await provider.clearHomeDirectory();
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(L10n.of(context).ui_cancel_set_as_home),
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 2),
            ),
          );
        }
        break;
      case 'encrypt':
        // 远程条目（普通远程目录 / 远程加密目录）：加密＝**原地**加密
        // （下载 → 加密文件名与内容 → 回写同一远程目录 → 删原明文）。
        // 旧实现一律落到本地加密链路，对远程路径必然抛
        // 「未找到对应的加密挂载点」（用户反馈：点加密就报错）。
        if (provider.activeTab.isRemote ||
            path.startsWith('remote://') ||
            path.startsWith('cryptremote://')) {
          await _encryptRemoteInPlace(context, provider, [path]);
        } else {
          await _handleEncrypt(context, provider, path);
        }
        break;
      case 'decrypt':
        // 远程加密标签页：密文在后端，解密＝解密到本地 + 明文回写替换远程原密文
        if (provider.activeTab.isCryptRemote ||
            provider.activeTab.isRemote ||
            path.startsWith('cryptremote://')) {
          await _decryptRemoteInPlace(context, provider, [path]);
        } else {
          await _handleDecrypt(context, provider, path);
        }
        break;
      case 'properties':
        if (context.mounted) {
          showDialog(
            context: context,
            builder: (ctx) => PropertiesModalDialog(
              selectedPaths: [path],
              provider: provider,
            ),
          );
        }
        break;
      case 'app_clone':
        // APK 长按菜单「克隆应用」：改包名重打包生成可共存安装的克隆安装包
        if (context.mounted) {
          await AppCloneFlow.cloneApk(context, path);
        }
        break;
    }
  }

  /// 确认「加密设置」中已配置主密码。
  ///
  /// 加解密一律使用加密设置的主密码，与保险箱解锁密码无关，因此这里
  /// 不再要求用户输入任何密码：已配置直接放行；未配置则引导去设置。
  /// 返回 false 表示未配置且用户未完成设置，调用方应中止操作。
  Future<bool> _ensureMasterPassword(BuildContext context) async {
    if (await VaultCryptService.instance.hasMasterPassword()) return true;
    if (!context.mounted) return false;
    final l10n = L10n.of(context);

    final go = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.crypt_need_master_title),
        content: Text(l10n.crypt_need_master_body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.ui_cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.vault_go_set_password),
          ),
        ],
      ),
    );

    if (go != true || !context.mounted) return false;
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CryptMountEditScreen()),
    );
    // 返回后再次确认（用户可能设置了，也可能直接返回）
    return VaultCryptService.instance.hasMasterPassword();
  }

  /// 处理加密操作
  Future<void> _handleEncrypt(
    BuildContext context,
    FileManagerProvider provider,
    String path,
  ) async {
    // 加密是「保护方向」操作，不过保险箱会话闸门（闸门只守明文出口：解密/预览/导出）。
    // 主密码检查必须保留——那是真正执行加密的钥匙（首次使用会引导设置）。
    if (!await _ensureMasterPassword(context)) return;

    final mode = await BulkCryptActions.promptEncryptionMode(context);
    if (mode == null) return;

    final ctl = CryptProgressController();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => ValueListenableBuilder<CryptProgressData?>(
        valueListenable: ctl.notifier,
        builder: (_, v, __) => CryptProgressDialog(
          message: L10n.of(context).vault_encrypting,
          progress: v,
        ),
      ),
    );

    try {
      if (mode == 'inplace') {
        await VaultCryptService.instance.encryptInPlace(
          sourcePath: path,
          onProgress: ctl.onOverall,
          onFileProgress: ctl.onFile,
        );
      } else {
        await VaultCryptService.instance.encryptToSandbox(
          sourcePath: path,
          onProgress: ctl.onOverall,
          onFileProgress: ctl.onFile,
        );
      }
      if (context.mounted) {
        Navigator.pop(context);
        // 必须等挂载点刷新完再重载目录，否则浏览页仍按旧挂载点枚举 → 显示密文名
        await provider.refreshCryptMountPoints();
        await provider.loadDirectory(provider.activeTab.currentPath);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(L10n.of(context).vault_encrypt_done)),
        );
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(L10n.of(context).vault_encrypt_failed(e.toString())),
          ),
        );
      }
    } finally {
      ctl.dispose();
    }
  }

  /// 处理解密操作
  Future<void> _handleDecrypt(
    BuildContext context,
    FileManagerProvider provider,
    String path,
  ) async {
    // 需求5：解密同样先过保险箱会话闸门
    if (!await requireVaultSessionUnlock(context)) return;
    if (!await _ensureMasterPassword(context)) return;

    final ctl = CryptProgressController();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => ValueListenableBuilder<CryptProgressData?>(
        valueListenable: ctl.notifier,
        builder: (_, v, __) => CryptProgressDialog(
          message: L10n.of(context).vault_decrypting,
          progress: v,
        ),
      ),
    );

    try {
      await VaultCryptService.instance.decryptInPlace(
        encryptedPath: path,
        onProgress: ctl.onOverall,
        onFileProgress: ctl.onFile,
      );
      if (context.mounted) {
        Navigator.pop(context);
        // 必须等挂载点刷新完再重载目录，否则浏览页仍按旧挂载点枚举 → 显示密文名
        await provider.refreshCryptMountPoints();
        await provider.loadDirectory(provider.activeTab.currentPath);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(L10n.of(context).vault_decrypt_done)),
        );
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(L10n.of(context).vault_decrypt_failed(e.toString())),
          ),
        );
      }
    } finally {
      ctl.dispose();
    }
  }

  /// 远程：把选中的密文条目解密到本地并回写替换远程原密文
  Future<void> _decryptRemoteInPlace(
    BuildContext context,
    FileManagerProvider provider,
    List<String> virtualPaths,
  ) async {
    await BulkCryptActions.decryptRemoteInPlace(
      context,
      provider,
      virtualPaths,
    );
  }

  /// 远程：把选中的明文条目**原地**加密（下载→加密→回写→删原明文）
  Future<void> _encryptRemoteInPlace(
    BuildContext context,
    FileManagerProvider provider,
    List<String> paths,
  ) async {
    await BulkCryptActions.encryptRemoteInPlace(context, provider, paths);
  }

  /// 新建文件/文件夹失败的统一反馈。
  ///
  /// 受限目录（其它应用 Android/{data,obb}）下 shell 写权限与 SAF 授权都可能被系统
  /// 拒绝；过去 provider 仅返回 null，界面不弹任何提示，表现为「点了新建没反应」。
  /// 这里把 provider 记录的真实原因展示出来，便于用户判断是否缺少授权。
  void _showCreateFailure(BuildContext context, FileManagerProvider provider) {
    if (!context.mounted) return;
    final reason = provider.lastCreateError ?? '';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${L10n.of(context).msg5fa802be}${reason.isNotEmpty ? ': $reason' : ''}',
        ),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  /// 远程加密目录：选择本地文件，加密后上传到当前远程加密目录
  Future<void> _encryptUploadRemoteCrypt(
    BuildContext context,
    FileManagerProvider provider,
  ) async {
    await BulkCryptActions.encryptUploadRemoteCrypt(context, provider);
  }

  void _handleMenuAction(
    BuildContext context,
    String action,
    FileManagerProvider provider,
  ) async {
    switch (action) {
      case 'encrypt_upload':
        // 远程加密目录：选择本地文件，加密后上传到当前远程加密目录
        await _encryptUploadRemoteCrypt(context, provider);
        break;
      case 'file':
        final fileName = await FileActionDialogs.showTextInputDialog(
          context,
          title: L10n.of(context).msge48a7157,
          hint: L10n.of(context).ui_file_name,
          actionText: L10n.of(context).ui_create,
        );
        if (fileName != null && fileName.isNotEmpty) {
          // 名称合法性：含 '/' 等分隔符会拼出嵌套路径、建出中间目录。
          final problem = validateFileName(fileName);
          if (problem != null) {
            await FileActionDialogs.showWarningDialog(
              context,
              title: L10n.of(context).msg_name_invalid_title,
              content: fileNameProblemText(L10n.of(context), problem),
            );
            break;
          }
          final createdName = await provider.createFile(fileName);
          if (createdName == null) {
            // 受限目录创建失败必须有反馈——过去返回 null 时界面毫无提示，
            // 用户只看到「点新建没反应」。
            _showCreateFailure(context, provider);
          } else if (createdName != fileName && context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  L10n.of(context).filenamecreatedname(fileName, createdName),
                ),
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        }
        break;
      case 'folder':
        final folderName = await FileActionDialogs.showTextInputDialog(
          context,
          title: L10n.of(context).msgf3a485df,
          hint: L10n.of(context).msga98473f2,
          actionText: L10n.of(context).ui_create,
        );
        if (folderName != null && folderName.isNotEmpty) {
          // 名称合法性：含 '/' 等分隔符会拼出嵌套路径、建出中间目录。
          final problem = validateFileName(folderName);
          if (problem != null) {
            await FileActionDialogs.showWarningDialog(
              context,
              title: L10n.of(context).msg_name_invalid_title,
              content: fileNameProblemText(L10n.of(context), problem),
            );
            break;
          }
          final createdName = await provider.createFolder(folderName);
          if (createdName == null) {
            _showCreateFailure(context, provider);
          } else {
            if (createdName != folderName && context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    L10n.of(
                      context,
                    ).foldernamecreatedname(folderName, createdName),
                  ),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            }
            // 新建文件夹成功后自动打开该文件夹
            await provider.openCreatedFolder(createdName);
          }
        }
        break;
      case 'archive':
        final currentFolderName = p.posix.basename(provider.currentPath);
        final res = await CreateArchiveDialog.show(
          context,
          initialName: currentFolderName.isEmpty
              ? 'archive'
              : currentFolderName,
          isMultiSelection: false,
        );
        if (res != null) {
          await provider.createArchive(
            archiveName: res.archiveName,
            format: res.format,
            compressionLevel: res.compressionLevel,
            password: res.password,
            splitSizeMB: res.splitSizeMB,
            deleteSource: res.deleteSource,
            separateArchives: res.separateArchives,
            targetPaths: [provider.currentPath],
            context: context,
          );
        }
        break;
      case 'favorite':
        final currentPath = provider.currentPath;
        final isRemote = provider.currIsRemote;
        // 根目录 basename 为空或 "/"（path 包对 basename('/') 返回 '/' 本身）：
        // 远程根优先预填已保存的远程客户端名称，避免编辑器名称栏显示内部路径 "/"；
        // 本地根回退完整路径当名称。
        final connName = provider.activeTab.remoteConnection?.name;
        final baseName = p.posix.basename(currentPath);
        final name = baseName.isNotEmpty && baseName != '/'
            ? baseName
            : (isRemote && connName != null && connName.isNotEmpty
                  ? connName
                  : currentPath);
        final connectionId = provider.activeTab.remoteConnection?.id;
        // 与「编辑收藏」同一编辑器（路径/名称/分组），标题「添加收藏」。
        final result = await FileActionDialogs.showFavoriteEditor(
          context,
          existingGroups: provider.getFavoriteGroups(),
          initialPath: currentPath,
          initialName: name,
          title: L10n.of(context).ui_add_favorite,
        );
        if (!context.mounted) break;
        if (result == null) break; // 用户取消
        if (provider.isFavorite(result.path) && result.path != currentPath) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(L10n.of(context).msg_favorite_exists),
              behavior: SnackBarBehavior.floating,
            ),
          );
          break;
        }
        // addFavorite 返回 false = 已有重复收藏，提示而非静默丢弃
        final added = provider.addFavorite(
          result.path,
          result.name,
          true,
          isRemote: isRemote,
          connectionId: connectionId,
          group: (result.group ?? '').isEmpty ? null : result.group,
        );
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(added
                  ? L10n.of(context).msg_favorited(result.name)
                  : L10n.of(context).msg_favorite_exists),
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 2),
            ),
          );
        }
        break;
    }
  }

  void _showStorageVolumeModal(
    BuildContext context,
    FileManagerProvider provider,
  ) {
    final theme = Theme.of(context);
    showModalBottomSheet(
      context: context,
      backgroundColor: theme.scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final connections = NetworkConnectionsService.getConnections();
        return SafeArea(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            L10n.of(context).ui_storage_volume,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        TextButton.icon(
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                          ),
                          icon: const Icon(Broken.folder_add, size: 18),
                          label: Text(
                            L10n.of(context).msge4c84f81,
                            style: TextStyle(fontSize: 14),
                          ),
                          onPressed: () async {
                            Navigator.pop(ctx);
                            final picked = await InternalFilePickerScreen.show(
                              context,
                              rootPath: provider.storageVolumes.isNotEmpty
                                  ? provider.storageVolumes.first.path
                                  : '/storage/emulated/0',
                              pickDirectory: true,
                            );
                            if (picked != null && picked.isNotEmpty) {
                              for (final path in picked) {
                                final label = p.posix.basename(path).isEmpty
                                    ? path
                                    : p.posix.basename(path);
                                provider.addPinnedFolderShortcut(path, label);
                              }
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  ...provider.storageVolumes.map((vol) {
                    final isSelected = provider.rootPath == vol.path;
                    return ListTile(
                      leading: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? theme.colorScheme.primary.withValues(alpha: 0.2)
                              : theme.colorScheme.surfaceVariant,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          vol.isInternal
                              ? Broken.folder_open
                              : Icons.sd_storage_rounded,
                          color: isSelected
                              ? theme.colorScheme.primary
                              : theme.colorScheme.onSurface,
                          size: 24,
                        ),
                      ),
                      title: Text(
                        vol.isInternal
                            ? L10n.of(context).msg21cefa9b
                            : vol.name,
                        style: TextStyle(
                          fontWeight: isSelected
                              ? FontWeight.bold
                              : FontWeight.w600,
                          fontSize: 16,
                        ),
                      ),
                      subtitle: Text(
                        vol.path,
                        style: TextStyle(
                          fontSize: 12,
                          color: theme.colorScheme.onSurface.withValues(
                            alpha: 0.6,
                          ),
                        ),
                      ),
                      trailing: isSelected
                          ? Icon(
                              Icons.check_circle,
                              color: theme.colorScheme.primary,
                            )
                          : null,
                      onTap: () {
                        Navigator.pop(ctx);
                        provider.setRootPath(vol.path);
                        provider.loadDirectory(vol.path);
                      },
                    );
                  }),
                  ListTile(
                    leading: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: provider.rootPath == '/'
                            ? theme.colorScheme.primary.withValues(alpha: 0.2)
                            : theme.colorScheme.surfaceVariant,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Broken.cpu,
                        color: provider.rootPath == '/'
                            ? theme.colorScheme.primary
                            : theme.colorScheme.onSurface,
                        size: 24,
                      ),
                    ),
                    title: Text(
                      L10n.of(context).msgd730e478,
                      style: TextStyle(
                        fontWeight: provider.rootPath == '/'
                            ? FontWeight.bold
                            : FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
                    subtitle: Text(
                      '/',
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: 0.6,
                        ),
                      ),
                    ),
                    trailing: provider.rootPath == '/'
                        ? Icon(
                            Icons.check_circle,
                            color: theme.colorScheme.primary,
                          )
                        : null,
                    onTap: () {
                      Navigator.pop(ctx);
                      provider.setRootPath('/');
                      provider.loadDirectory('/');
                    },
                  ),
                  ...provider.pinnedFolderShortcuts.map((item) {
                    final isSelected =
                        provider.rootPath == item.path ||
                        provider.currentPath == item.path;
                    return ListTile(
                      leading: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? theme.colorScheme.primary.withValues(alpha: 0.2)
                              : theme.colorScheme.surfaceVariant,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Broken.folder_favorite,
                          color: isSelected
                              ? theme.colorScheme.primary
                              : theme.colorScheme.onSurface,
                          size: 24,
                        ),
                      ),
                      title: Text(
                        item.label,
                        style: TextStyle(
                          fontWeight: isSelected
                              ? FontWeight.bold
                              : FontWeight.w600,
                          fontSize: 16,
                        ),
                      ),
                      subtitle: Text(
                        item.path,
                        style: TextStyle(
                          fontSize: 12,
                          color: theme.colorScheme.onSurface.withValues(
                            alpha: 0.6,
                          ),
                        ),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (isSelected) ...[
                            Icon(
                              Icons.check_circle,
                              color: theme.colorScheme.primary,
                            ),
                            const SizedBox(width: 8),
                          ],
                          IconButton(
                            icon: const Icon(
                              Broken.trash,
                              size: 20,
                              color: Colors.redAccent,
                            ),
                            onPressed: () {
                              provider.removePinnedFolderShortcut(item.id);
                              Navigator.pop(ctx);
                              _showStorageVolumeModal(context, provider);
                            },
                          ),
                        ],
                      ),
                      onTap: () {
                        Navigator.pop(ctx);
                        provider.setRootPath(item.path);
                        provider.loadDirectory(item.path);
                      },
                    );
                  }),

                  // Network Connections Section
                  if (connections.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12.0,
                        vertical: 4.0,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            L10n.of(context).msg35546526,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.add_link_rounded, size: 20),
                            tooltip: L10n.of(context).msg67a6ea5e,
                            onPressed: () async {
                              Navigator.pop(ctx);
                              final added = await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      const NetworkConnectionWizardScreen(),
                                ),
                              );
                              if (added == true) {
                                _showStorageVolumeModal(context, provider);
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12.0),
                      child: Divider(height: 8, thickness: 1),
                    ),
                    ...connections.map((conn) {
                      IconData iconData;
                      if (FileManagerProvider.isSmbType(conn.type)) {
                        iconData = Icons.dns_rounded;
                      } else if (conn.type == 'Google Drive') {
                        iconData = Icons.cloud_circle_rounded;
                      } else if (conn.type == 'Dropbox') {
                        iconData = Icons.folder_shared_rounded;
                      } else if (conn.type == 'OneDrive') {
                        iconData = Icons.cloud_queue_rounded;
                      } else if (conn.type == 'Box') {
                        iconData = Icons.all_inbox_rounded;
                      } else if (conn.type == 'FTP') {
                        iconData = Icons.swap_horizontal_circle_rounded;
                      } else if (conn.type == 'SFTP') {
                        iconData = Icons.vpn_lock_rounded;
                      } else if (conn.type == 'WebDav') {
                        iconData = Icons.web_rounded;
                      } else {
                        iconData = Broken.wifi;
                      }
                      return ListTile(
                        leading: Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary.withValues(
                              alpha: 0.12,
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            iconData,
                            color: theme.colorScheme.primary,
                            size: 22,
                          ),
                        ),
                        title: Text(
                          conn.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 16,
                          ),
                        ),
                        subtitle: Text(
                          '${conn.type} • ${conn.host}',
                          style: TextStyle(
                            fontSize: 12,
                            color: theme.colorScheme.onSurface.withValues(
                              alpha: 0.6,
                            ),
                          ),
                        ),
                        trailing: IconButton(
                          icon: const Icon(
                            Broken.trash,
                            size: 20,
                            color: Colors.redAccent,
                          ),
                          tooltip: L10n.of(context).msgcc51d6c2,
                          onPressed: () async {
                            await NetworkConnectionsService.deleteConnection(
                              conn.id,
                            );
                            Navigator.pop(ctx);
                            _showStorageVolumeModal(context, provider);
                          },
                        ),
                        onTap: () async {
                          Navigator.pop(ctx);
                          // 使用 DirectoryScreen 统一界面打开远程连接
                          final provider = context.read<FileManagerProvider>();
                          final client = FileManagerProvider.createRemoteClient(
                            conn,
                          );
                          try {
                            await client.connect();
                            if (context.mounted) {
                              await provider.openRemoteTab(client, conn);
                            }
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(L10n.of(context).e13(e)),
                                  backgroundColor: Colors.redAccent,
                                ),
                              );
                            }
                          }
                        },
                      );
                    }),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<FileManagerProvider>(
      builder: (context, provider, child) {
        // 诊断计数（2026-11-27）：本浏览页被整页包在 Consumer 里，
        // 任何一次 provider 通知都会让这里整页重跑 build。
        // 计数用于在下一份真机日志里区分「被通知触发」与「滚动/动画触发」。
        BuildTriggerCounter.browsePageBuilds++;
        final theme = Theme.of(context);
        final isSelectionMode = provider.isSelectionMode;
        // 多选模式下也保留父目录项与顶部固定区域：避免列表整体上跳、相邻文件错位误触。
        // 父目录项不参与多选（isSelected 恒 false、无长按），点击 = 退出多选并返回上级。
        final showParentDirectory = provider.canGoUp;

        // 单窗口 ↔ 双窗口切换：重置操作栏为展开（理由见 _lastSplitScreen 字段注释）。
        // 这里直接改字段、不调 setState —— 本帧随后就用新值渲染，不必多等一帧。
        if (_lastSplitScreen != provider.enableSplitScreen) {
          _lastSplitScreen = provider.enableSplitScreen;
          _browseBarVisible = true;
          // 这里刻意不调 setState（本帧随后就用新值渲染），但必须同步给底栏，
          // 否则切回单窗口后底栏仍是折叠态的圆角顶。
          DirectoryScreen.browseBarExpanded.value = true;
          _browseBarDragAccum = 0;
        }

        // issue #86：固定开关从关→开时立即展开操作栏（设置面板切换时本页
        // 不在拖动中，_onBrowseListDrag 不会触发，需在这里兜底）。
        if (_lastPinBrowseActionBar != provider.pinBrowseActionBar) {
          _lastPinBrowseActionBar = provider.pinBrowseActionBar;
          if (provider.pinBrowseActionBar) {
            _browseBarVisible = true;
            DirectoryScreen.browseBarExpanded.value = true;
            _browseBarDragAccum = 0;
          }
        }

        if (provider.shouldScrollToHighlight) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (_scrollController.hasClients) {
              provider.resetScrollToHighlight();
              final firstHighlightedIndex = provider.currentFiles.indexWhere(
                (f) => provider.highlightedPaths.contains(f.path),
              );
              if (firstHighlightedIndex != -1) {
                double targetOffset = 0.0;
                if (provider.isGridView) {
                  final crossAxisCount =
                      (MediaQuery.sizeOf(context).width /
                              (110 * provider.iconScale))
                          .floor()
                          .clamp(2, 10);
                  final row = firstHighlightedIndex ~/ crossAxisCount;
                  final itemHeight =
                      (150 *
                              provider.iconScale *
                              provider.itemPaddingMultiplier)
                          .clamp(100.0, 300.0);
                  // 网格：定位到目标文件所在行的中央
                  targetOffset = row * itemHeight + itemHeight / 2;
                } else {
                  final itemHeight = (72 * provider.itemPaddingMultiplier)
                      .clamp(40.0, 150.0);
                  // 列表：定位到目标文件的中央
                  targetOffset =
                      firstHighlightedIndex * itemHeight + itemHeight / 2;
                }
                // 真正居中：让目标文件垂直居中显示在可视区域内
                final viewport = _scrollController.position.viewportDimension;
                final maxScroll = _scrollController.position.maxScrollExtent;
                final centerOffset = (targetOffset - viewport / 2).clamp(
                  0.0,
                  maxScroll,
                );
                _scrollController.jumpTo(centerOffset);
              }
            }
          });
        }

        return PopScope(
          canPop: false,
          onPopInvoked: (didPop) {
            if (didPop) return;
            // 本页不是当前显示页（用户停留在分类页/设置页等）时不处理返回：
            // 否则会把壳内页面（媒体分类页 / 查看器）的返回当作「浏览页后退」，
            // 在本地根目录时触发 onNavigateTab(0) → ShellNavigator.popAll()，
            // 一次性清空壳内栈。详见 isActive 字段注释。
            if (!widget.isActive) return;
            if (isSelectionMode) {
              provider.clearSelection();
            } else {
              // 始终尝试返回：provider.goBack 内部已处理“远程根目录→本地根目录”
              // 以及“本地根目录→分类页”等边界情况，不应在此用 canGoBack 短路。
              _goBack(provider);
            }
          },
          child: Scaffold(
            // 必须与外层 HomeScreen 的 Scaffold 同色（同一个 theme.scaffoldBackgroundColor）：
            // 本页的 bottomNavigationBar 槽位就是操作栏那一条，它左右 16dp 的留白、
            // 以及玻璃层下方透出的底色全都取这里。只要和 4-tab 槽位差一档，
            // 底部控制台（操作栏 + 4-tab）就会露一圈色差，看起来像贴了块底板。
            // AMOLED 开关打开时该值本身即纯黑，无需再单独判断 brightness。
            backgroundColor: AppTheme.getAmoledScaffoldBackground(theme),
            // 注意（勿删）：必须关掉 **Scaffold 自身的** primary —— 只给下面的 AppBar 设
            // primary: false 是**无效**的。依据 scaffold.dart：
            //   if (widget.appBar != null) {
            //     final double topPadding = widget.primary ? MediaQuery.paddingOf(context).top : 0.0;
            //     _appBarMaxHeight = AppBar.preferredHeightFor(...) + topPadding;
            //   }
            // 这里读的是 Scaffold.primary（默认 true）。本页位于 HomeScreen 的 IndexedStack 内，
            // 状态栏安全区已由 HomeScreen 顶部栏消费；若此处再加一次，AppBar 的 Material 会把这段
            // 状态栏高度铺成一条 surface 色背景条 —— 即「浏览页比分类页多出来的那一层」，
            // 与标签页栏显隐、多标签开关均无关系。
            primary: false,
            // 内容延伸到底部操作栏 / 外层 4-tab 之后：列表从两块玻璃底下穿过，
            // 不再出现「栏位上下各留一条空带」的底板观感（与 HomeScreen 的
            // extendBody 配套）。body 的 padding.bottom 会被抬升为
            // 「外层底栏 + 本页操作栏」的总高，列表按它留白即可。
            extendBody: true,
            // 多选/普通模式 appBar 均置空高度：避免多选时 appBar 占高导致列表整体下移错位。
            // 退出多选由系统返回键（home_screen PopScope）与点选已选文件取消承担。
            appBar: AppBar(
              primary: false,
              automaticallyImplyLeading: false,
              surfaceTintColor: Colors.transparent,
              scrolledUnderElevation: 0,
              toolbarHeight: 0,
              // 顶部/底部导航栏由 HomeScreen 统一提供，此处置空工具栏。
              actions: const [SizedBox.shrink()],
            ),
            body: Column(
              children: [
                // 顶部固定区域（标签页 + 路径面包屑）：多选时也保留，避免列表上跳错位。
                _buildFixedTopArea(context, provider),
                if (provider.filterType != FileFilterType.all)
                  _buildActiveFilterBanner(context, provider),
                if (provider.isLoading)
                  LinearProgressIndicator(
                    minHeight: 2.5,
                    backgroundColor: theme.colorScheme.primary.withValues(
                      alpha: 0.1,
                    ),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      theme.colorScheme.primary,
                    ),
                  ),
                Expanded(
                  // 单窗口剪切板胶囊的悬浮边界：覆盖整个列表内容区，
                  // 长按拖动时 clamp 在这里面，不会飘到顶部固定区/底部操作栏。
                  key: _clipboardBoundaryKey,
                  child: DragTarget<DragPayload>(
                    onWillAccept: (data) {
                      if (data == null || data.paths.isEmpty) return false;
                      if (!data.hasMoved) return false;
                      final sourceParent = p.posix.dirname(data.paths.first);
                      // 落点优先取悬停传感器声明的目录（父目录 `...` / 子目录），
                      // 未悬停条目时回退到当前目录。这样悬停导航后列表重建、
                      // 条目级 DragTarget 被 dispose，drop 仍能由本稳定 target 执行。
                      final target = data.dropDestination ?? provider.currentPath;
                      if (sourceParent == target) return false;
                      if (data.paths.any(
                        (x) =>
                            target == x ||
                            target.startsWith(x + p.posix.separator),
                      ))
                        return false;
                      return true;
                    },
                    onAccept: (data) async {
                      if (!data.hasMoved) return;
                      final target = data.dropDestination ?? provider.currentPath;
                      // 悬停导航可能尚未完成（计时器未到）就已松手：先把当前 tab
                      // 落到目标目录，保证「松手即移动到所见目录」稳定生效。
                      if (provider.currentPath != target) {
                        await provider.loadDirectory(
                          target,
                          recordHistory: false,
                        );
                        if (!context.mounted) return;
                      }
                      if (provider.showDragDropDialog) {
                        DragDropActionDialog.show(
                          context: context,
                          sourcePaths: data.paths,
                          initialTargetPath: target,
                          isRemote: data.isRemote,
                          remoteItems: data.remoteItems,
                          connection: data.connection,
                        );
                      } else {
                        // 2026-12-19：无需确认时，同盘直接移动、跨盘直接复制。
                        // 远程参与时一律按跨盘复制处理，避免误删源端文件。
                        final sameVolume = !data.isRemote &&
                            !provider.activeTab.isRemote &&
                            data.paths.every(
                              (src) => FileUtils.isSameStorageVolume(
                                src,
                                target,
                                volumeRoots: provider.storageVolumes
                                    .map((v) => v.path),
                              ),
                            );
                        if (data.isRemote &&
                            data.remoteItems != null &&
                            data.connection != null) {
                          provider.setRemoteClipboard(
                            data.remoteItems!,
                            isCut: sameVolume,
                            connection: data.connection!,
                          );
                        } else {
                          provider.setClipboard(
                            data.paths,
                            isCut: sameVolume,
                          );
                        }
                        await provider.pasteFile(
                          context,
                          clearAfterPaste: true,
                        );
                      }
                      provider.clearSelection();
                    },
                    builder: (context, candidateData, rejectedData) {
                      return GestureDetector(
                        behavior: HitTestBehavior.translucent,
                        child: provider.enableSplitScreen
                            // 双窗口：两个 pane 各自的滚动通知会冒泡到这里，统一驱动操作栏折叠/展开，
                            // 与单窗口行为一致。此前完全没有监听 → 双窗口滚动不改变折叠态，
                            // 切入双窗口前若是折叠态，操作栏就永远不出现（高度被压成 0）。
                            ? NotificationListener<ScrollNotification>(
                                onNotification: (n) {
                                  if (n is ScrollUpdateNotification &&
                                      n.dragDetails != null) {
                                    _onBrowseListDrag(
                                      n.scrollDelta ?? 0,
                                      n.metrics.pixels,
                                      n.metrics.maxScrollExtent,
                                    );
                                  }
                                  return false; // 继续冒泡，不影响其他监听者
                                },
                                // ⚠️ 两个窗口必须紧贴：这里只能是两个 Expanded，中间不能
                                // 插任何定宽盒子（会把窗口推开一条缝）、也不能再叠东西
                                // 压在状态条上。「互换左右窗口」的入口已迁到底部操作栏。
                                // 双窗口布局方向：左右分屏 / 上下分屏
                                // （上半区/下半区），窗口顶栏手势可切换。
                                // 顶栏拖拽的跟手预览在 PaneBrowser 内部实现：
                                // 只有被按住的那个窗口位移，松手缓动回弹。
                                child: provider.splitVertical
                                    ? Column(
                                          children: [
                                            Expanded(
                                              child: PaneBrowser(
                                                tabIndex:
                                                    provider.paneTabIndex(0),
                                                paneIndex: 0,
                                              ),
                                            ),
                                            Expanded(
                                              child: PaneBrowser(
                                                tabIndex:
                                                    provider.paneTabIndex(1),
                                                paneIndex: 1,
                                              ),
                                            ),
                                          ],
                                        )
                                      : Row(
                                          children: [
                                            Expanded(
                                              child: PaneBrowser(
                                                tabIndex:
                                                    provider.paneTabIndex(0),
                                                paneIndex: 0,
                                              ),
                                            ),
                                            Expanded(
                                              child: PaneBrowser(
                                                tabIndex:
                                                    provider.paneTabIndex(1),
                                                paneIndex: 1,
                                              ),
                                            ),
                                          ],
                                        ),
                              )
                            : (provider.isLoading &&
                                  provider.currentFiles.isEmpty &&
                                  !provider.isPasting)
                            ? const Center(child: CircularProgressIndicator())
                            : provider.needsPermission
                            ? RestrictedFolderBanner(
                                onEnableRoot: () => provider.enableRootMode(),
                                onEnableShizuku: () =>
                                    provider.enableShizukuMode(),
                                onGoBack: provider.canGoBack
                                    ? () => _goBack(provider)
                                    : null,
                                isRootAvailable: provider.isRootAvailable,
                              )
                            : Column(
                                children: [
                                  // 顶部剪贴板栏（折叠/展开）+ 复制/剪切进度最小化浮窗（单窗口同样生效，靠左）
                                  ValueListenableBuilder<bool>(
                                    valueListenable: provider.progressMinimized,
                                    builder: (ctx, progressMin, _) {
                                      return AnimatedContainer(
                                        duration: const Duration(
                                          milliseconds: 200,
                                        ),
                                        curve: Curves.easeInOut,
                                        // 单/双窗口切换按钮常驻 ⇒ 高度恒为 28
                                        // （与双窗口各窗顶栏一致）。
                                        height: 28.0,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                        ),
                                        decoration: BoxDecoration(
                                          color: theme
                                              .colorScheme
                                              .surfaceVariant
                                              .withValues(alpha: 0.25),
                                          border: Border(
                                            bottom: BorderSide(
                                              color: theme.colorScheme.outline
                                                  .withValues(alpha: 0.08),
                                            ),
                                          ),
                                        ),
                                        child: Stack(
                                          children: [
                                            // 底层：进度浮窗按钮 + 文件/文件夹计数（左对齐填充整行）
                                            Positioned.fill(
                                              child: Row(
                                                children: [
                                                  // 左侧：复制/剪切进度最小化浮窗按钮（点击后台后出现，可重新打开进度页）
                                                  if (progressMin)
                                                    GestureDetector(
                                                      onTap: () {
                                                        provider
                                                                .progressNotifier
                                                                .backgroundMode =
                                                            false;
                                                        provider
                                                                .progressMinimized
                                                                .value =
                                                            false;
                                                        FileOperationProgressDialog.show(
                                                          ctx,
                                                          provider,
                                                        );
                                                      },
                                                      child: Container(
                                                        width: 22,
                                                        height: 22,
                                                        margin:
                                                            const EdgeInsets.only(
                                                              right: 6,
                                                            ),
                                                        decoration:
                                                            BoxDecoration(
                                                              shape: BoxShape
                                                                  .circle,
                                                              color: theme
                                                                  .colorScheme
                                                                  .primary
                                                                  .withValues(
                                                                    alpha: 0.12,
                                                                  ),
                                                              border: Border.all(
                                                                color: theme
                                                                    .colorScheme
                                                                    .primary
                                                                    .withValues(
                                                                      alpha:
                                                                          0.45,
                                                                    ),
                                                                width: 0.5,
                                                              ),
                                                            ),
                                                        child: Stack(
                                                          alignment:
                                                              Alignment.center,
                                                          children: [
                                                            SizedBox(
                                                              width: 14,
                                                              height: 14,
                                                              child: CircularProgressIndicator(
                                                                strokeWidth: 2,
                                                                valueColor:
                                                                    AlwaysStoppedAnimation<
                                                                      Color
                                                                    >(
                                                                      theme
                                                                          .colorScheme
                                                                          .primary,
                                                                    ),
                                                              ),
                                                            ),
                                                            Icon(
                                                              Icons.sync,
                                                              size: 9,
                                                              color: theme
                                                                  .colorScheme
                                                                  .primary,
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                    ),
                                                  // 中间：文件/文件夹计数（常驻显示，计数开关已移除，多选时也保留）
                                                  // 布局：文件夹数靠左，文件数居中，切换按钮靠右。
                                                  ...[
                                                    const SizedBox(width: 10),
                                                    Icon(
                                                      Broken.folder,
                                                      size: 13,
                                                      color: theme
                                                          .colorScheme
                                                          .onSurface
                                                          .withValues(
                                                            alpha: 0.7,
                                                          ),
                                                    ),
                                                    const SizedBox(width: 4),
                                                    ConstrainedBox(
                                                      constraints:
                                                          const BoxConstraints(
                                                            maxWidth: 90,
                                                          ),
                                                      child: Text(
                                                        L10n.of(
                                                          context,
                                                        ).ui_folders_count(
                                                          provider.currentFiles
                                                              .where(
                                                                (e) => e
                                                                    .isDirectory,
                                                              )
                                                              .length,
                                                        ),
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: TextStyle(
                                                          fontSize: 11,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          color: theme
                                                              .colorScheme
                                                              .onSurface
                                                              .withValues(
                                                                alpha: 0.8,
                                                              ),
                                                        ),
                                                      ),
                                                    ),
                                                    const SizedBox(width: 12),
                                                    Icon(
                                                      Broken.document,
                                                      size: 13,
                                                      color: theme
                                                          .colorScheme
                                                          .onSurface
                                                          .withValues(
                                                            alpha: 0.7,
                                                          ),
                                                    ),
                                                    const SizedBox(width: 4),
                                                    ConstrainedBox(
                                                      constraints:
                                                          const BoxConstraints(
                                                            maxWidth: 90,
                                                          ),
                                                      child: Text(
                                                        L10n.of(
                                                          context,
                                                        ).ui_files_count(
                                                          provider.currentFiles
                                                              .where(
                                                                (e) => !e
                                                                    .isDirectory,
                                                              )
                                                              .length,
                                                        ),
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: TextStyle(
                                                          fontSize: 11,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          color: theme
                                                              .colorScheme
                                                              .onSurface
                                                              .withValues(
                                                                alpha: 0.8,
                                                              ),
                                                        ),
                                                      ),
                                                    ),
                                                    // 文件数居中：与切换按钮之间
                                                    // 再均分一个 Spacer。
                                                    const Spacer(),
                                                  ],
                                                  // 右上角：单/双窗口切换
                                                  // （单窗模式显「2」=切到双窗）。
                                                  const Spacer(),
                                                  const SizedBox(width: 8),
                                                  SplitWindowToggle(
                                                    isDual: false,
                                                    color:
                                                        theme.colorScheme.primary,
                                                    background:
                                                        theme.colorScheme.surface,
                                                    tooltip: L10n.of(
                                                      context,
                                                    ).ui_dual_window,
                                                    onTap: () => provider
                                                        .toggleSplitScreen(),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            // 顶层：剪贴板摘要（右对齐，临时显示，覆盖计数，不随滚动消失）
                                            // 长按可拖动悬浮到列表任意位置；双窗口下由 PaneBrowser
                                            // 各自持有按钮并 clamp 在自身区域内。
                                            if (provider.hasClipboard)
                                              FloatingClipboardChip(
                                                scope: 'single',
                                                boundaryKey:
                                                    _clipboardBoundaryKey,
                                                label: _clipboardLabel(
                                                  provider,
                                                ),
                                                isCut: provider.isCut,
                                                maxLabelWidth: 120,
                                                visible: widget.isActive,
                                                onTap: () =>
                                                    _showClipboardMenuSheet(
                                                      context,
                                                      provider,
                                                    ),
                                              ),
                                          ],
                                        ),
                                      );
                                    },
                                  ),
                                  Expanded(
                                    child: Stack(
                                      children: [
                                        NotificationListener<
                                          ScrollNotification
                                        >(
                                          onNotification: (n) {
                                            // issue #42：滚动开始 / 结束切换底栏玻璃层的背景模糊
                                            // （见 [DirectoryScreen.browseListScrolling]）——
                                            // 滚动期间冻结模糊，静止后恢复。
                                            if (n is ScrollStartNotification) {
                                              DirectoryScreen
                                                      .browseListScrolling
                                                      .value =
                                                  true;
                                            } else if (n
                                                is ScrollEndNotification) {
                                              DirectoryScreen
                                                      .browseListScrolling
                                                      .value =
                                                  false;
                                            } else if (n
                                                    is ScrollUpdateNotification &&
                                                n.dragDetails != null) {
                                              _onBrowseListDrag(
                                                n.scrollDelta ?? 0,
                                                n.metrics.pixels,
                                                n.metrics.maxScrollExtent,
                                              );
                                            }
                                            return false;
                                          },
                                          // ⚠️ RepaintBoundary（2026-11-27 性能修复）：
                                          // 文件列表是浏览页最大的一块内容。本项目原先**全库
                                          // 没有一处 RepaintBoundary**，于是任何一处的重绘
                                          // （底栏胶囊动画、标签栏指示器、分类卡片阴影……）
                                          // 都会把脏区一路**上传到根**，逼迫**整屏**重新
                                          // 光栅化 —— 真机日志实测：
                                          //   掉帧 402ms (build 56ms, raster 328ms)
                                          // CPU 侧只占 56ms，光栅化却要 328ms。
                                          // 套上边界后，列表之外的动画不再牵连它。
                                          child: RepaintBoundary(
                                            child: CustomScrollView(
                                              controller: _scrollController,
                                              physics: const BouncingScrollPhysics(
                                                parent:
                                                    AlwaysScrollableScrollPhysics(),
                                              ),
                                              slivers: [
                                                CupertinoSliverRefreshControl(
                                                  onRefresh: () =>
                                                      provider.loadDirectory(
                                                        provider.currentPath,
                                                        showLoading: false,
                                                        clearCache: true,
                                                      ),
                                                ),
                                                if (provider
                                                        .currentFiles
                                                        .isEmpty &&
                                                    !showParentDirectory)
                                                  SliverFillRemaining(
                                                    hasScrollBody: false,
                                                    child: Center(
                                                      child: Padding(
                                                        padding:
                                                            const EdgeInsets.symmetric(
                                                              horizontal: 24,
                                                              vertical: 32,
                                                            ),
                                                        child: Column(
                                                          mainAxisAlignment:
                                                              MainAxisAlignment
                                                                  .center,
                                                          children: [
                                                            Container(
                                                              padding:
                                                                  const EdgeInsets.all(
                                                                    24,
                                                                  ),
                                                              decoration: BoxDecoration(
                                                                color:
                                                                    Theme.of(
                                                                          context,
                                                                        )
                                                                        .colorScheme
                                                                        .primary
                                                                        .withValues(
                                                                          alpha:
                                                                              0.08,
                                                                        ),
                                                                shape: BoxShape
                                                                    .circle,
                                                              ),
                                                              child: Icon(
                                                                Broken
                                                                    .folder_open,
                                                                size: 72,
                                                                color:
                                                                    Theme.of(
                                                                          context,
                                                                        )
                                                                        .colorScheme
                                                                        .primary
                                                                        .withValues(
                                                                          alpha:
                                                                              0.6,
                                                                        ),
                                                              ),
                                                            ),
                                                            const SizedBox(
                                                              height: 24,
                                                            ),
                                                            Text(
                                                              L10n.of(
                                                                context,
                                                              ).msge9691076,
                                                              style: Theme.of(context)
                                                                  .textTheme
                                                                  .titleLarge
                                                                  ?.copyWith(
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .bold,
                                                                    color: Theme.of(
                                                                      context,
                                                                    ).colorScheme.onSurface,
                                                                  ),
                                                            ),
                                                            const SizedBox(
                                                              height: 8,
                                                            ),
                                                            Text(
                                                              L10n.of(
                                                                context,
                                                              ).msg551f98ba,
                                                              textAlign:
                                                                  TextAlign
                                                                      .center,
                                                              style: Theme.of(context)
                                                                  .textTheme
                                                                  .bodyMedium
                                                                  ?.copyWith(
                                                                    color:
                                                                        Theme.of(
                                                                          context,
                                                                        ).colorScheme.onSurface.withValues(
                                                                          alpha:
                                                                              0.55,
                                                                        ),
                                                                  ),
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                    ),
                                                  )
                                                else
                                                  SliverPadding(
                                                    padding: EdgeInsets.only(
                                                      // extendBody 后 4-tab/操作栏悬浮在列表上：
                                                      // 底部留白 = 底栏总高（padding.bottom 已被 Scaffold
                                                      // 抬升），再加一点余量。
                                                      bottom:
                                                          MediaQuery.paddingOf(
                                                            context,
                                                          ).bottom +
                                                          8,
                                                      left: provider.isGridView
                                                          ? 16
                                                          : 0,
                                                      right: provider.isGridView
                                                          ? 16
                                                          : 0,
                                                      top: 8,
                                                    ),
                                                    sliver: provider.isGridView
                                                        ? SliverGrid(
                                                            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                                              crossAxisCount:
                                                                  (MediaQuery.sizeOf(
                                                                            context,
                                                                          ).width /
                                                                          (110 *
                                                                              provider.iconScale))
                                                                      .floor()
                                                                      .clamp(
                                                                        2,
                                                                        10,
                                                                      ),
                                                              mainAxisSpacing:
                                                                  (12 *
                                                                          provider
                                                                              .itemPaddingMultiplier)
                                                                      .clamp(
                                                                        4.0,
                                                                        24.0,
                                                                      ),
                                                              crossAxisSpacing:
                                                                  (12 *
                                                                          provider
                                                                              .itemPaddingMultiplier)
                                                                      .clamp(
                                                                        4.0,
                                                                        24.0,
                                                                      ),
                                                              childAspectRatio:
                                                                  0.75,
                                                            ),
                                                            delegate: SliverChildBuilderDelegate(
                                                              (context, index) {
                                                                if (showParentDirectory &&
                                                                    index ==
                                                                        0) {
                                                                  return _buildParentDirectoryItem(
                                                                    context,
                                                                    provider,
                                                                    isGrid:
                                                                        true,
                                                                  );
                                                                }
                                                                final item =
                                                                    provider
                                                                        .currentFiles[index -
                                                                        (showParentDirectory
                                                                            ? 1
                                                                            : 0)];
                                                                final isSelected = provider
                                                                    .selectedPaths
                                                                    .contains(
                                                                      item.path,
                                                                    );
                                                                if (item
                                                                    .isDirectory) {
                                                                  // 左右滑触发多选（MT 管理器式）：非多选态选中本项；
                                                                  // 多选态把锚点与当前项之间的全部条目加入选中。
                                                                  final itemSwipeSelect = () {
                                                                    provider.longPressSelect(
                                                                      item.path,
                                                                    );
                                                                  };
                                                                  // 长按不动弹出的单文件三点菜单（与 ⋮ 按钮同一菜单）。
                                                                  final itemMenu = () {
                                                                    if (item
                                                                        .isDirectory) {
                                                                      BrowseItemMenu
                                                                          .showFolderMenu(
                                                                        context,
                                                                        folder:
                                                                            item,
                                                                        onAction:
                                                                            (action) =>
                                                                                _handleAction(context, action, item.path),
                                                                      );
                                                                    } else {
                                                                      BrowseItemMenu
                                                                          .showFileMenu(
                                                                        context,
                                                                        file:
                                                                            item,
                                                                        onAction:
                                                                            (action) =>
                                                                                _handleAction(context, action, item.path),
                                                                      );
                                                                    }
                                                                  };
                                                                  return DragDropHandler(
                                                                    path: item
                                                                        .path,
                                                                    isDirectory:
                                                                        true,
                                                                    onSwipeSelect:
                                                                        itemSwipeSelect,
                                                                    onItemMenu:
                                                                        itemMenu,
                                                                    isRemote: item
                                                                        .isRemote,
                                                                    remoteItems:
                                                                        item.remoteSource !=
                                                                            null
                                                                        ? [
                                                                            item.remoteSource!,
                                                                          ]
                                                                        : null,
                                                                    connection:
                                                                        item.isRemote
                                                                            ? provider.activeTab.remoteConnection
                                                                            : null,
                                                                    child: FolderGridItem(
                                                                      folder:
                                                                          item,
                                                                      isSelected:
                                                                          isSelected,
                                                                      iconScale:
                                                                          provider
                                                                              .iconScale,
                                                                      itemPaddingMultiplier:
                                                                          provider
                                                                              .itemPaddingMultiplier,
                                                                      onTap: () {
                                                                        if (isSelectionMode) {
                                                                          provider.toggleSelection(
                                                                            item.path,
                                                                          );
                                                                        } else {
                                                                          _openFolder(
                                                                            provider,
                                                                            item.path,
                                                                          );
                                                                        }
                                                                      },
                                                                      onLongPress:
                                                                          provider
                                                                              .enableDragDrop
                                                                          ? null
                                                                          : itemMenu,
                                                                      onIconTap: () =>
                                                                          provider.toggleSelection(
                                                                            item.path,
                                                                          ),
                                                                      onAction: (action) => _handleAction(
                                                                        context,
                                                                        action,
                                                                        item.path,
                                                                      ),
                                                                    ),
                                                                  );
                                                                } else {
                                                                  // 左右滑触发多选（MT 管理器式）：非多选态选中本项；
                                                                  // 多选态把锚点与当前项之间的全部条目加入选中。
                                                                  final itemSwipeSelect = () {
                                                                    provider.longPressSelect(
                                                                      item.path,
                                                                    );
                                                                  };
                                                                  // 长按不动弹出的单文件三点菜单（与 ⋮ 按钮同一菜单）。
                                                                  final itemMenu = () {
                                                                    if (item
                                                                        .isDirectory) {
                                                                      BrowseItemMenu
                                                                          .showFolderMenu(
                                                                        context,
                                                                        folder:
                                                                            item,
                                                                        onAction:
                                                                            (action) =>
                                                                                _handleAction(context, action, item.path),
                                                                      );
                                                                    } else {
                                                                      BrowseItemMenu
                                                                          .showFileMenu(
                                                                        context,
                                                                        file:
                                                                            item,
                                                                        onAction:
                                                                            (action) =>
                                                                                _handleAction(context, action, item.path),
                                                                      );
                                                                    }
                                                                  };
                                                                  return DragDropHandler(
                                                                    path: item
                                                                        .path,
                                                                    isDirectory:
                                                                        false,
                                                                    onSwipeSelect:
                                                                        itemSwipeSelect,
                                                                    onItemMenu:
                                                                        itemMenu,
                                                                    isRemote: item
                                                                        .isRemote,
                                                                    remoteItems:
                                                                        item.remoteSource !=
                                                                            null
                                                                        ? [
                                                                            item.remoteSource!,
                                                                          ]
                                                                        : null,
                                                                    connection:
                                                                        item.isRemote
                                                                            ? provider.activeTab.remoteConnection
                                                                            : null,
                                                                    child: FileGridItem(
                                                                      file:
                                                                          item,
                                                                      isSelected:
                                                                          isSelected,
                                                                      iconScale:
                                                                          provider
                                                                              .iconScale,
                                                                      itemPaddingMultiplier:
                                                                          provider
                                                                              .itemPaddingMultiplier,
                                                                      connection:
                                                                          item.isRemote
                                                                          ? provider.activeTab.remoteConnection
                                                                          : null,
                                                                      onTap: () {
                                                                        if (isSelectionMode) {
                                                                          provider.toggleSelection(
                                                                            item.path,
                                                                          );
                                                                        } else {
                                                                          provider.openFile(
                                                                            context,
                                                                            item.path,
                                                                          );
                                                                        }
                                                                      },
                                                                      onLongPress:
                                                                          provider
                                                                              .enableDragDrop
                                                                          ? null
                                                                          : itemMenu,
                                                                      onIconTap: () =>
                                                                          provider.toggleSelection(
                                                                            item.path,
                                                                          ),
                                                                      onAction: (action) => _handleAction(
                                                                        context,
                                                                        action,
                                                                        item.path,
                                                                      ),
                                                                    ),
                                                                  );
                                                                }
                                                              },
                                                              childCount:
                                                                  provider
                                                                      .currentFiles
                                                                      .length +
                                                                  (showParentDirectory
                                                                      ? 1
                                                                      : 0),
                                                            ),
                                                          )
                                                        : SliverList(
                                                            delegate: SliverChildBuilderDelegate(
                                                              (context, index) {
                                                                if (showParentDirectory &&
                                                                    index ==
                                                                        0) {
                                                                  return _buildParentDirectoryItem(
                                                                    context,
                                                                    provider,
                                                                    isGrid:
                                                                        false,
                                                                  );
                                                                }
                                                                final item =
                                                                    provider
                                                                        .currentFiles[index -
                                                                        (showParentDirectory
                                                                            ? 1
                                                                            : 0)];
                                                                final isSelected = provider
                                                                    .selectedPaths
                                                                    .contains(
                                                                      item.path,
                                                                    );
                                                                if (item
                                                                    .isDirectory) {
                                                                  // 左右滑触发多选（MT 管理器式）：非多选态选中本项；
                                                                  // 多选态把锚点与当前项之间的全部条目加入选中。
                                                                  final itemSwipeSelect = () {
                                                                    provider.longPressSelect(
                                                                      item.path,
                                                                    );
                                                                  };
                                                                  // 长按不动弹出的单文件三点菜单（与 ⋮ 按钮同一菜单）。
                                                                  final itemMenu = () {
                                                                    if (item
                                                                        .isDirectory) {
                                                                      BrowseItemMenu
                                                                          .showFolderMenu(
                                                                        context,
                                                                        folder:
                                                                            item,
                                                                        onAction:
                                                                            (action) =>
                                                                                _handleAction(context, action, item.path),
                                                                      );
                                                                    } else {
                                                                      BrowseItemMenu
                                                                          .showFileMenu(
                                                                        context,
                                                                        file:
                                                                            item,
                                                                        onAction:
                                                                            (action) =>
                                                                                _handleAction(context, action, item.path),
                                                                      );
                                                                    }
                                                                  };
                                                                  return DragDropHandler(
                                                                    path: item
                                                                        .path,
                                                                    isDirectory:
                                                                        true,
                                                                    onSwipeSelect:
                                                                        itemSwipeSelect,
                                                                    onItemMenu:
                                                                        itemMenu,
                                                                    isRemote: item
                                                                        .isRemote,
                                                                    remoteItems:
                                                                        item.remoteSource !=
                                                                            null
                                                                        ? [
                                                                            item.remoteSource!,
                                                                          ]
                                                                        : null,
                                                                    connection:
                                                                        item.isRemote
                                                                            ? provider.activeTab.remoteConnection
                                                                            : null,
                                                                    child: FolderItem(
                                                                      folder:
                                                                          item,
                                                                      isSelected:
                                                                          isSelected,
                                                                      iconScale:
                                                                          provider
                                                                              .iconScale,
                                                                      itemPaddingMultiplier:
                                                                          provider
                                                                              .itemPaddingMultiplier,
                                                                      onTap: () {
                                                                        if (isSelectionMode) {
                                                                          provider.toggleSelection(
                                                                            item.path,
                                                                          );
                                                                        } else {
                                                                          _openFolder(
                                                                            provider,
                                                                            item.path,
                                                                          );
                                                                        }
                                                                      },
                                                                      onLongPress:
                                                                          provider
                                                                              .enableDragDrop
                                                                          ? null
                                                                          : itemMenu,
                                                                      onIconTap: () =>
                                                                          provider.toggleSelection(
                                                                            item.path,
                                                                          ),
                                                                      onAction: (action) => _handleAction(
                                                                        context,
                                                                        action,
                                                                        item.path,
                                                                      ),
                                                                    ),
                                                                  );
                                                                } else {
                                                                  // 左右滑触发多选（MT 管理器式）：非多选态选中本项；
                                                                  // 多选态把锚点与当前项之间的全部条目加入选中。
                                                                  final itemSwipeSelect = () {
                                                                    provider.longPressSelect(
                                                                      item.path,
                                                                    );
                                                                  };
                                                                  // 长按不动弹出的单文件三点菜单（与 ⋮ 按钮同一菜单）。
                                                                  final itemMenu = () {
                                                                    if (item
                                                                        .isDirectory) {
                                                                      BrowseItemMenu
                                                                          .showFolderMenu(
                                                                        context,
                                                                        folder:
                                                                            item,
                                                                        onAction:
                                                                            (action) =>
                                                                                _handleAction(context, action, item.path),
                                                                      );
                                                                    } else {
                                                                      BrowseItemMenu
                                                                          .showFileMenu(
                                                                        context,
                                                                        file:
                                                                            item,
                                                                        onAction:
                                                                            (action) =>
                                                                                _handleAction(context, action, item.path),
                                                                      );
                                                                    }
                                                                  };
                                                                  return DragDropHandler(
                                                                    path: item
                                                                        .path,
                                                                    isDirectory:
                                                                        false,
                                                                    onSwipeSelect:
                                                                        itemSwipeSelect,
                                                                    onItemMenu:
                                                                        itemMenu,
                                                                    isRemote: item
                                                                        .isRemote,
                                                                    remoteItems:
                                                                        item.remoteSource !=
                                                                            null
                                                                        ? [
                                                                            item.remoteSource!,
                                                                          ]
                                                                        : null,
                                                                    connection:
                                                                        item.isRemote
                                                                            ? provider.activeTab.remoteConnection
                                                                            : null,
                                                                    child: FileItem(
                                                                      file:
                                                                          item,
                                                                      isSelected:
                                                                          isSelected,
                                                                      iconScale:
                                                                          provider
                                                                              .iconScale,
                                                                      itemPaddingMultiplier:
                                                                          provider
                                                                              .itemPaddingMultiplier,
                                                                      connection:
                                                                          item.isRemote
                                                                          ? provider.activeTab.remoteConnection
                                                                          : null,
                                                                      showOpenWithOption:
                                                                          true,
                                                                      onTap: () {
                                                                        if (isSelectionMode) {
                                                                          provider.toggleSelection(
                                                                            item.path,
                                                                          );
                                                                        } else {
                                                                          provider.openFile(
                                                                            context,
                                                                            item.path,
                                                                          );
                                                                        }
                                                                      },
                                                                      onLongPress:
                                                                          provider
                                                                              .enableDragDrop
                                                                          ? null
                                                                          : itemMenu,
                                                                      onIconTap: () =>
                                                                          provider.toggleSelection(
                                                                            item.path,
                                                                          ),
                                                                      onAction: (action) => _handleAction(
                                                                        context,
                                                                        action,
                                                                        item.path,
                                                                      ),
                                                                    ),
                                                                  );
                                                                }
                                                              },
                                                              childCount:
                                                                  provider
                                                                      .currentFiles
                                                                      .length +
                                                                  (showParentDirectory
                                                                      ? 1
                                                                      : 0),
                                                            ),
                                                          ),
                                                  ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        // 单窗口快滚滑块：右缘浮动，拖动可快速滚动列表；
                                        // 仅单窗口分支内（双窗口宽度减半 + 贴近分屏线，不显示）
                                        FastScrollThumb(
                                          controller: _scrollController,
                                          active: widget.isActive,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                      );
                    },
                  ),
                ),
              ],
            ),
            floatingActionButtonLocation: null,
            floatingActionButton: null,
            // 底部 4-tab 导航由 HomeScreen 统一提供；选择模式使用选择操作栏。
            // 非选择模式下浏览操作栏显示在 4-tab 上方（showFloatingAddButton 控制显隐），
            // 随列表滚动自动折叠/展开。
            //
            // ⚠️ 必须用 Column 在操作栏下面垫一段「外层底栏高度」的空白：
            // HomeScreen 的 Scaffold 开了 extendBody，body 一直延伸到底栏后面，
            // 而**本页自己的** bottomNavigationBar 仍然贴在 body 的最底部 ——
            // 不垫这段空白，操作栏会被 4-tab 整个盖住（用户反馈：前进/后退/新建
            // 全看不见）。`paddingOf(context).bottom` 在这里正好等于外层底栏总高
            // （选择模式 / 关闭导航栏时自动退化为仅手势条高度），减掉 4-tab 的
            // 顶部留白就能让两条胶囊零间距紧贴。
            bottomNavigationBar: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isSelectionMode)
                  MultiSelectActionBar(
                    provider: provider,
                    // 多选态 4-tab 保持可见（HomeScreen 不再整条隐藏）：只要
                    // 导航栏开启且常驻，多选栏就与它拼成整块（只圆上角、不画
                    // 底边描边），与普通操作栏完全一致。
                    attached: widget.navBarAttached ||
                        (provider.bottomNavBarEnabled &&
                            provider.persistentTabBar),
                  )
                else if (provider.showFloatingAddButton)
                  _buildCollapsibleBrowseActionBar(context, provider),
                SizedBox(
                  // 普通态与多选态共用**同一条**空白公式（2026-12-19）：
                  // `padding.bottom − kLiquidNavTopGap` 恰好把栏底沿顶到 4-tab
                  // 胶囊顶部，两条栏零间距紧贴。多选栏不再自带 SafeArea，
                  // 位置由这里统一校准，与普通操作栏像素级一致。
                  height: (MediaQuery.paddingOf(context).bottom -
                            kLiquidNavTopGap)
                        .clamp(0.0, double.infinity),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildActiveFilterBanner(
    BuildContext context,
    FileManagerProvider provider,
  ) {
    final theme = Theme.of(context);
    final filter = provider.filterType;
    String label = '';
    IconData icon = Broken.category;
    Color color = theme.colorScheme.primary;

    switch (filter) {
      case FileFilterType.all:
        break;
      case FileFilterType.documents:
        label = L10n.of(context).msg0c36f64f;
        icon = Broken.document;
        color = Colors.blueAccent;
        break;
      case FileFilterType.images:
        label = L10n.of(context).ui_images_only;
        icon = Broken.image;
        color = Colors.purpleAccent;
        break;
      case FileFilterType.audio:
        label = L10n.of(context).msg26b041dd;
        icon = Broken.music;
        color = Colors.greenAccent;
        break;
      case FileFilterType.videos:
        label = L10n.of(context).ui_videos_only;
        icon = Broken.video;
        color = Colors.redAccent;
        break;
      case FileFilterType.archives:
        label = L10n.of(context).msge632ba85;
        icon = Broken.archive;
        color = Colors.brown;
        break;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.25), width: 1.5),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                L10n.of(context).label(label),
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13.5,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.9),
                ),
              ),
            ),
            TextButton.icon(
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                backgroundColor: color.withValues(alpha: 0.15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () => provider.toggleHideFoldersInFilter(),
              icon: Icon(
                provider.hideFoldersInFilter
                    ? Broken.folder
                    : Broken.folder_connection,
                color: color,
                size: 15,
              ),
              label: Text(
                provider.hideFoldersInFilter
                    ? L10n.of(context).ui_show_folders
                    : L10n.of(context).msg0e77af8a,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.bold,
                  fontSize: 11,
                ),
              ),
            ),
            const SizedBox(width: 10),
            InkWell(
              onTap: () => provider.setFilterType(FileFilterType.all),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: Icon(Broken.close_square, color: color, size: 16),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 面包屑裁剪器：左侧可凹陷（上一级箭头插入处），右侧可凸出箭头（插入下一级）
class _BreadcrumbClipper extends CustomClipper<Path> {
  final bool hasLeftIndent;
  final bool hasRightArrow;
  final double arrowWidth;

  _BreadcrumbClipper({
    required this.hasLeftIndent,
    required this.hasRightArrow,
    required this.arrowWidth,
  });

  @override
  Path getClip(Size size) {
    final path = Path();
    // 左侧凹陷：尖端向内（arrowWidth, mid），形成一个 V 形凹槽
    if (hasLeftIndent) {
      path.moveTo(0, 0);
      path.lineTo(arrowWidth, size.height / 2);
      path.lineTo(0, size.height);
    } else {
      path.moveTo(0, 0);
      path.lineTo(0, size.height);
    }
    // 底部
    if (hasRightArrow) {
      path.lineTo(size.width - arrowWidth, size.height);
    } else {
      path.lineTo(size.width, size.height);
    }
    // 右侧凸出箭头：尖端向外（size.width, mid）
    if (hasRightArrow) {
      path.lineTo(size.width, size.height / 2);
      path.lineTo(size.width - arrowWidth, 0);
    } else {
      path.lineTo(size.width, 0);
    }
    // 顶部
    if (hasLeftIndent) {
      path.lineTo(arrowWidth, 0);
    } else {
      path.lineTo(0, 0);
    }
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant _BreadcrumbClipper oldDelegate) {
    return hasLeftIndent != oldDelegate.hasLeftIndent ||
        hasRightArrow != oldDelegate.hasRightArrow ||
        arrowWidth != oldDelegate.arrowWidth;
  }
}

/// 沿 V 形路径描边绘制边框，确保斜边（箭头凹陷/凸出）也有完整边框。
/// 置于 CustomPaint 的 foregroundPainter 中，绘制在 ClipPath 上方，
/// 不被裁剪。
class _BreadcrumbBorderPainter extends CustomPainter {
  final _BreadcrumbClipper clipper;
  final Color color;
  final double width;

  _BreadcrumbBorderPainter({
    required this.clipper,
    required this.color,
    required this.width,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(clipper.getClip(size), paint);
  }

  @override
  bool shouldRepaint(covariant _BreadcrumbBorderPainter oldDelegate) {
    return color != oldDelegate.color ||
        width != oldDelegate.width ||
        clipper.hasLeftIndent != oldDelegate.clipper.hasLeftIndent ||
        clipper.hasRightArrow != oldDelegate.clipper.hasRightArrow ||
        clipper.arrowWidth != oldDelegate.clipper.arrowWidth;
  }
}

class _AnimatedTitleButton extends StatefulWidget {
  final VoidCallback onTap;
  const _AnimatedTitleButton({required this.onTap});

  @override
  State<_AnimatedTitleButton> createState() => _AnimatedTitleButtonState();
}

class _AnimatedTitleButtonState extends State<_AnimatedTitleButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.94,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) => Transform.scale(
        scale: _scaleAnimation.value,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            splashColor: theme.colorScheme.primary.withValues(alpha: 0.3),
            highlightColor: theme.colorScheme.primary.withValues(alpha: 0.15),
            onTapDown: (_) => _controller.forward(),
            onTapCancel: () => _controller.reverse(),
            onTap: () {
              _controller.reverse();
              widget.onTap();
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 10.0,
                vertical: 6.0,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    L10n.of(context).ui_files,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 22,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Broken.arrow_down_2,
                      size: 16,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 负边距的合法等价物（面包屑重叠专用）。
///
/// `Container` 的负 margin 会触发 `margin.isNonNegative` 断言 —— debug 下面包屑
/// 直接红屏（Android release 断言被剥离，行为与本组件一致，所以从未暴露）。
/// 本组件让子项按自然宽度布局与绘制，但本盒只占 `child.width - shift` 的宽度，
/// Row 中后续兄弟因此整体左移 [shift]，实现与负 margin 完全一致的视觉重叠、
/// 布局总宽与命中区域（子项绘制溢出本盒右侧 8px，由后绘制的右邻项覆盖）。
class _OverlapLeft extends SingleChildRenderObjectWidget {
  const _OverlapLeft({required this.shift, required super.child});

  /// 本盒相对子项自然宽度收缩的横向量。
  final double shift;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderOverlapLeft(shift);

  @override
  void updateRenderObject(
    BuildContext context,
    covariant _RenderOverlapLeft renderObject,
  ) {
    renderObject.shift = shift;
  }
}

class _RenderOverlapLeft extends RenderProxyBox {
  _RenderOverlapLeft(this.shift);

  double shift;

  @override
  void performLayout() {
    final child = this.child;
    if (child == null) {
      size = constraints.smallest;
      return;
    }
    // 横向无界（水平 ScrollView 内）时按原约束布局，子项取自然宽度；
    // 有界时允许子项比本盒 allot 宽 [shift]，保证自然宽度不受挤压。
    final inner = constraints.maxWidth == double.infinity
        ? constraints
        : BoxConstraints(
            minWidth: constraints.minWidth + shift,
            maxWidth: constraints.maxWidth + shift,
          );
    child.layout(inner, parentUsesSize: true);
    size = constraints.constrain(
      Size(child.size.width - shift, child.size.height),
    );
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    // 关键：与负 margin 的绘制语义严格对齐。负 margin（Padding 左内边距为
    // -shift）会把子项画在盒原点左侧 (-shift, 0)，即每一项都向左凸出 shift；
    // 缺了这一步，首项与次项只会齐平（0 重叠），表现为面包屑多出一条 8px 缝。
    if (child != null) {
      context.paintChild(child!, offset + Offset(-shift, 0));
    }
  }
}
