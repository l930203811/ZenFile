import 'package:flutter/material.dart';
import 'package:zenfile/core/icon_fonts/broken_icons.dart';

/// 单/双窗口切换按钮（原 home_screen 顶栏按钮，迁移为共享组件）：
/// 圆角方框底子叠数字徽标——单窗口模式显「2」（点按切到双窗），
/// 双窗口模式显「1」（点按切回单窗），数字表示切换目标模式的窗口数。
/// 浏览页单/双窗口的顶部状态栏右上都放一个，点按即切换。
class SplitWindowToggle extends StatelessWidget {
  /// 当前是否双窗口（决定徽标数字与 tooltip）。
  final bool isDual;
  final Color color;

  /// 徽标数字的描边色，必须与按钮背后的底色一致（方框笔画从数字上穿过，
  /// 需要同色描边切断线条）。
  final Color background;
  final String tooltip;
  final VoidCallback onTap;

  const SplitWindowToggle({
    super.key,
    required this.isDual,
    required this.color,
    required this.background,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(2),
          child: _SplitWindowBadge(isDual: isDual, color: color, background: background),
        ),
      ),
    );
  }
}

/// 数字徽标本体（自 home_screen._SplitWindowBadge 原样迁入）。
///
/// 单 / 双窗统一用 Broken.stop（单个圆角方框，无中间竖线）：
/// 单窗口模式中央一个 2（点按切到双窗）；双窗口模式中央一个 1（点按切回单窗）。
///
/// 数字必须带一圈与底色同色的描边阴影：方框的笔触会从数字上穿过，
/// 直接叠字会被线条切花。
class _SplitWindowBadge extends StatelessWidget {
  final bool isDual;
  final Color color;
  final Color background;

  const _SplitWindowBadge({
    required this.isDual,
    required this.color,
    required this.background,
  });

  @override
  Widget build(BuildContext context) {
    // 八向同色阴影 = 给数字描一圈背景色的边，把压在笔画上的方框/竖线切断。
    // 只做四向会在斜角留下毛刺。
    final outline = <Shadow>[
      for (final d in const [
        Offset(-1, 0),
        Offset(1, 0),
        Offset(0, -1),
        Offset(0, 1),
        Offset(-0.8, -0.8),
        Offset(0.8, -0.8),
        Offset(-0.8, 0.8),
        Offset(0.8, 0.8),
      ])
        Shadow(color: background, offset: d),
    ];
    return SizedBox(
      width: 24,
      height: 24,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // 单/双窗统一用 Broken.stop（圆角矩形轮廓）：去掉 grid_4 的中间竖线，
          // 两种模式底子一致，仅靠中间数字区分（与顶栏其它断线描边按钮同风格）。
          Icon(Broken.stop, size: 24, color: color),
          // 语义为「显示切换目标」：单窗模式下数字 2（点按切到双窗），
          // 双窗模式下数字 1（点按切回单窗），与 tooltip 的目标态文案一致。
          Text(
            isDual ? '1' : '2',
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              height: 1.0,
              shadows: outline,
            ),
          ),
        ],
      ),
    );
  }
}
