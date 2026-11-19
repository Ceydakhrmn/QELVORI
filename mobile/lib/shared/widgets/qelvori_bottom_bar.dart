import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';

/// One tab of [QelvoriBottomBar].
class QelvoriNavItem {
  const QelvoriNavItem({required this.icon, required this.selectedIcon, required this.label});

  /// Outlined icon for the idle state.
  final IconData icon;

  /// Filled icon for the selected state.
  final IconData selectedIcon;
  final String label;
}

/// A bottom bar with a gently domed top edge, four tabs and a raised round button in the middle.
///
/// ```dart
/// QelvoriBottomBar(
///   items: const [
///     QelvoriNavItem(icon: Icons.home_outlined, selectedIcon: Icons.home_rounded, label: 'Home'),
///     QelvoriNavItem(icon: Icons.folder_open_outlined, selectedIcon: Icons.folder_rounded, label: 'Knowledge'),
///     QelvoriNavItem(icon: Icons.star_outline_rounded, selectedIcon: Icons.star_rounded, label: 'Favorites'),
///     QelvoriNavItem(icon: Icons.person_outline_rounded, selectedIcon: Icons.person_rounded, label: 'Profile'),
///   ],
///   currentIndex: index,
///   onTap: (i) => setState(() => index = i),
///   centerIcon: Icons.add_rounded,
///   centerTooltip: 'New note',
///   onCenterTap: createNote,
/// )
/// ```
///
/// The items are split evenly around the centre button, so an even number works best.
class QelvoriBottomBar extends StatelessWidget {
  const QelvoriBottomBar({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
    required this.centerIcon,
    required this.onCenterTap,
    this.centerTooltip,
    this.height = 76,
    this.domeHeight = 18,
    this.centerSize = 60,
    this.ringWidth = 7,
    this.lift = 18,
  });

  final List<QelvoriNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;
  final IconData centerIcon;
  final VoidCallback onCenterTap;
  final String? centerTooltip;

  /// Height of the bar below the dome, without the device's bottom inset.
  final double height;

  /// How far the middle of the top edge rises above its ends.
  final double domeHeight;

  /// Diameter of the dark centre button.
  final double centerSize;

  /// Width of the light ring around the centre button.
  final double ringWidth;

  /// How far the centre button rises above the top of the dome.
  final double lift;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final light = Theme.of(context).brightness == Brightness.light;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final ring = centerSize + ringWidth * 2;
    final half = (items.length / 2).ceil();

    Widget tab(int index) {
      final item = items[index];
      final selected = index == currentIndex;
      final color = selected ? colors.primaryText : colors.textSecondary;
      return Expanded(
        child: Semantics(
          button: true,
          selected: selected,
          label: item.label,
          excludeSemantics: true,
          child: InkResponse(
            onTap: () => onTap(index),
            radius: 32,
            // scales down instead of overflowing with large system font sizes
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // the selected tab's icon grows; the one left behind shrinks back
                  AnimatedScale(
                    scale: selected ? 1.45 : 1,
                    duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 250),
                    curve: Curves.easeOutBack,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 150),
                      child: Icon(
                        selected ? item.selectedIcon : item.icon,
                        key: ValueKey(selected),
                        size: 26,
                        color: selected ? colors.primary : color,
                      ),
                    ),
                  ),
                  const SizedBox(height: 9),
                  Text(item.label, style: AppTypography.navLabel(color, selected: selected).copyWith(fontSize: 12)),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return SizedBox(
      height: domeHeight + height + bottomInset,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          // the white bar with its domed top edge and a soft shadow above it
          Positioned.fill(
            child: CustomPaint(
              painter: _DomePainter(
                color: colors.surface,
                border: light ? null : colors.border,
                shadow: light ? const Color(0x2618181B) : null,
                domeHeight: domeHeight,
              ),
            ),
          ),
          // the tabs, leaving room in the middle for the raised button
          Positioned(
            left: 0,
            right: 0,
            top: domeHeight,
            height: height,
            child: Row(
              children: [
                for (var i = 0; i < half; i++) tab(i),
                SizedBox(width: ring + 8),
                for (var i = half; i < items.length; i++) tab(i),
              ],
            ),
          ),
          // the raised centre button inside a light ring
          Positioned(
            top: -lift,
            child: Container(
              width: ring,
              height: ring,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: colors.surface,
                border: Border.all(color: colors.border),
                boxShadow: light
                    ? const [BoxShadow(color: Color(0x2218181B), blurRadius: 16, offset: Offset(0, 6))]
                    : null,
              ),
              padding: EdgeInsets.all(ringWidth),
              child: Tooltip(
                message: centerTooltip ?? '',
                excludeFromSemantics: centerTooltip == null,
                child: Material(
                  color: colors.inverseSurface,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: onCenterTap,
                    child: Center(child: Icon(centerIcon, size: 30, color: colors.primary)),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Paints a rectangle whose top edge bulges upwards in a smooth curve.
class _DomePainter extends CustomPainter {
  const _DomePainter({required this.color, required this.domeHeight, this.border, this.shadow});

  final Color color;
  final double domeHeight;
  final Color? border;
  final Color? shadow;

  Path _path(Size size) => Path()
    ..moveTo(0, domeHeight)
    ..quadraticBezierTo(size.width / 2, -domeHeight, size.width, domeHeight)
    ..lineTo(size.width, size.height)
    ..lineTo(0, size.height)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    final path = _path(size);
    if (shadow != null) {
      canvas.drawShadow(path, shadow!, 10, false);
    }
    canvas.drawPath(path, Paint()..color = color);
    if (border != null) {
      canvas.drawPath(
        Path()
          ..moveTo(0, domeHeight)
          ..quadraticBezierTo(size.width / 2, -domeHeight, size.width, domeHeight),
        Paint()
          ..color = border!
          ..style = PaintingStyle.stroke,
      );
    }
  }

  @override
  bool shouldRepaint(_DomePainter old) =>
      old.color != color || old.domeHeight != domeHeight || old.border != border || old.shadow != shadow;
}
