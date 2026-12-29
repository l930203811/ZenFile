import 'package:flutter/material.dart';
import 'package:zenfile/l10n/generated/app_localizations.dart';
import 'progress_overlay.dart';
import 'progress_ring_shell.dart';

/// 通用圆形进度对话框（与复制/剪切传输进度弹窗同款排版，共用 [ProgressRingShell]）。
///
/// 外圈（主题色 8px，padding=4 贴齐背景圆）= 整体进度；
/// 内圈（绿色 5px，padding=12）= 当前文件进度。
/// 环内排版对齐 [FileOperationProgressDialog]：顶部「后台」按钮 + 分隔线 +
/// 标题 + 副标题（整体百分比）+ 当前文件名 + 统计（文件计数器 / 当前文件百分比）
/// + 分隔线 + 底部「取消」按钮。
///
/// [title]        顶部标题（如「备份」）。
/// [statusNotifier] 监听状态文本变化（当前文件名 / 阶段说明）。
/// [percentage]   0~1 的静态整体进度；传 null 且未传 [progressNotifier] 时
///                显示不确定环。
/// [progressNotifier] 动态整体+当前文件进度（整体 0~1、当前文件 0~1，可为 null）。
/// [counterText]  文件计数器文本（如「3/10」）；为空则不显示。
/// [onCancel]     点「取消」回调；为空则不显示取消按钮。
/// [cancelLabel]  取消按钮文案，默认取 l10n.ui_cancel。
/// [onBackground] 点「后台」回调；为空则不显示后台按钮。
class CircularProgressDialog extends StatelessWidget {
  final String title;
  final ValueNotifier<String> statusNotifier;
  final double? percentage;
  final ValueNotifier<({double overall, double? inner})>? progressNotifier;
  final String? counterText;
  final VoidCallback? onCancel;
  final String? cancelLabel;
  final VoidCallback? onBackground;

  const CircularProgressDialog({
    super.key,
    required this.title,
    required this.statusNotifier,
    this.percentage,
    this.progressNotifier,
    this.counterText,
    this.onCancel,
    this.cancelLabel,
    this.onBackground,
  });

  static Future<void> show({
    required BuildContext context,
    required String title,
    required ValueNotifier<String> statusNotifier,
    double? percentage,
    ValueNotifier<({double overall, double? inner})>? progressNotifier,
    ValueNotifier<String>? counterNotifier,
    ProgressDialogHandle? handle,
    VoidCallback? onCancel,
    String? cancelLabel,
    VoidCallback? onBackground,
    bool barrierDismissible = false,
  }) {
    return showDialog<void>(
      context: context,
      useRootNavigator: true,
      barrierDismissible: barrierDismissible,
      barrierColor: Colors.black54,
      builder: (dialogContext) {
        // 记下弹窗**自己**的 context：调用方之后用 `handle.close()` 关弹窗时
        // 必须落到弹窗所在的（根）Navigator，而不是页面所在的嵌套栈 ——
        // 否则 pop 会把页面自己弹掉、弹窗原地不动，表现为「取消 / 后台无响应、
        // 只能重启应用」（详见 progress_overlay.dart 的 ProgressDialogHandle）。
        handle?.attach(dialogContext);
        final dialog = counterNotifier == null
            ? CircularProgressDialog(
                title: title,
                statusNotifier: statusNotifier,
                percentage: percentage,
                progressNotifier: progressNotifier,
                onCancel: onCancel,
                cancelLabel: cancelLabel,
                onBackground: onBackground,
              )
            : ValueListenableBuilder<String>(
                valueListenable: counterNotifier,
                builder: (_, counter, __) => CircularProgressDialog(
                  title: title,
                  statusNotifier: statusNotifier,
                  percentage: percentage,
                  progressNotifier: progressNotifier,
                  counterText: counter.isEmpty ? null : counter,
                  onCancel: onCancel,
                  cancelLabel: cancelLabel,
                  onBackground: onBackground,
                ),
              );
        return PopScope(canPop: false, child: dialog);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final innerGreen =
        isDark ? const Color(0xFF81C784) : const Color(0xFF43A047);

    return Center(
      // ⚠️ 必须**同时**订阅 progressNotifier：此前这里只订阅 statusNotifier，而
      // `progressNotifier?.value` 只是「读一次」，并不在依赖树里 ⇒ 一旦同一文件内
      // 文件名不变（ValueNotifier 同值不 notify），整个文件处理期间圆环纹丝不动，
      // 只有切换到下一个文件时才顺带跳一下 —— 表现为「内圈和外圈都不滚动」
      //（云备份到远程时尤其明显）。
      child: ListenableBuilder(
        listenable: progressNotifier == null
            ? statusNotifier
            : Listenable.merge([statusNotifier, progressNotifier!]),
        builder: (context, _) {
          final status = statusNotifier.value;
          final progress = progressNotifier?.value;
          final percent =
              (progress?.overall ?? percentage ?? 0).clamp(0.0, 1.0);
          final innerPercent = progress?.inner;
          final showPercent = percentage != null || progressNotifier != null;

          return ProgressRingShell(
            overall: percent,
            indeterminate: !showPercent,
            inner: progressNotifier != null ? (innerPercent ?? 0) : null,
            children: [
              // 顶部后台按钮（文字），与复制/剪切进度弹窗一致
              if (onBackground != null) ...[
                SizedBox(
                  height: 32,
                  child: OutlinedButton(
                    onPressed: onBackground,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: theme.colorScheme.primary,
                      side: BorderSide(
                        color: theme.colorScheme.primary.withValues(
                          alpha: 0.3,
                        ),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                    child: Text(
                      L10n.of(context).ui_background,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                ),
                const SizedBox(height: 8),

                // 分隔线：占满内容区宽度，画在进度环下层
                Container(
                  height: 1,
                  color: theme.colorScheme.outline.withValues(alpha: 0.15),
                ),
                const SizedBox(height: 14),
              ],

              // 标题
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 4),

              // 副标题：整体百分比（确定进度时显示），与复制/剪切的速度行同位置
              Text(
                showPercent ? '${(percent * 100).round()}%' : '—',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                ),
              ),
              const SizedBox(height: 8),

              // 当前文件信息
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 200),
                child: Text(
                  status.isEmpty ? L10n.of(context).msg67bd9375 : status,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 10),

              // 统计信息：文件计数器 + 当前文件百分比（绿色，与内圈同色）
              Column(
                children: [
                  if (counterText != null)
                    Text(
                      counterText!,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSurface
                            .withValues(alpha: 0.7),
                      ),
                    ),
                  if (counterText != null && innerPercent != null)
                    const SizedBox(height: 3),
                  if (innerPercent != null)
                    Text(
                      '${(innerPercent * 100).round()}%',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: innerGreen,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),

              // 分隔线：占满内容区宽度，画在进度环下层
              Container(
                height: 1,
                color: theme.colorScheme.outline.withValues(alpha: 0.15),
              ),
              const SizedBox(height: 12),

              // 底部取消按钮，与复制/剪切进度弹窗一致
              if (onCancel != null)
                SizedBox(
                  width: 100,
                  height: 36,
                  child: OutlinedButton(
                    onPressed: onCancel,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: theme.colorScheme.onSurface
                          .withValues(alpha: 0.6),
                      side: BorderSide(
                        color: theme.colorScheme.outline.withValues(
                          alpha: 0.2,
                        ),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                      padding: EdgeInsets.zero,
                    ),
                    child: Text(
                      cancelLabel ?? L10n.of(context).ui_cancel,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
