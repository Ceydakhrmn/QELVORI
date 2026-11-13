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
    required this.accentSoft,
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
    primary: Color(0xFFC2410C),
    primaryHover: Color(0xFFB23C0B),
    primaryPressed: Color(0xFF9A3412),
    primaryDark: Color(0xFF7C2D12),
    onPrimary: Color(0xFFFFFFFF),
    primaryLight: Color(0xFFFFEDD5),
    onPrimaryLight: Color(0xFF7C2D12),
    secondary: Color(0xFFFB923C),
    accentSoft: Color(0xFFFED7AA),
    background: Color(0xFFFFF9F5),
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFFFF3EA),
    border: Color(0xFFF5E1D3),
    divider: Color(0xFFFAEBDD),
    textPrimary: Color(0xFF2A1A12),
    textSecondary: Color(0xFF7A6558),
    textDisabled: Color(0xFFC4B3A8),
    disabledSurface: Color(0xFFF3E9E2),
    success: Color(0xFF23865B),
    warning: Color(0xFFB7791F),
    error: Color(0xFFC43D55),
    errorLight: Color(0xFFFBE9EC),
    favorite: Color(0xFFF5B301),
    snackbar: Color(0xFF2A1A12),
    aiGradient: [Color(0xFFC2410C), Color(0xFF7C2D12)],
  );

  static const dark = AppColors(
    primary: Color(0xFFFDBA74),
    primaryHover: Color(0xFFFED7AA),
    primaryPressed: Color(0xFFFB923C),
    primaryDark: Color(0xFFFFEDD5),
    onPrimary: Color(0xFF2A1A12),
    primaryLight: Color(0xFF5A2A10),
    onPrimaryLight: Color(0xFFFFEDD5),
    secondary: Color(0xFFFB923C),
    accentSoft: Color(0xFF6B3A1E),
    background: Color(0xFF17110D),
    surface: Color(0xFF221913),
    surfaceMuted: Color(0xFF2D2119),
    border: Color(0xFF46352A),
    divider: Color(0xFF33271F),
    textPrimary: Color(0xFFFBF1EA),
    textSecondary: Color(0xFFC9B3A5),
    textDisabled: Color(0xFF7A685C),
    disabledSurface: Color(0xFF30241C),
    success: Color(0xFF5CC497),
    warning: Color(0xFFE5B05C),
    error: Color(0xFFF08A9C),
    errorLight: Color(0xFF4A1E2A),
    favorite: Color(0xFFF5B301),
    snackbar: Color(0xFF30241C),
    aiGradient: [Color(0xFF9A3412), Color(0xFF431407)],
  );

  /// Used for a folder that has no color of its own.
  static const folderColors = [
    Color(0xFFC2410C),
    Color(0xFF3B82F6),
    Color(0xFFEC6A8C),
    Color(0xFFF59E0B),
    Color(0xFF14B8A6),
    Color(0xFFA16207),
  ];

  final Color primary;
  final Color primaryHover;
  final Color primaryPressed;
  final Color primaryDark;
  final Color onPrimary;
  final Color primaryLight;
  final Color onPrimaryLight;
  final Color secondary;
  final Color accentSoft;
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
