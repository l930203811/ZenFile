import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';
import 'package:zenfile/l10n/generated/app_localizations.dart';
import '../../core/icon_fonts/broken_icons.dart';
import '../../providers/file_manager_provider.dart';
import 'file_action_dialogs.dart';
import '../../services/preferences_service.dart';
import '../../services/network_connections_service.dart';

/// 收藏夹底部面板。
///
/// v3.1.x：原「右侧抽屉」整体下线，改为从**底部**弹出的半屏面板（对齐 MT / NP
/// 管理器书签的交互）。唤起入口：
///   1. 左抽屉「收藏夹」一项（原「设置」的位置），见 HomeScreen._openFavoritesFromDrawer；
///   2. 底部导航栏上滑手势，见 HomeScreen._buildNavBottomBar（**仅导航栏开启时**）；
///   3. 浏览页底部操作栏上滑，见 DirectoryScreen._buildCollapsibleBrowseActionBar
///      （导航栏关闭时唯一的底部手势入口）；
///   4. 左抽屉全局搜索里的「收藏夹」条目，见 feature_search_index。
/// ⚠️ 上滑热区**绝不能贴在屏幕最底边** —— 那里属于系统手势导航的边缘识别区，
/// 上滑会被系统抢走（真机实测：面板弹不出来，还会误触系统手势）。
///
/// 面板高度**内容自适应**：分组折叠得越多面板越矮，展开越多越高，最高约屏高
/// 68%，超过之后面板内部列表滚动（`Flexible` + `SingleChildScrollView`）。
/// ⚠️ 因此这里**不能用 `Expanded`** —— 面板高度由内容决定，`Expanded` 只适合
/// 父级高度已经确定的情形（旧抽屉是撑满整高的，所以能用）。
class FavoritesSheet extends StatefulWidget {
  /// 点击收藏后切到浏览页。
  final VoidCallback? onNavigateToBrowse;

  /// 收藏数据源。由 [show] 传入，并同时以 [ChangeNotifierProvider] 挂到弹窗
  /// 子树上，供面板内部 `context.watch` 订阅（收藏增删后面板自动重建 + 高度自适应）。
  final FileManagerProvider provider;

  const FavoritesSheet({
    super.key,
    required this.provider,
    this.onNavigateToBrowse,
  });

  /// 从底部弹出收藏夹面板。
  ///
  /// 分类页 / 浏览页 / 传输页 / 设置页都可调用：弹窗挂在 Navigator 之上，
  /// 与调用时所在页面无关。
  static Future<void> show(
    BuildContext context, {
    required FileManagerProvider provider,
    VoidCallback? onNavigateToBrowse,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      // 关掉框架自带的面板下滑关闭手势：它在标题 / 提示 / 开关一带（handle +
      // header，约 100px 高）会**立刻**关面板而不先滚列表 → 误触。改为由
      // FavoritesSheet 内部的 GestureDetector + ScrollController 统一协调：
      // 下滑先把列表滚到顶，到顶后累计下滑量超过阈值才关面板。
      enableDrag: false,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      // 显式注入 Provider：弹窗的 context 挂在 Navigator 下，拿不到调用处
      // widget 树里的 Provider。
      builder: (_) => ChangeNotifierProvider<FileManagerProvider>.value(
        value: provider,
        child: FavoritesSheet(
          provider: provider,
          onNavigateToBrowse: onNavigateToBrowse,
        ),
      ),
    );
  }

  @override
  State<FavoritesSheet> createState() => _FavoritesSheetState();
}

class _FavoritesSheetState extends State<FavoritesSheet> {
  late Set<String> _collapsedGroups;

  /// 列表滚动控制器：面板自带的手势关闭后，由本类统一驱动滚动 + 关闭协调。
  final ScrollController _scrollController = ScrollController();

  /// 下滑到顶后累计的「关闭用」位移（逻辑像素）。超过阈值才真正 pop，
  /// 避免轻滑一下就关。每次新手势归零。
  double _dismissDrag = 0;

  /// 本次手势是否已触发关闭，防止 pop 后仍收到 drag 回调。
  bool _dismissed = false;

  /// 到顶后再下滑多少逻辑像素即关闭面板。
  static const double _kDismissThreshold = 64.0;

  @override
  void initState() {
    super.initState();
    _collapsedGroups = PreferencesService.getFavoritesGroupCollapsed();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  // ── 面板下滑协调：先滚动列表到顶，到顶后继续下滑才关闭面板 ──

  void _onPanelDragStart(DragStartDetails _) {
    _dismissDrag = 0;
    _dismissed = false;
  }

  void _onPanelDragUpdate(DragUpdateDetails details) {
    if (_dismissed) return;
    final delta = details.primaryDelta ?? 0;
    if (delta == 0) return;
    final pos = _scrollController.position;
    final offset = pos.pixels;

    if (delta > 0) {
      // 下滑：先把列表滚到顶。
      if (offset > 0) {
        final consumed = delta < offset ? delta : offset;
        _scrollController.jumpTo(offset - consumed);
        final leftover = delta - consumed;
        if (leftover > 0) _dismissDrag += leftover;
      } else {
        // 已到顶：累计关闭量。
        _dismissDrag += delta;
      }
      if (_dismissDrag > _kDismissThreshold) {
        _dismissed = true;
        Navigator.of(context).maybePop();
      }
    } else {
      // 上滑：往下滚列表；任何上滑都重置关闭累计。
      _dismissDrag = 0;
      final maxExtent = pos.maxScrollExtent;
      if (offset < maxExtent) {
        final room = maxExtent - offset;
        final consumed = (-delta) < room ? (-delta) : room;
        _scrollController.jumpTo(offset + consumed);
      }
    }
  }

  void _onPanelDragEnd(DragEndDetails details) {
    if (_dismissed) return;
    final velocity = details.primaryVelocity ?? 0;
    if (velocity.abs() < 200) return; // 非甩动：交给位移逻辑
    final pos = _scrollController.position;
    final offset = pos.pixels;
    if (velocity < 0 && offset < pos.maxScrollExtent) {
      // 上滑甩动：列表向下滚（估算目标，简单 fling）。
      final target = (offset + (-velocity) * 0.4).clamp(
        0.0,
        pos.maxScrollExtent,
      );
      _scrollController.animateTo(
        target,
        duration: const Duration(milliseconds: 280),
        curve: Curves.decelerate,
      );
    } else if (velocity > 0 && _dismissDrag > 0) {
      // 到顶后下滑甩动：直接关。
      _dismissed = true;
      Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    // 订阅 provider：收藏增删 / 改名后自动重建，面板高度也随之重新自适应。
    context.watch<FileManagerProvider>();
    final theme = Theme.of(context);
    final l10n = L10n.of(context);
    // 面板最高约屏高 68%；内容不足时按实际内容收矮（见下方 Flexible）。
    final maxHeight = MediaQuery.of(context).size.height * 0.68;

    return GestureDetector(
      // 整个面板的垂直拖拽由本类协调（见 _onPanelDragUpdate）：下滑先把列表
      // 滚到顶，到顶后累计下滑超过阈值才关面板；上滑正常往下滚列表。只识别
      // 垂直拖拽，点击 / 长按（收藏项、分组、开关）不受影响。
      onVerticalDragStart: _onPanelDragStart,
      onVerticalDragUpdate: _onPanelDragUpdate,
      onVerticalDragEnd: _onPanelDragEnd,
      behavior: HitTestBehavior.opaque,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildDragHandle(theme),
            _buildHeader(context, theme, l10n),
            // Flexible（而非 Expanded）：内容矮 → 面板就矮；内容超高 → 吃满
            // maxHeight 后由内部 SingleChildScrollView 滚动。
            Flexible(
              child: SingleChildScrollView(
                // 滚动由外层 GestureDetector 统一驱动（_scrollController），
                // 这里不再让滚动视图自己响应手势，避免与面板协调逻辑抢手势。
                controller: _scrollController,
                physics: const NeverScrollableScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (widget.provider.favorites.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Text(
                          l10n.msg551f98ba,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: theme.colorScheme.onSurface.withValues(
                              alpha: 0.5,
                            ),
                          ),
                        ),
                      )
                    else
                      _buildGroupedFavorites(context),

                    // 底部留白含手势条高度，避免最后一项贴住系统导航栏。
                    SizedBox(
                      height: 12 + MediaQuery.of(context).padding.bottom,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 顶部小把手：提示这是一个可下滑关闭的底部面板。
  Widget _buildDragHandle(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 4),
      child: Container(
        width: 36,
        height: 4,
        decoration: BoxDecoration(
          color: theme.colorScheme.onSurface.withValues(alpha: 0.22),
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }

  /// 面板标题行：图标 + 「收藏夹」+ 新建收藏按钮 + 上滑提示小字。
  Widget _buildHeader(BuildContext context, ThemeData theme, L10n l10n) {
    // 上滑开关状态本地缓存：面板内切换即时反映，离开面板后由
    // PreferencesService 持久化，两个手势入口读取同一份值。
    final swipeUpEnabled = PreferencesService.getSwipeUpToFavorites();
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 6, 12, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Broken.folder_favorite,
                color: theme.colorScheme.primary,
                size: 26,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  l10n.ui_favorites,
                  style: TextStyle(
                    color: theme.colorScheme.onSurface,
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              IconButton(
                icon: Icon(
                  Broken.add_circle,
                  color: theme.colorScheme.primary,
                  size: 26,
                ),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                tooltip: l10n.ui_new_favorite,
                onPressed: () => _showAddFavoriteDialog(context),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Padding(
            padding: const EdgeInsets.only(left: 40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.ui_favorites_swipe_hint,
                        style: TextStyle(
                          color: theme.colorScheme.onSurface.withValues(
                            alpha: 0.55,
                          ),
                          fontSize: 12,
                        ),
                      ),
                    ),
                    // issue #85：说明栏内直接开关「上滑打开收藏夹」，默认开启。
                    Transform.scale(
                      scale: 0.85,
                      child: Switch(
                        value: swipeUpEnabled,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        onChanged: (enabled) {
                          PreferencesService.saveSwipeUpToFavorites(enabled);
                          setState(() {});
                        },
                      ),
                    ),
                  ],
                ),
                // 收藏为空时没有可拖的条目，不必提示排序。
                if (widget.provider.favorites.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    l10n.ui_favorites_reorder_hint,
                    style: TextStyle(
                      color: theme.colorScheme.onSurface.withValues(
                        alpha: 0.45,
                      ),
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 拖动排序依赖稳定且唯一的 item key：新建收藏一定带 `id`，历史数据可能只有
  /// path，因此用 path + isRemote 兜底（同一路径可以本地/远程各存一条）。
  ValueKey<String> _favoriteItemKey(Map<String, dynamic> fav) =>
      ValueKey<String>(
        'fav_${fav['id'] ?? '${fav['path']}_${fav['isRemote']}'}',
      );

  Widget _buildFavoriteItem(
    BuildContext context, {
    required Map<String, dynamic> fav,
    required VoidCallback onTap,
  }) {
    final name = fav['name'] as String;
    final isDirectory = fav['isDirectory'] as bool;
    final isRemote = fav['isRemote'] == true;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: Row(
          children: [
            // 主内容：点击打开收藏。
            // ⚠️ 长按不再弹菜单——长按已交给 ReorderableListView 用作拖动排序的
            // 起手手势（同时挂 onLongPress 会与拖拽抢夺手势，表现为「按住就弹菜单，
            // 拖不动」）。编辑 / 删除从右侧三点按钮进入，功能不减。
            Expanded(
              child: InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Icon(
                            isDirectory ? Broken.folder : Broken.document,
                            size: 22,
                            color: isDirectory
                                ? theme.colorScheme.primary
                                : theme.colorScheme.onSurface.withValues(
                                    alpha: 0.7,
                                  ),
                          ),
                          if (isRemote)
                            Positioned(
                              right: -3,
                              bottom: -3,
                              child: Container(
                                padding: const EdgeInsets.all(1.5),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.surface,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Broken.cloud,
                                  size: 9,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          name,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // 右侧三点按钮：竖向三点（⋮），点击同样弹出「编辑 / 删除」菜单，靠右对齐
            IconButton(
              icon: Icon(
                Icons.more_vert,
                size: 22,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              tooltip: L10n.of(context).ui_more,
              onPressed: () => _showItemMenu(context, fav),
            ),
          ],
        ),
      ),
    );
  }

  /// 处理收藏项点击：无论本地还是远程，均使用「新标签页」打开，
  /// 不再覆盖已激活的 Tab；双窗口模式下新标签会落到未激活的那一侧窗口。
  /// 远程收藏需要重建连接会话（见 [_openRemoteFavorite]），本地收藏用 addTab 打开。
  /// 无论哪种情况，完成后都切换到浏览页。
  void _openFavorite(Map<String, dynamic> fav, BuildContext context) {
    final provider = widget.provider;
    final path = fav['path'] as String;
    final isDirectory = fav['isDirectory'] as bool;
    final isRemote = fav['isRemote'] == true;

    if (isRemote) {
      final connectionId = fav['connectionId'] as String?;
      if (connectionId != null) {
        final connections = NetworkConnectionsService.getConnections();
        final conn = connections.where((c) => c.id == connectionId).firstOrNull;
        if (conn != null) {
          _openRemoteFavorite(provider, conn, path, isDirectory, context);
          return;
        }
      }
      // 连接信息缺失或已删除，回退到本地新建标签页
    }

    // 一律使用新标签页打开（不再覆盖已激活的 Tab）；
    // 双窗口模式下 addTab 会自动把新标签放到未激活的那一侧窗口。
    if (isDirectory) {
      provider.addTab(path);
    } else {
      provider.addTab(p.dirname(path));
      // 跳转到父目录后，在新建标签页中打开文件本身
      provider.showFileInLocation(path);
      provider.openFile(context, path);
    }
    widget.onNavigateToBrowse?.call();
  }

  Future<void> _openRemoteFavorite(
    FileManagerProvider provider,
    dynamic connection,
    String path,
    bool isDirectory,
    BuildContext context,
  ) async {
    try {
      final remoteClient = FileManagerProvider.createRemoteClient(connection);
      await remoteClient.connect();
      await provider.openRemoteTab(remoteClient, connection);
      // openRemoteTab 已 loadDirectory 到 rootPath，若收藏目标是子目录或文件的父目录，再加载一次
      final targetPath = isDirectory ? path : p.dirname(path);
      if (targetPath != connection.rootPath) {
        await provider.loadDirectory(targetPath);
      }
      // 文件收藏：导航到父目录后打开文件本身
      if (!isDirectory) {
        provider.showFileInLocation(path);
        provider.openFile(context, path);
      }
    } catch (e) {
      // 连接失败时回退到本地 loadDirectory
      provider.loadDirectory(isDirectory ? path : p.dirname(path));
    }
    widget.onNavigateToBrowse?.call();
  }

  /// 扁平化列表条目：分组标题（不可拖动）或收藏项（可拖动）。
  /// 整张收藏表用**一个** ReorderableListView 承载，标题作为分隔项占位，
  /// 从而实现「长按拖动到任意分组」（旧版每组一个 ReorderableListView，
  /// 只能组内排序）。
  ({String groupKey, String? name, Map<String, dynamic>? fav}) _headerEntry(
    String groupKey,
    String name,
  ) =>
      (groupKey: groupKey, name: name, fav: null);

  ({String groupKey, String? name, Map<String, dynamic>? fav}) _favEntry(
    String groupKey,
    Map<String, dynamic> fav,
  ) =>
      (groupKey: groupKey, name: null, fav: fav);

  /// 按分组渲染收藏列表（统一可拖动列表）。
  /// 无 group 字段的收藏归入「默认分组」；折叠分组只渲染标题，不渲染其收藏项。
  Widget _buildGroupedFavorites(BuildContext context) {
    final l10n = L10n.of(context);
    final favorites = widget.provider.favorites;

    final groups = <String, List<Map<String, dynamic>>>{};
    for (final fav in favorites) {
      final groupName = (fav['group'] as String?)?.trim();
      final key = groupName?.isNotEmpty == true ? groupName! : '';
      groups.putIfAbsent(key, () => []).add(fav);
    }

    final sortedKeys = groups.keys.toList()
      ..sort((a, b) {
        if (a.isEmpty && b.isNotEmpty) return -1;
        if (a.isNotEmpty && b.isEmpty) return 1;
        return a.compareTo(b);
      });

    // 扁平化：分组标题 + 未折叠分组的收藏项
    final entries = <({String groupKey, String? name, Map<String, dynamic>? fav})>[];
    for (final key in sortedKeys) {
      entries.add(_headerEntry(key, key.isEmpty ? l10n.ui_default_group : key));
      if (!_collapsedGroups.contains(key)) {
        for (final fav in groups[key]!) {
          entries.add(_favEntry(key, fav));
        }
      }
    }

    return ReorderableListView.builder(
      shrinkWrap: true,
      primary: false,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      // 关闭默认拖动手柄：只给收藏项挂 ReorderableDelayedDragStartListener，
      // 分组标题不可拖动（仍可点击折叠 / 长按菜单）。
      buildDefaultDragHandles: false,
      itemCount: entries.length,
      // onReorderItem（而非已废弃的 onReorder）：回调给的 newIndex 已按「先移除
      // 再插入」换算好，这里基于扁平列表反推目标分组与组内序号。
      onReorderItem: (oldIndex, newIndex) =>
          _onFavoriteReorder(entries, oldIndex, newIndex),
      itemBuilder: (context, index) {
        final entry = entries[index];
        final fav = entry.fav;
        if (fav == null) {
          return _buildGroupHeader(
            context,
            entry.groupKey,
            entry.name ?? entry.groupKey,
            groups[entry.groupKey]!.length,
          );
        }
        return ReorderableDelayedDragStartListener(
          // 长按 500ms 才起拖：点击打开 / 三点菜单不受影响。
          key: _favoriteItemKey(fav),
          index: index,
          child: _buildFavoriteItem(
            context,
            fav: fav,
            onTap: () {
              Navigator.pop(context);
              _openFavorite(fav, context);
            },
          ),
        );
      },
    );
  }

  /// 拖动结束：把扁平列表的 [oldIndex] 移到 [newIndex]，反推目标分组及组内序号。
  void _onFavoriteReorder(
    List<({String groupKey, String? name, Map<String, dynamic>? fav})> entries,
    int oldIndex,
    int newIndex,
  ) {
    if (oldIndex == newIndex) return;
    if (oldIndex < 0 || oldIndex >= entries.length) return;
    final movedFav = entries[oldIndex].fav;
    if (movedFav == null) return; // 标题不可拖，防御性判断

    // 模拟「先移除再插入」后的扁平顺序，据此确定落点分组。
    final after = <({String groupKey, String? name, Map<String, dynamic>? fav})>[
      ...entries,
    ]..removeAt(oldIndex);
    final insertAt = newIndex.clamp(0, after.length);

    // 目标分组判定（分组标题是占位项，不承载收藏）：
    // * 落点是收藏项 → 归该项所在分组；
    // * 落点是分组标题 → 插在标题「上方」，再看它前一个元素：
    //   - 前一个也是标题（说明中间夹着一个折叠分组）→ 归该折叠分组；
    //   - 前一个是收藏项 → 归到上一组末尾（即标题上方的那个分组）；
    // * 落点在末尾 → 归最后一个条目的分组。
    String targetGroup;
    if (insertAt >= after.length) {
      targetGroup = after.isNotEmpty
          ? after.last.groupKey
          : entries[oldIndex].groupKey;
    } else if (after[insertAt].fav != null) {
      targetGroup = after[insertAt].groupKey;
    } else if (insertAt > 0 && after[insertAt - 1].fav == null) {
      targetGroup = after[insertAt - 1].groupKey;
    } else {
      var prevGroup = entries[oldIndex].groupKey;
      for (var i = insertAt - 1; i >= 0; i--) {
        if (after[i].fav != null) {
          prevGroup = after[i].groupKey;
          break;
        }
      }
      targetGroup = prevGroup;
    }

    // 目标组内序号 = 插入位置之前、同属目标分组的收藏项个数。
    var indexInGroup = 0;
    for (var i = 0; i < insertAt; i++) {
      if (after[i].fav != null && after[i].groupKey == targetGroup) {
        indexInGroup++;
      }
    }
    widget.provider.moveFavoriteToGroup(
      movedFav,
      targetGroupKey: targetGroup,
      insertIndexInGroup: indexInGroup,
    );
  }

  /// 分组标题行：点击折叠 / 展开（状态持久化），长按非空分组弹重命名/删除菜单。
  Widget _buildGroupHeader(
    BuildContext context,
    String key,
    String groupName,
    int count,
  ) {
    final theme = Theme.of(context);
    final collapsed = _collapsedGroups.contains(key);
    return GestureDetector(
      key: ValueKey('fav_group_$key'),
      onTap: () {
        setState(() {
          if (collapsed) {
            _collapsedGroups.remove(key);
          } else {
            _collapsedGroups.add(key);
          }
        });
        PreferencesService.saveFavoritesGroupCollapsed(_collapsedGroups);
      },
      onLongPress: key.isEmpty
          ? null
          : () => _showGroupMenu(context, key, groupName),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
        child: Row(
          children: [
            Icon(
              collapsed ? Broken.arrow_right_1 : Broken.arrow_down_1,
              size: 14,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                groupName,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.primary,
                ),
                textAlign: TextAlign.left,
              ),
            ),
            Text(
              '$count',
              style: TextStyle(
                fontSize: 11,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 编辑已有收藏：弹出对话框修改名称 / 路径 / 分组，再写回。
  Future<void> _editFavorite(Map<String, dynamic> fav) async {
    final provider = widget.provider;
    final initialGroup = (fav['group'] as String?)?.trim().isNotEmpty == true
        ? fav['group'] as String
        : null;
    final result = await FileActionDialogs.showFavoriteEditor(
      context,
      existingGroups: _existingGroups(),
      initialPath: fav['path'] as String,
      initialName: fav['name'] as String,
      initialGroup: initialGroup,
    );
    if (result == null) return;
    // 路径变更时检查是否与其他收藏冲突
    if (provider.isFavorite(result.path) && result.path != fav['path']) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(L10n.of(context).msg_favorite_exists)),
      );
      return;
    }
    provider.updateFavorite(
      fav,
      name: result.name,
      path: result.path,
      group: result.group ?? '',
    );
  }

  /// 长按分组标题：弹出重命名 / 删除分组菜单（默认分组 key 为空，不响应）。
  void _showGroupMenu(BuildContext context, String key, String groupName) {
    final l10n = L10n.of(context);
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Broken.edit_2, size: 22),
              title: Text(l10n.ui_rename_group),
              onTap: () {
                Navigator.pop(ctx);
                _renameGroup(key, groupName);
              },
            ),
            ListTile(
              leading: Icon(Broken.trash, size: 22, color: Colors.redAccent),
              title: Text(l10n.ui_delete_group),
              onTap: () {
                Navigator.pop(ctx);
                _deleteGroup(key, groupName);
              },
            ),
          ],
        ),
      ),
    );
  }

  /// 重命名分组：弹输入框，将该分组下所有收藏的 group 字段更新为新名称。
  Future<void> _renameGroup(String oldGroup, String oldName) async {
    final l10n = L10n.of(context);
    final controller = TextEditingController(text: oldName);
    final newName = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.ui_rename_group),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(labelText: l10n.ui_group_name),
          autofocus: true,
          textInputAction: TextInputAction.done,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.ui_cancel),
          ),
          TextButton(
            onPressed: () {
              final v = controller.text.trim();
              if (v.isEmpty || v == oldGroup) {
                Navigator.pop(ctx);
                return;
              }
              Navigator.pop(ctx, v);
            },
            child: Text(l10n.ui_save),
          ),
        ],
      ),
    );
    if (newName == null || newName == oldGroup) return;
    widget.provider.renameFavoriteGroup(oldGroup, newName);
  }

  /// 删除分组：二次确认后移除该分组下所有收藏。
  Future<void> _deleteGroup(String group, String groupName) async {
    final l10n = L10n.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.ui_delete_group),
        content: Text(l10n.msg_delete_group_confirm(groupName)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.ui_cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              l10n.ui_delete,
              style: const TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      widget.provider.deleteFavoriteGroup(group);
    }
  }

  /// 长按收藏项：弹出编辑 / 删除菜单。
  void _showItemMenu(BuildContext context, Map<String, dynamic> fav) {
    final l10n = L10n.of(context);
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Broken.edit_2, size: 22),
              title: Text(l10n.ui_edit),
              onTap: () {
                Navigator.pop(ctx);
                _editFavorite(fav);
              },
            ),
            ListTile(
              leading: Icon(Broken.trash, size: 22, color: Colors.redAccent),
              title: Text(l10n.ui_delete),
              onTap: () {
                Navigator.pop(ctx);
                // 带 connectionId：避免同路径（如两台服务器的根目录 "/"）
                // 的其它远程收藏被一起误删
                widget.provider.removeFavorite(
                  fav['path'] as String,
                  connectionId: fav['connectionId'] as String?,
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  /// 弹出「添加收藏」对话框：与编辑收藏共用同一编辑器（路径 / 名称 / 分组，
  /// 含新建分组），仅标题不同；确认后查重再写入。
  Future<void> _showAddFavoriteDialog(BuildContext context) async {
    final l10n = L10n.of(context);
    final result = await FileActionDialogs.showFavoriteEditor(
      context,
      existingGroups: _existingGroups(),
      initialPath: '',
      initialName: '',
      title: l10n.ui_add_favorite,
    );
    if (result == null) return;
    if (widget.provider.isFavorite(result.path)) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(L10n.of(context).msg_favorite_exists)),
      );
      return;
    }
    widget.provider.addFavorite(
      result.path,
      result.name,
      true,
      group: (result.group ?? '').isEmpty ? null : result.group,
    );
  }

  List<String> _existingGroups() {
    final groups = <String>{};
    for (final fav in widget.provider.favorites) {
      final group = (fav['group'] as String?)?.trim();
      if (group?.isNotEmpty == true) groups.add(group!);
    }
    return groups.toList()..sort();
  }
}
