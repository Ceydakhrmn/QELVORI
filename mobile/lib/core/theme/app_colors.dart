import 'package:flutter/material.dart';

/// QELVORI's color tokens (docs/DESIGN_SYSTEM.md §1). Widgets read them with `context.colors`
/// instead of writing color values themselves.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.primary,
    required this.primaryHover,
    required this.primaryPressed,
    required this.primaryDark,
    required this.onPrimary,
    required this.primaryLight,
    required this.onPrimaryLight,
    required this.secondary,
    required this.lavender,
    required this.background,
    required this.surface,
    required this.surfaceMuted,
    required this.border,
    required this.divider,
    required this.textPrimary,
    required this.textSecondary,
    required this.textDisabled,
    required this.disabledSurface,
    required this.success,
    required this.warning,
    required this.error,
    required this.errorLight,
    required this.favorite,
    required this.snackbar,
    required this.aiGradient,
  });

  static const light = AppColors(
    primary: Color(0xFF512DA8),
    primaryHover: Color(0xFF5E35B1),
    primaryPressed: Color(0xFF4527A0),
    primaryDark: Color(0xFF32146F),
    onPrimary: Color(0xFFFFFFFF),
    primaryLight: Color(0xFFEDE7F6),
    onPrimaryLight: Color(0xFF32146F),
    secondary: Color(0xFF9575CD),
    lavender: Color(0xFFD8C8F3),
    background: Color(0xFFFAF8FF),
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFF3EFFA),
    border: Color(0xFFE8E1F1),
    divider: Color(0xFFEFEAF6),
    textPrimary: Color(0xFF21163B),
    textSecondary: Color(0xFF756B88),
    textDisabled: Color(0xFFB3ABC2),
    disabledSurface: Color(0xFFECE8F2),
    success: Color(0xFF23865B),
    warning: Color(0xFFB7791F),
    error: Color(0xFFC43D55),
    errorLight: Color(0xFFFBE9EC),
    favorite: Color(0xFFF5B301),
    snackbar: Color(0xFF21163B),
    aiGradient: [Color(0xFF6A45C8), Color(0xFF32146F)],
  );

  static const dark = AppColors(
    primary: Color(0xFFB39DDB),
    primaryHover: Color(0xFFC5B3E6),
    primaryPressed: Color(0xFF9F86D0),
    primaryDark: Color(0xFFEDE7F6),
    onPrimary: Color(0xFF21163B),
    primaryLight: Color(0xFF3B2A6B),
    onPrimaryLight: Color(0xFFEDE7F6),
    secondary: Color(0xFF9575CD),
    lavender: Color(0xFF4A3A78),
    background: Color(0xFF14101F),
    surface: Color(0xFF1E1830),
    surfaceMuted: Color(0xFF272040),
    border: Color(0xFF3A3152),
    divider: Color(0xFF2E2645),
    textPrimary: Color(0xFFF1ECFA),
    textSecondary: Color(0xFFB5ABC8),
    textDisabled: Color(0xFF6E6585),
    disabledSurface: Color(0xFF2A2340),
    success: Color(0xFF5CC497),
    warning: Color(0xFFE5B05C),
    error: Color(0xFFF08A9C),
    errorLight: Color(0xFF4A1E2A),
    favorite: Color(0xFFF5B301),
    snackbar: Color(0xFF2A2340),
    aiGradient: [Color(0xFF4527A0), Color(0xFF1F0B4A)],
  );

  /// Used for a folder that has no color of its own.
  static const folderColors = [
    Color(0xFF512DA8),
    Color(0xFF3B82F6),
    Color(0xFFEC6A8C),
    Color(0xFF9575CD),
    Color(0xFF14B8A6),
    Color(0xFFF59E0B),
  ];

  final Color primary;
  final Color primaryHover;
  final Color primaryPressed;
  final Color primaryDark;
  final Color onPrimary;
  final Color primaryLight;
  final Color onPrimaryLight;
  final Color secondary;
  final Color lavender;
  final Color background;
  final Color surface;
  final Color surfaceMuted;
  final Color border;
  final Color divider;
  final Color textPrimary;
  final Color textSecondary;
  final Color textDisabled;
  final Color disabledSurface;
  final Color success;
  final Color warning;
  final Color error;
  final Color errorLight;
  final Color favorite;
  final Color snackbar;
  final List<Color> aiGradient;

  /// The folder's own color (`#RRGGBB`), or one picked steadily from [folderColors] by its id.
  static Color folderColor(String id, String? hex) {
    if (hex != null && hex.length == 7 && hex.startsWith('#')) {
      final value = int.tryParse(hex.substring(1), radix: 16);
      if (value != null) {
        return Color(0xFF000000 | value);
      }
    }
    return folderColors[id.hashCode.abs() % folderColors.length];
  }

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(AppColors? other, double t) => t < 0.5 || other == null ? this : other;
}

extension AppColorsContext on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
}
