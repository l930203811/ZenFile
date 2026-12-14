import 'package:flutter/material.dart';
import '../../services/background_archive_service.dart';
import 'package:zenfile/l10n/generated/app_localizations.dart';
import '../../core/utils.dart';
import 'progress_ring_shell.dart';

class BackgroundOperationProgressDialog extends StatelessWidget {
  final BackgroundArchiveService service;

  const BackgroundOperationProgressDialog({
    super.key,
    required this.service,
  });

  static Future<void> show(BuildContext context, BackgroundArchiveService service) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.4),
      builder: (dialogContext) {
        service.setActiveDialogContext(dialogContext);
        service.dialogCloseCallback = () {
          if (Navigator.canPop(dialogContext)) {
            Navigator.pop(dialogContext);
          }
        };
        return PopScope(
          canPop: false,
          child: BackgroundOperationProgressDialog(service: service),
        );
      },
    );
  }

  String _formatETA(double speedBytesPerSecond, double progress, int totalBytes) {
    if (speedBytesPerSecond <= 0 || progress <= 0) {
      return '--:--';
    }
    final remainingBytes = totalBytes * (1.0 - progress);
    final remainingSeconds = remainingBytes / speedBytesPerSecond;
    if (remainingSeconds < 60) {
      return '${remainingSeconds.round()}s';
    } else if (remainingSeconds < 3600) {
      final minutes = (remainingSeconds / 60).floor();
      final seconds = (remainingSeconds % 60).floor();
      return '${minutes}m ${seconds}s';
    } else {
      final hours = (remainingSeconds / 3600).floor();
      final minutes = ((remainingSeconds % 3600) / 60).floor();
      return '${hours}h ${minutes}m';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: ValueListenableBuilder<BackgroundOperation?>(
        valueListenable: service.activeOperation,
        builder: (context, operation, child) {
          if (operation == null) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              // ⚠️ 必须 isCurrent 守卫：服务层 _forceCloseDialog() 在
              // activeOperation 置 null 的同一同步块里已 pop 过本弹窗。这里若只
              // 判 canPop，pop 后的路由仍在退出动画/仍占 history，canPop 向下
              // 找到的就是**弹窗下层页面**——全屏 push 的分类页（常驻导航栏关闭
              // 时 MediaCategoryScreen 走根 Navigator）会被这次多余的 pop 弹掉
              // ⇒「解压完成直接退出到分类页首页」，且页面 unmount 后完成提示
              // SnackBar 也被 context.mounted 门槛吞掉。isCurrent 保证只有本
              // 弹窗仍是栈顶活跃路由时才自关，下层页面绝不会被误 pop。
              final route = ModalRoute.of(context);
              if (route != null && route.isCurrent && Navigator.canPop(context)) {
                Navigator.pop(context);
              }
            });
            return const SizedBox.shrink();
          }

          final percent = operation.progress.clamp(0.0, 1.0);

          final speedText = operation.speedBytesPerSecond > 0
              ? '${FileUtils.formatBytes((operation.speedBytesPerSecond).round(), 1)}/s'
              : '—';
          final etaText = _formatETA(operation.speedBytesPerSecond, percent, operation.totalBytes);
          final bytesText = '${FileUtils.formatBytes(operation.bytesProcessed, 1)} / ${FileUtils.formatBytes(operation.totalBytes, 1)}';

          // 文件计数器（如「3/10」）：仅在多文件操作时显示。
          // ⚠️ 必须走 [ProgressRingShell.counterLabel]：压缩/解压有大量
          // `send(...)`（扫描 / 编码 / 收尾阶段）**不带 totalFiles**，此时
          // totalFiles == 0，直接 clamp 会抛 ArgumentError ⇒ 弹窗被换成浅灰
          // 错误块（「白色透明层 + 没有进度条」），而且因为 build 已抛异常、
          // 没装上 Notifier 订阅，操作结束后它也不会自动关闭。
          final counterLabel = ProgressRingShell.counterLabel(
            operation.currentFileIndex,
            operation.totalFiles,
          );

          return ProgressRingShell(
            overall: percent,
            animateOverall: true,
            inner: operation.currentFileTotal > 0
                ? (operation.currentFileBytes / operation.currentFileTotal)
                    .clamp(0.0, 1.0)
                : 0.0,
            children: [
              // 顶部后台按钮（文字）
              SizedBox(
                height: 32,
                child: OutlinedButton(
                  onPressed: () {
                    service.runInBackground();
                    if (Navigator.canPop(context)) {
                      Navigator.pop(context);
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: theme.colorScheme.primary,
                    side: BorderSide(
                      color: theme.colorScheme.primary.withValues(alpha: 0.3),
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
              const SizedBox(height: 20),

              // 标题
              Text(
                operation.title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 4),

              // 副标题（压缩包名 + 速度）
              Text(
                operation.archiveName,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),

              // 当前文件信息
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 200),
                child: Text(
                  operation.currentFile.isEmpty
                      ? L10n.of(context).msg67bd9375
                      : operation.currentFile,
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

              // 统计信息
              Column(
                children: [
                  Text(
                    bytesText,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  if (counterLabel != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      counterLabel,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        // 与其它进度弹窗统一：计数器用常规文字色，不做主题色高亮
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: 0.7,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 3),
                  Text(
                    speedText,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    etaText.isNotEmpty
                        ? '${L10n.of(context).ui_time_remaining} $etaText'
                        : '',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // 停止按钮
              SizedBox(
                width: 100,
                height: 36,
                child: OutlinedButton(
                  onPressed: () {
                    // cancelOperation() 内部 _forceCloseDialog() 已负责关闭弹窗
                    // （isCurrent 守卫 + microtask 兜底 + activeOperation=null
                    // 触发的 postFrame 自关）。这里再 pop 一次会连带弹掉下层
                    // 页面——下层是根 Navigator 首页时整个应用黑屏。
                    service.cancelOperation();
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                    side: BorderSide(
                      color: theme.colorScheme.outline.withValues(alpha: 0.2),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                    padding: EdgeInsets.zero,
                  ),
                  child: Text(
                    L10n.of(context).ui_cancel,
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
