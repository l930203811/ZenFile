import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zenfile/ui/widgets/fast_scroll_thumb.dart';

void main() {
  // 复现白屏：thumb 在 Stack 内 + CustomScrollView 的组合。
  testWidgets('FastScrollThumb in Stack with CustomScrollView', (
    tester,
  ) async {
    final controller = ScrollController();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 400,
            height: 600,
            child: Stack(
              children: [
                NotificationListener<ScrollNotification>(
                  onNotification: (_) => false,
                  child: CustomScrollView(
                    controller: controller,
                    slivers: [
                      SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, i) => ListTile(title: Text('item $i')),
                          childCount: 100,
                        ),
                      ),
                    ],
                  ),
                ),
                FastScrollThumb(controller: controller, active: true),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 3)); // 越过自动隐藏计时
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
  });

  // 初始有恢复偏移（浏览页进入目录会 jumpTo 恢复滚动位置）
  testWidgets('FastScrollThumb with initial jumpTo', (tester) async {
    final controller = ScrollController();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 400,
            height: 600,
            child: Stack(
              children: [
                CustomScrollView(
                  controller: controller,
                  slivers: [
                    SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, i) => ListTile(title: Text('item $i')),
                        childCount: 100,
                      ),
                    ),
                  ],
                ),
                FastScrollThumb(controller: controller, active: true),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    controller.jumpTo(500);
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    expect(tester.takeException(), isNull);
  });
}
