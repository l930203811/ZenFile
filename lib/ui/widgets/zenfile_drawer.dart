import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/icon_fonts/broken_icons.dart';
import '../../core/app_version.dart';
import '../../providers/file_manager_provider.dart';
import '../screens/global_search_screen.dart';
import '../screens/wake_on_lan_screen.dart';
import '../screens/vault_lock_screen.dart';
import '../screens/ftp_server_screen.dart';
import '../../services/network_connections_service.dart';
import '../screens/network_connection_wizard_screen.dart';
import '../screens/network_category_screen.dart';
import '../../models/network_connection_model.dart';
import '../../services/remote_guard_service.dart';
import 'package:zenfile/l10n/generated/app_localizations.dart';

import '../screens/about_screen.dart';
import '../screens/update_screen.dart';
import '../screens/web_sharing_screen.dart';
import '../../providers/media_provider.dart';
import 'quick_categories_grid.dart';
import 'liquid_pressable.dart';
import 'remote_conn_actions_sheet.dart';
import '../screens/recycle_bin_screen.dart';
import '../screens/quick_transfer_screen.dart';
import '../screens/qr_scanner_screen.dart';
import '../screens/decibel_meter_screen.dart';
import '../screens/text_editor_screen.dart';
import '../../services/preferences_service.dart';
import '../../services/root_shizuku_service.dart';
import '../navigation/shell_navigator.dart';

class ZenFileDrawer extends StatefulWidget {
  final VoidCallback toggleTheme;
  final ThemeMode themeMode;
  final Function(int)? onNavigateTab;
  final double? width;

  /// 「收藏夹」一项：由 HomeScreen 实现（收起抽屉后弹出底部收藏夹面板）。
  final VoidCallback? onOpenFavorites;

  /// 抽屉顶部卡片「设置」按钮：由 HomeScreen 实现（收起抽屉并切到设置页）。
  final VoidCallback? onOpenSettings;

  const ZenFileDrawer({
    super.key,
    required this.toggleTheme,
    required this.themeMode,
    this.onNavigateTab,
    this.width,
    this.onOpenFavorites,
    this.onOpenSettings,
  });

  @override
  State<ZenFileDrawer> createState() => _ZenFileDrawerState();
}

class _ZenFileDrawerState extends State<ZenFileDrawer> {
  // 各栏目的展开状态，key 对应持久化存储的 sectionKey
  late final Map<String, bool> _sectionExpanded = {};

  /// 根目录（/）所在分区的容量：total / available。
  /// 与内部存储（/storage/emulated/0，通常位于 /data 分区）不是同一个挂载点，
  /// 容量差异很大，必须单独 statfs。
  int? _rootTotalBytes;
  int? _rootAvailableBytes;

  @override
  void initState() {
    super.initState();
    // 从持久化存储恢复各栏目展开状态，默认折叠
    const keys = ['local', 'network', 'categories', 'tools', 'settings'];
    for (final key in keys) {
      _sectionExpanded[key] = PreferencesService.getDrawerSectionExpanded(key);
    }
    _loadRootSpace();
  }

  /// 异步读取根目录所在分区的总容量与可用容量。
  ///
  /// Android 上 `/` 通常是只读 rootfs（几 GB），与内部存储所在分区不同，
  /// 所以要单独查询；查询失败时静默跳过，抽屉不显示容量副标题。
  Future<void> _loadRootSpace() async {
    final space = await RootShizukuService.getStorageSpace(path: '/');
    if (!mounted || space == null) return;
    final total = space['totalBytes'] ?? 0;
    if (total <= 0) return;
    setState(() {
      _rootTotalBytes = total;
      _rootAvailableBytes = space['availableBytes'] ?? 0;
    });
  }

  /// 容量副标题文案：形如「共 117 GB，剩余 28.52 GB」。
  String? _capacitySubtitle(int? totalBytes, int? availableBytes) {
    if (totalBytes == null || totalBytes <= 0) return null;
    final l10n = L10n.of(context);
    // 注意：gen-l10n 按占位符字母序生成参数签名，free 在前、total 在后。
    return l10n.ui_storage_total_free(
      _formatCapacity(availableBytes ?? 0),
      _formatCapacity(totalBytes),
    );
  }

  /// 容量格式化：≥100 时不显示小数（117 GB），否则两位小数（28.52 GB）。
  static String _formatCapacity(int bytes) {
    if (bytes <= 0) return '0 B';
    const suffixes = ['B', 'KB', 'MB', 'GB', 'TB', 'PB'];
    var index = 0;
    double value = bytes.toDouble();
    while (value >= 1024 && index < suffixes.length - 1) {
      value /= 1024;
      index++;
    }
    final decimals = value >= 100 ? 0 : 2;
    return '${value.toStringAsFixed(decimals)} ${suffixes[index]}';
  }

  void _toggleSection(String key, bool expanded) {
    setState(() {
      _sectionExpanded[key] = expanded;
    });
    PreferencesService.saveDrawerSectionExpanded(key, expanded);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final fileManager = context.watch<FileManagerProvider>();
    final mediaProvider = context.watch<MediaProvider>();
    final connections = NetworkConnectionsService.getConnections();
    final allCategoriesMap = QuickCategoriesGrid.getAllCategoriesMap(context, isDark, widget.onNavigateTab ?? (index) {});
    // 抽屉分类区的完整条目：激活分类 + 系统入口（自定义快捷方式 / 连接），
    // 顺序统一走 full_grid_order（与分类页网格、「自定义快捷方式」页配置区同链）。
    final drawerCategoryKeys = _drawerCategoryKeys(mediaProvider, allCategoriesMap);

    return Drawer(
      width: widget.width,
      backgroundColor: theme.scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(topRight: Radius.circular(28), bottomRight: Radius.circular(28)),
      ),
      child: SafeArea(
        child: Column(
          children: [
            // Header Banner
            _buildDrawerHeader(context, theme, isDark),
            const SizedBox(height: 8),

            // Scrollable Menu Items
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ===== 本地 =====
                    _buildExpandableSection(
                      context,
                      sectionKey: 'local',
                      icon: Broken.folder,
                      title: L10n.of(context).ui_nav,
                      children: [
                        for (final vol in fileManager.storageVolumes)
                          _buildDrawerTile(
                            context,
                            icon: vol.isInternal ? Broken.folder_open : Icons.sd_storage_rounded,
                            title: _getLocalizedVolumeName(context, vol),
                            subtitle: _capacitySubtitle(
                              vol.totalBytes,
                              vol.totalBytes > 0
                                  ? vol.totalBytes - vol.usedBytes
                                  : null,
                            ),
                            isSelected: fileManager.rootPath == vol.path,
                            onTap: () {
                              Navigator.pop(context);
                              fileManager.setRootPath(vol.path);
                              fileManager.loadDirectory(vol.path);
                              widget.onNavigateTab?.call(1);
                            },
                          ),
                        _buildDrawerTile(
                          context,
                          icon: Broken.cpu,
                          title: L10n.of(context).msgd730e478,
                          subtitle: _capacitySubtitle(
                            _rootTotalBytes,
                            _rootAvailableBytes,
                          ),
                          isSelected: fileManager.rootPath == '/',
                          onTap: () {
                            Navigator.pop(context);
                            fileManager.setRootPath('/');
                            fileManager.loadDirectory('/');
                            widget.onNavigateTab?.call(1);
                          },
                        ),
                        _buildDrawerTile(
                          context,
                          icon: Broken.search_normal,
                          title: L10n.of(context).msg681c0f39,
                          onTap: () {
                            Navigator.pop(context);
                            Navigator.push(context, MaterialPageRoute(builder: (_) => const GlobalSearchScreen()));
                          },
                        ),
                        _buildDrawerTile(
                          context,
                          icon: Broken.trash,
                          title: L10n.of(context).ui_recycle_bin,
                          onTap: () {
                            Navigator.pop(context);
                            ShellNavigator.push(context, MaterialPageRoute(builder: (_) => const RecycleBinScreen()));
                          },
                        ),
                      ],
                    ),

                    // ===== 网络 =====
                    _buildExpandableSection(
                      context,
                      sectionKey: 'network',
                      icon: Broken.cloud_connection,
                      title: L10n.of(context).msgf13fc21c,
                      children: [
                        _buildDrawerTile(
                          context,
                          icon: Broken.wifi,
                          title: L10n.of(context).ftp2,
                          onTap: () {
                            Navigator.pop(context);
                            ShellNavigator.push(context, MaterialPageRoute(builder: (_) => const FtpServerScreen()));
                          },
                        ),
                        _buildDrawerTile(
                          context,
                          icon: Icons.language_rounded,
                          title: L10n.of(context).ui_web_share,
                          onTap: () {
                            Navigator.pop(context);
                            ShellNavigator.push(context, MaterialPageRoute(builder: (_) => const WebSharingScreen()));
                          },
                        ),
                        ..._buildConnectionTiles(context, connections),
                        _buildDrawerTile(
                          context,
                          icon: Icons.add_link_rounded,
                          title: L10n.of(context).msg41e625d1,
                          onTap: () async {
                            final navigator = Navigator.of(context);
                            navigator.pop(); // 关闭抽屉
                            final added = await navigator.push<bool>(
                              MaterialPageRoute(
                                builder: (_) => const NetworkConnectionWizardScreen(),
                              ),
                            );
                            // 添加成功后跳到已保存连接列表页，与分类页—网络行为一致
                            if (added == true && navigator.mounted) {
                              await ShellNavigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => NetworkCategoryScreen(onNavigateTab: widget.onNavigateTab),
                                ),
                              );
                            }
                          },
                        ),
                      ],
                    ),

                    // ===== 分类 =====
                    _buildExpandableSection(
                      context,
                      sectionKey: 'categories',
                      icon: Icons.category_rounded,
                      title: L10n.of(context).cat_quick_categories,
                      children: [
                        // 分类 + 系统入口（自定义快捷方式 / 连接 / 开启后的设置）
                        // 统一在这条可拖动列表里渲染，不再有尾部固定入口。
                        ..._buildCategoryTiles(context, drawerCategoryKeys, allCategoriesMap),
                      ],
                    ),

                    // ===== 工具 =====
                    _buildExpandableSection(
                      context,
                      sectionKey: 'tools',
                      icon: Icons.home_repair_service,
                      title: L10n.of(context).drawer_tools,
                      children: [
                        _buildDrawerTile(
                          context,
                          icon: Broken.lock,
                          title: L10n.of(context).msgbb590f19,
                          onTap: () {
                            Navigator.pop(context);
                            Navigator.push(context, MaterialPageRoute(builder: (_) => const VaultLockScreen()));
                          },
                        ),
                        _buildDrawerTile(
                          context,
                          icon: Broken.electricity,
                          title: L10n.of(context).wol_title,
                          onTap: () {
                            Navigator.pop(context);
                            ShellNavigator.push(context, MaterialPageRoute(builder: (_) => const WakeOnLanScreen()));
                          },
                        ),
                        _buildDrawerTile(
                          context,
                          icon: Broken.send_2,
                          title: L10n.of(context).quick_transfer,
                          onTap: () {
                            Navigator.pop(context);
                            Navigator.push(context, MaterialPageRoute(builder: (_) => const QuickTransferScreen()));
                          },
                        ),
                        _buildDrawerTile(
                          context,
                          icon: Broken.scan,
                          title: L10n.of(context).toolbox_scan,
                          onTap: () {
                            Navigator.pop(context);
                            ShellNavigator.push(context, MaterialPageRoute(builder: (_) => const QrScannerScreen()));
                          },
                        ),
                        _buildDrawerTile(
                          context,
                          icon: Icons.graphic_eq_rounded,
                          title: L10n.of(context).decibel_meter_title,
                          onTap: () {
                            Navigator.pop(context);
                            ShellNavigator.push(context, MaterialPageRoute(builder: (_) => const DecibelMeterScreen()));
                          },
                        ),
                        _buildDrawerTile(
                          context,
                          icon: Broken.document_text,
                          title: L10n.of(context).toolbox_text_editor,
                          onTap: () {
                            // 直接打开空文本编辑器；需要打开已有文件时用编辑器右上角「导入文本文件」
                            final navigator = Navigator.of(context);
                            navigator.pop();
                            navigator.push(
                              MaterialPageRoute(
                                builder: (_) => const TextEditorScreen(),
                              ),
                            );
                          },
                        ),
                      ],
                    ),

                    // ===== 收藏夹 =====
                    // v3.1.x：与顶栏的「设置」图标互换 —— 设置移到顶栏，收藏夹落在这里
                    // （原设置的位置）。点击后由 HomeScreen 收起抽屉并弹出底部收藏夹面板。
                    _buildDrawerTile(
                      context,
                      icon: Broken.folder_favorite,
                      title: L10n.of(context).ui_favorites,
                      isPrimary: true,
                      onTap: () => widget.onOpenFavorites?.call(),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 4.0),
                      child: Divider(color: theme.colorScheme.onSurface.withValues(alpha: 0.08), height: 1),
                    ),
                    _buildDrawerTile(
                      context,
                      icon: Broken.refresh_2,
                      title: L10n.of(context).ui_view_update,
                      isPrimary: true,
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(context, MaterialPageRoute(builder: (_) => const UpdateScreen()));
                      },
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 4.0),
                      child: Divider(color: theme.colorScheme.onSurface.withValues(alpha: 0.08), height: 1),
                    ),
                    _buildDrawerTile(
                      context,
                      icon: Broken.info_circle,
                      title: L10n.of(context).zenfile1,
                      isPrimary: true,
                      onTap: () {
                        Navigator.pop(context);
                        ShellNavigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const AboutZenFileScreen()),
                        );
                      },
                    ),

                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),

            // 底部版本文本已移除（版本号改在顶部卡片内显示）。
          ],
        ),
      ),
    );
  }

  Widget _buildExpandableSection(
    BuildContext context, {
    required String sectionKey,
    required IconData icon,
    required String title,
    required List<Widget> children,
    bool showDivider = true,
  }) {
    final theme = Theme.of(context);
    final expanded = _sectionExpanded[sectionKey] ?? false;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 2.0),
          child: Theme(
            data: theme.copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              leading: Icon(icon, size: 24, color: theme.colorScheme.onSurface.withValues(alpha: 0.8)),
              title: AutoSizeText(
                title,
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: theme.colorScheme.onSurface.withValues(alpha: 0.95)),
                maxLines: 1,
                minFontSize: 12,
                overflow: TextOverflow.ellipsis,
              ),
              iconColor: theme.colorScheme.primary,
              textColor: theme.colorScheme.primary,
              collapsedIconColor: theme.colorScheme.onSurface.withValues(alpha: 0.8),
              tilePadding: const EdgeInsets.symmetric(horizontal: 16.0),
              initiallyExpanded: expanded,
              onExpansionChanged: (val) => _toggleSection(sectionKey, val),
              children: children,
            ),
          ),
        ),
        if (showDivider)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 4.0),
            child: Divider(color: theme.colorScheme.onSurface.withValues(alpha: 0.08), height: 1),
          ),
      ],
    );
  }

  Widget _buildDrawerHeader(BuildContext context, ThemeData theme, bool isDark) {
    // 蓝色渐变卡片高度：屏幕可用高度的约 8%（约等于抽屉内容区 10%），
    // 上限压到 72 确保肉眼明显变矮，避免此前 64~120 clamp 几乎看不到变化。
    final screenH = MediaQuery.of(context).size.height;
    final safeTop = MediaQuery.of(context).padding.top;
    final usableH = screenH - safeTop;
    final cardHeight = (usableH * 0.10).clamp(48.0, 72.0);
    return Container(
      height: cardHeight,
      margin: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 4.0),
      padding: const EdgeInsets.symmetric(horizontal: 12.0),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [const Color(0xFF0F172A), const Color(0xFF1E293B)]
              : [theme.colorScheme.primary.withValues(alpha: 0.85), theme.colorScheme.primary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.primary.withValues(alpha: 0.25),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'ZenFile',
                  style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700, letterSpacing: 0.3),
                ),
                const SizedBox(height: 0.5),
                // 版本号取代原「精品媒体套件」副标题；底部版本文本已移除。
                FutureBuilder<String>(
                  future: getAppVersion(),
                  builder: (context, snapshot) {
                    final version = snapshot.data ?? '';
                    return Text(
                      version.isEmpty ? '' : 'v$version',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 11, fontWeight: FontWeight.w500),
                    );
                  },
                ),
              ],
            ),
          ),
          // 顶栏右侧「主题」「设置」迁移至抽屉顶部卡片右上角（与顶栏同源图标/tooltip）。
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              LiquidPressable(
                pressScale: 1.12,
                child: IconButton(
                  icon: Icon(switch (widget.themeMode) {
                    ThemeMode.system => Broken.monitor,
                    ThemeMode.light => Broken.sun_1,
                    ThemeMode.dark => Broken.moon,
                  }, color: Colors.white, size: 20),
                  tooltip: switch (widget.themeMode) {
                    ThemeMode.system => L10n.of(context).ui_follow_system,
                    ThemeMode.light => L10n.of(context).msg8755e992,
                    ThemeMode.dark => L10n.of(context).ui_dark_mode,
                  },
                  visualDensity: VisualDensity.compact,
                  constraints: const BoxConstraints.tightFor(width: 40, height: 40),
                  padding: EdgeInsets.zero,
                  onPressed: widget.toggleTheme,
                ),
              ),
              const SizedBox(width: 2),
              LiquidPressable(
                pressScale: 1.12,
                child: IconButton(
                  icon: const Icon(Broken.setting_2, color: Colors.white, size: 20),
                  tooltip: L10n.of(context).ui_personalize_settings,
                  visualDensity: VisualDensity.compact,
                  constraints: const BoxConstraints.tightFor(width: 40, height: 40),
                  padding: EdgeInsets.zero,
                  onPressed: widget.onOpenSettings,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _getLocalizedVolumeName(BuildContext context, StorageVolume vol) {
    final l10n = L10n.of(context);
    if (vol.isInternal) {
      return l10n.msg21cefa9b; // "内部存储" / "Internal Storage"
    }
    // SD Card / USB volumes
    if (vol.name.startsWith('SD Card')) {
      return l10n.msgbb34b7ec; // fallback if no specific SD card l10n
    }
    return vol.name;
  }

  IconData _iconForConnection(NetworkConnectionModel conn) {
    if (FileManagerProvider.isSmbType(conn.type)) return Icons.dns_rounded;
    if (conn.type == 'FTP') return Icons.swap_horizontal_circle_rounded;
    if (conn.type == 'SFTP') return Icons.vpn_lock_rounded;
    if (conn.type == 'WebDav') return Icons.web_rounded;
    return Broken.wifi;
  }

  /// 拖动排序：先异步落盘（会立即反映到 [NetworkConnectionsService.getConnections]），
  /// 再重绘抽屉。
  ///
  /// ⚠️ 抽屉展示的是**全量**连接（不像「网络」分类页过滤掉了下线网盘），所以这里
  /// 可以直接按 id 重排全表；写回仍走
  /// [NetworkConnectionsService.reorderConnections] 的槽位对齐。
  /// ⚠️ 回调取 `onReorderItem`（非已废弃的 `onReorder`）：newIndex 框架已按「先
  /// 移除再插入」换算过，**不能再 -1**，否则自下往上拖会偏一位。
  Future<void> _onReorderDrawerConnections(int oldIndex, int newIndex) async {
    if (oldIndex == newIndex) return;
    final list = NetworkConnectionsService.getConnections();
    if (oldIndex < 0 || oldIndex >= list.length) return;
    final moved = list.removeAt(oldIndex);
    list.insert(newIndex.clamp(0, list.length), moved);
    await NetworkConnectionsService.reorderConnections(list);
    if (mounted) setState(() {});
  }

  /// 网络分区下的已保存连接列表：不足两条时拖动没有意义，直接平铺渲染。
  List<Widget> _buildConnectionTiles(
    BuildContext context,
    List<NetworkConnectionModel> connections,
  ) {
    if (connections.length < 2) {
      return [
        for (final conn in connections)
          _buildConnectionTile(
            context,
            conn: conn,
            icon: _iconForConnection(conn),
            title: conn.name,
          ),
      ];
    }
    return [_buildReorderableConnections(context, connections)];
  }

  /// ⚠️ 与收藏夹面板同理：嵌在「SingleChildScrollView → ExpansionTile」里，以下
  /// 三处必须照写，否则不是崩就是滚不动：
  ///   1. `shrinkWrap + NeverScrollableScrollPhysics`：本列表不自滚、高度按内容撑
  ///      开，滚动统一交给抽屉外层（两层都能滚会互抢手势）；
  ///   2. `primary: false`：shrinkWrap 的滚动视图不显式关 primary 会去绑主滚动控
  ///      制器，与外层冲突；
  ///   3. item key 跟随条目自身（见 [ValueKey]），否则重排动画会把行认错。
  Widget _buildReorderableConnections(
    BuildContext context,
    List<NetworkConnectionModel> connections,
  ) {
    final theme = Theme.of(context);
    final hintColor = theme.colorScheme.onSurface.withValues(alpha: 0.4);
    return ReorderableListView.builder(
      shrinkWrap: true,
      primary: false,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      itemCount: connections.length,
      onReorderItem: _onReorderDrawerConnections,
      // 抽屉里没有第二条嵌入任何拖动按钮的空间，用一行小字告诉用户入口在哪。
      // （header 不参与重排，只是列表首部的普通 widget。）
      header: Padding(
        padding: const EdgeInsets.fromLTRB(28, 0, 8, 2),
        child: Text(
          L10n.of(context).ui_connection_reorder_hint,
          style: TextStyle(fontSize: 11, color: hintColor),
        ),
      ),
      itemBuilder: (context, index) {
        final conn = connections[index];
        return _buildConnectionTile(
          context,
          tileKey: ValueKey<String>('drawer_conn_${conn.id}'),
          conn: conn,
          icon: _iconForConnection(conn),
          title: conn.name,
        );
      },
    );
  }

  Widget _buildConnectionTile(
    BuildContext context, {
    Key? tileKey,
    required NetworkConnectionModel conn,
    required IconData icon,
    required String title,
  }) {
    final theme = Theme.of(context);

    void showOptionsSheet() {
      // 与「网络」分类页的已保存连接卡片共用同一套三点菜单
      // （桌面快捷方式 / 自动化 / 编辑 / 删除，底部弹出样式）。
      showRemoteConnectionActionsSheet(
        context,
        conn,
        onChanged: () {
          if (mounted) setState(() {});
        },
      );
    }

    return LiquidPressable(
      key: tileKey,
      pressScale: 1.03,
      child: Padding(
      padding: const EdgeInsets.only(left: 12.0, right: 4.0, top: 2.0, bottom: 2.0),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: () async {
            // 先捕获引用，pop 后 context 会失效
            final provider = context.read<FileManagerProvider>();
            final onNavigateTab = widget.onNavigateTab;
            final navigator = Navigator.of(context);
            final scaffoldMessenger = ScaffoldMessenger.of(context);
            // 远程保护开启且未解锁时，先验证 PIN 再连接
            if (!await RemoteGuardService.guard(context)) return;
            final client = FileManagerProvider.createRemoteClient(conn);
            try {
              await client.connect();
              // 连接成功后再关闭抽屉并跳转
              if (navigator.mounted) {
                navigator.pop();
                await provider.openRemoteTab(client, conn);
                onNavigateTab?.call(1);
              }
            } catch (e) {
              if (scaffoldMessenger.mounted) {
                scaffoldMessenger.showSnackBar(
                  SnackBar(content: Text(L10n.of(context).e13(e)), backgroundColor: Colors.redAccent),
                );
              }
            }
          },
          // ⚠️ 整条的长按不再弹菜单——长按已交给外层 ReorderableListView 作为
          // 拖动起手（同时挂 onLongPress 会与拖拽抢手势，表现为「按住就弹菜单、
          // 拖不动」）。编辑 / 删除从右侧三点按钮进入，功能不减。
          borderRadius: BorderRadius.circular(16),
          splashColor: theme.colorScheme.primary.withValues(alpha: 0.15),
          highlightColor: theme.colorScheme.primary.withValues(alpha: 0.08),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16.0, 12.0, 0.0, 12.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, size: 22, color: theme.colorScheme.onSurface.withValues(alpha: 0.8)),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: theme.colorScheme.onSurface.withValues(alpha: 0.9)),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                GestureDetector(
                  onTap: showOptionsSheet,
                  behavior: HitTestBehavior.translucent,
                  child: SizedBox(
                    width: 32,
                    height: 32,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Icon(Icons.more_vert_rounded, size: 20, color: theme.colorScheme.onSurface.withValues(alpha: 0.5)),
                    ),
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

  // ===== 抽屉「分类」分区：三点菜单 + 长按拖动排序 =====
  //
  // 与分类页长按菜单、「自定义快捷方式」页共用同一数据源：
  //   重命名 → MediaProvider.renameCategory（customCategoryLabels）
  //   关闭/开启类别 → MediaProvider.toggleCategory（activeCategories）
  //   拖动排序 → PreferencesService.saveFullGridOrder + MediaProvider.setCategoryOrder
  // 任一侧变更都会 notifyListeners，三处界面即时同步。

  /// 抽屉分类区的条目顺序：按 full_grid_order 过滤出「激活分类 +
  /// 系统入口（自定义快捷方式 / 连接 / 设置）」。设置入口默认关闭，
  /// 仅当用户在配置区手动开启（getSettingsEntryVisible）时才显示，
  /// 显示后与其他条目一样参与三点菜单与长按拖动排序。
  /// 与分类页网格、「自定义快捷方式」页配置区共用同一条顺序链，
  /// 任一侧拖动后这里即时跟随。
  List<String> _drawerCategoryKeys(
    MediaProvider media,
    Map<String, Map<String, dynamic>> allCategoriesMap,
  ) {
    final fullOrder = PreferencesService.resolveFullOrder(media.categoryOrder);
    final showSettings = PreferencesService.getSettingsEntryVisible();
    return [
      for (final key in fullOrder)
        if ((media.activeCategories.contains(key) && allCategoriesMap.containsKey(key)) ||
            key == PreferencesService.sysCustomKey ||
            key == PreferencesService.sysTransfersKey ||
            (key == PreferencesService.sysSettingsKey && showSettings))
          key,
    ];
  }

  List<Widget> _buildCategoryTiles(
    BuildContext context,
    List<String> labels,
    Map<String, Map<String, dynamic>> allCategoriesMap,
  ) {
    if (labels.length < 2) {
      return [
        for (final labelKey in labels) _buildLabeledTile(context, labelKey, allCategoriesMap),
      ];
    }
    return [_buildReorderableCategories(context, labels, allCategoriesMap)];
  }

  /// 单条目分发：系统入口（自定义快捷方式 / 连接）与普通分类各自渲染。
  Widget _buildLabeledTile(
    BuildContext context,
    String key,
    Map<String, Map<String, dynamic>> allCategoriesMap,
  ) {
    if (PreferencesService.isSysEntryKey(key)) {
      return _buildSysEntryTile(context, key);
    }
    return _buildCategoryTile(
      context,
      labelKey: key,
      cat: allCategoriesMap[key]!,
    );
  }

  /// 与连接列表同理：嵌在「SingleChildScrollView → ExpansionTile」里的
  /// ReorderableListView 必须 shrinkWrap + primary:false + 不自滚，
  /// 滚动统一交给抽屉外层；条目 key 跟随条目自身，否则重排动画会把行认错。
  /// 分类与系统入口（自定义快捷方式 / 连接）同列参与长按拖动排序。
  Widget _buildReorderableCategories(
    BuildContext context,
    List<String> labels,
    Map<String, Map<String, dynamic>> allCategoriesMap,
  ) {
    return ReorderableListView.builder(
      shrinkWrap: true,
      primary: false,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      itemCount: labels.length,
      onReorderItem: (oldIndex, newIndex) =>
          _onReorderDrawerCategories(oldIndex, newIndex, labels),
      itemBuilder: (context, index) {
        final key = labels[index];
        return KeyedSubtree(
          key: ValueKey<String>('drawer_cat_$key'),
          child: _buildLabeledTile(context, key, allCategoriesMap),
        );
      },
    );
  }

  /// 拖动排序写回：[labels] 是抽屉可见条目（激活分类 + 自定义快捷方式 / 连接）
  /// 的新序列。重排时只改这些条目之间的相对位置，未激活分类与「设置」入口
  /// 原位保留；随后与「自定义快捷方式」页拖拽一样同时写 full_grid_order 与
  /// 分类顺序，保证分类页网格 / 配置区 / 抽屉三方一致。
  Future<void> _onReorderDrawerCategories(
    int oldIndex,
    int newIndex,
    List<String> visibleLabels,
  ) async {
    if (oldIndex == newIndex) return;
    if (oldIndex < 0 || oldIndex >= visibleLabels.length) return;
    final media = context.read<MediaProvider>();
    final visible = List<String>.of(visibleLabels);
    final moved = visible.removeAt(oldIndex);
    visible.insert(newIndex.clamp(0, visible.length), moved);

    final fullOrder = PreferencesService.resolveFullOrder(media.categoryOrder);
    final visibleSet = Set<String>.of(visibleLabels);
    final newFull = <String>[];
    var vi = 0;
    for (final key in fullOrder) {
      if (visibleSet.contains(key) && vi < visible.length) {
        newFull.add(visible[vi++]);
      } else {
        newFull.add(key);
      }
    }
    // full_grid_order 落后于分类列表时（如新加的自定义快捷方式），缺的条目
    // 补到末尾，避免写回时丢失。
    if (vi < visible.length) {
      newFull.addAll(visible.sublist(vi));
    }
    await PreferencesService.saveFullGridOrder(newFull);
    media.setCategoryOrder(
      newFull.where((e) => !PreferencesService.isSysEntryKey(e)).toList(),
    );
  }

  Widget _buildCategoryTile(
    BuildContext context, {
    required String labelKey,
    required Map<String, dynamic> cat,
  }) {
    final theme = Theme.of(context);
    final action = cat['action'] as VoidCallback?;
    return _buildDrawerTile(
      context,
      icon: cat['icon'] as IconData,
      title: cat['label'] as String,
      onTap: () {
        Navigator.pop(context);
        action?.call();
      },
      trailing: GestureDetector(
        onTap: () => _showCategoryActionsSheet(labelKey, cat),
        behavior: HitTestBehavior.translucent,
        child: SizedBox(
          width: 32,
          height: 32,
          child: Align(
            alignment: Alignment.centerRight,
            child: Icon(
              Icons.more_vert_rounded,
              size: 20,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
            ),
          ),
        ),
      ),
    );
  }

  /// 类别三点菜单：重命名 / 关闭(开启)类别 / 自定义快捷方式。
  /// 条目与图标与分类页长按菜单（_CategoryMenuOverlayWidget）一致，
  /// 采用与远程三点菜单相同的底部弹出样式。
  void _showCategoryActionsSheet(String labelKey, Map<String, dynamic> cat) {
    final theme = Theme.of(context);
    final l10n = L10n.of(context);
    final color = cat['color'] as Color;
    final isEnabled =
        context.read<MediaProvider>().activeCategories.contains(labelKey);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: theme.colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 6),
            ListTile(
              leading: Icon(Icons.edit, color: color),
              title: Text(l10n.msgc8ce4b36),
              onTap: () {
                Navigator.pop(sheetCtx);
                _showCategoryRenameDialog(labelKey, cat);
              },
            ),
            ListTile(
              leading: Icon(
                isEnabled ? Icons.visibility_off : Icons.visibility,
                color: color,
              ),
              title: Text(
                isEnabled ? l10n.ui_close_category : l10n.ui_open_category,
              ),
              onTap: () {
                Navigator.pop(sheetCtx);
                context.read<MediaProvider>().toggleCategory(labelKey);
              },
            ),
            ListTile(
              leading: Icon(Icons.shortcut, color: color),
              title: Text(l10n.msge7d18d73),
              onTap: () {
                Navigator.pop(sheetCtx);
                QuickCategoriesGrid.showCustomizeDialog(
                  context,
                  widget.onNavigateTab,
                );
              },
            ),
            const SizedBox(height: 6),
          ],
        ),
      ),
    );
  }

  /// 类别重命名弹窗：与分类页网格 / 「自定义快捷方式」页的重命名弹窗同构，
  /// 写回同一份 MediaProvider.renameCategory（customCategoryLabels）。
  Future<void> _showCategoryRenameDialog(
    String labelKey,
    Map<String, dynamic> cat,
  ) async {
    final theme = Theme.of(context);
    final l10n = L10n.of(context);
    final controller = TextEditingController(text: cat['label'] as String);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme.scaffoldBackgroundColor,
        title: Text(
          l10n.msgc8ce4b36,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(
            hintText: l10n.msgf139c5cf,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.1),
              ),
            ),
          ),
          onSubmitted: (_) => Navigator.of(ctx).pop(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(l10n.ui_cancel),
          ),
          TextButton(
            onPressed: () {
              final newLabel = controller.text.trim();
              if (newLabel.isNotEmpty) {
                context
                    .read<MediaProvider>()
                    .renameCategory(labelKey, newLabel);
              }
              Navigator.of(ctx).pop();
            },
            child: Text(
              l10n.ui_done,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ===== 分类分区的系统入口（自定义快捷方式 / 连接 / 设置）=====
  //
  // 与分类页系统入口长按菜单（_showSystemEntryMenu）、「自定义快捷方式」页
  // 配置区共用同一数据源：
  //   重命名 → PreferencesService.save*EntryLabel
  //   显示开关 → PreferencesService.save*EntryVisible（控制分类页网格是否显示）
  // 开关状态完全同步；自定义 / 连接是默认开启的导航入口，抽屉始终保留，
  // 设置默认关闭，仅开启后出现在抽屉（三点菜单里关闭后即从抽屉消失）。

  /// 系统入口显示名（与抽屉原样式一致：自定义入口缺省叫「自定义快捷方式」）。
  String _sysEntryTitle(String entryKey) {
    final l10n = L10n.of(context);
    if (entryKey == PreferencesService.sysCustomKey) {
      return PreferencesService.getCustomEntryLabel() ?? l10n.msge7d18d73;
    }
    if (entryKey == PreferencesService.sysSettingsKey) {
      return PreferencesService.getSettingsEntryLabel() ?? l10n.cat_settings;
    }
    return PreferencesService.getTransfersEntryLabel() ?? l10n.ui_transfers;
  }

  bool _sysEntryVisible(String entryKey) {
    if (entryKey == PreferencesService.sysCustomKey) {
      return PreferencesService.getCustomEntryVisible();
    }
    if (entryKey == PreferencesService.sysSettingsKey) {
      return PreferencesService.getSettingsEntryVisible();
    }
    return PreferencesService.getTransfersEntryVisible();
  }

  Widget _buildSysEntryTile(BuildContext context, String entryKey) {
    final theme = Theme.of(context);
    final IconData icon;
    if (entryKey == PreferencesService.sysCustomKey) {
      icon = Icons.edit_note_rounded;
    } else if (entryKey == PreferencesService.sysSettingsKey) {
      icon = Broken.setting_2;
    } else {
      icon = Broken.link;
    }
    return _buildDrawerTile(
      context,
      icon: icon,
      title: _sysEntryTitle(entryKey),
      onTap: () {
        Navigator.pop(context);
        if (entryKey == PreferencesService.sysCustomKey) {
          QuickCategoriesGrid.showCustomizeDialog(context, widget.onNavigateTab);
        } else if (entryKey == PreferencesService.sysSettingsKey) {
          widget.onNavigateTab?.call(3);
        } else {
          widget.onNavigateTab?.call(2);
        }
      },
      trailing: GestureDetector(
        onTap: () => _showSysEntryActionsSheet(entryKey),
        behavior: HitTestBehavior.translucent,
        child: SizedBox(
          width: 32,
          height: 32,
          child: Align(
            alignment: Alignment.centerRight,
            child: Icon(
              Icons.more_vert_rounded,
              size: 20,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
            ),
          ),
        ),
      ),
    );
  }

  /// 系统入口三点菜单：重命名 / 隐藏(显示) / 自定义快捷方式。
  /// 条目与分类页系统入口长按菜单一致，样式与抽屉其他三点菜单统一。
  void _showSysEntryActionsSheet(String entryKey) {
    final theme = Theme.of(context);
    final l10n = L10n.of(context);
    final isVisible = _sysEntryVisible(entryKey);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: theme.colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 6),
            ListTile(
              leading: Icon(Icons.edit, color: theme.colorScheme.primary),
              title: Text(l10n.msgc8ce4b36),
              onTap: () {
                Navigator.pop(sheetCtx);
                _showSysEntryRenameDialog(entryKey);
              },
            ),
            ListTile(
              leading: Icon(
                isVisible ? Icons.visibility_off : Icons.visibility,
                color: theme.colorScheme.primary,
              ),
              title: Text(
                isVisible ? l10n.ui_close_category : l10n.ui_open_category,
              ),
              onTap: () {
                Navigator.pop(sheetCtx);
                if (entryKey == PreferencesService.sysCustomKey) {
                  PreferencesService.saveCustomEntryVisible(!isVisible);
                } else if (entryKey == PreferencesService.sysSettingsKey) {
                  // 设置入口在抽屉里关闭后，整行随开关从分类区消失。
                  PreferencesService.saveSettingsEntryVisible(!isVisible);
                } else {
                  PreferencesService.saveTransfersEntryVisible(!isVisible);
                }
                // 显隐存在 PreferencesService（非 ChangeNotifier），这里补发一次
                // provider 通知，让分类页网格 / 自定义快捷方式页 / 抽屉即时重建。
                if (mounted) context.read<MediaProvider>().notifyListeners();
              },
            ),
            ListTile(
              leading: Icon(Icons.shortcut, color: theme.colorScheme.primary),
              title: Text(l10n.msge7d18d73),
              onTap: () {
                Navigator.pop(sheetCtx);
                QuickCategoriesGrid.showCustomizeDialog(
                  context,
                  widget.onNavigateTab,
                );
              },
            ),
            const SizedBox(height: 6),
          ],
        ),
      ),
    );
  }

  /// 系统入口重命名弹窗：与「自定义快捷方式」页配置区的重命名弹窗同构，
  /// 写回同一份 PreferencesService.save*EntryLabel。
  Future<void> _showSysEntryRenameDialog(String entryKey) async {
    final theme = Theme.of(context);
    final l10n = L10n.of(context);
    final controller = TextEditingController(text: _sysEntryTitle(entryKey));
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme.scaffoldBackgroundColor,
        title: Text(
          l10n.msgc8ce4b36,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(
            hintText: l10n.msgf139c5cf,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.1),
              ),
            ),
          ),
          onSubmitted: (_) => Navigator.of(ctx).pop(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(l10n.ui_cancel),
          ),
          TextButton(
            onPressed: () {
              final newLabel = controller.text.trim();
              if (newLabel.isNotEmpty) {
                if (entryKey == PreferencesService.sysCustomKey) {
                  PreferencesService.saveCustomEntryLabel(newLabel);
                } else if (entryKey == PreferencesService.sysSettingsKey) {
                  PreferencesService.saveSettingsEntryLabel(newLabel);
                } else {
                  PreferencesService.saveTransfersEntryLabel(newLabel);
                }
              }
              Navigator.of(ctx).pop();
              // 显示名同样存在 PreferencesService，补发 provider 通知同步三处界面。
              if (mounted) context.read<MediaProvider>().notifyListeners();
            },
            child: Text(
              l10n.ui_done,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 抽屉条目的副标题（容量等次要信息）；无内容时返回 null。
  Widget? _buildTileSubtitle(String? subtitle, ThemeData theme) {
    if (subtitle == null || subtitle.isEmpty) return null;
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Text(
        subtitle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w400,
          color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
        ),
      ),
    );
  }

  Widget _buildDrawerTile(
    BuildContext context, {
    Key? key,
    Key? iconKey,
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Widget? trailing,
    String? subtitle,
    bool isSelected = false,
    bool isPrimary = false,
  }) {
    final theme = Theme.of(context);
    // 一级栏目使用与 _buildExpandableSection 一致的字体样式（fontSize 17 / w700）
    final fontSize = isPrimary ? 17.0 : 15.0;
    final fontWeight = isPrimary
        ? FontWeight.w700
        : (isSelected ? FontWeight.bold : FontWeight.w600);
    final color = isSelected
        ? theme.colorScheme.primary
        : theme.colorScheme.onSurface.withValues(alpha: isPrimary ? 0.95 : 0.9);
    return LiquidPressable(
      // 与底栏 / 面包屑同一套弹簧：按下轻微鼓起、松手回弹。
      // 抽屉条目数量少、无拖拽，直接包最外层即可。
      pressScale: 1.03,
      child: Padding(
      key: key,
      // 有 trailing（三点按钮）时右侧只留 4px：与远程连接条目的三点贴边
      // 位置对齐（远程外层 right 4 + 内层 right 0）。此前分类/系统入口是
      // 12+16=28px，三点明显偏左、两个列表不对齐（2026-12-15 用户反馈）。
      padding: EdgeInsets.fromLTRB(
        12.0, 2.0, trailing != null ? 4.0 : 12.0, 2.0,
      ),
      child: Material(
        color: isSelected ? theme.colorScheme.primary.withValues(alpha: 0.15) : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          splashColor: theme.colorScheme.primary.withValues(alpha: 0.15),
          highlightColor: theme.colorScheme.primary.withValues(alpha: 0.08),
          child: Padding(
            // trailing != null 时右 padding 归零：三点按钮的 32px 命中盒
            // 贴到条目右缘（图标 centerRight），与远程连接条目一致。
            padding: trailing != null
                ? const EdgeInsets.fromLTRB(16.0, 4.0, 0.0, 4.0)
                : const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
            child: Row(
              children: [
                Icon(key: iconKey, icon, size: 22, color: isSelected ? theme.colorScheme.primary : theme.colorScheme.onSurface.withValues(alpha: 0.8)),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AutoSizeText(
                        title,
                        style: TextStyle(fontSize: fontSize, fontWeight: fontWeight, color: color),
                        maxLines: 1,
                        minFontSize: 12,
                        overflow: TextOverflow.ellipsis,
                      ),
                      ?_buildTileSubtitle(subtitle, theme),
                    ],
                  ),
                ),
                if (trailing != null) trailing,
              ],
            ),
          ),
        ),
      ),
      ),
    );
  }
}
