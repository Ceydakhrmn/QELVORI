import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_spacing.dart';
import 'app_typography.dart';

/// Builds Material themes from the design tokens (docs/DESIGN_SYSTEM.md).
abstract final class AppTheme {
  static ThemeData light() => _build(AppColors.light, Brightness.light);

  static ThemeData dark() => _build(AppColors.dark, Brightness.dark);

  static ThemeData _build(AppColors c, Brightness brightness) {
    final scheme = ColorScheme(
      brightness: brightness,
      primary: c.primary,
      onPrimary: c.onPrimary,
      primaryContainer: c.primaryLight,
      onPrimaryContainer: c.onPrimaryLight,
      secondary: c.secondary,
      onSecondary: c.onPrimary,
      secondaryContainer: c.primaryLight,
      onSecondaryContainer: c.onPrimaryLight,
      tertiary: c.accentSoft,
      onTertiary: c.textPrimary,
      error: c.error,
      onError: brightness == Brightness.light ? Colors.white : c.textPrimary,
      errorContainer: c.errorLight,
      onErrorContainer: c.error,
      surface: c.background,
      onSurface: c.textPrimary,
      onSurfaceVariant: c.textSecondary,
      surfaceContainerLowest: c.surface,
      surfaceContainerLow: c.surface,
      surfaceContainer: c.surfaceMuted,
      surfaceContainerHigh: c.surfaceMuted,
      surfaceContainerHighest: c.surfaceMuted,
      outline: c.border,
      outlineVariant: c.border,
      // snackbars and tooltips follow the theme: a white card in light, a dark one in dark
      inverseSurface: c.snackbar,
      onInverseSurface: c.textPrimary,
      inversePrimary: c.accentSoft,
      shadow: const Color(0xFF21163B),
      scrim: const Color(0xFF21163B),
      surfaceTint: Colors.transparent,
    );
    final text = AppTypography.textTheme(primary: c.textPrimary, secondary: c.textSecondary);
    final pill = const StadiumBorder();
    final rounded = RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md));
    OutlineInputBorder fieldBorder(Color color, [double width = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.md),
      borderSide: BorderSide(color: color, width: width),
    );

    // hover and pressed use their own colors; disabled is muted
    final primaryButtonColor = WidgetStateProperty.resolveWith<Color>((states) {
      if (states.contains(WidgetState.disabled)) return c.disabledSurface;
      if (states.contains(WidgetState.pressed)) return c.primaryPressed;
      if (states.contains(WidgetState.hovered)) return c.primaryHover;
      return c.primary;
    });
    final primaryButtonText = WidgetStateProperty.resolveWith<Color>(
      (states) => states.contains(WidgetState.disabled) ? c.textDisabled : c.onPrimary,
    );
    final focusOutline = WidgetStateProperty.resolveWith<BorderSide?>(
      (states) => states.contains(WidgetState.focused) ? BorderSide(color: c.primary, width: 2) : null,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: AppTypography.fontFamily,
      textTheme: text,
      scaffoldBackgroundColor: c.background,
      extensions: [c],
      dividerTheme: DividerThemeData(color: c.divider, space: 1, thickness: 1),
      iconTheme: IconThemeData(color: c.textSecondary, size: 24),
      appBarTheme: AppBarTheme(
        backgroundColor: c.background,
        foregroundColor: c.textPrimary,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        elevation: 0,
        centerTitle: false,
        toolbarHeight: AppSizes.appBar,
        titleTextStyle: text.titleLarge,
        iconTheme: IconThemeData(color: c.textPrimary),
      ),
      cardTheme: CardThemeData(
        color: c.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.card,
          side: BorderSide(color: c.border),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
          backgroundColor: primaryButtonColor,
          foregroundColor: primaryButtonText,
          iconColor: primaryButtonText,
          overlayColor: const WidgetStatePropertyAll(Colors.transparent),
          minimumSize: const WidgetStatePropertyAll(Size(64, AppSizes.primaryButton)),
          padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: AppSpacing.xl)),
          shape: WidgetStatePropertyAll(rounded),
          side: focusOutline,
          textStyle: WidgetStatePropertyAll(text.labelLarge),
          iconSize: const WidgetStatePropertyAll(20),
          elevation: const WidgetStatePropertyAll(0),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.primaryText,
          minimumSize: const Size(64, AppSizes.secondaryButton),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
          shape: rounded,
          side: BorderSide(color: c.border),
          textStyle: text.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: c.primaryText, textStyle: text.labelLarge),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(minimumSize: const Size.square(AppSizes.touchTarget)),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: c.primary,
        foregroundColor: c.onPrimary,
        elevation: 3,
        extendedTextStyle: text.labelLarge,
        shape: rounded,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 14),
        labelStyle: text.bodyMedium?.copyWith(color: c.textSecondary),
        hintStyle: text.bodyMedium?.copyWith(color: c.textSecondary),
        border: fieldBorder(c.border),
        enabledBorder: fieldBorder(c.border),
        focusedBorder: fieldBorder(c.primary, 1.5),
        errorBorder: fieldBorder(c.error, 1.5),
        focusedErrorBorder: fieldBorder(c.error, 1.5),
        errorStyle: text.bodySmall?.copyWith(color: c.error),
      ),
      chipTheme: ChipThemeData(
        shape: pill,
        side: BorderSide.none,
        backgroundColor: c.primaryLight,
        selectedColor: c.primary,
        secondarySelectedColor: c.primary,
        checkmarkColor: c.onPrimary,
        labelStyle: text.labelMedium,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        dragHandleColor: c.border,
        dragHandleSize: const Size(32, 4),
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.sheet))),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.lg)),
        titleTextStyle: text.titleLarge,
        contentTextStyle: text.bodyMedium,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: c.surface,
        surfaceTintColor: Colors.transparent,
        textStyle: text.bodyMedium,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: BorderSide(color: c.border),
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: c.textSecondary,
        titleTextStyle: text.bodyLarge,
        subtitleTextStyle: text.bodySmall,
        selectedColor: c.primaryText,
        selectedTileColor: c.primaryLight,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: c.snackbar,
        contentTextStyle: text.bodyMedium?.copyWith(color: c.textPrimary),
        actionTextColor: c.primaryText,
        closeIconColor: c.textSecondary,
        elevation: brightness == Brightness.light ? 6 : 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: c.border),
        ),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: c.snackbar,
          borderRadius: BorderRadius.circular(AppRadius.sm - 4),
          border: Border.all(color: c.border),
          boxShadow: brightness == Brightness.light ? AppShadows.soft : null,
        ),
        textStyle: text.labelSmall?.copyWith(color: c.textPrimary),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: c.primary, linearTrackColor: c.primaryLight),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          selectedBackgroundColor: c.primaryLight,
          selectedForegroundColor: c.primaryText,
          side: BorderSide(color: c.border),
        ),
      ),
    );
  }
}
