import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'toolbar_metrics.dart';

/// 原生导航栏（自绘）：上窄下宽的圆角梯形底座 + 三个圆形图标按钮。
/// 上边宽度与迷你播放胶囊一致，两者左右端点平齐；下边向两侧展开到屏幕
/// 内容区宽度，形成一个稳定的「托盘」底座。

/// 梯形本体的高度（不含系统底部安全区）。比原 Material NavigationBar 的
/// 64 略矮，配合更小的底部留白，把整块控件往下压。
const double trapezoidNavHeight = 60;
const double trapezoidNavRadius = 24;

/// 每个角圆滑过渡的梯形路径。顶点按顺时针给出，逐角用二次贝塞尔连接相邻
/// 两条边上的切点，得到连续圆角的梯形（上边窄、下边宽）。
Path roundedTrapezoidPath({
  required double topWidth,
  required double bottomWidth,
  required double height,
  required double radius,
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
    final t = math.min(radius, math.min(inLen, outLen) / 2);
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
    final base = Color.alphaBlend(
      scheme.primary.withValues(alpha: isDark ? 0.06 : 0.04),
      scheme.surfaceContainerHigh.withValues(alpha: isDark ? 0.94 : 0.92),
    );
    canvas.drawShadow(
      path,
      scheme.shadow.withValues(alpha: isDark ? 0.5 : 0.28),
      14,
      true,
    );
    canvas.drawPath(
      path,
      Paint()..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withValues(alpha: isDark ? 0.16 : 0.6),
          base,
          Color.alphaBlend(
            Colors.black.withValues(alpha: isDark ? 0.12 : 0.05),
            base,
          ),
        ],
        stops: const [0, 0.52, 1],
      ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = Colors.white.withValues(alpha: isDark ? 0.2 : 0.6),
    );
  }

  @override
  bool shouldRepaint(covariant _TrapezoidSurfacePainter old) =>
      old.scheme != scheme || old.topWidth != topWidth || old.radius != radius;
}

/// 单个圆形导航按钮：选中态填充主题色圆形，未选中态透明，标签在下方。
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
    final scaler = MediaQuery.textScalerOf(context);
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
            // 标签随文本缩放变高时，动态压缩圆形按钮，保证大字体下也不溢出。
            final labelHeight = scaler.scale(10.5) * 1.1;
            final circle = (constraints.maxHeight - labelHeight - 2)
                .clamp(24.0, 44.0)
                .toDouble();
            final iconSize = (circle * 0.55).clamp(16.0, 24.0).toDouble();
            return Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  width: circle,
                  height: circle,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected
                        ? scheme.primaryContainer
                        : Colors.transparent,
                  ),
                  child: Icon(
                    icon,
                    size: iconSize,
                    color: selected
                        ? scheme.onPrimaryContainer
                        : scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 10.5,
                    height: 1.1,
                    color: selected ? scheme.primary : scheme.onSurfaceVariant,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ],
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
        final topWidth = math.min(
          capsuleWidth,
          bottomWidth,
        );
        return SizedBox(
          width: double.infinity,
          height: height + bottomInset,
          child: Stack(
            alignment: Alignment.topCenter,
            children: [
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: height,
                child: RepaintBoundary(
                  child: ClipPath(
                    clipper: _TrapezoidClipper(
                      topWidth: topWidth,
                      radius: trapezoidNavRadius,
                    ),
                    child: CustomPaint(
                      painter: _TrapezoidSurfacePainter(
                        scheme: scheme,
                        topWidth: topWidth,
                        radius: trapezoidNavRadius,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (var i = 0; i < _labels.length; i++)
                            SizedBox(
                              width: topWidth / _labels.length,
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
            ],
          ),
        );
      },
    );
  }
}
