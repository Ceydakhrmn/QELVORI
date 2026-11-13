import 'package:flutter/material.dart';

/// QELVORI's color tokens (docs/DESIGN_SYSTEM.md §1). Widgets read them with `context.colors`
/// instead of writing color values themselves.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.primary,
    required this.primaryHover,
    required this.primaryPressed,
    required this.primaryText,
    required this.primaryDark,
    required this.onPrimary,
    required this.primaryLight,
    required this.onPrimaryLight,
    required this.secondary,
    required this.accentSoft,
    required this.inverseSurface,
    required this.onInverseSurface,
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
    primary: Color(0xFFF26430),
    primaryHover: Color(0xFFE85A26),
    primaryPressed: Color(0xFFD9501E),
    primaryText: Color(0xFFB8431A),
    primaryDark: Color(0xFF8F3412),
    onPrimary: Color(0xFFFFFFFF),
    primaryLight: Color(0xFFFCE6DB),
    onPrimaryLight: Color(0xFF8F3412),
    secondary: Color(0xFFF79C6E),
    accentSoft: Color(0xFFFCE6DB),
    inverseSurface: Color(0xFF1C1C1E),
    onInverseSurface: Color(0xFFFFFFFF),
    background: Color(0xFFF7F7F7),
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFF1F1F2),
    border: Color(0xFFE7E7EA),
    divider: Color(0xFFEFEFF1),
    textPrimary: Color(0xFF18181B),
    textSecondary: Color(0xFF71717A),
    textDisabled: Color(0xFFA1A1AA),
    disabledSurface: Color(0xFFEDEDEF),
    success: Color(0xFF23865B),
    warning: Color(0xFFB7791F),
    error: Color(0xFFC43D55),
    errorLight: Color(0xFFFBE9EC),
    favorite: Color(0xFFF5B301),
    snackbar: Color(0xFF1C1C1E),
    aiGradient: [Color(0xFFF26430), Color(0xFFD9501E)],
  );

  static const dark = AppColors(
    primary: Color(0xFFFF703D),
    primaryHover: Color(0xFFFF8457),
    primaryPressed: Color(0xFFF05F2C),
    primaryText: Color(0xFFFF703D),
    primaryDark: Color(0xFFFFD3C2),
    onPrimary: Color(0xFF121214),
    primaryLight: Color(0xFF2E1D17),
    onPrimaryLight: Color(0xFFFFD3C2),
    secondary: Color(0xFFFF9A73),
    accentSoft: Color(0xFF2E1D17),
    inverseSurface: Color(0xFFF7F7F7),
    onInverseSurface: Color(0xFF18181B),
    background: Color(0xFF121214),
    surface: Color(0xFF1E1E22),
    surfaceMuted: Color(0xFF26262B),
    border: Color(0xFF2F2F35),
    divider: Color(0xFF26262B),
    textPrimary: Color(0xFFF4F4F5),
    textSecondary: Color(0xFFA1A1AA),
    textDisabled: Color(0xFF5E5E66),
    disabledSurface: Color(0xFF27272A),
    success: Color(0xFF5CC497),
    warning: Color(0xFFE5B05C),
    error: Color(0xFFF08A9C),
    errorLight: Color(0xFF4A1E2A),
    favorite: Color(0xFFF5B301),
    snackbar: Color(0xFF27272A),
    aiGradient: [Color(0xFFFF703D), Color(0xFFF05F2C)],
  );

  /// Used for a folder that has no color of its own.
  static const folderColors = [
    Color(0xFFF26430),
    Color(0xFF3B82F6),
    Color(0xFFEC6A8C),
    Color(0xFFF59E0B),
    Color(0xFF14B8A6),
    Color(0xFFA16207),
  ];

  final Color primary;
  final Color primaryHover;
  final Color primaryPressed;

  /// Orange for text and small icons on light backgrounds, where [primary] would be too light to read.
  final Color primaryText;
  final Color primaryDark;
  final Color onPrimary;
  final Color primaryLight;
  final Color onPrimaryLight;
  final Color secondary;
  final Color accentSoft;

  /// High-contrast cards and buttons: anthracite in the light theme, off-white in the dark one.
  final Color inverseSurface;
  final Color onInverseSurface;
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
