import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qelvori/core/theme/app_colors.dart';
import 'package:qelvori/core/theme/app_theme.dart';

void main() {
  test('the light theme uses the design tokens', () {
    final theme = AppTheme.light();

    expect(theme.colorScheme.primary, const Color(0xFFF26430));
    expect(theme.scaffoldBackgroundColor, const Color(0xFFF7F7F7));
    expect(theme.extension<AppColors>(), AppColors.light);
    expect(theme.textTheme.headlineSmall!.fontSize, 24);
    expect(theme.textTheme.headlineSmall!.fontWeight, FontWeight.w800);
    expect(theme.textTheme.bodyLarge!.fontFamily, 'PlusJakartaSans');
  });

  test('the dark theme has its own tokens', () {
    final theme = AppTheme.dark();

    expect(theme.brightness, Brightness.dark);
    expect(theme.colorScheme.primary, const Color(0xFFFF703D));
    expect(theme.scaffoldBackgroundColor, const Color(0xFF121214));
    expect(theme.extension<AppColors>(), AppColors.dark);
  });

  test('buttons change color on hover and press, and look muted when disabled', () {
    final style = AppTheme.light().filledButtonTheme.style!;
    Color? background(Set<WidgetState> states) => style.backgroundColor!.resolve(states);

    expect(background({}), AppColors.light.primary);
    expect(background({WidgetState.hovered}), AppColors.light.primaryHover);
    expect(background({WidgetState.pressed}), AppColors.light.primaryPressed);
    expect(background({WidgetState.disabled}), AppColors.light.disabledSurface);
  });

  test('a folder without a color always gets the same one', () {
    expect(AppColors.folderColor('f1', null), AppColors.folderColor('f1', null));
    expect(AppColors.folderColor('f1', '#14B8A6'), const Color(0xFF14B8A6));
  });
}
