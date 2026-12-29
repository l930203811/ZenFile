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

  /// 所在 pane 的 tab 下标（双窗口悬停导航用）。传入时悬停进入目录走
  /// loadDirectoryForTab 精确作用于本 pane，避免误导航到活动 tab；单窗口不传。
  final int? tabIndex;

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
    this.tabIndex,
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

  /// 悬停导航：单窗口走活动 tab；双窗口按 [tabIndex] 精确作用于本 pane，
  /// 避免拖拽期间把活动 tab（可能是另一个窗口）导航走。
  void _hoverNavigate(FileManagerProvider provider, String path) {
    final idx = widget.tabIndex;
    if (idx != null) {
      provider.loadDirectoryForTab(idx, path, showLoading: false);
    } else {
      provider.loadDirectory(path);
    }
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
          if (data.paths.contains(widget.parentNavPath)) return false;
          setState(() => _isDragOver = true);
          // 悬停传感器：只声明「此刻松手应落到父目录」，不成为 active target。
          // 真正的粘贴交给不会因目录切换而 dispose 的 pane-level DragTarget，
          // 否则本 target 在导航后随列表重建消失，didDrop 的 !mounted 会吞掉 onAccept。
          data.dropDestination = widget.parentNavPath;
          data.hoverNavigatedTo = null;
          _hoverTimer?.cancel();
          _hoverTimer = Timer(const Duration(milliseconds: 700), () {
            // 防误触下沉到此处：长按想弹窗（全程未移动）即使按住超过死线也不导航。
            // 绝不能把 hasMoved 判断放进 onWillAccept —— target 列表不变时
            // onWillAccept 不会重调，起拖瞬间的 false 会让落点永久失效。
            if (mounted && data.hasMoved) {
              data.hoverNavigatedTo = widget.parentNavPath;
              _hoverNavigate(provider, widget.parentNavPath!);
            }
          });
          // 返回 false：本项作为传感器留在 hit path，让外层 pane-level 接管 drop。
          return false;
        },
        onMove: (details) {
          // 返回 false 后 onWillAccept 只在首次进入时触发一次；手指在本项内
          // 移动时靠 onMove 持续刷新落点，避免逐级悬停后落到旧目标。
          details.data.dropDestination = widget.parentNavPath;
        },
        onLeave: (data) {
          setState(() => _isDragOver = false);
          _hoverTimer?.cancel();
          // 离开传感器即撤销落点声明；外层 pane-level 回退到当前目录。
          if (data != null && data.dropDestination == widget.parentNavPath) {
            data.dropDestination = null;
          }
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

              // 悬停传感器：只声明「此刻松手应落到本目录」，不成为 active target。
              // 真正的粘贴交给不会因目录切换而 dispose 的 pane-level DragTarget。
              data.dropDestination = widget.path;
              data.hoverNavigatedTo = null;
              _hoverTimer?.cancel();
              // 悬停导航：本地目录 900ms 后自动进入，松手即落到当前目录
              // （MT 管理器式「拖着文件先走位、松手才落地」）。远程目录不自动
              // 进入：远程加载慢、列表重建多，悬停路过会把源 pane 导航走 ⇒ 误触。
              if (!widget.isRemote) {
                _hoverTimer = Timer(const Duration(milliseconds: 900), () {
                  // 防误触下沉到此处（同父目录项，勿放回 onWillAccept）。
                  if (mounted && data.hasMoved) {
                    _hoverNavigate(provider, widget.path);
                  }
                });
              }
              // 返回 false：本项作为传感器留在 hit path，让外层 pane-level 接管 drop。
              return false;
            },
            onMove: (details) {
              // 返回 false 后 onWillAccept 只在首次进入时触发一次；手指在本项内
              // 移动时靠 onMove 持续刷新落点。
              details.data.dropDestination = widget.path;
            },
            onLeave: (data) {
              setState(() {
                _isDragOver = false;
              });
              _hoverTimer?.cancel();
              if (data != null && data.dropDestination == widget.path) {
                data.dropDestination = null;
              }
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
