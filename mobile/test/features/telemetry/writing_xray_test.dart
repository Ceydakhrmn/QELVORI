import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qelvori/features/telemetry/data/telemetry_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/app_harness.dart';
import '../../support/fakes.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({'onboarding_seen': true}));

  Future<void> openXray(WidgetTester tester) async {
    await tester.tap(find.byTooltip('More options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Writing X-ray'));
    await tester.pumpAndSettle();
  }

  testWidgets('writing is measured line by line and the X-ray shows where the writer hesitated', (tester) async {
    var now = DateTime(2026, 12, 2, 9);
    await pumpSignedInApp(
      tester,
      notes: FakeNotesRepository([testNote(id: 'n1', title: 'Plan', content: 'Intro')]),
      overrides: [telemetryClockProvider.overrideWithValue(() => now)],
    );
    await openNoteCard(tester, 'Plan');
    final content = find.byType(TextField).at(1);
    await tester.tap(content);
    await tester.pump();

    await tester.enterText(content, 'Intro\nSecond');
    now = now.add(const Duration(seconds: 38));
    await tester.enterText(content, 'Intro\nSecond line');
    // a phrase deleted and written again
    await tester.enterText(content, 'Intro\nSecond');
    await tester.enterText(content, 'Intro\nSecond try');
    await tester.pump();

    await openXray(tester);

    // the text is shown read-only, with the heat legend
    expect(find.text('Tap a line to see how it was written.'), findsOneWidget);
    expect(find.text(' More'), findsOneWidget);
    await tester.tap(find.text('Second try'));
    await tester.pumpAndSettle();
    expect(find.text('You thought for 38 s on this line and rewrote it once.'), findsOneWidget);
    expect(find.text('5 characters deleted'), findsOneWidget);

    await tester.tap(find.text('Intro'));
    await tester.pumpAndSettle();
    expect(find.text('You wrote this line in one go.'), findsOneWidget);

    // leaving the note keeps the X-ray on the device
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    final saved = jsonDecode((await SharedPreferences.getInstance()).getString('telemetry_n1')!) as Map;
    expect((saved['lines'] as List).single, {'t': 'Second try', 'p': 38000, 'b': 5, 'r': 1});
  });

  testWidgets('a reopened note shows its X-ray, and it can be cleared', (tester) async {
    SharedPreferences.setMockInitialValues({
      'onboarding_seen': true,
      'telemetry_n1': jsonEncode({
        'v': 1,
        'lines': [
          {'t': 'Hard sentence', 'p': 65000, 'b': 12, 'r': 4},
        ],
      }),
    });
    await pumpSignedInApp(
      tester,
      notes: FakeNotesRepository([testNote(id: 'n1', title: 'Essay', content: 'Easy start\nHard sentence')]),
    );
    await openNoteCard(tester, 'Essay');
    await openXray(tester);

    await tester.tap(find.text('Hard sentence'));
    await tester.pumpAndSettle();
    expect(find.text('You thought for 1 min 5 s on this line and rewrote it 4 times.'), findsOneWidget);

    // the menu shows the switch on; choosing it again goes back to editing
    await tester.tap(find.byTooltip('More options'));
    await tester.pumpAndSettle();
    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
    await tester.tap(find.text('Writing X-ray'));
    await tester.pumpAndSettle();
    expect(find.text('Tap a line to see how it was written.'), findsNothing);

    await openXray(tester);
    await tester.tap(find.text('Clear X-ray data'));
    await tester.pumpAndSettle();

    expect(find.text('X-ray data cleared'), findsOneWidget);
    expect(find.text('No writing data yet'), findsOneWidget);
    expect((await SharedPreferences.getInstance()).getString('telemetry_n1'), isNull);
  });

  testWidgets('a note never written on this device has an empty X-ray', (tester) async {
    await pumpSignedInApp(
      tester,
      notes: FakeNotesRepository([testNote(id: 'n1', title: 'Old', content: 'Text')]),
    );
    await openNoteCard(tester, 'Old');

    await openXray(tester);

    expect(find.text('No writing data yet'), findsOneWidget);
  });

  testWidgets('deleting a note for good also deletes its X-ray', (tester) async {
    SharedPreferences.setMockInitialValues({
      'onboarding_seen': true,
      'telemetry_gone': jsonEncode({
        'v': 1,
        'lines': [
          {'t': 'x', 'p': 6000, 'b': 0, 'r': 0},
        ],
      }),
      'telemetry_also': jsonEncode({
        'v': 1,
        'lines': [
          {'t': 'y', 'p': 6000, 'b': 0, 'r': 0},
        ],
      }),
    });
    final old = DateTime.now().subtract(const Duration(hours: 1));
    await pumpSignedInApp(
      tester,
      notes: FakeNotesRepository([], [
        testNote(id: 'gone', title: 'Gone', deletedAt: old),
        testNote(id: 'also', title: 'Also', deletedAt: old),
      ]),
    );
    await openTrash(tester);

    await tester.tap(find.byTooltip('Delete for good').first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('telemetry_gone') == null || prefs.getString('telemetry_also') == null, isTrue);

    await tester.tap(find.text('Empty trash'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Empty trash'));
    await tester.pumpAndSettle();

    expect(prefs.getKeys().where((k) => k.startsWith('telemetry_')), isEmpty);
  });
}
