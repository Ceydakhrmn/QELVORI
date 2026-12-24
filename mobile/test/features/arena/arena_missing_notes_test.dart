import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qelvori/core/router/app_router.dart';
import 'package:qelvori/core/theme/app_colors.dart';
import 'package:qelvori/features/arena/presentation/arena_missing_notes.dart';

import '../../support/app_harness.dart';
import '../../support/fakes.dart';

/// Opens a web address in the signed-in app, as if typed into the browser.
Future<void> _goTo(WidgetTester tester, String location) async {
  reduceMotion(tester);
  await pumpSignedInApp(
    tester,
    notes: FakeNotesRepository([testNote(id: 'a', title: 'Redis'), testNote(id: 'b', title: 'Postgres')]),
  );
  ProviderScope.containerOf(tester.element(find.byType(MaterialApp))).read(routerProvider).go(location);
  await tester.pumpAndSettle();
}

void main() {
  test('the arena needs two different note ids', () {
    expect(hasArenaPair('a', 'b'), isTrue);
    expect(hasArenaPair(null, 'b'), isFalse);
    expect(hasArenaPair('a', null), isFalse);
    expect(hasArenaPair('', 'b'), isFalse);
    expect(hasArenaPair('a', 'a'), isFalse);
  });

  for (final location in ['/arena', '/arena?a=a', '/arena?a=a&b=a', '/arena?a=&b=b']) {
    testWidgets('$location asks for two notes instead of an empty screen', (tester) async {
      await _goTo(tester, location);

      expect(tester.takeException(), isNull);
      expect(find.byType(ArenaMissingNotesScreen), findsOneWidget);
      expect(find.text('Pick two notes to compare'), findsOneWidget);
    });
  }

  testWidgets('"Go back" leads to My Knowledge, where the arena starts', (tester) async {
    await _goTo(tester, '/arena');

    await tester.tap(find.text('Go back'));
    await tester.pumpAndSettle();

    expect(find.byType(ArenaMissingNotesScreen), findsNothing);
    expect(find.text('My Knowledge'), findsOneWidget);
  });

  testWidgets('two note ids still open the debate', (tester) async {
    await _goTo(tester, '/arena?a=a&b=b');

    expect(find.byType(ArenaMissingNotesScreen), findsNothing);
    expect(find.text('Idea Arena'), findsWidgets);
  });

  for (final brightness in Brightness.values) {
    testWidgets('the message follows the ${brightness.name} theme', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      final colors = brightness == Brightness.dark ? AppColors.dark : AppColors.light;
      await _goTo(tester, '/arena');

      final hint = tester.widget<Text>(find.textContaining('choose two different notes'));
      expect(hint.style?.color, colors.textSecondary);
      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).last);
      expect(
        scaffold.backgroundColor ??
            Theme.of(tester.element(find.byType(ArenaMissingNotesScreen))).scaffoldBackgroundColor,
        colors.background,
      );
    });
  }
}
