import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cy_shine_music/core/storage/settings_store.dart';
import 'package:cy_shine_music/features/player/player_audio_handler.dart';
import 'package:cy_shine_music/features/player/player_controller.dart';
import 'package:cy_shine_music/router.dart';
import 'package:cy_shine_music/theme/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('swipe back follows the finger then returns from a child page', (
    tester,
  ) async {
    final harness = await _pump(tester, initialLocation: '/settings/webdav');
    expect(harness.location, '/settings/webdav');

    final gesture = await tester.startGesture(const Offset(60, 400));
    await gesture.moveBy(const Offset(40, 0));
    await tester.pump();

    // 页面正在跟随手指右移、缩小并圆角化（出现裁剪圆角）。
    final clipped = find.byWidgetPredicate(
      (w) => w is ClipRRect && w.borderRadius != BorderRadius.zero,
    );
    expect(clipped, findsWidgets);

    await gesture.moveBy(const Offset(160, 0));
    await gesture.up();
    await _pumpUi(tester);

    // 提交后回到上级设置页。
    expect(harness.location, '/settings');
    expect(tester.takeException(), isNull);
  });

  testWidgets('a short swipe springs back without navigating', (tester) async {
    final harness = await _pump(tester, initialLocation: '/settings/webdav');
    final gesture = await tester.startGesture(const Offset(60, 400));
    await gesture.moveBy(const Offset(30, 0));
    await gesture.up();
    await _pumpUi(tester);

    expect(harness.location, '/settings/webdav');
    expect(tester.takeException(), isNull);
  });

  testWidgets('top level pages do not swipe back', (tester) async {
    final harness = await _pump(tester, initialLocation: '/settings');
    final gesture = await tester.startGesture(const Offset(60, 400));
    await gesture.moveBy(const Offset(220, 0));
    await gesture.up();
    await _pumpUi(tester);

    expect(harness.location, '/settings');
    expect(tester.takeException(), isNull);
  });

  testWidgets('search page ignores swipe back', (tester) async {
    final harness = await _pump(tester, initialLocation: '/songs/search');
    final gesture = await tester.startGesture(const Offset(60, 400));
    await gesture.moveBy(const Offset(220, 0));
    await gesture.up();
    await _pumpUi(tester);

    expect(harness.location, '/songs/search');
    expect(tester.takeException(), isNull);
  });
}

class _Harness {
  const _Harness(this.router);
  final GoRouter router;
  String get location => router.routeInformationProvider.value.uri.toString();
}

Future<_Harness> _pump(
  WidgetTester tester, {
  required String initialLocation,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 844);
  tester.view.padding = const FakeViewPadding(bottom: 24);
  tester.view.viewPadding = const FakeViewPadding(bottom: 24);
  addTearDown(() {
    tester.view.resetDevicePixelRatio();
    tester.view.resetPhysicalSize();
    tester.view.resetPadding();
    tester.view.resetViewPadding();
  });

  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final audioHandler = PlayerAudioHandler();
  final router = createAppRouter(initialLocation: initialLocation);
  addTearDown(router.dispose);
  addTearDown(() => unawaited(audioHandler.disposeHandler()));

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        playerAudioHandlerProvider.overrideWithValue(audioHandler),
        playerControllerProvider.overrideWith(
          (ref) => PlayerController(ref),
        ),
      ],
      child: MaterialApp.router(
        theme: AppTheme.light(),
        routerConfig: router,
      ),
    ),
  );
  await _pumpUi(tester);
  return _Harness(router);
}

Future<void> _pumpUi(WidgetTester tester) async {
  for (var index = 0; index < 14; index++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}
