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
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      NetworkConnectionWizardScreen(existingConnection: conn),
                ),
              );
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
