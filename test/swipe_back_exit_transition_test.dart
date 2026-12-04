import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:cy_shine_music/features/shell/swipe_back.dart';

void main() {
  setUp(() {
    swipeBackCommitting.value = false;
    swipeBackStartProgress.value = 0;
  });

  Future<AnimationController> pumpExit(
    WidgetTester tester, {
    required Widget exitChild,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(() {
      tester.view.resetDevicePixelRatio();
      tester.view.resetPhysicalSize();
    });
    final controller = AnimationController(
      vsync: tester,
      duration: const Duration(milliseconds: 300),
      value: 1,
    );
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: SwipeBackExitTransition(
          animation: controller,
          exitChild: exitChild,
          child: const Text('page'),
        ),
      ),
    );
    return controller;
  }

  testWidgets('regular navigation uses the original exit animation', (
    tester,
  ) async {
    await pumpExit(tester, exitChild: const Text('container-transform'));

    // 非右滑提交：显示原本的转场子树，不出现右滑的 ClipRRect 缩放。
    expect(find.text('container-transform'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (w) => w is ClipRRect && w.clipper is SwipeBackSurfaceClipper,
      ),
      findsNothing,
    );
  });

  testWidgets('swipe commit shrinks the page from the finger progress', (
    tester,
  ) async {
    final controller = await pumpExit(
      tester,
      exitChild: const Text('container-transform'),
    );

    // 记录松手进度，模拟右滑提交。
    swipeBackStartProgress.value = 0.5;
    swipeBackCommitting.value = true;
    controller.reverse();
    await tester.pump();

    // 右滑提交：改用裸页面 + 表面裁剪缩放，原本的转场子树不再渲染。
    expect(find.text('page'), findsOneWidget);
    expect(find.text('container-transform'), findsNothing);
    final clip = find.byWidgetPredicate(
      (w) => w is ClipRRect && w.clipper is SwipeBackSurfaceClipper,
    );
    expect(clip, findsOneWidget);

    // 退场结束自动复位提交标记，避免影响下一次导航。
    await tester.pumpAndSettle();
    expect(swipeBackCommitting.value, isFalse);
  });
}
