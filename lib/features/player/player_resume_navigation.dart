/// iOS 上「系统媒体卡片 → 回到 App 播放页」的触发判断。
///
/// 控制中心 / 锁屏上的音乐卡片由系统用 `MPNowPlayingInfoCenter` 绘制，
/// `audio_service` 在 iOS 上**没有**卡片点击回调（`notificationClicked`
/// 只在 Android 通知上触发）。用户点击卡片时，系统只是把「正在播放此音频」
/// 的 App 激活到前台，并不会自动导航到播放页。
///
/// 因此 App 能做的、也是唯一可靠的补救是：当 App 回到前台（`resumed`）
/// 且确实有曲目正在播放、当前又不在播放页时，主动把播放页推到前台。
/// 这样无论用户是从控制中心卡片、锁屏卡片，还是系统媒体的其它入口回到 App，
/// 都会直接看到正在播放的歌曲。
///
/// 独立成纯函数是为了方便单元测试覆盖各种边界情况。
bool shouldOpenPlayerOnNowPlayingResume({
  required bool isIOS,
  required bool hasTrack,
  required String currentPath,
}) {
  // 非 iOS 平台走各自的通知点击回调（Android 用 notificationClicked），不在这里处理。
  if (!isIOS) return false;
  // 没有正在播放的曲目时不跳，避免空播放器或无意义的跳转。
  if (!hasTrack) return false;
  // 已经在播放页就无需重复 push。
  if (currentPath == '/player') return false;
  return true;
}
