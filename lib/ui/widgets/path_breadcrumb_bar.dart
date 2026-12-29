import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// 浏览页 / 文件选择器共用的层叠式路径面包屑条。
///
/// 视觉与交互与浏览页完全一致：V 形箭头按钮、相邻按钮无缝衔接、
/// 水平可滚动并自动滚到最右（当前目录）、点击任意段跳转到对应目录。
class PathBreadcrumbBar extends StatelessWidget {
  const PathBreadcrumbBar({
    super.key,
    required this.labels,
    required this.targets,
    required this.currentPath,
    required this.onTap,
    required this.scrollController,
    this.height = 22,
    this.arrowWidth = 8.0,
  });

  /// 与 [targets] 一一对应的显示标签。
  final List<String> labels;

  /// 每个标签对应的可导航路径，与 [labels] 下标严格对齐。
  final List<String> targets;

  /// 当前目录路径：最后一段高亮，点击它不重复加载。
  final String currentPath;

  /// 点击某一级面包屑时回调，参数为 [targets] 中对应路径。
  final ValueChanged<String> onTap;

  /// 水平滚动控制器（由调用方持有，便于释放）。
  final ScrollController scrollController;

  final double height;
  final double arrowWidth;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (labels.isEmpty) return const SizedBox.shrink();

    // 自动滚动到末尾（显示当前目录）
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scrollController.hasClients) {
        scrollController.animateTo(
          scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });

    // overlap 必须与 _buildBreadcrumbItem 中的 arrowWidth 一致，
    // 这样左项的右箭头凸出恰好填入右项的左凹陷，无缝隙也无覆盖。
    final overlap = arrowWidth;

    return SingleChildScrollView(
      controller: scrollController,
      scrollDirection: Axis.horizontal,
      child: Padding(
        // 为最右项的右箭头凸出留出空间，避免被 ScrollView 裁剪。
        padding: EdgeInsets.only(right: overlap),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: List.generate(labels.length, (index) {
            final isFirst = index == 0;
            final isLast = index == labels.length - 1;
            final targetPath = index < targets.length ? targets[index] : '';
            // 负边距的合法等价物：_OverlapLeft 让子项按自然宽度布局与绘制，
            // 本盒只占 child.width - shift，Row 中后续兄弟整体左移，实现
            // 与负 margin 完全一致的视觉重叠与命中区域（debug 下不触发断言）。
            return _OverlapLeft(
              shift: isFirst ? 0 : overlap,
              child: GestureDetector(
                onTap: () {
                  if (targetPath.isNotEmpty && targetPath != currentPath) {
                    onTap(targetPath);
                  }
                },
                child: _buildBreadcrumbItem(
                  theme,
                  label: labels[index],
                  isFirst: isFirst,
                  isActive: isLast,
                ),
              ),
            );
          }),
        ),
      ),
    );
  }

  Widget _buildBreadcrumbItem(
    ThemeData theme, {
    required String label,
    required bool isFirst,
    required bool isActive,
  }) {
    final bgColor = isActive
        ? theme.colorScheme.primary.withValues(alpha: 0.15)
        : theme.colorScheme.surfaceVariant.withValues(alpha: 0.5);
    final textColor = isActive
        ? theme.colorScheme.primary
        : theme.colorScheme.onSurface.withValues(alpha: 0.75);
    final fontWeight = isActive ? FontWeight.bold : FontWeight.w500;
    final borderColor = isActive
        ? theme.colorScheme.primary.withValues(alpha: 0.4)
        : theme.colorScheme.onSurface.withValues(alpha: 0.12);
    final clipper = PathBreadcrumbClipper(
      hasLeftIndent: !isFirst,
      hasRightArrow: true,
      arrowWidth: arrowWidth,
    );
    return CustomPaint(
      foregroundPainter: _BreadcrumbBorderPainter(
        clipper: clipper,
        color: borderColor,
        width: 1.0,
      ),
      child: ClipPath(
        clipper: clipper,
        child: Container(
          height: height,
          padding: EdgeInsets.only(
            left: isFirst ? 6 : arrowWidth + 3,
            right: arrowWidth + 3,
          ),
          decoration: BoxDecoration(color: bgColor),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: fontWeight,
              color: textColor,
            ),
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
          ),
        ),
      ),
    );
  }
}

/// 面包屑裁剪器：左侧可凹陷（上一级箭头插入处），右侧可凸出箭头（插入下一级）
class PathBreadcrumbClipper extends CustomClipper<Path> {
  PathBreadcrumbClipper({
    required this.hasLeftIndent,
    required this.hasRightArrow,
    required this.arrowWidth,
  });

  final bool hasLeftIndent;
  final bool hasRightArrow;
  final double arrowWidth;

  @override
  Path getClip(Size size) {
    final path = Path();
    // 左侧凹陷：尖端向内（arrowWidth, mid），形成一个 V 形凹槽
    if (hasLeftIndent) {
      path.moveTo(0, 0);
      path.lineTo(arrowWidth, size.height / 2);
      path.lineTo(0, size.height);
    } else {
      path.moveTo(0, 0);
      path.lineTo(0, size.height);
    }
    // 底部
    if (hasRightArrow) {
      path.lineTo(size.width - arrowWidth, size.height);
    } else {
      path.lineTo(size.width, size.height);
    }
    // 右侧凸出箭头：尖端向外（size.width, mid）
    if (hasRightArrow) {
      path.lineTo(size.width, size.height / 2);
      path.lineTo(size.width - arrowWidth, 0);
    } else {
      path.lineTo(size.width, 0);
    }
    // 顶部
    if (hasLeftIndent) {
      path.lineTo(arrowWidth, 0);
    } else {
      path.lineTo(0, 0);
    }
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant PathBreadcrumbClipper oldDelegate) {
    return hasLeftIndent != oldDelegate.hasLeftIndent ||
        hasRightArrow != oldDelegate.hasRightArrow ||
        arrowWidth != oldDelegate.arrowWidth;
  }
}

/// 沿 V 形路径描边绘制边框，确保斜边（箭头凹陷/凸出）也有完整边框。
/// 置于 CustomPaint 的 foregroundPainter 中，绘制在 ClipPath 上方，不被裁剪。
class _BreadcrumbBorderPainter extends CustomPainter {
  _BreadcrumbBorderPainter({
    required this.clipper,
    required this.color,
    required this.width,
  });

  final PathBreadcrumbClipper clipper;
  final Color color;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(clipper.getClip(size), paint);
  }

  @override
  bool shouldRepaint(covariant _BreadcrumbBorderPainter oldDelegate) {
    return color != oldDelegate.color ||
        width != oldDelegate.width ||
        clipper.hasLeftIndent != oldDelegate.clipper.hasLeftIndent ||
        clipper.hasRightArrow != oldDelegate.clipper.hasRightArrow ||
        clipper.arrowWidth != oldDelegate.clipper.arrowWidth;
  }
}

/// 负边距的合法等价物（面包屑重叠专用）。
///
/// `Container` 的负 margin 会触发 `margin.isNonNegative` 断言 —— debug 下面包屑
/// 直接红屏（Android release 断言被剥离，行为与本组件一致，所以从未暴露）。
/// 本组件让子项按自然宽度布局与绘制，但本盒只占 `child.width - shift` 的宽度，
/// Row 中后续兄弟因此整体左移 [shift]，实现与负 margin 完全一致的视觉重叠、
/// 布局总宽与命中区域（子项绘制溢出本盒右侧 8px，由后绘制的右邻项覆盖）。
class _OverlapLeft extends SingleChildRenderObjectWidget {
  const _OverlapLeft({required this.shift, required super.child});

  /// 本盒相对子项自然宽度收缩的横向量。
  final double shift;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderOverlapLeft(shift);

  @override
  void updateRenderObject(
    BuildContext context,
    covariant _RenderOverlapLeft renderObject,
  ) {
    renderObject.shift = shift;
  }
}

class _RenderOverlapLeft extends RenderProxyBox {
  _RenderOverlapLeft(this.shift);

  double shift;

  @override
  void performLayout() {
    final child = this.child;
    if (child == null) {
      size = constraints.smallest;
      return;
    }
    // 横向无界（水平 ScrollView 内）时按原约束布局，子项取自然宽度；
    // 有界时允许子项比本盒 allot 宽 [shift]，保证自然宽度不受挤压。
    final inner = constraints.maxWidth == double.infinity
        ? constraints
        : BoxConstraints(
            minWidth: constraints.minWidth + shift,
            maxWidth: constraints.maxWidth + shift,
          );
    child.layout(inner, parentUsesSize: true);
    size = constraints.constrain(
      Size(child.size.width - shift, child.size.height),
    );
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    // 与负 margin 的绘制语义严格对齐：子项画在盒原点左侧 (-shift, 0)。
    if (child != null) {
      context.paintChild(child!, offset + Offset(-shift, 0));
    }
  }
}
