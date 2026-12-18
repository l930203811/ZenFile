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

    // 位移分流出口（用户 2026-12-19 拍板的 MT 式交互）：
    //   * **左右滑**（死线前横移）→ 外层 SwipeSelectItemWrapper 抢到手势，
    //     触发多选/范围填充（onSwipeSelect），长按链路被取消；
    //   * **按住不动**（死线后松手未移动）→ 未选中项弹单文件三点菜单
    //     （onItemMenu），已选中项弹居中多选动作弹窗（计数标题）；
    //   * **按住后拖动** → 正常拖拽/批量拖放。
    //   ⇒ 长按不再触发多选（多选入口改为滑动），选中动作从长按链路移除。

    final theme = Theme.of(context);
    final fileName = p.posix.basename(widget.path);

    // Use Selector to only rebuild when selection for this specific item changes
    return Selector<FileManagerProvider, ({bool isSelected, List<String> dragPaths})>(
      selector: (_, p) {
        final isSelected = p.selectedPaths.contains(widget.path);
        final dragPaths = (isSelected && p.selectedPaths.length > 1)
            ? p.selectedPaths.toList()
            : [widget.path];
        return (isSelected: isSelected, dragPaths: dragPaths);
      },
      builder: (context, data, _) {
        final isSelected = data.isSelected;
        final dragPaths = data.dragPaths;
        final isMultiDrag = dragPaths.length > 1;
        // 多选拖拽预览标题用本地化文案「已选中 N 项」，与多选弹窗标题一致。
        final displayName = isMultiDrag
            ? L10n.of(context).selectedcount(dragPaths.length)
            : fileName;

    // Elevated, semi-transparent feedback widget shown while dragging
    final feedback = Material(
      color: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: theme.colorScheme.primary.withValues(alpha: 0.35), width: 1.5),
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
              isMultiDrag
                  ? Broken.document_copy
                  : (widget.isDirectory ? Broken.folder : FileUtils.getIconForFile(widget.path)),
              color: theme.colorScheme.primary,
              size: 22,
            ),
            const SizedBox(width: 10),
            Text(
              displayName,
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

    // 已选中项（多选态）：与未选中项同走 [DraggableItem]（**位移分流**，
    // 用户 2026-12-19 拍板采纳，替代此前「弹窗优先、取消批量拖拽」的取舍）：
    //   * 长按到达死线即起拖（DraggableItem 语义不变）；
    //   * 松手时移动过 → 交给 DragTarget 完成批量拖放；
    //   * 松手时没移动 → 判定为长按意图，onHoldReleased 弹居中多选动作
    //     弹窗（标题为选中计数，动作作用于全部选中项）。
    // onLongPress 传 null：DraggableItem 在 onDragStarted（死线瞬间）触发
    // 选中动作，已选中项再触发会把选中翻转掉（历史踩坑）；onHoldReleased
    // 由 DraggableItem 在起拖瞬间捕获，松手未移动时才弹窗。
    // 多选拖拽（远程）：与 cutSelected 同口径，把全部选中条目的 remoteSource
    // 打进 payload，否则松手只会传输被拖的那一个（local 多选直接带 paths）。
    List<RemoteFileItem>? multiRemoteItems = widget.remoteItems;
    if (widget.isRemote && dragPaths.length > 1) {
      multiRemoteItems = provider.currentFiles
          .where(
            (f) => dragPaths.contains(f.path) && f.remoteSource != null,
          )
          .map((f) => f.remoteSource!)
          .toList();
    }

    // 远程未选中：长按弹单文件三点菜单但不进入拖拽（两段式保护不变：
    // 远程列表轮询/加载慢，误触拖放的代价高）；
    // 其余（本地未选中 / 本地与远程已选中）统一走 DraggableItem。
    final Widget itemWidget;
    if (widget.isRemote && !isSelected) {
      itemWidget = GestureDetector(
        onLongPress: widget.onItemMenu,
        child: widget.child,
      );
    } else {
      itemWidget = DraggableItem(
        key: ValueKey('draggable_${widget.path}'),
        data: DragPayload(
          path: widget.path,
          isDirectory: widget.isDirectory,
          paths: dragPaths,
          isRemote: widget.isRemote,
          remoteItems: multiRemoteItems,
          connection: widget.connection,
        ),
        feedback: feedback,
        // 长按不再触发选中（多选入口改为左右滑，见上方位移分流说明）。
        onLongPress: null,
        onHoldReleased: isSelected
            ? () {
                MultiSelectActionDialog.show(
                  context,
                  provider,
                  title: L10n.of(context)
                      .selectedcount(provider.selectedPaths.length),
                );
              }
            : () => widget.onItemMenu?.call(),
        // ⚠️ 这里**不再**在 onDragStarted 里调 `widget.onLongPress`（2026-11-28 修复）。
        //
        // 旧实现里长按动作被触发了**三次**：
        //   ① `DraggableItem.onDragStarted` 里调一次（长按被识别的瞬间）；
        //   ② 本文件的 `onDragStarted` 里又调一次；
        //   ③ `DraggableItem.onDragEnd`（`!_hasMoved`）里第三次。
        // ⇒ 长按一个文件时它被「选中 → 取消 → 再选中」来回抵消，
        //    **净效果为零** ⇒ 用户看到的就是「长按完全无响应」（实测 100% 复现）。
        //
        // 现在长按动作**只在 `DraggableItem.onDragStarted` 里触发一次**，
        // 语义清晰且「按住不动」也能生效。
        onDragStarted: null,
        child: widget.child,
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
