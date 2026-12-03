import 'dart:math' as math;
import 'dart:ui' show ImageFilter, TileMode;

import 'package:flutter/material.dart';

import 'toolbar_metrics.dart';

/// 原生导航栏（自绘）：一整块上窄下宽的圆角梯形，真正取代 Material
/// NavigationBar。梯形上边宽度与迷你播放胶囊一致，两者左右端点平齐；下边
/// 铺平到屏幕最底部、与底边重合。质感与播放胶囊同款「磨砂玻璃」：背景实时
/// 模糊 + 半透明染色 + 高光渐变，且只有一张连续表面、没有描边分界线。

/// 梯形本体的高度（不含系统底部安全区）。放大以容纳「图标+文字都在圆内」的
/// 大圆形按钮。
const double trapezoidNavHeight = 68;
const double trapezoidNavRadius = 26;

/// 每个角圆滑过渡的梯形路径。顶点按顺时针给出，逐角用二次贝塞尔连接相邻
/// 两条边上的切点，得到连续圆角的梯形（上边窄、下边宽）。
Path roundedTrapezoidPath({
  required double topWidth,
  required double bottomWidth,
  required double height,
  required double radius,
  double bottomRadius = 0,
}) {
  final top = math.min(topWidth, bottomWidth);
  final cx = bottomWidth / 2;
  final topLeft = cx - top / 2;
  final topRight = cx + top / 2;
  final vertices = <Offset>[
    Offset(topLeft, 0),
    Offset(topRight, 0),
    Offset(bottomWidth, height),
    Offset(0, height),
  ];
  // 上边两角保留圆角；下边两角铺平，让梯形真正接入屏幕底边。
  final cornerRadii = <double>[radius, radius, bottomRadius, bottomRadius];
  final n = vertices.length;
  final enter = <Offset>[];
  final exit = <Offset>[];
  for (var i = 0; i < n; i++) {
    final v = vertices[i];
    final prev = vertices[(i - 1 + n) % n];
    final next = vertices[(i + 1) % n];
    final inVec = prev - v;
    final outVec = next - v;
    final inLen = inVec.distance;
    final outLen = outVec.distance;
    final inUnit = inLen == 0 ? Offset.zero : inVec / inLen;
    final outUnit = outLen == 0 ? Offset.zero : outVec / outLen;
    final t = math.min(cornerRadii[i], math.min(inLen, outLen) / 2);
    enter.add(v + inUnit * t);
    exit.add(v + outUnit * t);
  }
  final path = Path()..moveTo(exit[0].dx, exit[0].dy);
  for (var i = 1; i < n; i++) {
    path
      ..lineTo(enter[i].dx, enter[i].dy)
      ..quadraticBezierTo(
        vertices[i].dx,
        vertices[i].dy,
        exit[i].dx,
        exit[i].dy,
      );
  }
  path
    ..lineTo(enter[0].dx, enter[0].dy)
    ..quadraticBezierTo(
      vertices[0].dx,
      vertices[0].dy,
      exit[0].dx,
      exit[0].dy,
    )
    ..close();
  return path;
}

class _TrapezoidClipper extends CustomClipper<Path> {
  const _TrapezoidClipper({required this.topWidth, required this.radius});

  final double topWidth;
  final double radius;

  @override
  Path getClip(Size size) => roundedTrapezoidPath(
    topWidth: topWidth,
    bottomWidth: size.width,
    height: size.height,
    radius: radius,
  );

  @override
  bool shouldReclip(covariant _TrapezoidClipper old) =>
      old.topWidth != topWidth || old.radius != radius;
}

/// 梯形阴影单独一层：画在裁剪之外，只跟随梯形轮廓，圆角之外不留矩形痕迹。
class _TrapezoidShadowPainter extends CustomPainter {
  const _TrapezoidShadowPainter({
    required this.scheme,
    required this.topWidth,
    required this.radius,
  });

  final ColorScheme scheme;
  final double topWidth;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final path = roundedTrapezoidPath(
      topWidth: topWidth,
      bottomWidth: size.width,
      height: size.height,
      radius: radius,
    );
    final isDark = scheme.brightness == Brightness.dark;
    canvas.drawShadow(
      path,
      scheme.shadow.withValues(alpha: isDark ? 0.42 : 0.22),
      18,
      true,
    );
  }

  @override
  bool shouldRepaint(covariant _TrapezoidShadowPainter old) =>
      old.scheme != scheme || old.topWidth != topWidth || old.radius != radius;
}

/// 一整张连续的磨砂玻璃表面：半透明染色 + 高光渐变。背景模糊由外层
/// BackdropFilter 负责；这里只铺一层带厚度的玻璃材质。刻意「不画描边」——
/// 描边会沿上沿形成一条把控件割成两层的分界线，与「一体」的诉求相悖。
/// 染色刻意保持通透，让下方的模糊内容透上来，质感与播放胶囊一致。
class _TrapezoidSurfacePainter extends CustomPainter {
  const _TrapezoidSurfacePainter({
    required this.scheme,
    required this.topWidth,
    required this.radius,
  });

  final ColorScheme scheme;
  final double topWidth;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final path = roundedTrapezoidPath(
      topWidth: topWidth,
      bottomWidth: size.width,
      height: size.height,
      radius: radius,
    );
    final isDark = scheme.brightness == Brightness.dark;
    // 通透的玻璃底色：与播放胶囊同一套 surface 染色，但更薄以透出模糊背景。
    final base = scheme.surface.withValues(alpha: isDark ? 0.34 : 0.58);
    canvas.drawPath(
      path,
      Paint()..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          // 上沿受光高光。
          Colors.white.withValues(alpha: isDark ? 0.16 : 0.42),
          base,
          // 下沿略微压暗，做出玻璃厚度。
          Color.alphaBlend(
            Colors.black.withValues(alpha: isDark ? 0.10 : 0.05),
            base,
          ),
        ],
        stops: const [0, 0.55, 1],
      ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(covariant _TrapezoidSurfacePainter old) =>
      old.scheme != scheme || old.topWidth != topWidth || old.radius != radius;
}

/// 大圆形导航按钮：图标与文字都包含在同一个圆内。选中态整圆填充主题色，
/// 未选中态圆透明。尺寸随可用空间与文本缩放自适应，保证大字体下不溢出。
class TrapezoidNavButton extends StatelessWidget {
  const TrapezoidNavButton({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkResponse(
        onTap: onTap,
        containedInkWell: true,
        highlightShape: BoxShape.circle,
        child: LayoutBuilder(
          builder: (context, constraints) {
            // 圆同时受槽位宽度与导航高度约束，留出一点呼吸空间。
            final circle = math
                .min(constraints.maxWidth - 6, constraints.maxHeight - 4)
                .clamp(30.0, 56.0)
                .toDouble();
            final iconSize = (circle * 0.34).clamp(14.0, 21.0).toDouble();
            // 文字字号跟随系统文本缩放，但以圆尺寸为上限，避免撑破圆。
            final labelSize = (circle * 0.19).clamp(8.0, 11.0).toDouble();
            return Center(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                width: circle,
                height: circle,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? scheme.primary : Colors.transparent,
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: SizedBox(
                    width: circle,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          icon,
                          size: iconSize,
                          color: selected
                              ? scheme.onPrimary
                              : scheme.onSurfaceVariant,
                        ),
                        SizedBox(height: circle * 0.03),
                        Text(
                          label,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: labelSize,
                            height: 1.0,
                            color: selected
                                ? scheme.onPrimary
                                : scheme.onSurfaceVariant,
                            fontWeight: selected
                                ? FontWeight.w700
                                : FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class TrapezoidBottomNavigationBar extends StatelessWidget {
  const TrapezoidBottomNavigationBar({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
    this.height = trapezoidNavHeight,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final double height;

  static const List<String> _labels = ['发现', '歌曲', '设置'];
  static const List<IconData> _icons = [
    Icons.explore_rounded,
    Icons.library_music_rounded,
    Icons.settings_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    // 上边与迷你播放胶囊同宽，两者左右端点对齐。胶囊宽度公式与
    // NativeBottomNavigation 中的 FloatingPlayerBar 保持一致。
    final viewport = MediaQuery.sizeOf(context);
    final capsuleWidth = math.min(
      viewport.width - 28,
      toolbarMaxActionWidthFor(viewport) * toolbarActionCount + 10,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final bottomWidth = constraints.maxWidth;
        final topWidth = math.min(capsuleWidth, bottomWidth);
        // 梯形一直铺到屏幕最底部（含底部安全区），下底边与屏幕底重合，
        // 不再悬浮在安全区上方露出一条背景带。按钮仍留在安全区之上。
        // 质感与播放胶囊同款磨砂玻璃：先画一层跟随梯形轮廓的柔和阴影，
        // 再在梯形裁剪内做背景实时模糊，最后铺一层半透明玻璃染色。
        return SizedBox(
          width: double.infinity,
          height: height + bottomInset,
          child: RepaintBoundary(
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _TrapezoidShadowPainter(
                      scheme: scheme,
                      topWidth: topWidth,
                      radius: trapezoidNavRadius,
                    ),
                  ),
                ),
                Positioned.fill(
                  child: ClipPath(
                    clipper: _TrapezoidClipper(
                      topWidth: topWidth,
                      radius: trapezoidNavRadius,
                    ),
                    child: BackdropFilter(
                      // mirror 让模糊在梯形斜边也连续，避免边缘出现没糊到的亮边。
                      filter: ImageFilter.blur(
                        sigmaX: 24,
                        sigmaY: 24,
                        tileMode: TileMode.mirror,
                      ),
                      child: CustomPaint(
                        painter: _TrapezoidSurfacePainter(
                          scheme: scheme,
                          topWidth: topWidth,
                          radius: trapezoidNavRadius,
                        ),
                        child: Align(
                          alignment: Alignment.topCenter,
                          heightFactor: 1,
                          child: SizedBox(
                            width: double.infinity,
                            height: height,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                for (var i = 0; i < _labels.length; i++)
                                  Expanded(
                                    child: TrapezoidNavButton(
                                      icon: _icons[i],
                                      label: _labels[i],
                                      selected: selectedIndex == i,
                                      onTap: () => onDestinationSelected(i),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
