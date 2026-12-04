import 'package:cy_shine_music/features/player/player_resume_navigation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('shouldOpenPlayerOnNowPlayingResume', () {
    test('iOS + 有正在播放的曲目 + 不在播放页 → 打开播放页', () {
      expect(
        shouldOpenPlayerOnNowPlayingResume(
          isIOS: true,
          hasTrack: true,
          currentPath: '/songs',
        ),
        isTrue,
      );
    });

    test('从控制中心回到 App 时停在任意子页面都应打开播放页', () {
      for (final path in ['/', '/playlists', '/discovery', '/settings']) {
        expect(
          shouldOpenPlayerOnNowPlayingResume(
            isIOS: true,
            hasTrack: true,
            currentPath: path,
          ),
          isTrue,
          reason: '路径 $path 应触发跳转',
        );
      }
    });

    test('已经在播放页时不再重复 push', () {
      expect(
        shouldOpenPlayerOnNowPlayingResume(
          isIOS: true,
          hasTrack: true,
          currentPath: '/player',
        ),
        isFalse,
      );
    });

    test('没有正在播放的曲目时不跳转（避免空播放器）', () {
      expect(
        shouldOpenPlayerOnNowPlayingResume(
          isIOS: true,
          hasTrack: false,
          currentPath: '/songs',
        ),
        isFalse,
      );
    });

    test('非 iOS 平台不在此处理（Android 走通知点击回调）', () {
      expect(
        shouldOpenPlayerOnNowPlayingResume(
          isIOS: false,
          hasTrack: true,
          currentPath: '/songs',
        ),
        isFalse,
      );
    });
  });
}
