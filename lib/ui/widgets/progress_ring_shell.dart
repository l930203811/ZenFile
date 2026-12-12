import 'package:flutter/material.dart';

/// 统一的双层圆形进度环外壳。
///
/// 复制/剪切、压缩/解压、加密/解密、云备份同步等**所有**进度弹窗都复用此组件，
/// 保证视觉完全一致：300×300 圆底 + 外圈（主题色 8px，整体进度）+ 内圈
/// （绿色 5px，当前文件进度）+ 内容区水平内边距 34。
///
/// 绘制层级：内容（含分隔线）在**底层**，内外进度环在**顶层**——分隔线横穿
/// 环路径的交叠处由环盖住，线端自然融入环体（历史方案是缩短分隔线避让环，
/// 但线 y 随内容高度变化，固定宽要么短了要么重叠，已废弃）。
/// **环层全部包 [IgnorePointer]**：RenderCustomPaint 对 painter 恒判命中
/// （hitTest 默认 null ?? true），不穿透的话环会吞掉内容层按钮的所有点击。
///
/// 各弹窗只需把内部文案/按钮组织成 [children] 传进来即可，不再各自复制一份
/// 圆环代码。
///
/// - [overall]          外圈整体进度（0.0 ~ 1.0）。
/// - [inner]            内圈当前文件进度（0.0 ~ 1.0）；传 null 不渲染内圈。
/// - [indeterminate]    外圈显示「不确定进度」转圈；为 true 时忽略 [overall]。
/// - [animateOverall]   外圈是否做 300ms 缓动（压缩/解压沿用原动画）。
/// - [children]         内部内容列（外层 Column 已垂直居中，间距自理）。
class ProgressRingShell extends StatelessWidget {
  final double overall;
  final double? inner;
  final bool indeterminate;
  final bool animateOverall;
  final List<Widget> children;

  const ProgressRingShell({
    super.key,
    this.overall = 0.0,
    this.inner,
    this.indeterminate = false,
    this.animateOverall = false,
    required this.children,
  });

  /// 生成「3/10」形式的文件计数器文本；不需要显示时返回 null。
  ///
  /// **所有弹窗都必须用它算计数器**，别各自写 `index.clamp(1, total)`：
  /// Dart 的 `num.clamp` 在 `lowerLimit > upperLimit` 时**抛 ArgumentError**，
  /// 而 `total == 0` 是常态（进度消息没带文件数、加解密只回调了当前文件字节、
  /// 弹窗首帧还没拿到数据）。build 一旦抛异常，Flutter 会把整个弹窗换成
  /// `RenderErrorBox` —— release 下它是 `0xF0C0C0C0` 的浅灰整屏，且**不再订阅
  /// 任何 Notifier** ⇒ 看不到圆环、点不到按钮、操作结束时也不会自动关闭，
  /// 表现为「白色透明层 + 卡死，只能重启应用」。
  static String? counterLabel(int index, int total) =>
      total > 1 ? '${index.clamp(1, total)}/$total' : null;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final circleBgColor = isDark
        ? const Color(0xFF1E1E2E)
        : theme.colorScheme.surface;
    final innerGreen = isDark
        ? const Color(0xFF81C784)
        : const Color(0xFF43A047);
    // 防御 NaN / Infinity：`num.clamp` 对 NaN 无效（原值返回），一个 NaN 会让
    // 进度环静默不画（只剩背景圆），这类「进度条消失」排查成本极高。
    final safeOverall = overall.isFinite ? overall.clamp(0.0, 1.0) : 0.0;
    final safeInner = inner == null
        ? null
        : (inner!.isFinite ? inner!.clamp(0.0, 1.0) : 0.0);
    // 底环（淡色轨道）必须**预混成不透明色**：若直接用 withValues(alpha) 画，
    // 分隔线会从半透明轨道下透出来（进度弧没走到的地方「灰色环与分隔线重叠」
    // ——用户截图反馈）。`Color.lerp(圆底色, 环色, t)` 在纯色圆底上合成结果与
    // alpha 混合完全一致，但轨道不透明，能真正盖住底下的分隔线。
    final outerTrackColor = Color.lerp(
      circleBgColor,
      theme.colorScheme.primary,
      0.08,
    )!;
    final innerTrackColor = Color.lerp(circleBgColor, innerGreen, 0.10)!;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Container(
        width: 300,
        height: 300,
        decoration: BoxDecoration(
          color: circleBgColor,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.4),
              blurRadius: 30,
              spreadRadius: 2,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // 内部内容区域
            // 注意绘制顺序：内容画在**环的下面**（环在 Stack 最后），这是刻意的
            // ——内容列里的水平分隔线会横穿内圈环路径（分隔线 y 随内容高度变化，
            // 越靠圆上下边缘环的弦越窄，固定宽度必然与环相交）。历史上协作者
            // 尝试过缩短分隔线避开环，但 y 不固定导致「要么短了要么长了重叠」。
            // 现在把环画在顶层：分隔线沉底，交叠处被进度环盖住，线端自然融入
            // 环体，任何 y 位置都成立。文字/按钮都在圆内部中央，与环路径（边缘
            // 环带）不相交，不会被环遮挡。
            Material(
              type: MaterialType.transparency,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 34),
              child: DefaultTextStyle(
                style: const TextStyle(decoration: TextDecoration.none),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: children,
                ),
              ),
              ),
            ),

            // 环形进度条（外圈=整体进度：淡底环 + 主题色进度环）
            // padding=strokeWidth/2（4px）：CircularProgressIndicator 的
            // stroke 以约束框圆为路径向两侧各扩半线宽，4px 时环外缘恰好
            // 与圆形背景边缘对齐（无白边、不超出）。
            //
            // ⚠️ 所有环层必须包 IgnorePointer：环画在 Stack **顶层**（盖分隔线），
            // 而 Stack 命中测试自顶向下；RenderCustomPaint.hitTestSelf 对
            // painter 恒返回 true（CustomPainter.hitTest 默认 null ?? true），
            // 不加穿透的话 300×300 全域的点击都会被环吸收，内容层的
            // 「后台/取消」按钮永远收不到触摸（用户实测反馈按钮无响应）。
            IgnorePointer(
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: CircularProgressIndicator(
                  value: 1.0,
                  strokeWidth: 8,
                  backgroundColor: Colors.transparent,
                  // 预混不透明轨道色（见上方注释）：盖住横穿的分隔线
                  valueColor: AlwaysStoppedAnimation<Color>(outerTrackColor),
                ),
              ),
            ),
            IgnorePointer(
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: indeterminate
                    ? CircularProgressIndicator(
                        strokeWidth: 8,
                        backgroundColor: Colors.transparent,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          theme.colorScheme.primary,
                        ),
                        strokeCap: StrokeCap.round,
                      )
                    : (animateOverall
                          ? TweenAnimationBuilder<double>(
                              tween: Tween<double>(begin: 0, end: safeOverall),
                              duration: const Duration(milliseconds: 300),
                              curve: Curves.easeOut,
                              builder: (context, value, child) {
                                return CircularProgressIndicator(
                                  value: value,
                                  strokeWidth: 8,
                                  backgroundColor: Colors.transparent,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    theme.colorScheme.primary,
                                  ),
                                  strokeCap: StrokeCap.round,
                                );
                              },
                            )
                          : CircularProgressIndicator(
                              value: safeOverall,
                              strokeWidth: 8,
                              backgroundColor: Colors.transparent,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                theme.colorScheme.primary,
                              ),
                              strokeCap: StrokeCap.round,
                            )),
              ),
            ),

            // 环形进度条（内圈=当前文件进度，绿色系区分整体）
            // 画在内容之上：分隔线横穿环路径的交叠处由内圈环盖住（见上方
            // 内容区注释）。
            if (safeInner != null) ...[
              IgnorePointer(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: CircularProgressIndicator(
                    value: 1.0,
                    strokeWidth: 5,
                    backgroundColor: Colors.transparent,
                    // 预混不透明轨道色（见上方注释）：分隔线不再从灰环下透出
                    valueColor: AlwaysStoppedAnimation<Color>(innerTrackColor),
                  ),
                ),
              ),
              IgnorePointer(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: CircularProgressIndicator(
                    value: safeInner,
                    strokeWidth: 5,
                    backgroundColor: Colors.transparent,
                    valueColor: AlwaysStoppedAnimation<Color>(innerGreen),
                    strokeCap: StrokeCap.round,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
