import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:path/path.dart' as p;
import '../../models/drag_payload.dart';
import '../../models/network_connection_model.dart';
import '../../services/remote/remote_client.dart';
import '../../providers/file_manager_provider.dart';
import '../../core/icon_fonts/broken_icons.dart';
import '../../core/utils.dart';
import 'drag_drop_action_dialog.dart';
import 'draggable_item.dart';
import 'multi_select_action_dialog.dart';
import 'swipe_select_item_wrapper.dart';
import 'package:zenfile/l10n/generated/app_localizations.dart';

class DragDropHandler extends StatefulWidget {
  final Widget child;
  final String path;
  final bool isDirectory;

  /// 横向滑动触发多选（MT 管理器式）：首滑选中本项并进入多选态，
  /// 多选态再滑其他项按范围填充。由 provider.longPressSelect 承担。
  final VoidCallback? onSwipeSelect;

  /// 「长按不动」弹出的**单文件三点菜单**（位移分流出口之一，
  /// 与条目右上角 ⋮ 按钮同一菜单，见 BrowseItemMenu）。
  final VoidCallback? onItemMenu;

  final bool enabled;
  final bool isRemote;
  final List<RemoteFileItem>? remoteItems;
  final NetworkConnectionModel? connection;

  const DragDropHandler({
    super.key,
    required this.child,
    required this.path,
    required this.isDirectory,
    this.onSwipeSelect,
    this.onItemMenu,
    this.enabled = true,
    this.isRemote = false,
    this.remoteItems,
    this.connection,
  });

  @override
  State<DragDropHandler> createState() => _DragDropHandlerState();
}

class _DragDropHandlerState extends State<DragDropHandler> {
  bool _isDragOver = false;
  Timer? _hoverTimer;
  Timer? _scrollTimer;

  @override
  void dispose() {
    _hoverTimer?.cancel();
    _scrollTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.read<FileManagerProvider>();

    Widget result;

    // 拖放关闭（或本项禁用拖拽）：已选中项长按弹居中多选动作弹窗；
    // 未选中项的长按走子组件（⋮ 同款三点菜单，由调用方经条目组件的
    // onLongPress 传入）。左右滑多选由外层 SwipeSelectItemWrapper 统一承担。
    if (!widget.enabled || !provider.enableDragDrop) {
      result = Selector<FileManagerProvider, bool>(
        selector: (_, p) => p.selectedPaths.contains(widget.path),
        builder: (context, isSelected, _) {
          if (!isSelected) return widget.child;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onLongPress: () {
              MultiSelectActionDialog.show(
                context,
                provider,
                title: L10n.of(context)
                    .selectedcount(provider.selectedPaths.length),
              );
            },
            child: widget.child,
          );
        },
      );
      return SwipeSelectItemWrapper(
        onSwipeSelect: widget.onSwipeSelect,
        child: result,
      );
    }

    // 交互模型（2026-12-20 用户拍板，替代 2026-12-19 的「位移分流」）：
    //   * **已选中项长按** → 直接弹居中多选动作弹窗（**不进入拖拽链路**）。
    //     位移分流的「起拖后松手未移动才弹窗」真机被证伪：按住不动时手部微抖
    //     累计位移越界即变成真实拖拽，松手落点在文件夹行/另一 pane 时直接触发
    //     粘贴，点「取消粘贴」后「正在取消操作…」提示还会长时间悬挂。
    //   * **未选中项长按** → 走 [DraggableItem] 位移分流（本地与远程统一，
    //     远程不再禁用拖拽）：松手未移动 = 单文件三点菜单（⋮ 同款）；按住后
    //     拖动 = 拖放。
    //   * **左右滑**（死线前横移）→ 外层 SwipeSelectItemWrapper 抢到手势，
    //     触发多选/范围填充（onSwipeSelect），长按链路被取消。
    //
    // 注意：已选中项不再可拖 ⇒ 批量拖放入口随之收窄（拖拽 payload 恒为单条
    // 目）；若后续要恢复批量拖放，需要与「已选中长按弹窗」引入新的手势区分。

    final theme = Theme.of(context);
    final fileName = p.posix.basename(widget.path);

    // Elevated, semi-transparent feedback widget shown while dragging
    final feedback = Material(
      color: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: theme.colorScheme.primary.withValues(alpha: 0.35),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: theme.colorScheme.shadow.withValues(alpha: 0.18),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              widget.isDirectory
                  ? Broken.folder
                  : FileUtils.getIconForFile(widget.path),
              color: theme.colorScheme.primary,
              size: 22,
            ),
            const SizedBox(width: 10),
            Text(
              fileName,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );

    final Widget itemWidget = DraggableItem(
      key: ValueKey('draggable_${widget.path}'),
      data: DragPayload(
        path: widget.path,
        isDirectory: widget.isDirectory,
        paths: [widget.path],
        isRemote: widget.isRemote,
        remoteItems: widget.remoteItems,
        connection: widget.connection,
      ),
      feedback: feedback,
      // 长按动作已上移到「松手未移动」出口（onHoldReleased），
      // 起拖瞬间不再触发任何选中/菜单动作。
      onLongPress: null,
      onDragStarted: null,
      onHoldReleased: () => widget.onItemMenu?.call(),
      child: widget.child,
    );

    // Use Selector to only rebuild when selection for this specific item changes
    return Selector<FileManagerProvider, bool>(
      selector: (_, p) => p.selectedPaths.contains(widget.path),
      builder: (context, isSelected, _) {
        // 已选中项（多选态）：长按直接弹居中多选动作弹窗，不进入拖拽链路。
        if (isSelected) {
          return SwipeSelectItemWrapper(
            onSwipeSelect: widget.onSwipeSelect,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onLongPress: () {
                MultiSelectActionDialog.show(
                  context,
                  provider,
                  title: L10n.of(context)
                      .selectedcount(provider.selectedPaths.length),
                );
              },
              child: widget.child,
            ),
          );
        }

        // If it's a directory, wrap in a DragTarget to allow dropping items onto it
        if (widget.isDirectory) {
          return SwipeSelectItemWrapper(
            onSwipeSelect: widget.onSwipeSelect,
            child: DragTarget<DragPayload>(
            onWillAccept: (data) {
              if (data == null || data.paths.isEmpty) return false;
              if (data.paths.contains(widget.path)) return false;
              if (data.paths.any((x) => widget.path.startsWith(x + p.posix.separator))) return false;
              // 如果目标文件夹就是拖拽源所在的目录，不接受
              // （多选逐条判断：源条目可能不止一条，父目录以各条目为准）
              final isSourceParent = data.paths
                  .any((src) => p.posix.dirname(src) == widget.path);
              if (isSourceParent) return false;
              
              setState(() {
                _isDragOver = true;
              });

              _hoverTimer?.cancel();
              // 远程目录不自动进入：loadDirectory 走的是**活动 tab**，拖拽期间
              // 活动 tab 就是拖拽源 pane——悬停路过的远程目录会把源 pane 导航走
              // （远程加载慢、列表重建多），松手落点从「同父目录=拒绝」变成
              // 「另一个父目录=接受」，于是误触拖放操作弹窗。本地目录加载快、
              // 行为符合直觉，保留 900ms 自动进入。
              if (!widget.isRemote) {
                _hoverTimer = Timer(const Duration(milliseconds: 900), () {
                  if (mounted) {
                    provider.loadDirectory(widget.path);
                  }
                });
              }

              return true;
            },
            onLeave: (data) {
              setState(() {
                _isDragOver = false;
              });
              _hoverTimer?.cancel();
            },
            onAccept: (data) async {
              setState(() {
                _isDragOver = false;
              });
              _hoverTimer?.cancel();
              if (provider.showDragDropDialog) {
                DragDropActionDialog.show(
                  context: Navigator.of(context).context,
                  sourcePaths: data.paths,
                  initialTargetPath: widget.path,
                  isRemote: data.isRemote,
                  remoteItems: data.remoteItems,
                  connection: data.connection,
                );
                return;
              }
              // 找到包含目标目录的 tab（拖到另一窗口的文件夹上时目标 pane
              // 往往尚未激活），统一按该 tab 为粘贴目的地；找不到退回活动 tab。
              int targetTab = provider.activeTabIndex;
              for (int i = 0; i < provider.tabs.length; i++) {
                if (provider.tabs[i].currentPath == widget.path ||
                    widget.path
                        .startsWith(provider.tabs[i].currentPath + p.posix.separator)) {
                  targetTab = i;
                  break;
                }
              }
              provider.setActiveTab(targetTab);
              // 2026-12-19：无需确认时，同盘直接移动、跨盘直接复制。
              // 远程参与时一律按跨盘复制处理，避免误删远端/本地源。
              final sameVolume = !data.isRemote &&
                  !widget.isRemote &&
                  data.paths.every(
                    (src) => FileUtils.isSameStorageVolume(
                      src,
                      widget.path,
                      volumeRoots:
                          provider.storageVolumes.map((v) => v.path),
                    ),
                  );
              if (data.isRemote && data.remoteItems != null && data.connection != null) {
                provider.setRemoteClipboard(
                  data.remoteItems!,
                  isCut: sameVolume,
                  connection: data.connection!,
                );
              } else {
                provider.setClipboard(data.paths, isCut: sameVolume);
              }
              await provider.pasteFileToTab(context, targetTab, clearAfterPaste: true);
              provider.clearSelection();
            },
            builder: (context, candidateData, rejectedData) {
              return AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  color: _isDragOver
                      ? theme.colorScheme.primary.withValues(alpha: 0.12)
                      : Colors.transparent,
                  border: _isDragOver
                      ? Border.all(color: theme.colorScheme.primary, width: 2.0)
                      : null,
                ),
                child: itemWidget,
              );
            },
          ),
          );
        }

        return SwipeSelectItemWrapper(
          onSwipeSelect: widget.onSwipeSelect,
          child: itemWidget,
        );
      },
    );
  }
}
