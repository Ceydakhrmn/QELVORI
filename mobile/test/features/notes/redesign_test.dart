import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qelvori/app.dart';
import 'package:qelvori/features/ai/data/ai_repository.dart';
import 'package:qelvori/features/auth/data/auth_repository.dart';
import 'package:qelvori/features/home/presentation/home_screen.dart';
import 'package:qelvori/features/home/presentation/week_strip.dart';
import 'package:qelvori/features/notes/data/notes_repository.dart';
import 'package:qelvori/features/organize/data/folders_repository.dart';
import 'package:qelvori/features/organize/data/tags_repository.dart';
import 'package:qelvori/features/search/data/search_repository.dart';

import '../../support/app_harness.dart';
import '../../support/fakes.dart';

Future<void> _pumpWithAi(WidgetTester tester, FakeNotesRepository notes, FakeAiRepository ai) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        authRepositoryProvider.overrideWithValue(FakeAuthRepository(signedIn: testUser)),
        notesRepositoryProvider.overrideWithValue(notes),
        foldersRepositoryProvider.overrideWithValue(FakeFoldersRepository()),
        tagsRepositoryProvider.overrideWithValue(FakeTagsRepository()),
        searchRepositoryProvider.overrideWithValue(FakeSearchRepository()),
        aiRepositoryProvider.overrideWithValue(ai),
      ],
      child: const QelvoriApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  test('the date reads like "Thursday, 13 November"', () {
    expect(longDate(DateTime(2026, 11, 13)), 'Friday, 13 November');
  });

  test('the week strip counts the days on which notes were written', () {
    final days = WeekStrip.activeDays([
      testNote(id: 'a', updatedAt: DateTime(2026, 11, 13, 9)),
      testNote(id: 'b', updatedAt: DateTime(2026, 11, 13, 18)),
      testNote(id: 'c', updatedAt: DateTime(2026, 11, 10, 8)),
    ]);
    expect(days, {DateTime(2026, 11, 13), DateTime(2026, 11, 10)});
  });

  testWidgets('the selected tab icon grows and the previous one shrinks back', (tester) async {
    await pumpSignedInApp(tester, notes: FakeNotesRepository());
    double scaleOf(String label) => tester
        .widget<AnimatedScale>(find.descendant(of: find.bySemanticsLabel(label), matching: find.byType(AnimatedScale)))
        .scale;

    expect(scaleOf('Home'), greaterThan(1));
    expect(scaleOf('Knowledge'), 1);

    await goToTab(tester, 'Knowledge');
    expect(scaleOf('Knowledge'), greaterThan(1));
    expect(scaleOf('Home'), 1);
  });

  testWidgets('home filters recent notes by favorites', (tester) async {
    await pumpSignedInApp(
      tester,
      notes: FakeNotesRepository([
        testNote(id: 'a', title: 'Starred', favorite: true),
        testNote(id: 'b', title: 'Plain'),
      ]),
    );

    await scrollTo(tester, find.text('Recently edited'));
    await tester.tap(find.text('Favorites').first);
    await tester.pumpAndSettle();

    await scrollTo(tester, find.text('Starred'));
    expect(find.text('Plain'), findsNothing);
  });

  testWidgets('the formatting bar appears while writing and makes text bold', (tester) async {
    await _pumpWithAi(
      tester,
      FakeNotesRepository([testNote(id: 'n1', title: 'Redis', content: 'fast')]),
      FakeAiRepository(),
    );
    await openNoteCard(tester, 'Redis');

    expect(find.byTooltip('Bold'), findsNothing);
    expect(find.text('Edit with AI'), findsOneWidget);

    final content = find.byType(TextField).at(1);
    await tester.tap(content);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Bold'), findsOneWidget);
    expect(find.text('Edit with AI'), findsNothing);

    final controller = tester.widget<TextField>(content).controller!;
    controller.selection = const TextSelection(baseOffset: 0, extentOffset: 4);
    await tester.tap(find.byTooltip('Bold'));
    await tester.pump();

    expect(controller.text, '**fast**');
  });

  testWidgets('the AI menu shows how many requests are left today', (tester) async {
    await _pumpWithAi(
      tester,
      FakeNotesRepository([testNote(id: 'n1', title: 'Redis', content: 'fast')]),
      FakeAiRepository(),
    );
    await openNoteCard(tester, 'Redis');

    await tester.tap(find.text('Edit with AI'));
    await tester.pumpAndSettle();

    expect(find.text('50 / 50 left'), findsOneWidget);
    expect(find.text('Summary'), findsOneWidget);
    expect(find.text('Generate'), findsOneWidget);
  });

  testWidgets('a failed save shows a retry pill', (tester) async {
    final notes = FakeNotesRepository([testNote(id: 'n1', title: 'Redis', content: 'fast')]);
    await pumpSignedInApp(tester, notes: notes);
    await openNoteCard(tester, 'Redis');

    notes.failNext = true;
    await tester.enterText(find.byType(TextField).first, 'Redis cache');
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text("Couldn't save · Retry"), findsOneWidget);

    await tester.tap(find.text("Couldn't save · Retry"));
    await tester.pumpAndSettle();
    expect(find.text('Saved'), findsOneWidget);
  });
}
