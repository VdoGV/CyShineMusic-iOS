import 'package:flutter/material.dart';

/// 一次右滑返回已经「提交」——页面正在以卡片缩放动画飞走，此时路由自己的
/// 退场动画（container transform 收回 / fade-through）必须跳过，否则两套
/// 动画叠加会闪现。AppShell 在提交时置位、路由重建归位；router 的
/// SkippableExitTransition 读取它。
final ValueNotifier<bool> swipeBackCommitting = ValueNotifier<bool>(false);

/// 子页面「卡片缩放回退」的几何与判定：跟随手指右移、缩小、圆角化并轻微
/// 淡出。节奏与播放页退回胶囊共用 AppMotion 弹簧（见 AppShell 的
/// PlayerSpringSimulation 驱动），两者读起来是同一套视觉语言。
abstract final class SwipeBackMotion {
  /// 一次完整返回对应的手势行程占屏宽的比例（约三分之一）。
  static const double travelRatio = 0.32;

  /// 一次完整返回对应的手势行程（逻辑像素）。
  static double travel(double viewportWidth) => viewportWidth * travelRatio;

  static Offset translate(double progress, double viewportWidth) =>
      Offset(progress * viewportWidth * 0.24, 0);

  static double scale(double progress) => 1 - progress * 0.12;

  static double radius(double progress) => progress * 22;

  static double opacity(double progress) => 1 - progress * 0.85;

  /// 松手是否提交返回：位移过半，或一次快速右甩且已有一定位移。
  static bool shouldCommit({
    required double progress,
    required double velocityDx,
  }) {
    if (progress >= 0.5) return true;
    return velocityDx >= 650 && progress >= 0.08;
  }
}
