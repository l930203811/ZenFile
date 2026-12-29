import 'dart:async';

import 'package:flutter/material.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../services/preferences_service.dart';
import 'lyric_offset_dialog.dart';

/// 播放器歌词区域左右滑动调整歌词偏移的手势层。
///
/// 只包住歌词显示区（播放器上半区），与下半区的波形进度条彻底隔离，
/// 因此左右滑动不会误触 seek；歌词行点击跳转、列表纵向滚动仍可正常使用。
///
/// - 水平拖动按 0.1s 步进实时预览偏移（与歌词设置弹窗同一范围/步进）：
///   **右滑 = 歌词提前**（负偏移），**左滑 = 歌词延后**（正偏移）；
/// - 松手后 [onCommit] 落盘，并短暂显示「重置」按钮，点击 [onReset]
///   恢复本次滑动前的偏移；
/// - 切歌时自动收起提示与按钮。
class LyricOffsetSwipeArea extends StatefulWidget {
  final Widget child;
  final String songPath;

  /// 当前生效偏移（毫秒），用于计算手势起点与按钮展示值。
  final int offsetMs;

  /// 开始水平拖动时通知外层，便于记录滑动前的偏移用于「重置」。
  final VoidCallback? onDragStart;

  /// 拖动中的实时预览（只改内存，不落盘）。
  final void Function(int previewMs) onPreview;

  /// 松手后提交偏移（落盘到偏好，供设置页双向同步）。
  final void Function(int committedMs) onCommit;

  /// 点击「重置」恢复滑动前的偏移。
  final VoidCallback onReset;

  const LyricOffsetSwipeArea({
    super.key,
    required this.child,
    required this.songPath,
    required this.offsetMs,
    this.onDragStart,
    required this.onPreview,
    required this.onCommit,
    required this.onReset,
  });

  @override
  State<LyricOffsetSwipeArea> createState() => _LyricOffsetSwipeAreaState();
}

class _LyricOffsetSwipeAreaState extends State<LyricOffsetSwipeArea> {
  /// 每水平拖动 1dp 调整的毫秒数（360dp ≈ 5.4s，兼顾微调与大幅校准）。
  static const double _kMsPerPixel = 15.0;
  static const int _kStepMs = 100;
  static const Duration _kResetButtonTtl = Duration(seconds: 4);

  int? _dragStartMs;
  int? _lastPreviewMs;
  double _dragDx = 0;
  bool _dragging = false;
  bool _showReset = false;
  Timer? _hideTimer;

  @override
  void didUpdateWidget(covariant LyricOffsetSwipeArea oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.songPath != widget.songPath) {
      _hideTimer?.cancel();
      _dragStartMs = null;
      _lastPreviewMs = null;
      _dragDx = 0;
      _dragging = false;
      _showReset = false;
    }
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    super.dispose();
  }

  int _clampedMs(double raw) {
    final stepped = (raw / _kStepMs).round() * _kStepMs;
    return stepped.clamp(
      PreferencesService.lyricOffsetMinMs,
      PreferencesService.lyricOffsetMaxMs,
    );
  }

  void _onDragStart(DragStartDetails _) {
    _hideTimer?.cancel();
    _dragStartMs = widget.offsetMs;
    _lastPreviewMs = widget.offsetMs;
    _dragDx = 0;
    _dragging = true;
    widget.onDragStart?.call();
    setState(() => _showReset = false);
  }

  void _onDragUpdate(DragUpdateDetails details) {
    if (_dragStartMs == null) return;
    _dragDx += details.delta.dx;
    // 偏移为「播放位置 − 偏移」：负值让歌词更早出现、正值让歌词更晚出现。
    // 右滑 dx>0 → 负偏移（提前）；左滑 dx<0 → 正偏移（延后）。
    final ms = _clampedMs(_dragStartMs! - _dragDx * _kMsPerPixel);
    if (ms == _lastPreviewMs) return;
    _lastPreviewMs = ms;
    widget.onPreview(ms);
  }

  void _finishDrag({required bool commit}) {
    final start = _dragStartMs;
    if (start == null) return;
    final moved = _dragDx.abs() > 8;
    final ms = _clampedMs(start - _dragDx * _kMsPerPixel);
    _dragStartMs = null;
    _lastPreviewMs = null;
    _dragDx = 0;
    _dragging = false;
    if (!commit || !moved) {
      if (moved) widget.onPreview(start);
      if (mounted) setState(() => _showReset = false);
      return;
    }
    widget.onCommit(ms);
    if (!mounted) return;
    setState(() => _showReset = true);
    _hideTimer?.cancel();
    _hideTimer = Timer(_kResetButtonTtl, () {
      if (mounted) setState(() => _showReset = false);
    });
  }

  void _onResetTap() {
    _hideTimer?.cancel();
    setState(() => _showReset = false);
    widget.onReset();
  }

  Widget _pill(String label, {required VoidCallback? onTap}) {
    final theme = Theme.of(context);
    final bg = (theme.brightness == Brightness.dark ? Colors.black : Colors.white)
        .withValues(alpha: 0.76);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.14),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (onTap != null) ...[
              Icon(
                Icons.restart_alt_rounded,
                size: 14,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurface,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    return Stack(
      // 把父级约束原样传给歌词区，不改变原有布局行为。
      fit: StackFit.passthrough,
      alignment: Alignment.topCenter,
      children: [
        GestureDetector(
          behavior: HitTestBehavior.translucent,
          onHorizontalDragStart: _onDragStart,
          onHorizontalDragUpdate: _onDragUpdate,
          onHorizontalDragEnd: (_) => _finishDrag(commit: true),
          onHorizontalDragCancel: () => _finishDrag(commit: false),
          child: widget.child,
        ),
        if (_dragging)
          Positioned(
            top: 10,
            child: IgnorePointer(
              child: _pill(
                formatLyricOffsetDirection(widget.offsetMs, l10n),
                onTap: null,
              ),
            ),
          ),
        if (_showReset)
          Positioned(
            top: 10,
            right: 12,
            child: _pill(
              '${l10n.lyric_offset_reset} '
              '${formatLyricOffsetDirection(widget.offsetMs, l10n)}',
              onTap: _onResetTap,
            ),
          ),
      ],
    );
  }
}
