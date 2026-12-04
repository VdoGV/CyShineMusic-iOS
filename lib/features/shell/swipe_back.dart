import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'player_transition.dart';

/// 一次右滑返回已经「提交」——页面正借路由退场动画缩小飞走，此时父页面
/// 已经在底下 mount。router 的页面过渡读取它来决定是否启用右滑退场。
final ValueNotifier<bool> swipeBackCommitting = ValueNotifier<bool>(false);

/// 松手提交瞬间的跟手进度（0..1）。路由退场动画从这个进度无缝衔接，
/// 避免页面从半缩小状态跳回全屏再重新缩小。
final ValueNotifier<double> swipeBackStartProgress = ValueNotifier<double>(0);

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

/// 右滑退场时使用的胶囊终点，与 [PlayerTransition.sourceSurface] 同一公式。
Rect swipeBackCapsule(Size viewport, double bottomInset) => Rect.fromLTWH(
      14,
      math.max(0, viewport.height - bottomInset - 64),
      math.max(0, viewport.width - 28),
      56,
    );

class SwipeBackSurfaceClipper extends CustomClipper<RRect> {
  const SwipeBackSurfaceClipper(this.surface);
  final RRect surface;
  @override
  RRect getClip(Size size) => surface;
  @override
  bool shouldReclip(SwipeBackSurfaceClipper oldClipper) =>
      surface != oldClipper.surface;
}

/// 路由 pop 退场时，把页面按右滑进度缩小成播放器胶囊飞走。
///
/// 关键在于此时 [navigateShellBack] 已经触发：父页面作为进入页在底下
/// mount，本页作为离开页缩小——和播放页退回胶囊完全相同的层级关系，
/// 因此缩小过程中露出的是真实父页面，不再有纯色空白的「延迟」。
///
/// 普通导航（返回箭头 / 系统返回 / 切 tab）不置位 [swipeBackCommitting]，
/// 这里直接返回 child，退场交给原本的 container transform / fade。
class SwipeBackExitTransition extends StatefulWidget {
  const SwipeBackExitTransition({
    super.key,
    required this.animation,
    required this.child,
    this.exitChild,
  });

  /// 路由退场动画：pop 时 1 → 0。
  final Animation<double> animation;
  /// 裸页面（不做任何转场），右滑提交时由本组件单独缩放它。
  final Widget child;
  /// 原本的进场/退场动画（container transform / fade 等）。普通导航时用它，
  /// 右滑提交时改播缩放，避免两套动画叠加。
  final Widget? exitChild;

  @override
  State<SwipeBackExitTransition> createState() =>
      _SwipeBackExitTransitionState();
}

class _SwipeBackExitTransitionState extends State<SwipeBackExitTransition> {
  @override
  void initState() {
    super.initState();
    widget.animation.addStatusListener(_handleStatus);
  }

  @override
  void didUpdateWidget(covariant SwipeBackExitTransition oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animation != widget.animation) {
      oldWidget.animation.removeStatusListener(_handleStatus);
      widget.animation.addStatusListener(_handleStatus);
    }
  }

  @override
  void dispose() {
    widget.animation.removeStatusListener(_handleStatus);
    super.dispose();
  }

  void _handleStatus(AnimationStatus status) {
    // 只有离开页退场结束（dismissed）才清提交标记。绝不能在 completed
    // （进入页进场结束）时清——那会打断仍在退场的当前页缩放。
    if (status == AnimationStatus.dismissed && swipeBackCommitting.value) {
      swipeBackCommitting.value = false;
      swipeBackStartProgress.value = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.animation,
      child: widget.child,
      builder: (context, child) {
        if (!swipeBackCommitting.value) {
          return widget.exitChild ?? child!;
        }
        final start = swipeBackStartProgress.value;
        // 退场进度 0 → 1；从松手进度 start 衔接到完全缩成胶囊。
        final t = (1 - widget.animation.value).clamp(0.0, 1.0);
        final progress = start + (1 - start) * t;
        final viewport = MediaQuery.sizeOf(context);
        final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
        final surface = SwipeBackMotion.surface(
          capsule: swipeBackCapsule(viewport, bottomInset),
          viewport: viewport,
          progress: progress,
        );
        final rect = surface.outerRect;
        return ClipRRect(
          clipper: SwipeBackSurfaceClipper(surface),
          child: Transform.translate(
            offset: rect.topLeft,
            child: Transform.scale(
              scaleX: rect.width / viewport.width,
              scaleY: rect.height / viewport.height,
              alignment: Alignment.topLeft,
              child: child,
            ),
          ),
        );
      },
    );
  }
}
