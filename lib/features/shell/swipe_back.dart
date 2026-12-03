import 'package:flutter/material.dart';

/// 一次右滑返回已经「提交」——页面正在跟手右移飞走，此时路由自己的
/// 退场动画（container transform 收回 / fade-through）必须跳过，否则两套
/// 动画叠加会闪现。AppShell 在提交时置位、路由重建归位；router 的
/// SkippableExitTransition 读取它。
final ValueNotifier<bool> swipeBackCommitting = ValueNotifier<bool>(false);

/// 子页面「侧滑返回」的几何与判定，对齐 iOS 原生 UINavigationController
/// 交互式返回：页面整体跟随手指右移，左侧露出下层页面、被滑页面带圆角与
/// 投影，松手用与播放页退回胶囊相同的 AppMotion 弹簧收尾。刻意不做缩放
/// 与淡出——那样既不像原生，又会因 Opacity/Transform.scale 触发额外合成层
/// 而卡顿。
abstract final class SwipeBackMotion {
  /// 一次完整返回对应的手势行程（逻辑像素）。约为屏幕宽度的四分之一：
  /// 比之前的三分之一更短，手指小幅右划即可跟手。
  static const double travelRatio = 0.25;

  static double travel(double viewportWidth) => viewportWidth * travelRatio;

  /// 页面只做水平平移，不做缩放。
  static Offset translate(double progress, double viewportWidth) =>
      Offset(progress * viewportWidth * 0.92, 0);

  /// 被滑页面左缘的圆角，随进度轻微增大（iOS 侧滑的卡片感）。
  static double radius(double progress) => 4 + progress * 18;

  /// 松手是否提交返回：位移过半，或一次快速右甩且已有一定位移。
  static bool shouldCommit({
    required double progress,
    required double velocityDx,
  }) {
    if (progress >= 0.45) return true;
    return velocityDx >= 500 && progress >= 0.06;
  }
}
