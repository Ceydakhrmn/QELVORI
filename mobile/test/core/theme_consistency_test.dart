import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qelvori/core/theme/app_colors.dart';

import '../support/app_harness.dart';
import '../support/fakes.dart';

void main() {
  test('no screen paints a surface in the opposite theme', () {
    // inverseSurface is anthracite in the light theme and white in the dark one; only the theme itself
    // uses it (snackbars and tooltips stand out on purpose)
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
}
