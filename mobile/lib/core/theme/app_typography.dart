import 'package:flutter/material.dart';

/// Type scale (docs/DESIGN_SYSTEM.md §2), in Plus Jakarta Sans.
abstract final class AppTypography {
  static const fontFamily = 'PlusJakartaSans';

  static TextStyle _style(double size, double height, FontWeight weight, Color color) => TextStyle(
    fontFamily: fontFamily,
    fontSize: size,
    height: height / size,
    fontWeight: weight,
    color: color,
    letterSpacing: 0,
  );

  static TextTheme textTheme({required Color primary, required Color secondary}) => TextTheme(
    displaySmall: _style(32, 40, FontWeight.w800, primary),
    headlineMedium: _style(28, 36, FontWeight.w800, primary),
    headlineSmall: _style(24, 32, FontWeight.w800, primary),
    titleLarge: _style(20, 28, FontWeight.w700, primary),
    titleMedium: _style(16, 24, FontWeight.w600, primary),
    titleSmall: _style(15, 22, FontWeight.w600, primary),
    bodyLarge: _style(16, 26, FontWeight.w400, primary),
    bodyMedium: _style(14, 20, FontWeight.w400, primary),
    bodySmall: _style(13, 18, FontWeight.w400, secondary),
    labelLarge: _style(16, 20, FontWeight.w700, primary),
    labelMedium: _style(13, 16, FontWeight.w600, primary),
    labelSmall: _style(12, 16, FontWeight.w500, secondary),
  );

  /// Bottom bar labels.
  static TextStyle navLabel(Color color, {required bool selected}) =>
      _style(11, 14, selected ? FontWeight.w600 : FontWeight.w500, color);
}
