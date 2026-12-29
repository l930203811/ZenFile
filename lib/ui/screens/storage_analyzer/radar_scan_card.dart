import 'dart:math';

import 'package:flutter/material.dart';

import '../../../l10n/generated/app_localizations.dart';

/// 雷达式扫描卡片：存储分析页的扫描入口与过程反馈。
///
/// - 未扫描：**静止**雷达（不转动），中央是「开始扫描分析」按钮；
/// - 扫描中：雷达旋转，回报已扫文件数与重复文件哈希进度；
/// - 扫描完成后由调用方直接移除本卡片（改为顶部栏的「重新扫描」入口）。
class RadarScanCard extends StatefulWidget {
  /// 是否正在扫描（决定雷达是否旋转）。
  final bool scanning;

  /// 已扫描的文件数。
  final int scanned;

  /// 已完成哈希校验的文件数（重复文件判定进度）。
  final int hashed;

  final VoidCallback? onScan;

  const RadarScanCard({
    super.key,
    required this.scanning,
    required this.scanned,
    required this.hashed,
    this.onScan,
  });

  @override
  State<RadarScanCard> createState() => _RadarScanCardState();
}

class _RadarScanCardState extends State<RadarScanCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  @override
  void initState() {
    super.initState();
    // 初始为静止态：动画控制器停在 0，不 repeat。
    _controller.value = 0;
  }

  @override
  void didUpdateWidget(covariant RadarScanCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.scanning) {
      if (!_controller.isAnimating) _controller.repeat();
    } else if (_controller.isAnimating) {
      // 扫描结束（或尚未开始）：停止旋转并回到静止的起始角度。
      _controller.stop();
      _controller.value = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = L10n.of(context);
    final accent = theme.colorScheme.primary;

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.08)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 150,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned.fill(
                  child: AnimatedBuilder(
                    animation: _controller,
                    builder: (context, _) => CustomPaint(
                      painter: _RadarPainter(
                        progress: _controller.value,
                        accent: accent,
                        trackColor: theme.dividerColor.withValues(alpha: 0.18),
                        active: widget.scanning,
                      ),
                    ),
                  ),
                ),
                if (!widget.scanning)
                  FilledButton.icon(
                    onPressed: widget.onScan,
                    icon: const Icon(Icons.radar_rounded, size: 18),
                    label: Text(l10n.analyzer_start_scan),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          if (widget.scanning) ...[
            Text(
              '${l10n.analyzer_scanning} ${widget.scanned}',
              style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              widget.hashed > 0
                  ? '${l10n.analyzer_dim_duplicate} ${widget.hashed}'
                  : l10n.analyzer_desc,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11.5,
                color: theme.textTheme.bodySmall?.color?.withValues(alpha: 0.7),
              ),
            ),
          ] else
            Text(
              l10n.analyzer_desc,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11.5,
                color: theme.textTheme.bodySmall?.color?.withValues(alpha: 0.6),
              ),
            ),
        ],
      ),
    );
  }
}

/// 雷达绘制：同心圆 + 十字线 + 旋转扫描扇形 + 若干光点。
///
/// 扇形用 **Path 填充**（顶点严格落在圆心），不再用大描边画弧，
/// 避免描边向外溢出导致「扇形飞出卡片、视觉中心偏移」的问题。
class _RadarPainter extends CustomPainter {
  final double progress;
  final Color accent;
  final Color trackColor;
  final bool active;

  _RadarPainter({
    required this.progress,
    required this.accent,
    required this.trackColor,
    required this.active,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = min(size.width, size.height) / 2 - 10;
    if (radius <= 8) return;

    // 同心圆。
    final ringPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (var i = 1; i <= 3; i++) {
      canvas.drawCircle(center, radius * i / 3, ringPaint);
    }
    // 十字线。
    canvas.drawLine(
      Offset(center.dx - radius, center.dy),
      Offset(center.dx + radius, center.dy),
      ringPaint,
    );
    canvas.drawLine(
      Offset(center.dx, center.dy - radius),
      Offset(center.dx, center.dy + radius),
      ringPaint,
    );

    // 扫描扇形：以圆心为顶点的扇形路径（严格限制在圆内）。
    // 用纯色填充 + 边线描边：径向渐变会在圆心处淡到不可见，
    // 视觉上两条边合并成一条弧线（用户反馈的「两边几乎合并」）。
    final angle = -pi / 2 + progress * 2 * pi;
    const sweep = pi / 3;
    final start = angle - sweep;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final sector = Path()
      ..moveTo(center.dx, center.dy)
      ..arcTo(rect, start, sweep, true)
      ..close();
    canvas.drawPath(
      sector,
      Paint()
        ..color = accent.withValues(alpha: active ? 0.20 : 0.12)
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      sector,
      Paint()
        ..color = accent.withValues(alpha: active ? 0.55 : 0.38)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    // 扫描前沿：从圆心指向当前角度。
    final edge = Offset(
      center.dx + radius * cos(angle),
      center.dy + radius * sin(angle),
    );
    canvas.drawLine(
      center,
      edge,
      Paint()
        ..color = accent.withValues(alpha: active ? 0.90 : 0.60)
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );

    // 光点：固定位置伪随机，靠近扫描扇形时更亮。
    final rng = Random(20261229);
    final dotPaint = Paint()..style = PaintingStyle.fill;
    for (var i = 0; i < 18; i++) {
      final r = rng.nextDouble() * radius * 0.88;
      final a = rng.nextDouble() * 2 * pi;
      final p = Offset(center.dx + cos(a) * r, center.dy + sin(a) * r);
      var diff = (angle - a) % (2 * pi);
      if (diff < 0) diff += 2 * pi;
      final near = diff < sweep * 1.6;
      dotPaint.color = accent.withValues(alpha: near ? 0.85 : 0.28);
      canvas.drawCircle(p, near ? 2.4 : 1.6, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _RadarPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.accent != accent ||
      oldDelegate.active != active;
}
