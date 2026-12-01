import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qelvori/core/theme/app_colors.dart';
import 'package:qelvori/core/theme/app_theme.dart';

import '../support/app_harness.dart';
import '../support/fakes.dart';

void main() {
  test('no screen paints a surface in the opposite theme', () {
    // inverseSurface would be anthracite in the light theme and white in the dark one; only the theme
    // sets it, and there it follows the theme too (snackbars and tooltips)
    final offenders = [
      for (final file in Directory('lib').listSync(recursive: true).whereType<File>())
        if (file.path.endsWith('.dart') &&
            !file.path.contains('core${Platform.pathSeparator}theme') &&
            RegExp(r'\b(on)?[iI]nverseSurface\b').hasMatch(file.readAsStringSync()))
          file.path,
    ];

    expect(offenders, isEmpty, reason: 'Use surface, primary or primaryLight so the screen follows the theme.');
  });

  for (final brightness in Brightness.values) {
    testWidgets('the "New folder" card follows the ${brightness.name} theme like the folders', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await pumpSignedInApp(tester, notes: FakeNotesRepository([testNote()]));

      await goToTab(tester, 'Knowledge');

      final colors = brightness == Brightness.dark ? AppColors.dark : AppColors.light;
      final card = tester.widget<Material>(
        find.ancestor(of: find.text('New folder'), matching: find.byType(Material)).first,
      );
      expect(card.color, colors.surface);
      // and the text on it is the theme's own text color
      expect(tester.widget<Text>(find.text('New folder')).style?.color, colors.textPrimary);
    });
  }

  for (final (name, theme) in [('light', AppTheme.light()), ('dark', AppTheme.dark())]) {
    test('snackbars and tooltips follow the $name theme', () {
      final light = theme.brightness == Brightness.light;
      bool isLight(Color? color) => color!.computeLuminance() > 0.5;

      final snack = theme.snackBarTheme;
      expect(isLight(snack.backgroundColor), light);
      expect(isLight(snack.contentTextStyle!.color), !light);
      final tooltip = theme.tooltipTheme.decoration! as BoxDecoration;
      expect(isLight(tooltip.color), light);
      expect(isLight(theme.tooltipTheme.textStyle!.color), !light);
      // Material's own widgets that use the inverse colors follow the theme as well
      expect(isLight(theme.colorScheme.inverseSurface), light);
      expect(isLight(theme.colorScheme.onInverseSurface), !light);
    });
  }

  for (final brightness in Brightness.values) {
    testWidgets('a snackbar on screen is a ${brightness.name} card', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await pumpSignedInApp(tester, notes: FakeNotesRepository([testNote()]));

      ScaffoldMessenger.of(tester.element(find.byType(Scaffold).first))
          .showSnackBar(const SnackBar(content: Text('Synthesis note saved')));
      await tester.pumpAndSettle();

      final colors = brightness == Brightness.dark ? AppColors.dark : AppColors.light;
      final card = tester.widget<Material>(
        find.ancestor(of: find.text('Synthesis note saved'), matching: find.byType(Material)).first,
      );
      expect(card.color, colors.snackbar);
      expect(tester.widget<Text>(find.text('Synthesis note saved')).style?.color, isNull);
      expect(DefaultTextStyle.of(tester.element(find.text('Synthesis note saved'))).style.color, colors.textPrimary);
    });
  }
}
