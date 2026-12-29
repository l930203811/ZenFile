import 'package:flutter/material.dart';

import '../../providers/file_manager_provider.dart';
import '../../l10n/generated/app_localizations.dart';

/// 「文件名显示行数」当前档位文案。
String fileNameLinesLabel(BuildContext context, int lines) {
  final l10n = L10n.of(context);
  if (lines <= 1) return l10n.ui_file_name_lines_1;
  if (lines >= 8) return l10n.ui_file_name_lines_auto;
  return l10n.ui_file_name_lines_3;
}

/// 弹出「文件名显示行数」档位选择（1 / 3 / 自动完整最多 8 行）。
Future<void> showFileNameLinesPicker(
  BuildContext context,
  FileManagerProvider provider,
) async {
  final theme = Theme.of(context);
  final l10n = L10n.of(context);
  final current = provider.fileNameMaxLines;
  final options = <int>[1, 3, 8];
  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: theme.scaffoldBackgroundColor,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: theme.dividerColor,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.ui_file_name_lines,
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ],
            ),
          ),
          for (final lines in options)
            ListTile(
              title: Text(fileNameLinesLabel(ctx, lines)),
              leading: Icon(
                lines == 1
                    ? Icons.short_text_rounded
                    : lines == 3
                        ? Icons.subject_rounded
                        : Icons.notes_rounded,
                color: lines == current ? theme.colorScheme.primary : null,
              ),
              trailing: lines == current
                  ? Icon(Icons.check_rounded, color: theme.colorScheme.primary)
                  : null,
              onTap: () {
                provider.fileNameMaxLines = lines;
                Navigator.pop(ctx);
              },
            ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
}
