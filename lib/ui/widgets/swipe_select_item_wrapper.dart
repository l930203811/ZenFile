import 'package:flutter/material.dart';

/// 浏览项/分类项通用的「左右滑触发多选」包装器（2026-12-19，MT 管理器式交互）。
///
/// * 手指在条目上**横向滑动**（累计位移 > 24px 或松手速度 > 250px/s）→
///   触发 [onSwipeSelect]（首滑选中并进入多选态；已勾选条目再次横滑取消
///   该项勾选；多选态在未勾选条目上滑动按范围填充选中锚点与当前项之间的
///   全部条目，由 provider.longPressSelect / 分类页 _swipeSelect 承担），
///   并播放「滑中」动画；
/// * 纵向滑动让位给列表滚动（手势竞技场按主导方向裁决）；
/// * 与内部 LongPressDraggable 共存：按住 500ms 死线 → 长按/拖拽链路照旧，
///   死线前横移 → 本包装器抢到手势（滑动选择），互不打断。
///
/// 滑中动画：主色高亮淡出 + 轻微缩放回弹，360ms。
class SwipeSelectItemWrapper extends StatefulWidget {
  final Widget child;

  /// 横向滑动触发多选（为 null 时不响应该手势，也不播动画）。
  final VoidCallback? onSwipeSelect;

  const SwipeSelectItemWrapper({
    super.key,
    required this.child,
    this.onSwipeSelect,
  });

  @override
  State<SwipeSelectItemWrapper> createState() => _SwipeSelectItemWrapperState();
}

class _SwipeSelectItemWrapperState extends State<SwipeSelectItemWrapper>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flash = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 360),
    // 初始即「播完」状态（value 1.0 → 着色系数 k=0）：着色 alpha 为
    // 0.22 * (1 - 进度)，若从 0 开始，未滑动过的条目会**永久**带着
    // 0.22 主色高亮（2026-12-19 真机截图确认的 bug）。滑动时 forward(from: 0)
    // 重置为 0 重播闪烁淡出，不受影响。
    value: 1.0,
  );

  /// 本次横滑累计位移（区分横滑与误触）。
  double _dx = 0;

  @override
  void dispose() {
    _flash.dispose();
    super.dispose();
  }

  void _onDragEnd(DragEndDetails details) {
    final velocity = details.primaryVelocity?.abs() ?? 0;
    final moved = _dx.abs();
    _dx = 0;
    if (widget.onSwipeSelect == null) return;
    if (moved > 24 || velocity > 250) {
      _flash.forward(from: 0);
      widget.onSwipeSelect!.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      // translucent：不拦截子级命中（tap/长按/拖拽照常），只在横向拖动
      // 识别成功时才接管——与列表纵向滚动按主导方向裁决。
      behavior: HitTestBehavior.translucent,
      onHorizontalDragStart: (_) => _dx = 0,
      onHorizontalDragUpdate: (details) => _dx += details.delta.dx,
      onHorizontalDragEnd: _onDragEnd,
      onHorizontalDragCancel: () => _dx = 0,
      child: AnimatedBuilder(
        animation: _flash,
        builder: (context, child) {
          final k = 1.0 - Curves.easeOut.transform(_flash.value);
          if (k <= 0.001 || widget.onSwipeSelect == null) return child!;
          final color = Theme.of(context).colorScheme.primary;
          return Transform.scale(
            // 从 0.96 缩放回弹到 1.0
            scale: 1.0 - 0.04 * k,
            child: Stack(
              children: [
                child!,
                Positioned.fill(
                  child: IgnorePointer(
                    child: ColoredBox(
                      color: color.withValues(alpha: 0.22 * k),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
        child: widget.child,
      ),
    );
  }
}
