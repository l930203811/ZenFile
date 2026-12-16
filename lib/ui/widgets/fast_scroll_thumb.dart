import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// 浏览页单窗口右侧快滚滑块。
///
/// 行为（2026-12-08 需求）：
/// - 切换到浏览页（[active] 变 true）时显示，约 2 秒后自动淡出；
/// - 用户滚动列表时重新显示并重置隐藏计时；
/// - 按住滑块上下拖动 → 列表 jumpTo 跟手快滚，拖动期间不隐藏，松手后重新计时；
/// - 内容不可滚动（maxScrollExtent ≤ 0）或浏览页不在前台时不显示。
///
/// 仅接入单窗口分支：双窗口宽度减半，滑块会进一步压缩内容宽度且贴近
/// 分屏线/屏幕边缘易误触，故双窗口不显示。
class FastScrollThumb extends StatefulWidget {
  final ScrollController controller;
  final bool active;

  const FastScrollThumb({
    super.key,
    required this.controller,
    required this.active,
  });

  @override
  State<FastScrollThumb> createState() => _FastScrollThumbState();
}

class _FastScrollThumbState extends State<FastScrollThumb> {
  /// 无操作后自动隐藏的延时。
  static const Duration _autoHideAfter = Duration(milliseconds: 2000);

  /// 轨道上下留白（滑块不贴到列表最顶/最底）。
  static const double _trackMargin = 8;

  /// 触摸热区宽度（视觉滑块只有 5~7px，热区放宽到 28px 好按）。
  static const double _hitWidth = 28;

  /// 滑块最小高度（内容超长时按比例算出的高度不能小于它）。
  static const double _minThumbHeight = 48;

  bool _visible = false;
  bool _dragging = false;
  Timer? _hideTimer;

  /// 滑块进度（0..1，相对轨道可移动范围）。
  double _thumbRatio = 0;

  // 拖动起点状态（相对映射：拖动增量按 maxScrollExtent / 可移动范围缩放，
  // 保证滑块始终跟手）
  double _dragStartRatio = 0;
  double _dragStartDy = 0;

  /// 轨道整体高度（LayoutBuilder 时缓存，拖动回调里直接用，避免读 context.size）。
  double _lastTrackTotal = 0;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onScroll);
    // initState 阶段只改字段不 setState（setState 须等首帧 build）；
    // 首帧直接以「显示」状态出现。
    _visible = true;
    _syncFromScroll();
    _scheduleHide();
  }

  @override
  void didUpdateWidget(covariant FastScrollThumb oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active != oldWidget.active) {
      if (widget.active) {
        _syncFromScroll();
        _visible = true;
        _scheduleHide();
      } else {
        _hideNow();
      }
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onScroll);
    _hideTimer?.cancel();
    super.dispose();
  }

  /// 列表是否可滚动（不可滚动时滑块无意义）。
  ///
  /// ⚠️ 必须先检查 hasContentDimensions：滑块的 initState 在滚动视图挂载后
  /// 立即执行（同层 Stack 按顺序挂载），此时 position 已存在但尚未走布局、
  /// maxScrollExtent/viewportDimension 还是 null —— 直接读会抛
  /// "Null check operator used on a null value"，把整个列表子树打崩
  /// （release 表现为白屏，2026-12-09 定位）。
  /// 安全取当前 ScrollPosition。
  ///
  /// ⚠️ `ScrollController.position` 内部是 `_positions.single`：切歌 / 列表
  /// 重建时同一个 controller 会短暂同时 attach 两个 ScrollPosition（旧的还没
  /// detach、新的已 attach），此时读 `.position` 直接抛
  /// "Bad state: Too many elements"（用户 v3.9.5 切歌崩溃日志栈就落在本文件
  /// 第 99 行）。改成先查 `positions.length`，异常窗口内按「不可滚动」跳过。
  ScrollPosition? get _safePosition {
    final positions = widget.controller.positions;
    if (positions.length != 1) return null;
    return positions.first;
  }

  bool get _scrollable {
    final m = _safePosition;
    if (m == null || !m.hasContentDimensions || !m.hasViewportDimension) {
      return false;
    }
    return m.maxScrollExtent > 1;
  }

  /// 滑块视觉高度：按可视区占整份内容的比例，限制在 [_minThumbHeight]..轨道高。
  double _thumbHeightFor(double trackH) {
    final m = _safePosition;
    if (m == null || !m.hasContentDimensions || !m.hasViewportDimension) {
      return _minThumbHeight;
    }
    final ratio =
        m.viewportDimension / (m.maxScrollExtent + m.viewportDimension);
    return (trackH * ratio).clamp(_minThumbHeight, trackH);
  }

  /// 轨道可移动范围（trackH - 滑块高）。
  double _moveRangeFor(double trackH) {
    return (trackH - _thumbHeightFor(trackH)).clamp(1.0, double.infinity);
  }

  void _syncFromScroll() {
    if (!mounted || !_scrollable) return;
    final m = _safePosition;
    if (m == null) return;
    final max = m.maxScrollExtent;
    final ratio = (m.pixels.clamp(0.0, max) / max).clamp(0.0, 1.0);
    if (ratio != _thumbRatio) {
      _safeSetState(() => _thumbRatio = ratio);
    }
  }

  void _onScroll() {
    if (!mounted) return;
    // 自己拖动触发的 jumpTo 不走这里（拖动期间保持显示、不重置计时）
    if (_dragging) return;
    if (!_scrollable) {
      _hideNow();
      return;
    }
    _syncFromScroll();
    _showTemporarily();
  }

  /// ⚠️ 白屏修复（2026-12-08）：ScrollPosition 的通知可能发生在**布局阶段**
  /// ——浏览页操作栏随滚动折叠/展开会每帧改变列表高度，viewport 重新布局时
  /// applyContentDimensions 会在 layout 中回调 notifyListeners。此阶段直接
  /// setState 会抛 "setState() or markNeedsBuild() called during build"，
  /// 打崩整个列表子树（release 下表现为白屏）。故统一走 [_safeSetState]：
  /// 处于 build/layout 阶段时把 setState 推迟到帧末。
  void _safeSetState(VoidCallback fn) {
    if (!mounted) return;
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(fn);
      });
    } else {
      setState(fn);
    }
  }

  void _showTemporarily() {
    if (!mounted) return;
    _hideTimer?.cancel();
    if (!_visible) _safeSetState(() => _visible = true);
    _scheduleHide();
  }

  void _scheduleHide() {
    _hideTimer?.cancel();
    _hideTimer = Timer(_autoHideAfter, () {
      if (mounted && !_dragging) {
        setState(() => _visible = false);
      }
    });
  }

  void _hideNow() {
    _hideTimer?.cancel();
    if (mounted && _visible) _safeSetState(() => _visible = false);
  }

  void _onDragStart(DragStartDetails d) {
    if (!_scrollable) return;
    _dragging = true;
    _hideTimer?.cancel();
    _dragStartDy = d.localPosition.dy;
    _dragStartRatio = _thumbRatio;
    setState(() => _visible = true);
  }

  void _onDragUpdate(DragUpdateDetails d) {
    if (!mounted || !_dragging || !_scrollable) return;
    final m = _safePosition;
    if (m == null) return;
    final trackH = _lastTrackTotal - 2 * _trackMargin;
    if (trackH <= 0) return;
    final moveRange = _moveRangeFor(trackH);
    final deltaRatio = (d.localPosition.dy - _dragStartDy) / moveRange;
    final ratio = (_dragStartRatio + deltaRatio).clamp(0.0, 1.0);
    widget.controller.jumpTo(ratio * m.maxScrollExtent);
    setState(() => _thumbRatio = ratio);
  }

  void _onDragEnd(DragEndDetails d) {
    _dragging = false;
    _showTemporarily();
  }

  void _onDragCancel() {
    if (!_dragging) return;
    _dragging = false;
    _showTemporarily();
  }

  @override
  Widget build(BuildContext context) {
    // 浏览页不在前台（IndexedStack 切到其他 tab）时不渲染、不响应触摸。
    if (!widget.active) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Positioned(
      top: 0,
      bottom: 0,
      right: 0,
      width: _hitWidth,
      // 不可见时不拦截列表触摸；可见时仅占右缘 28px 热区
      child: IgnorePointer(
        ignoring: !_visible,
        child: AnimatedOpacity(
          opacity: _visible ? 1 : 0,
          duration: const Duration(milliseconds: 200),
          child: LayoutBuilder(
            builder: (context, constraints) {
              _lastTrackTotal = constraints.maxHeight;
              final trackH = (constraints.maxHeight - 2 * _trackMargin).clamp(
                1.0,
                double.infinity,
              );
              final thumbH = _thumbHeightFor(trackH);
              final moveRange = _moveRangeFor(trackH);
              final top = (_trackMargin + _thumbRatio * moveRange).clamp(
                0.0,
                constraints.maxHeight - thumbH,
              );
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onVerticalDragStart: _onDragStart,
                onVerticalDragUpdate: _onDragUpdate,
                onVerticalDragEnd: _onDragEnd,
                onVerticalDragCancel: _onDragCancel,
                child: Align(
                  alignment: Alignment.topCenter,
                  child: Container(
                    margin: EdgeInsets.only(top: top),
                    width: _dragging ? 7 : 5,
                    height: thumbH,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(
                        alpha: _dragging ? 0.75 : 0.45,
                      ),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
