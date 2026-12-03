import 'dart:math' as math;
import 'dart:ui' show ImageFilter, TileMode;

import 'package:flutter/material.dart';

/// 原生导航栏：恢复成 Material NavigationBar 的长方形底座（全宽、顶部两角
/// 圆角、贴底），取代此前的梯形。导航按钮保留已完成的「图标+文字都在圆内」
/// 大圆形按钮样式。质感与播放胶囊同款磨砂玻璃：背景实时模糊 + 半透明染色
/// + 高光渐变 + 发丝描边，与胶囊读起来是同一套材质。
///
/// 类名沿用 TrapezoidBottomNavigationBar / TrapezoidNavButton 以保持既有
/// 测试与调用点的稳定；视觉形态已不再是梯形。

/// 导航本体高度（不含系统底部安全区）。保留大圆形按钮的空间。
const double trapezoidNavHeight = 68;
const double trapezoidNavRadius = 26;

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
    final isDark = scheme.brightness == Brightness.dark;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    // 长方形底座：全宽、贴底、顶部两角圆角（Material NavigationBar 风格）。
    final topRadius = Radius.circular(trapezoidNavRadius);
    final border = BorderRadius.only(
      topLeft: topRadius,
      topRight: topRadius,
    );
    // 通透玻璃底色：与播放胶囊同一套 surface 染色。
    final base = scheme.surface.withValues(alpha: isDark ? 0.38 : 0.66);

    return SizedBox(
      width: double.infinity,
      height: height + bottomInset,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: border,
          boxShadow: [
            BoxShadow(
              color: scheme.shadow.withValues(alpha: isDark ? 0.34 : 0.16),
              blurRadius: 28,
              spreadRadius: -6,
              offset: const Offset(0, -8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: border,
          child: BackdropFilter(
            // mirror 让模糊在圆角边缘也连续，避免边缘出现没糊到的亮边。
            filter: ImageFilter.blur(
              sigmaX: 24,
              sigmaY: 24,
              tileMode: TileMode.mirror,
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: border,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    // 上沿受光高光。
                    Colors.white.withValues(alpha: isDark ? 0.16 : 0.46),
                    base,
                    // 下沿略微压暗，做出玻璃厚度。
                    Color.alphaBlend(
                      Colors.black.withValues(alpha: isDark ? 0.10 : 0.05),
                      base,
                    ),
                  ],
                  stops: const [0, 0.55, 1],
                ),
                // 顶部发丝描边：玻璃「边缘反光」。
                border: Border(
                  top: BorderSide(
                    color: Colors.white.withValues(
                      alpha: isDark ? 0.18 : 0.55,
                    ),
                    width: 1,
                  ),
                ),
              ),
              // 按钮留在安全区之上。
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
    );
  }
}
