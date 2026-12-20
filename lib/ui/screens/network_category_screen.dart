import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/icon_fonts/broken_icons.dart';
import '../../models/network_connection_model.dart';
import '../../services/network_connections_service.dart';
// ⛔ 聚合网盘暂时下线：登录态存储 import 已注释。
// import '../../services/netdisk_auth_store.dart';
import '../../providers/file_manager_provider.dart';
import '../../services/remote_guard_service.dart';
import '../../services/remote/remote_error_localizer.dart';
import 'package:zenfile/l10n/generated/app_localizations.dart';

import 'network_connection_wizard_screen.dart';
import '../widgets/circled_back_button.dart';
import '../widgets/remote_conn_actions_sheet.dart';

class NetworkCategoryScreen extends StatefulWidget {
  final Function(int)? onNavigateTab;

  const NetworkCategoryScreen({super.key, this.onNavigateTab});

  @override
  State<NetworkCategoryScreen> createState() => _NetworkCategoryScreenState();
}

class _NetworkCategoryScreenState extends State<NetworkCategoryScreen> {
  List<NetworkConnectionModel> _connections = [];
  bool _isLoading = true;
  /// 正在连接中的连接 id：连接可能耗时数十秒（慢速外网服务器），期间
  /// 禁止重复发起连接（重复点击此前表现为「点了没反应」）。
  String? _connectingId;

  @override
  void initState() {
    super.initState();
    _loadConnections();
  }

  void _loadConnections() {
    setState(() {
      // ⛔ 聚合网盘（夸克 / 阿里云盘）暂时下线：过滤掉 NETDISK_* 连接，避免残留的
      // 网盘连接出现在列表里、点开报错。恢复时去掉 .where 一行即可。
      _connections = NetworkConnectionsService.getConnections()
          .where((c) => !_isNetdisk(c))
          .toList();
      _isLoading = false;
    });
  }

  bool _isNetdisk(NetworkConnectionModel c) =>
      c.type.toLowerCase().contains('netdisk');

  /// 点击已保存连接：远程保护 PIN → 连接 → 打开远程 tab → 切浏览页。
  ///
  /// 连接 + 列目录在慢速外网服务器上可能耗时 15~60 秒：此前点击后零反馈、
  /// connect 无总超时、createRemoteClient 同步异常落在 try 之外——三者叠加
  /// 表现为用户反馈的「测试成功但保存后点击无响应」。现点击即弹加载指示、
  /// 各步加总超时、任何失败（含未知挂起）都落到本地化错误提示。
  Future<void> _openConnection(NetworkConnectionModel conn) async {
    if (_connectingId != null) return;
    // 远程保护开启且未解锁时，先验证 PIN 再连接
    if (!await RemoteGuardService.guard(context)) return;
    if (!mounted || _connectingId != null) return;
    setState(() => _connectingId = conn.id);
    final provider = context.read<FileManagerProvider>();
    final l10n = L10n.of(context);
    // 点击即弹加载指示（根导航，与向导测试的样式一致）
    bool dialogOpen = true;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                valueColor: AlwaysStoppedAnimation<Color>(
                  Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Flexible(
              child: Text(
                l10n.msg3005ba4d,
                style: const TextStyle(fontSize: 14),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    ).whenComplete(() => dialogOpen = false);
    // 提前捕获根导航引用：等待期间页面可能被销毁（mounted 变 false），
    // 届时仍须能关掉加载弹窗，否则弹窗永久残留。
    final rootNav = Navigator.of(context, rootNavigator: true);
    void closeLoading() {
      if (dialogOpen) {
        dialogOpen = false;
        rootNav.pop();
      }
    }

    try {
      final client = FileManagerProvider.createRemoteClient(conn);
      await client.connect().timeout(const Duration(seconds: 20));
      // 必须 await：openRemoteTab 内部要 loadDirectory 到
      // rootPath，且依赖 activeTab 指向刚建的远程 tab。
      // 不 await 的话，下方 onNavigateTab(1) 会在
      // loadDirectory 完成前把 activeTab 切走（竞态），
      // 远程 tab 永远加载不到内容（表现为空目录）。
      await provider
          .openRemoteTab(client, conn)
          .timeout(const Duration(seconds: 90));
      closeLoading();
      if (mounted) {
        // 通知首页切换到浏览页，并关闭当前页面
        widget.onNavigateTab?.call(1);
        Navigator.pop(context);
      }
    } catch (e) {
      closeLoading();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(localizeRemoteError(e, l10n)),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } finally {
      closeLoading();
      if (mounted) {
        setState(() => _connectingId = null);
      } else {
        _connectingId = null;
      }
    }
  }

  IconData _getIconForType(String type) {
    if (FileManagerProvider.isSmbType(type)) return Icons.dns_rounded;
    // ⛔ 聚合网盘暂时下线：原先 quark / netdisk 的图标映射已移除。
    switch (type) {
      case 'FTP':
        return Icons.swap_horizontal_circle_rounded;
      case 'SFTP':
        return Icons.vpn_lock_rounded;
      case 'WebDav':
        return Icons.web_rounded;
      default:
        return Broken.wifi;
    }
  }

  Color _getColorForType(String type) {
    if (FileManagerProvider.isSmbType(type)) return const Color(0xFF5B21B6);
    // ⛔ 聚合网盘暂时下线：原先 quark / netdisk 的配色映射已移除。
    switch (type) {
      case 'FTP':
        return const Color(0xFFF97316);
      case 'SFTP':
        return const Color(0xFF0D9488);
      case 'WebDav':
        return const Color(0xFFE11D48);
      default:
        return const Color(0xFF00BCD4);
    }
  }

  /// 已保存连接卡片的三点操作菜单：桌面快捷方式 / 自动化 / 编辑 / 删除。
  /// 样式与条目顺序统一收敛到 [showRemoteConnectionActionsSheet]，
  /// 与抽屉页「网络」分区共用同一套实现。
  void _showConnActionsSheet(NetworkConnectionModel conn) {
    showRemoteConnectionActionsSheet(context, conn, onChanged: _loadConnections);
  }

  /// 拖动排序：先本地重排让 UI 立即跟上，再异步落盘。
  ///
  /// ⚠️ 直接用 [_connections]（已过滤掉下线网盘连接的可见列表）重排没问题，
  /// 但**不能**用它整体覆盖存储：那是全量列表的子集。真正的写回在
  /// [NetworkConnectionsService.reorderConnections] 里按 id 定位槽位完成。
  /// ⚠️ 回调用的是 `onReorderItem`（不是已废弃的 `onReorder`）：它给的 newIndex
  /// 已按「先移除再插入」换算过，这里**不能再 -1**，否则从下往上拖会偏一位。
  Future<void> _onReorderConnections(int oldIndex, int newIndex) async {
    if (oldIndex == newIndex) return;
    final list = List<NetworkConnectionModel>.of(_connections);
    if (oldIndex < 0 || oldIndex >= list.length) return;
    final moved = list.removeAt(oldIndex);
    list.insert(newIndex.clamp(0, list.length), moved);
    if (!mounted) return;
    setState(() => _connections = list);
    await NetworkConnectionsService.reorderConnections(list);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        leading: const CircledBackButton(),
        title: Text(
          L10n.of(context).ui_network,
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Broken.add),
            tooltip: L10n.of(context).msg3358aa10,
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => NetworkConnectionWizardScreen(onNavigateTab: widget.onNavigateTab)),
              );
              _loadConnections();
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _connections.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Broken.wifi, size: 64, color: theme.colorScheme.onSurface.withValues(alpha: 0.15)),
                      const SizedBox(height: 20),
                      Text(
                        L10n.of(context).msgc9c900d0,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        L10n.of(context).ftpsftpwebdavsmb1,
                        style: TextStyle(
                          color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton.icon(
                        onPressed: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => NetworkConnectionWizardScreen(onNavigateTab: widget.onNavigateTab)),
                          );
                          _loadConnections();
                        },
                        icon: const Icon(Broken.add),
                        label: Text(L10n.of(context).msg3358aa10),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    ],
                  ),
                )
              : ReorderableListView.builder(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16.0,
                    vertical: 8.0,
                  ),
                  itemCount: _connections.length,
                  // 长按卡片即可上下拖动排序（卡片本身没有长按菜单，不冲突）。
                  onReorderItem: _onReorderConnections,
                  // 少于两条时拖动没有意义，不显示排序提示，避免多余的一行。
                  header: _connections.length < 2
                      ? null
                      : Padding(
                          padding: const EdgeInsets.fromLTRB(4, 0, 4, 2),
                          child: Text(
                            L10n.of(context).ui_connection_reorder_hint,
                            style: TextStyle(
                              fontSize: 12,
                              color: theme.colorScheme.onSurface.withValues(
                                alpha: 0.45,
                              ),
                            ),
                          ),
                        ),
                  itemBuilder: (context, index) {
                    final conn = _connections[index];
                    final color = _getColorForType(conn.type);
                    final iconData = _getIconForType(conn.type);

                    return Card(
                      // 拖动排序要求每项有稳定唯一的 key：连接 id 恒定。
                      key: ValueKey('conn_${conn.id}'),
                      margin: const EdgeInsets.only(bottom: 10),
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      color: isDark ? const Color(0xFF1E1E2A) : Colors.white,
                      child: Padding(
                        // 单行信息卡片：图标 + 名称/地址 + 右侧三点菜单，
                        // 操作按钮全部收入菜单，卡片高度压到最矮
                        padding: const EdgeInsets.fromLTRB(16, 12, 6, 12),
                        child: Row(
                          children: [
                            // 信息区：图标 + 名称 + 地址，点击连接
                            Expanded(
                              child: InkWell(
                                onTap: () => _openConnection(conn),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      width: 40,
                                      height: 40,
                                      decoration: BoxDecoration(
                                        color: color.withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Icon(iconData, color: color, size: 22),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Padding(
                                        padding: const EdgeInsets.only(top: 1, right: 4),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            // 名称独占整行宽度（v3.8.8 反馈：地址被截断、
                                            // 标题一字一行竖排）。
                                            Text(
                                              conn.name,
                                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            const SizedBox(height: 2),
                                            // 第一行文本：协议类型 + 地址，整行宽度完整展示。
                                            // ⛔ 聚合网盘暂时下线：网盘「已登录」副标题分支已移除。
                                            Text(
                                              '${conn.type} · ${conn.host}:${conn.port}',
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            // 右侧三点：弹出操作菜单（桌面快捷方式 / 自动化 / 编辑 / 删除）
                            IconButton(
                              tooltip: L10n.of(context).ui_more,
                              icon: Icon(
                                Icons.more_vert_rounded,
                                size: 20,
                                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                              ),
                              onPressed: () => _showConnActionsSheet(conn),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
