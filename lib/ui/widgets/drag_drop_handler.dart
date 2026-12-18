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

class DragDropHandler extends StatefulWidget {
  final Widget child;
  final String path;
  final bool isDirectory;
  final VoidCallback? onLongPress;
  final bool enabled;
  final bool isRemote;
  final List<RemoteFileItem>? remoteItems;
  final NetworkConnectionModel? connection;

  const DragDropHandler({
    super.key,
    required this.child,
    required this.path,
    required this.isDirectory,
    this.onLongPress,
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

    // If drag & drop is disabled in settings or this handler is disabled, return the child widget directly
    if (!widget.enabled || !provider.enableDragDrop) {
      return widget.child;
    }

    // 远程条目与本地条目走同一条 DraggableItem 拖拽链路（此前远程被整体禁用，
    // 只能靠选中后走底部操作栏）。当时禁用的两个理由均已被架构演进化解：
    // ① 「轮询刷新打断长按手势」——DraggableItem 自身不监听 provider，外层
    //    Selector 只在本条目选中态变化时才重建 builder，远程列表轮询触发的
    //    重建到不了手势识别器，长按死线计时不受影响；
    // ② 「误触长按多选弹窗」——DraggableItem 已统一「按住不动=选中、
    //    移动=拖拽」语义（onDragStarted 触发一次长按动作），与本地一致。
    //
    // 但真机反馈（2026-12-15）：远程长按「想选中」时仍会误触拖放——
    // LongPressDraggable 到达死线即起拖（无需移动），拖动反馈跟着手指走，
    // 轻微漂移悬停到相邻目录会自动进入该目录，松手即弹拖放操作弹窗。
    // 因此远程改为两段式：未选中时长按仅选中（GestureDetector，不进入拖拽）；
    // 选中后才可拖拽（此时长按拖拽是明确意图）。本地保持原统一语义。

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
        final displayName = isMultiDrag ? '${dragPaths.length} items' : fileName;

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

    // 统一使用 DraggableItem：未选中时长按不移动则选中，移动则自动选中并开始拖拽
    // 选中状态：响应拖拽操作，拖拽释放不触发 onLongPress（避免弹出多选菜单）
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

    // 远程未选中：长按仅选中，不进入拖拽（见上方两段式说明）。
    final Widget itemWidget;
    if (widget.isRemote && !isSelected) {
      itemWidget = GestureDetector(
        onLongPress: widget.onLongPress,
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
      // 未选中状态：长按即选中（由 DraggableItem 在**长按被识别的瞬间**触发）；
      // 选中状态：不再触发长按动作（避免弹出多选菜单）。
      onLongPress: isSelected ? null : widget.onLongPress,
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
          return DragTarget<DragPayload>(
            onWillAccept: (data) {
              if (data == null || data.paths.isEmpty) return false;
              if (data.paths.contains(widget.path)) return false;
              if (data.paths.any((x) => widget.path.startsWith(x + p.posix.separator))) return false;
              // 如果目标文件夹就是拖拽源所在的目录，不接受
              final sourceParent = p.posix.dirname(data.paths.first);
              if (widget.path == sourceParent) return false;
              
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
          );
        }

        return itemWidget;
      },
    );
  }
}
