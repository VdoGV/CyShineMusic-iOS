import 'package:flutter/material.dart';

import 'player_transition.dart';

/// 一次右滑返回已经「提交」——页面正在跟手缩小飞走，此时路由自己的退场
/// 动画（container transform 收回 / fade-through）必须跳过，否则两套动画
/// 叠加会闪现。AppShell 在提交时置位、路由重建归位；router 的
/// SkippableExitTransition 读取它。
final ValueNotifier<bool> swipeBackCommitting = ValueNotifier<bool>(false);

/// 子页面右滑返回的几何与判定。**完全照搬播放页退回胶囊的机制**：
/// 表面 RRect 就是播放器胶囊的真实 rect，用同一个 [PlayerMotion.surface]
/// 从全屏插值到胶囊（全屏 → 底部胶囊），松手用同一个
/// [PlayerSpringSimulation] 弹簧收尾。这里只把触发手势从「下拉播放器」
/// 换成「右滑子页面」，不再自造任何缩放参数或终点矩形。
abstract final class SwipeBackMotion {
  /// 一次完整返回对应的手势行程（逻辑像素）。约为屏幕宽度的四分之一。
  static const double travelRatio = 0.25;

  static double travel(double viewportWidth) => viewportWidth * travelRatio;

  /// 右滑返回的表面：直接复用播放器胶囊的真实终点几何。
  /// [capsule] 必须传入 [PlayerTransition.sourceSurface]——即屏幕底部那条
  /// 播放胶囊的 rect（宽≈屏宽、高≈56、贴底），而不是自造的居中卡片。
  ///
  /// PlayerMotion.surface 的 progress 语义是 1=全屏、0=胶囊；
  /// 右滑进度相反（0=全屏、1=已返回），故取 1 - progress。
  static RRect surface({
    required Rect capsule,
    required Size viewport,
    required double progress,
  }) =>
      PlayerMotion.surface(capsule, viewport, 1 - progress);

  /// 松手是否提交返回：位移过半，或一次快速右甩且已有一定位移。
  static bool shouldCommit({
    required double progress,
    required double velocityDx,
  }) {
    if (progress >= 0.45) return true;
    return velocityDx >= 500 && progress >= 0.06;
  }
}
