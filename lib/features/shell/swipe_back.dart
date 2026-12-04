import 'package:flutter/material.dart';

import 'player_transition.dart';

/// 一次右滑返回已经「提交」——页面正在跟手缩小飞走，此时路由自己的退场
/// 动画（container transform 收回 / fade-through）必须跳过，否则两套动画
/// 叠加会闪现。AppShell 在提交时置位、路由重建归位；router 的
/// SkippableExitTransition 读取它。
final ValueNotifier<bool> swipeBackCommitting = ValueNotifier<bool>(false);

/// 子页面右滑返回的几何与判定。**完全照搬播放页退回胶囊的缩放机制**：
/// 表面用 [PlayerMotion.surface] 的 RRect 插值（全屏矩形缩到目标卡片，圆角
/// 随尺寸联动），松手用同一个 [PlayerSpringSimulation] 弹簧收尾。这里只把
/// 触发方式从「下拉播放器」换成「右滑子页面」，不再自造缩放参数。
abstract final class SwipeBackMotion {
  /// 一次完整返回对应的手势行程（逻辑像素）。约为屏幕宽度的四分之一。
  static const double travelRatio = 0.25;

  static double travel(double viewportWidth) => viewportWidth * travelRatio;

  /// 右滑返回时页面缩到的目标卡片：居中、缩到 78%，四周露出下层页面。
  static Rect collapsedSurface(Size viewport) {
    final w = viewport.width * 0.78;
    final h = viewport.height * 0.78;
    return Rect.fromCenter(
      center: Offset(viewport.width / 2, viewport.height / 2),
      width: w,
      height: h,
    );
  }

  /// 直接复用播放器胶囊的表面插值：progress=0 全屏，progress=1 缩成卡片。
  /// PlayerMotion.surface 的 progress 语义相反（1=全屏），故取 1-progress。
  static RRect surface(Size viewport, double progress) =>
      PlayerMotion.surface(collapsedSurface(viewport), viewport, 1 - progress);

  /// 松手是否提交返回：位移过半，或一次快速右甩且已有一定位移。
  static bool shouldCommit({
    required double progress,
    required double velocityDx,
  }) {
    if (progress >= 0.45) return true;
    return velocityDx >= 500 && progress >= 0.06;
  }
}
