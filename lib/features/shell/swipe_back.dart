import 'package:flutter/material.dart';

/// 一次右滑返回已经「提交」——页面正在跟手右移缩小飞走，此时路由自己的
/// 退场动画（container transform 收回 / fade-through）必须跳过，否则两套
/// 动画叠加会闪现。AppShell 在提交时置位、路由重建归位；router 的
/// SkippableExitTransition 读取它。
final ValueNotifier<bool> swipeBackCommitting = ValueNotifier<bool>(false);

/// 子页面「卡片缩放回退」的几何与判定，复刻参考录屏里 iOS 交互式返回的
/// 观感：页面跟随手指右移，同时缩小成一张带圆角的卡片，四周露出下层页面；
/// 手指停顿则页面悬停，松手用与播放页退回胶囊相同的 AppMotion 弹簧收尾。
///
/// 刻意不用 Opacity 淡出——半透明会触发额外的离屏合成层，是之前卡顿的主因。
/// 卡片的「露出下层」完全靠缩放 + 位移 + 圆角裁剪实现，不叠加透明层。
abstract final class SwipeBackMotion {
  /// 一次完整返回对应的手势行程（逻辑像素）。约为屏幕宽度的四分之一：
  /// 手指小幅右划即可跟手。
  static const double travelRatio = 0.25;

  static double travel(double viewportWidth) => viewportWidth * travelRatio;

  /// 卡片右移的水平距离。到达 progress=1 时右移约 62% 屏宽，配合缩放让
  /// 卡片滑出屏幕右侧。
  static double translateX(double progress, double viewportWidth) =>
      progress * viewportWidth * 0.62;

  /// 卡片同时略微下移，复刻录屏里卡片向下方沉入、四周露出下层的观感。
  static double translateY(double progress, double viewportHeight) =>
      progress * viewportHeight * 0.035;

  /// 卡片缩放：从 1 缩到 0.78。缩小的卡片四周自然露出下方的父页面。
  static double scale(double progress) => 1 - progress * 0.22;

  /// 卡片圆角：从 0 增大到 30，四角圆滑（与参考录屏的圆角卡片一致）。
  static double radius(double progress) => progress * 30;

  /// 松手是否提交返回：位移过半，或一次快速右甩且已有一定位移。
  static bool shouldCommit({
    required double progress,
    required double velocityDx,
  }) {
    if (progress >= 0.45) return true;
    return velocityDx >= 500 && progress >= 0.06;
  }
}
