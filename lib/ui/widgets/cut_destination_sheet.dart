import 'package:flutter/material.dart';
import '../../core/icon_fonts/broken_icons.dart';
import '../../core/navigator_key.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../providers/file_manager_provider.dart';

/// 双窗口模式下「剪切 / 复制」的出口选择（居中弹窗）：
/// - 单窗口（或无法定位另一窗口）：直接执行默认动作（剪切/复制到剪贴板），行为不变；
/// - 双窗口：弹出居中选项 —— 剪切/复制到剪贴板，或直接剪切/复制到另一窗口
///   （立即移动/复制到另一窗口当前目录）。
Future<void> handleCutWithDestination(
  BuildContext context,
  FileManagerProvider provider, {
  required List<String> paths,
  required Future<void> Function() defaultCut,
}) async {
  if (paths.isEmpty) return;

  // 单窗口或无法定位另一窗口：保持原行为
  if (!provider.enableSplitScreen || provider.tabs.length < 2) {
    await defaultCut();
    return;
  }
  final targetTab = provider.otherPaneTabIndexForPath(paths.first);
  if (targetTab < 0) {
    await defaultCut();
    return;
  }

  final l10n = L10n.of(context);
  final choice = await _showDestinationDialog(
    context,
    title: l10n.ui_cut,
    clipboardIcon: Broken.clipboard,
    clipboardLabel: l10n.cut_to_clipboard,
    otherWindowLabel: l10n.cut_to_other_window,
  );
  if (choice == null || !context.mounted) return;

  // 先走现有剪切（本地/远程剪贴板统一由 cutFile/cutSelected 处理）
  await defaultCut();
  // 选项二：立即粘贴（移动）到另一窗口的当前目录
  if (choice == 'other_window') {
    // 多选剪切会清空选中并让调用方 widget（如选择操作栏）unmount，
    // 用全局根 Navigator 的 context 兜底，避免拿已失效的 context 弹进度框。
    final pasteContext = navigatorKey.currentContext ?? context;
    if (!pasteContext.mounted) return;
    await provider.pasteFileToTab(pasteContext, targetTab, clearAfterPaste: true);
  }
}

/// 双窗口模式下「复制」的出口选择（与剪切共用同一居中弹窗样式）：
/// - 单窗口（或无法定位另一窗口）：直接复制到剪贴板，行为不变；
/// - 双窗口：弹出居中选项 —— 复制到剪贴板，或直接复制到另一窗口当前目录。
Future<void> handleCopyWithDestination(
  BuildContext context,
  FileManagerProvider provider, {
  required List<String> paths,
  required Future<void> Function() defaultCopy,
}) async {
  if (paths.isEmpty) return;

  if (!provider.enableSplitScreen || provider.tabs.length < 2) {
    await defaultCopy();
    return;
  }
  final targetTab = provider.otherPaneTabIndexForPath(paths.first);
  if (targetTab < 0) {
    await defaultCopy();
    return;
  }

  final l10n = L10n.of(context);
  final choice = await _showDestinationDialog(
    context,
    title: l10n.ui_copy,
    clipboardIcon: Broken.document_copy,
    clipboardLabel: l10n.copy_to_clipboard,
    otherWindowLabel: l10n.copy_to_other_window,
  );
  if (choice == null || !context.mounted) return;

  // 先走现有复制（本地/远程剪贴板统一由 copyFile/copySelected 处理）
  await defaultCopy();
  // 选项二：立即粘贴（复制）到另一窗口的当前目录，粘贴后移除该剪贴板任务
  if (choice == 'other_window') {
    // 同剪切：多选复制会清空选中并让调用方 widget unmount，用根 context 兜底。
    final pasteContext = navigatorKey.currentContext ?? context;
    if (!pasteContext.mounted) return;
    await provider.pasteFileToTab(pasteContext, targetTab, clearAfterPaste: true);
  }
}

/// 居中出口选择弹窗：标题 + 分隔线 + 两个选项（剪贴板 / 另一窗口）。
/// 视觉与 [ActionGridSheet] 居中弹窗、多选动作弹窗保持一致。
Future<String?> _showDestinationDialog(
  BuildContext context, {
  required String title,
  required IconData clipboardIcon,
  required String clipboardLabel,
  required String otherWindowLabel,
}) {
  final theme = Theme.of(context);
  return showDialog<String>(
    context: context,
    builder: (ctx) => Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
      ),
      backgroundColor: theme.colorScheme.surface,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 18, 12, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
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
              Divider(
                height: 1,
                thickness: 1,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.1),
              ),
              const SizedBox(height: 8),
              _DestinationOption(
                icon: clipboardIcon,
                label: clipboardLabel,
                onTap: () => Navigator.of(ctx).pop('clipboard'),
              ),
              const SizedBox(height: 2),
              _DestinationOption(
                icon: Icons.drive_file_move_rounded,
                label: otherWindowLabel,
                onTap: () => Navigator.of(ctx).pop('other_window'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _DestinationOption extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _DestinationOption({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Row(
          children: [
            Icon(icon, size: 24, color: theme.colorScheme.primary),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}