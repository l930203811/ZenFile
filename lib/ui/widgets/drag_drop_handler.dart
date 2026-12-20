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

  /// 父目录导航项（列表顶部 `...`）标记：非空时表示本项是「返回上级」入口。
  /// 悬停即导航到该路径（MT 式先走位），松手才把拖拽文件落到当前目录。
  /// 父目录项本身不可被拖拽，只作为落点/导航区。
  final String? parentNavPath;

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
    this.parentNavPath,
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
    final theme = Theme.of(context);

    // 父目录导航项（`...`）：本身不可拖拽，仅作落点 + 悬停导航区。
    // 悬停超过死线 → 只导航到父目录（不移动文件）；继续悬停上一级 `...`
    // 会逐级向上；松手（onAccept）才把文件落到当前所在目录。
    if (widget.parentNavPath != null && provider.enableDragDrop) {
      return DragTarget<DragPayload>(
        onWillAccept: (data) {
          if (data == null || data.paths.isEmpty) return false;
          if (!data.hasMoved) return false;
          if (data.paths.contains(widget.parentNavPath)) return false;
          setState(() {
            _isDragOver = true;
          });
          _hoverTimer?.cancel();
          // 悬停导航到父目录（本地/远程统一：这是用户主动的逐级走位，
          // 与拖动经过普通远程目录的误触保护不同）。
          // 仅在实际导航触发时才记 hoverNavigatedTo：松手时落到「当前显示的
          // 目录」，逐级悬停每层只认最后一次真正导航到的层级；快速拖到 `...`
          // 未触发导航时落到 parentNavPath（用户所见即所得的父目录）。
          _hoverTimer = Timer(const Duration(milliseconds: 700), () {
            if (mounted) {
              data.hoverNavigatedTo = widget.parentNavPath;
              provider.loadDirectory(widget.parentNavPath!);
            }
          });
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
          if (!data.hasMoved) return;
          // 悬停已导航到父目录 ⇒ 落到当前活动 tab 的当前目录；
          // 未悬停导航（快速拖到 `...` 松手）⇒ 落到 parentNavPath。
          final navTarget = data.hoverNavigatedTo ?? widget.parentNavPath!;
          // 悬停导航可能尚未触发（快速拖到 `...` 就松手）：先确保当前 tab
          // 已落到目标目录，再粘贴，保证「松手移动到父目录」稳定生效。
          if (provider.currentPath != navTarget) {
            await provider.loadDirectory(navTarget);
          }
          final targetTab = provider.activeTabIndex;
          final sameVolume = !data.isRemote &&
              data.paths.every(
                (src) => FileUtils.isSameStorageVolume(
                  src,
                  navTarget,
                  volumeRoots: provider.storageVolumes.map((v) => v.path),
                ),
              );
          if (provider.showDragDropDialog) {
            DragDropActionDialog.show(
              context: Navigator.of(context).context,
              sourcePaths: data.paths,
              initialTargetPath: navTarget,
              isRemote: data.isRemote,
              remoteItems: data.remoteItems,
              connection: data.connection,
            );
            return;
          }
          if (data.isRemote &&
              data.remoteItems != null &&
              data.connection != null) {
            provider.setRemoteClipboard(
              data.remoteItems!,
              isCut: sameVolume,
              connection: data.connection!,
            );
          } else {
            provider.setClipboard(data.paths, isCut: sameVolume);
          }
          await provider.pasteFileToTab(
            context,
            targetTab,
            clearAfterPaste: true,
          );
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
            child: widget.child,
          );
        },
      );
    }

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

    // 位移分流（用户 2026-12-19 拍板、2026-12-20 加固）：
    //   * 左右滑（死线前横移）→ 外层 SwipeSelectItemWrapper 抢到手势触发多选；
    //   * 长按不动（死线后松手未移动）→ 未选中弹单文件三点菜单、已选中弹居中
    //     多选动作弹窗；
    //   * 长按后拖动（累计位移 > 24px）→ 批量拖放。
    // 关键加固：DraggableItem 把「是否真实移动」同步到 DragPayload.hasMoved，
    // DragTarget.onWillAccept 据此拒绝未移动的伪落点——历史误触根因是位移
    // 判定只控住弹窗出口、没控住落点出口，手抖越界后松手落在文件夹行照样粘贴。
    // 现已选中项与未选中项同走 DraggableItem，多选后批量拖放恢复。
    final fileName = p.posix.basename(widget.path);

    return Selector<
      FileManagerProvider,
      ({bool isSelected, List<String> dragPaths})
    >(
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
                  isMultiDrag
                      ? Broken.document_copy
                      : (widget.isDirectory
                          ? Broken.folder
                          : FileUtils.getIconForFile(widget.path)),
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

        // 多选远程拖拽：把全部选中条目的 remoteSource 打进 payload，
        // 否则松手只会传输被拖的那一个（与 cutSelected 同口径）。
        List<RemoteFileItem>? multiRemoteItems = widget.remoteItems;
        if (widget.isRemote && dragPaths.length > 1) {
          multiRemoteItems = provider.currentFiles
              .where(
                (f) => dragPaths.contains(f.path) && f.remoteSource != null,
              )
              .map((f) => f.remoteSource!)
              .toList();
        }

        final Widget itemWidget = DraggableItem(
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
          onLongPress: null,
          onHoldReleased: (moved) {
            // 只有「全程未移动」才判为长按意图；真实移动交给 DragTarget 拖放。
            if (moved) return;
            if (isSelected) {
              MultiSelectActionDialog.show(
                context,
                provider,
                title: L10n.of(context)
                    .selectedcount(provider.selectedPaths.length),
              );
            } else {
              widget.onItemMenu?.call();
            }
          },
          onDragStarted: null,
          child: widget.child,
        );

        // If it's a directory, wrap in a DragTarget to allow dropping items onto it
        if (widget.isDirectory) {
          return SwipeSelectItemWrapper(
            onSwipeSelect: widget.onSwipeSelect,
            child: DragTarget<DragPayload>(
            onWillAccept: (data) {
              if (data == null || data.paths.isEmpty) return false;
              // 未真实移动（长按弹窗意图）：拒绝落点，杜绝手抖误粘贴。
              if (!data.hasMoved) return false;
              if (data.paths.contains(widget.path)) return false;
              if (data.paths.any(
                (x) => widget.path.startsWith(x + p.posix.separator),
              )) {
                return false;
              }
              // 如果目标文件夹就是拖拽源所在的目录，不接受
              // （多选逐条判断：源条目可能不止一条，父目录以各条目为准）
              final isSourceParent = data.paths
                  .any((src) => p.posix.dirname(src) == widget.path);
              if (isSourceParent) return false;

              setState(() {
                _isDragOver = true;
              });

              // 进入普通文件夹落点：清除父目录项可能残留的导航目标，
              // 避免上一次 `...` 悬停污染本次落点判定。
              data.hoverNavigatedTo = null;
              _hoverTimer?.cancel();
              // 悬停导航：本地目录 900ms 后自动进入，松手即落到当前目录
              // （MT 管理器式「拖着文件先走位、松手才落地」）。远程目录不自动
              // 进入：loadDirectory 走活动 tab，拖拽期间悬停路过的远程目录会把
              // 源 pane 导航走（远程加载慢、列表重建多），松手落点从「同父目录=拒绝」
              // 变成「另一个父目录=接受」⇒ 误触拖放弹窗。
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
              // 双保险：onWillAccept 之后手指若有微小回移也不会改变 hasMoved，
              // 但极端时序下（如 rebuild 换新 payload）仍在此复核未移动伪落点。
              if (!data.hasMoved) return;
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
                    widget.path.startsWith(
                      provider.tabs[i].currentPath + p.posix.separator,
                    )) {
                  targetTab = i;
                  break;
                }
              }
              provider.setActiveTab(targetTab);
              // 无需确认时，同盘直接移动、跨盘直接复制。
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
              if (data.isRemote &&
                  data.remoteItems != null &&
                  data.connection != null) {
                provider.setRemoteClipboard(
                  data.remoteItems!,
                  isCut: sameVolume,
                  connection: data.connection!,
                );
              } else {
                provider.setClipboard(data.paths, isCut: sameVolume);
              }
              await provider.pasteFileToTab(
                context,
                targetTab,
                clearAfterPaste: true,
              );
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
