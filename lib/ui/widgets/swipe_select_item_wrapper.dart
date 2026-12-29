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

/// 全局按指针计数器：由 home_screen 顶层 Listener（覆盖分类页 / 浏览页整页
/// 区域）维护，供各条目的 [SwipeSelectItemWrapper] 判断多指手势。
///
/// 为什么不在包装器里自行统计：条目的 Listener 只能看到落在**自己身上**的
/// 指针 —— 双指切页时两根手指通常落在不同条目上，逐条目统计各自永远只
/// 看到 1 根，多指判定失效。必须在页面顶层统一计数后共享。
class SwipeSelectPointerTracker {
  /// 当前按下的指针数（tab 页区域内）。
  static int activePointers = 0;

  /// 本次接触期间是否出现过 ≥2 指；指针数归零（全部抬手）时复位。
  static bool multiTouchSeen = false;

  /// 最近一次出现多指的时刻（home_screen 在按下 / 移动时刷新）。
  /// 供 [_SwipeSelectItemWrapperState._onDragEnd] 在多指结束后 500ms 内
  /// 继续抑制：盖住「双指捏合中一指先抬、另一指残余横移被判定为单指
  /// 滑动多选」的泄漏窗口（2026-12-24 用户反馈）。
  static DateTime? lastMultiTouchAt;
}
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

  /// 本次横滑开始时是否已有 ≥2 按下指针（双指切页起点特征）。
  /// 一旦出现，本次横滑结束不触发选择 —— 防止双指切页误触单指滑动多选。
  /// 横向拖动识别器只跟踪第一根手指，第二指落下不会打断它。
  bool _sawMultiPointer = false;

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
    // 多指手势（双指切页 / 双指捏合缩放）期间不触发滑动选择：
    // _sawMultiPointer 盖住「起拖时已多指」，multiTouchSeen 盖住「拖动中
    // 第二指落下、且第一指先抬手（此时 moved 已被清零但 velocity 仍很大）」，
    // lastMultiTouchAt 500ms 窗口盖住「多指刚结束、残指横移被判为单指滑动」。
    final mta = SwipeSelectPointerTracker.lastMultiTouchAt;
    final recentMulti = mta != null &&
        DateTime.now().difference(mta) < const Duration(milliseconds: 500);
    if (_sawMultiPointer ||
        SwipeSelectPointerTracker.multiTouchSeen ||
        recentMulti) {
      return;
    }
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
      onHorizontalDragStart: (_) {
        _dx = 0;
        _sawMultiPointer = SwipeSelectPointerTracker.activePointers > 1;
      },
      onHorizontalDragUpdate: (details) {
        if (SwipeSelectPointerTracker.activePointers > 1) {
          _dx = 0;
          return;
        }
        _dx += details.delta.dx;
      },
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
