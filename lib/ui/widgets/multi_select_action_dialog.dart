import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;

import '../../core/icon_fonts/broken_icons.dart';
import '../../providers/file_manager_provider.dart';
import 'file_action_dialogs.dart';
import 'selection_action_bar.dart' show handleMultiSelectAction;
import 'cut_destination_sheet.dart';
import 'batch_rename_dialog.dart';
import 'package:zenfile/l10n/generated/app_localizations.dart';

/// 多选态「居中动作弹窗」。
///
/// 参考图样式：屏幕中央的圆角面板，顶部显示标题（建议传选中计数，
/// 与底栏「更多」入口一致；2026-12-19 起长按入口也统一用计数而非文件名），
/// 下方 4 列图标网格（复制/剪切/删除/重命名/设为首页/打开方式/压缩/
/// 加密/置顶/收藏/属性/分享）。动作作用于当前全部选中项，点击后先关
/// 闭弹窗再执行，避免弹窗遮挡后续确认框/进度页。
///
/// 触发入口：① 多选态长按已选中项；② 多选底栏的「更多」按钮；
/// ③ 分类页多选底栏「更多」/ 长按已选中项（经 [onAction] 分发到
/// 分类页自身处理器，见 media_category_screen）。
class MultiSelectActionDialog {
  static Future<void> show(
    BuildContext context,
    FileManagerProvider provider, {
    String? title,

    /// 自定义动作执行器：传入后所有动作键经它分发（分类页复用自身
    /// 处理器，支持 remote:// 路径与媒体资产）。为 null 时走默认的
    /// provider（浏览页）执行逻辑。
    Future<void> Function(String action)? onAction,

    /// 要隐藏的默认动作键（分类页不支持「设为首页」「加密」时隐藏）。
    Set<String> hideActions = const {},

    /// 追加到网格最前面的额外动作键（目前仅支持 'extract' 解压）。
    List<String> extraActions = const [],
  }) {
    final theme = Theme.of(context);
    final l10n = L10n.of(context);

    // 单个动作：先关弹窗，再执行。复制/剪切/删除/重命名原属底栏按钮，
    // 不在共用 handler 分支内，这里内联；其余委托给 handler。
    //
    // ⚠️ 关弹窗必须用弹窗自身的 context（dialogCtx），不能用页面 context：
    // showDialog 默认 useRootNavigator=true 把弹窗压在根 Navigator 上，而
    // 分类页等页面挂在壳层嵌套 Navigator 里——用页面 context pop 会误弹
    // 分类页本身（表现为「删除后退出到分类页首页且菜单不关闭」，2026-12-19
    // 真机反馈）。浏览页与根 Navigator 同层所以此前未暴露。
    BuildContext? dialogCtx;
    Future<void> run(String action) async {
      final dc = dialogCtx;
      if (dc != null && dc.mounted) {
        Navigator.of(dc).pop();
      }
      if (!context.mounted) return;
      if (onAction != null) {
        await onAction(action);
        return;
      }
      switch (action) {
        case 'copy':
          await handleCopyWithDestination(
            context,
            provider,
            paths: provider.selectedPaths.toList(),
            defaultCopy: () async => provider.copySelected(),
          );
          break;
        case 'cut':
          await handleCutWithDestination(
            context,
            provider,
            paths: provider.selectedPaths.toList(),
            defaultCut: () async => provider.cutSelected(),
          );
          break;
        case 'delete':
          await _delete(context, provider);
          break;
        case 'rename':
          await _rename(context, provider);
          break;
        default:
          await handleMultiSelectAction(context, provider, action);
          break;
      }
    }

    ActionItem? extraItem(String action) {
      switch (action) {
        case 'extract':
          return ActionItem(
            icon: Broken.box,
            label: l10n.ui_extract,
            onTap: () => run('extract'),
          );
      }
      return null;
    }

    final items = <ActionItem>[
      for (final action in extraActions) ?extraItem(action),
      if (!hideActions.contains('copy'))
        ActionItem(
          icon: Broken.document_copy,
          label: l10n.ui_copy,
          onTap: () => run('copy'),
        ),
      if (!hideActions.contains('cut'))
        ActionItem(
          icon: Broken.scissor,
          label: l10n.ui_cut,
          onTap: () => run('cut'),
        ),
      if (!hideActions.contains('delete'))
        ActionItem(
          icon: Broken.trash,
          label: l10n.ui_delete,
          destructive: true,
          onTap: () => run('delete'),
        ),
      if (!hideActions.contains('rename'))
        ActionItem(
          icon: Broken.edit,
          label: l10n.msgc8ce4b36,
          onTap: () => run('rename'),
        ),
      if (!hideActions.contains('set_as_home'))
        ActionItem(
          icon: Broken.home_2,
          label: l10n.ui_set_as_home,
          onTap: () => run('set_as_home'),
        ),
      if (!hideActions.contains('open_with'))
        ActionItem(
          icon: Broken.eye,
          label: l10n.msg2a4cfb07,
          onTap: () => run('open_with'),
        ),
      if (!hideActions.contains('archive'))
        ActionItem(
          icon: Broken.box_add,
          label: l10n.ui_compress,
          onTap: () => run('archive'),
        ),
      if (!hideActions.contains('encrypt'))
        ActionItem(
          icon: Broken.lock,
          label: l10n.vault_action_encrypt,
          onTap: () => run('encrypt'),
        ),
      if (!hideActions.contains('pin_to_top'))
        ActionItem(
          icon: Icons.push_pin,
          label: l10n.ui_pin_to_top,
          onTap: () => run('pin_to_top'),
        ),
      if (!hideActions.contains('favorite'))
        ActionItem(
          icon: Broken.folder_favorite,
          label: l10n.ui_favorite,
          onTap: () => run('favorite'),
        ),
      if (!hideActions.contains('properties'))
        ActionItem(
          icon: Broken.info_circle,
          label: l10n.ui_properties,
          onTap: () => run('properties'),
        ),
      if (!hideActions.contains('share'))
        ActionItem(
          icon: Icons.share_outlined,
          label: l10n.ui_share,
          onTap: () => run('share'),
        ),
    ];

    return showDialog<void>(
      context: context,
      builder: (ctx) {
        // 记录弹窗自身 context，供 run() 用它关闭弹窗（见上方注释）。
        dialogCtx = ctx;
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          backgroundColor: theme.colorScheme.surface,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            // 3 列（2026-12-19）：4 列卡片太窄，俄语/德语等长词被挤压截断。
            // 行数变多（12 项 = 4 行），包一层滚动兜底防小屏溢出。
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 18, 12, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (title != null)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          title,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    if (title != null) const SizedBox(height: 10),
                    Divider(
                      height: 1,
                      thickness: 1,
                      color:
                          theme.colorScheme.onSurface.withValues(alpha: 0.1),
                    ),
                    const SizedBox(height: 8),
                    GridView.count(
                      // 与 ActionGridSheet 居中弹窗一致：固定 3 列、比例 0.92。
                      crossAxisCount: 3,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      childAspectRatio: 0.92,
                      mainAxisSpacing: 2,
                      crossAxisSpacing: 2,
                      children: items
                          .map((a) => _CenteredActionTile(item: a, theme: theme))
                          .toList(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  static Future<void> _rename(
    BuildContext context,
    FileManagerProvider provider,
  ) async {
    final count = provider.selectedPaths.length;
    if (count == 1) {
      final path = provider.selectedPaths.first;
      final currentName = p.basename(path);
      final newName = await FileActionDialogs.showRenameDialog(
        context,
        currentName: currentName,
        title: L10n.of(context).msgc8ce4b36,
        hint: L10n.of(context).msgf139c5cf,
        actionText: L10n.of(context).msgc8ce4b36,
        sourcePath: path,
      );
      if (newName != null && newName.isNotEmpty) {
        await provider.renameFile(path, newName);
        provider.clearSelection();
      }
    } else if (count > 1) {
      await BatchRenameDialog.show(context, provider);
    }
  }

  static Future<void> _delete(
    BuildContext context,
    FileManagerProvider provider,
  ) async {
    final (confirm, toTrash) =
        await FileActionDialogs.showDeleteConfirmDialog(
      context,
      content: L10n.of(context).count1(provider.selectedPaths.length),
      items: FileActionDialogs.itemsFromPaths(provider.selectedPaths),
      recycleBinSupported:
          !(provider.activeTab.isRemote || provider.activeTab.isCryptRemote),
    );
    if (confirm) {
      try {
        await provider.deleteSelected(toTrash: toTrash);
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(L10n.of(context).msg_delete_failed(e)),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    }
  }
}

/// 网格单格：图标在上、文字在下，与 [ActionGridSheet] 的格子同源样式。
class _CenteredActionTile extends StatelessWidget {
  final ActionItem item;
  final ThemeData theme;

  const _CenteredActionTile({required this.item, required this.theme});

  @override
  Widget build(BuildContext context) {
    final disabled = !item.enabled;
    final color = item.destructive
        ? theme.colorScheme.error
        : theme.colorScheme.primary;
    final labelColor = item.destructive
        ? theme.colorScheme.error
        : theme.colorScheme.onSurface;
    return Opacity(
      opacity: disabled ? 0.38 : 1.0,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: disabled ? null : item.onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(item.icon, size: 26, color: color),
            const SizedBox(height: 6),
            Text(
              item.label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: labelColor,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
