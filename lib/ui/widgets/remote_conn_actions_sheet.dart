import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:zenfile/l10n/generated/app_localizations.dart';

import '../../core/icon_fonts/broken_icons.dart';
import '../../models/network_connection_model.dart';
import '../../services/network_connections_service.dart';
import '../../services/remote/smart_fallback_client.dart';
import '../../services/remote_guard_service.dart';
import '../screens/network_connection_wizard_screen.dart';

/// 已保存远程连接的「三点」操作菜单：桌面快捷方式 / 自动化 Intent / 编辑 / 删除。
///
/// 「网络」分类页的已保存连接卡片与抽屉页「网络」分区的连接行**共用这一套**
/// 底部弹出样式与条目顺序；编辑 / 删除完成后的列表刷新由 [onChanged] 回调
/// 交给各自页面接回（分类页 `_loadConnections`，抽屉页 `setState`）。
Future<void> showRemoteConnectionActionsSheet(
  BuildContext context,
  NetworkConnectionModel conn, {
  VoidCallback? onChanged,
}) async {
  final theme = Theme.of(context);
  final l10n = L10n.of(context);
  await showModalBottomSheet<void>(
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
            leading: Icon(
              Icons.add_to_home_screen_rounded,
              color: theme.colorScheme.secondary,
            ),
            title: Text(l10n.remote_shortcut_pin_title),
            onTap: () async {
              Navigator.pop(sheetCtx);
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
                      content: Text(l10n.remote_shortcut_pin_sent(conn.name)),
                      duration: const Duration(seconds: 2),
                    ),
                  );
                }
              } catch (_) {}
            },
          ),
          ListTile(
            leading: Icon(
              Icons.bolt_rounded,
              color: theme.colorScheme.primary,
            ),
            title: Text(l10n.remote_intent_dialog_title),
            onTap: () {
              Navigator.pop(sheetCtx);
              showRemoteIntentHelpDialog(context, conn);
            },
          ),
          ListTile(
            leading: Icon(Broken.edit, color: theme.colorScheme.primary),
            title: Text(l10n.ui_edit),
            onTap: () async {
              Navigator.pop(sheetCtx);
              // 编辑页可见密码，远程保护开启且未解锁时先验证 PIN
              if (!await RemoteGuardService.guard(context)) return;
              if (!context.mounted) return;
              // 记录编辑前的顺序，保存返回后校正：即使底层任何路径把编辑项
              // 追加到末尾，也能强制放回原槽位。
              final beforeIds = NetworkConnectionsService.getConnections()
                  .map((c) => c.id)
                  .toList();
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      NetworkConnectionWizardScreen(existingConnection: conn),
                ),
              );
              await _restoreConnectionOrder(beforeIds, conn.id);
              onChanged?.call();
            },
          ),
          ListTile(
            leading: const Icon(Broken.trash, color: Colors.red),
            title: Text(
              l10n.ui_delete,
              style: const TextStyle(color: Colors.red),
            ),
            onTap: () async {
              Navigator.pop(sheetCtx);
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  title: Text(
                    L10n.of(context).msg432fbb31,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  content: Text(L10n.of(context).msgdeleteconn(conn.name)),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: Text(L10n.of(context).ui_cancel),
                    ),
                    ElevatedButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                      ),
                      child: Text(L10n.of(context).ui_delete),
                    ),
                  ],
                ),
              );
              if (confirmed == true) {
                await NetworkConnectionsService.deleteConnection(conn.id);
                onChanged?.call();
              }
            },
          ),
          const SizedBox(height: 6),
        ],
      ),
    ),
  );
}

/// 编辑连接返回后的顺序校正。
///
/// 正常路径下 [NetworkConnectionsService.saveConnection] 已按原 id 原地替换，
/// 顺序不会变化；若因历史残留写路径或 id 变化导致编辑后的连接被追加到末尾，
/// 这里按编辑前的 id 顺序把编辑项放回原槽位。
Future<void> _restoreConnectionOrder(
  List<String> beforeIds,
  String editedId,
) async {
  if (beforeIds.isEmpty) return;
  final after = NetworkConnectionsService.getConnections();
  // 保存前后条目数不一致（期间有增删）时不做校正，避免误写。
  if (after.length != beforeIds.length) return;
  final afterIds = after.map((c) => c.id).toList();
  var orderChanged = false;
  for (var i = 0; i < beforeIds.length; i++) {
    if (beforeIds[i] != afterIds[i]) {
      orderChanged = true;
      break;
    }
  }
  if (!orderChanged) return;

  final beforeSet = beforeIds.toSet();
  // 编辑项优先取「新出现的 id」（编辑时 id 被重新生成的情况），否则取原 id。
  NetworkConnectionModel? edited;
  for (final c in after) {
    if (!beforeSet.contains(c.id)) {
      edited = c;
      break;
    }
  }
  edited ??= after.where((c) => c.id == editedId).firstOrNull;
  if (edited == null) return;

  final byId = {for (final c in after) c.id: c};
  final restored = <NetworkConnectionModel>[];
  for (final id in beforeIds) {
    if (id == editedId) {
      restored.add(edited);
    } else {
      final item = byId[id];
      if (item != null) restored.add(item);
    }
  }
  if (restored.length != beforeIds.length) return;
  await NetworkConnectionsService.reorderConnections(restored);
}
