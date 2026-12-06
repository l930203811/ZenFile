import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/services.dart';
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
import '../../services/remote/smart_fallback_client.dart';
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
import '../screens/recycle_bin_screen.dart';
import '../screens/quick_transfer_screen.dart';
import '../screens/qr_scanner_screen.dart';
import '../screens/decibel_meter_screen.dart';
import '../screens/text_editor_screen.dart';
import '../../services/preferences_service.dart';
import '../navigation/shell_navigator.dart';

class ZenFileDrawer extends StatefulWidget {
  final VoidCallback toggleTheme;
  final Function(int)? onNavigateTab;
  final double? width;

  /// 「收藏夹」一项：由 HomeScreen 实现（收起抽屉后弹出底部收藏夹面板）。
  final VoidCallback? onOpenFavorites;

  const ZenFileDrawer({
    super.key,
    required this.toggleTheme,
    this.onNavigateTab,
    this.width,
    this.onOpenFavorites,
  });

  @override
  State<ZenFileDrawer> createState() => _ZenFileDrawerState();
}

class _ZenFileDrawerState extends State<ZenFileDrawer> {
  // 各栏目的展开状态，key 对应持久化存储的 sectionKey
  late final Map<String, bool> _sectionExpanded = {};

  @override
  void initState() {
    super.initState();
    // 从持久化存储恢复各栏目展开状态，默认折叠
    const keys = ['local', 'network', 'categories', 'tools', 'settings'];
    for (final key in keys) {
      _sectionExpanded[key] = PreferencesService.getDrawerSectionExpanded(key);
    }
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
    final activeLabels = mediaProvider.categoryOrder
        .where((label) => mediaProvider.activeCategories.contains(label) && allCategoriesMap.containsKey(label))
        .toList();
    final activeList = activeLabels.map((label) => allCategoriesMap[label]!).toList();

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
                        ...activeList.map((cat) {
                          final label = cat['label'] as String;
                          final icon = cat['icon'] as IconData;
                          final action = cat['action'] as VoidCallback?;
                          final iconKey = null;

                          return _buildDrawerTile(
                            context,
                            iconKey: iconKey,
                            icon: icon,
                            title: label,
                            onTap: () {
                              Navigator.pop(context);
                              action?.call();
                            },
                          );
                        }),
                        _buildDrawerTile(
                          context,
                          icon: Icons.edit_note_rounded,
                          title: L10n.of(context).msge7d18d73,
                          onTap: () {
                            Navigator.pop(context);
                            QuickCategoriesGrid.showCustomizeDialog(context, widget.onNavigateTab);
                          },
                        ),
                        _buildDrawerTile(
                          context,
                          icon: Broken.link,
                          title: PreferencesService.getTransfersEntryLabel() ??
                              L10n.of(context).ui_transfers,
                          onTap: () {
                            Navigator.pop(context);
                            widget.onNavigateTab?.call(2);
                          },
                        ),
                        _buildDrawerTile(
                          context,
                          icon: Broken.setting_2,
                          title: PreferencesService.getSettingsEntryLabel() ??
                              L10n.of(context).cat_settings,
                          onTap: () {
                            Navigator.pop(context);
                            widget.onNavigateTab?.call(3);
                          },
                        ),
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
                            Navigator.push(context, MaterialPageRoute(builder: (_) => const QrScannerScreen()));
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

            // Footer Version Info
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12.0),
              child: FutureBuilder<String>(
                future: getAppVersion(),
                builder: (context, snapshot) {
                  final version = snapshot.data ?? '';
                  return Text(
                    version.isEmpty ? 'ZenFile' : 'ZenFile v$version',
                    style: TextStyle(fontSize: 11.5, color: theme.colorScheme.onSurface.withValues(alpha: 0.4), fontWeight: FontWeight.w600),
                  );
                },
              ),
            ),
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
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(Broken.folder, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 10),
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
                Text(
                  L10n.of(context).msgeef7e30c,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 11, fontWeight: FontWeight.w500),
                ),
              ],
            ),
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

  Future<void> _deleteConnection(BuildContext context, NetworkConnectionModel conn) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(L10n.of(context).msg432fbb31, style: TextStyle(fontWeight: FontWeight.bold)),
        content: Text(L10n.of(context).msgdeleteconn(conn.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(L10n.of(context).ui_cancel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            child: Text(L10n.of(context).ui_delete),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await NetworkConnectionsService.deleteConnection(conn.id);
      setState(() {});
    }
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
      showModalBottomSheet(
        context: context,
        backgroundColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
        builder: (ctx) {
          return Container(
            decoration: BoxDecoration(
              color: theme.scaffoldBackgroundColor,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: Icon(Broken.edit, color: theme.colorScheme.primary),
                  title: Text(L10n.of(context).drawer_edit_connection),
                  onTap: () async {
                    Navigator.pop(ctx);
                    // 编辑页可见密码，远程保护开启且未解锁时先验证 PIN
                    if (!await RemoteGuardService.guard(context)) return;
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => NetworkConnectionWizardScreen(existingConnection: conn),
                      ),
                    );
                    setState(() {});
                  },
                ),
                ListTile(
                  leading: Icon(Icons.add_to_home_screen_rounded, color: theme.colorScheme.secondary),
                  title: Text(L10n.of(context).remote_shortcut_pin_title),
                  onTap: () async {
                    Navigator.pop(ctx);
                    try {
                      const ch = MethodChannel('com.sequl.zenfile/remote_shortcut');
                      final ok = await ch.invokeMethod<bool>('createPinnedShortcut', {
                        'connectionId': conn.id,
                        'title': conn.name,
                        'remotePath': conn.rootPath,
                      });
                      if (context.mounted && ok == true) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(L10n.of(context)
                                .remote_shortcut_pin_sent(conn.name)),
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      }
                    } catch (_) {}
                  },
                ),
                ListTile(
                  leading: Icon(Icons.bolt_rounded, color: theme.colorScheme.primary),
                  title: Text(L10n.of(context).remote_intent_dialog_title),
                  onTap: () {
                    Navigator.pop(ctx);
                    showRemoteIntentHelpDialog(context, conn);
                  },
                ),
                ListTile(
                  leading: const Icon(Broken.trash, color: Colors.red),
                  title: Text(L10n.of(context).ui_delete),
                  onTap: () async {
                    Navigator.pop(ctx);
                    await _deleteConnection(context, conn);
                  },
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: SizedBox(
                    width: double.infinity,
                    child: TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: Text(L10n.of(context).ui_cancel),
                    ),
                  ),
                ),
              ],
            ),
          );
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

  Widget _buildDrawerTile(
    BuildContext context, {
    Key? key,
    Key? iconKey,
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Widget? trailing,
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
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 2.0),
      child: Material(
        color: isSelected ? theme.colorScheme.primary.withValues(alpha: 0.15) : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          splashColor: theme.colorScheme.primary.withValues(alpha: 0.15),
          highlightColor: theme.colorScheme.primary.withValues(alpha: 0.08),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: trailing != null ? 4.0 : 12.0),
            child: Row(
              children: [
                Icon(key: iconKey, icon, size: 22, color: isSelected ? theme.colorScheme.primary : theme.colorScheme.onSurface.withValues(alpha: 0.8)),
                const SizedBox(width: 16),
                Expanded(
                  child: AutoSizeText(
                    title,
                    style: TextStyle(fontSize: fontSize, fontWeight: fontWeight, color: color),
                    maxLines: 1,
                    minFontSize: 12,
                    overflow: TextOverflow.ellipsis,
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
