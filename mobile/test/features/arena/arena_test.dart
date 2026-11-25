import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qelvori/features/arena/domain/debate.dart';

import '../../support/app_harness.dart';
import '../../support/fakes.dart';

Future<void> _openArena(WidgetTester tester, {FakeNotesRepository? notes, FakeAiRepository? ai}) async {
  await pumpSignedInApp(
    tester,
    notes:
        notes ??
        FakeNotesRepository([
          testNote(id: 'a', title: 'Redis', content: 'Redis keeps data in memory.'),
          testNote(id: 'b', title: 'Postgres', content: 'Postgres can cache too.'),
        ]),
    ai: ai,
  );
  await _pickTwo(tester);
  await tester.tap(find.text('Start debate'));
  await tester.pumpAndSettle();
}

/// Opens the Idea Arena card on My Knowledge.
Future<void> _tapArenaCard(WidgetTester tester) async {
  await goToTab(tester, 'Knowledge');
  await tester.tap(find.text('Let two notes debate. Vori referees.'));
  await tester.pumpAndSettle();
}

/// Opens the picker from My Knowledge and chooses Redis (A) and Postgres (B).
Future<void> _pickTwo(WidgetTester tester) async {
  await _tapArenaCard(tester);
  expect(find.text('Pick the first note.'), findsOneWidget);
  await tester.tap(find.widgetWithText(ListTile, 'Redis'));
  await tester.pump();
  expect(find.text('Pick a note to debate "Redis".'), findsOneWidget);
  await tester.tap(find.widgetWithText(ListTile, 'Postgres'));
  await tester.pump();
  expect(find.text('"Redis" vs "Postgres"'), findsOneWidget);
}

void main() {
  test('the synthesis is saved with its "# " line as the title', () {
    const debate = Debate(
      noteATitle: 'A',
      noteBTitle: 'B',
      noteAThesis: '',
      noteBCounter: '',
      rounds: [],
      foxVerdict: '',
      synthesizedMarkdown: '# Caching plan\n\nStart with Postgres.',
    );
    expect(debate.synthesisNote, (title: 'Caching plan', content: 'Start with Postgres.'));
    const untitled = Debate(
      noteATitle: 'A',
      noteBTitle: 'B',
      noteAThesis: '',
      noteBCounter: '',
      rounds: [],
      foxVerdict: '',
      synthesizedMarkdown: 'Just text',
    );
    expect(untitled.synthesisNote.title, 'Synthesis: A × B');
  });

  testWidgets('two notes debate in the Idea Arena with the fox as referee', (tester) async {
    final ai = FakeAiRepository();
    await _openArena(tester, ai: ai);

    expect(ai.debates, [('a', 'b')]);
    expect(find.text('Idea Arena'), findsOneWidget);
    expect(find.text('Referee'), findsOneWidget);
    expect(find.text('Use Redis for caching'), findsOneWidget);
    expect(find.text('Postgres alone is simpler'), findsOneWidget);
    // A speaks from the left, B from the right
    final a = tester.getCenter(find.text('Memory is fast'));
    final b = tester.getCenter(find.text('One less service to run'));
    expect(a.dx, lessThan(b.dx));
    expect(a.dy, lessThan(b.dy));
    await scrollTo(tester, find.text("The fox's verdict"));
    expect(find.text('Start simple, add Redis when it hurts.'), findsOneWidget);
  });

  testWidgets('saving the synthesis creates a note and opens it', (tester) async {
    final notes = FakeNotesRepository([
      testNote(id: 'a', title: 'Redis', content: 'Fast'),
      testNote(id: 'b', title: 'Postgres', content: 'Simple'),
    ]);
    await _openArena(tester, notes: notes);

    await tester.tap(find.text('Save synthesis note'));
    await tester.pumpAndSettle();

    expect(notes.lastCreate, {
      'title': 'Caching plan',
      'content': 'Start with Postgres.',
      'folderId': null,
      'tagIds': <String>[],
    });
    expect(find.text('Synthesis note saved'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Caching plan'), findsOneWidget);
  });

  testWidgets('a failed debate can be tried again', (tester) async {
    final ai = FakeAiRepository()..failuresLeft = 1;
    await _openArena(tester, ai: ai);

    expect(find.text('AI unavailable right now.'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Use Redis for caching'), findsOneWidget);
  });

  testWidgets('the arena needs two notes: the My Knowledge card says so', (tester) async {
    await pumpSignedInApp(
      tester,
      notes: FakeNotesRepository([testNote(id: 'a', title: 'Redis', content: 'Fast')]),
    );

    await _tapArenaCard(tester);

    expect(find.text('You need at least two notes to start a debate.'), findsOneWidget);
    expect(find.text('Start debate'), findsNothing);
  });

  testWidgets('the picker starts only with two notes and a chosen note can be dropped', (tester) async {
    final ai = FakeAiRepository();
    await pumpSignedInApp(
      tester,
      notes: FakeNotesRepository([
        testNote(id: 'a', title: 'Redis', content: 'Fast'),
        testNote(id: 'b', title: 'Postgres', content: 'Simple'),
        testNote(id: 'c', title: 'SQLite', content: 'Tiny'),
      ]),
      ai: ai,
    );
    await _pickTwo(tester);

    Finder start() => find.widgetWithText(FilledButton, 'Start debate');
    expect(tester.widget<FilledButton>(start()).onPressed, isNotNull);
    // a third note can't be added while two are chosen
    expect(tester.widget<ListTile>(find.widgetWithText(ListTile, 'SQLite')).enabled, isFalse);

    // dropping A frees its place: Postgres becomes A, SQLite becomes B
    await tester.tap(find.widgetWithText(ListTile, 'Redis'));
    await tester.pump();
    expect(tester.widget<FilledButton>(start()).onPressed, isNull);
    await tester.tap(find.widgetWithText(ListTile, 'SQLite'));
    await tester.pump();
    expect(find.text('"Postgres" vs "SQLite"'), findsOneWidget);
    await tester.tap(start());
    await tester.pumpAndSettle();

    expect(ai.debates, [('b', 'c')]);
  });

  testWidgets('the note editor no longer offers the arena', (tester) async {
    await pumpSignedInApp(
      tester,
      notes: FakeNotesRepository([
        testNote(id: 'a', title: 'Redis', content: 'Fast'),
        testNote(id: 'b', title: 'Postgres', content: 'Simple'),
      ]),
    );
    await openNoteCard(tester, 'Redis');
    await tester.tap(find.byTooltip('More options'));
    await tester.pumpAndSettle();

    expect(find.text('Archive'), findsOneWidget);
    expect(find.text('Compare in Idea Arena'), findsNothing);
  });

  testWidgets('My Knowledge is the only way into the arena', (tester) async {
    await pumpSignedInApp(
      tester,
      notes: FakeNotesRepository([
        testNote(id: 'a', title: 'Redis', content: 'Fast'),
        testNote(id: 'b', title: 'Postgres', content: 'Simple'),
      ]),
    );

    // not on the home screen any more
    expect(find.byTooltip('Idea Arena'), findsNothing);
    expect(find.text('Idea Arena'), findsNothing);

    await goToTab(tester, 'Knowledge');
    final card = tester.getRect(find.text('Idea Arena'));
    // under the search bar, above the "New folder" card
    expect(card.top, greaterThan(tester.getRect(find.text('Search...')).bottom));
    expect(card.bottom, lessThan(tester.getRect(find.text('New folder')).top));
  });
}
