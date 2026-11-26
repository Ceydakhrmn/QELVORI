import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qelvori/features/arena/domain/debate.dart';
import 'package:qelvori/shared/widgets/pill.dart';

import '../../support/app_harness.dart';
import '../../support/fakes.dart';

Future<void> _openArena(WidgetTester tester, {FakeNotesRepository? notes, FakeAiRepository? ai}) async {
  // several Voris breathe out of step once answers arrive; keep them still so the screen can settle
  reduceMotion(tester);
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
      coreConflict: '',
      rounds: [],
      voriVerdict: '',
      suggestedQuestions: [],
      synthesizedMarkdown: '# Caching plan\n\nStart with Postgres.',
    );
    expect(debate.synthesisNote, (title: 'Caching plan', content: 'Start with Postgres.'));
    expect(debate.synthesisNoteOf('Just text').title, 'Synthesis: A × B');
  });

  test('an answer becomes two more rounds for the next question', () {
    const exchange = DebateExchange(
      question: 'Why?',
      reply: DebateReply(noteAResponse: 'A', noteBResponse: 'B', voriComment: 'V', updatedSynthesizedMarkdown: '# S'),
    );
    expect(exchange.asRounds.map((r) => (r.roundTitle, r.speaker, r.argument)), [
      ('Question: Why?', 'A', 'A'),
      ('Question: Why?', 'B', 'B'),
    ]);
  });

  testWidgets('the debate shows the core conflict, numbered rounds and the weak spots they expose', (tester) async {
    final ai = FakeAiRepository();
    await _openArena(tester, ai: ai);

    expect(ai.debates, [('a', 'b')]);
    expect(find.text('Idea Arena'), findsOneWidget);
    expect(find.text('Referee · Vori'), findsOneWidget);
    expect(find.text('Core conflict'), findsOneWidget);
    expect(find.text('Raw speed against operational simplicity.'), findsOneWidget);
    expect(find.text('Round 1 · Opening Thesis'), findsOneWidget);
    expect(find.text('Round 2 · Counter-Attack'), findsOneWidget);
    expect(find.textContaining('B never measures peak load', findRichText: true), findsOneWidget);
    expect(find.textContaining('Weak spot in A', findRichText: true), findsOneWidget);
    // A speaks from the left, B from the right
    final a = tester.getRect(find.text('Memory is fast'));
    final b = tester.getRect(find.text('One less service to run'));
    expect(a.left, lessThan(b.left));
    expect(a.top, lessThan(b.top));
    await scrollTo(tester, find.text("Vori's verdict"));
    expect(find.text('Start simple, add Redis when it hurts.'), findsOneWidget);
    // the suggested questions wait at the bottom
    expect(find.text('What if traffic doubles?'), findsOneWidget);
    expect(find.text('What if the team is one person?'), findsOneWidget);
  });

  testWidgets('a suggested question is answered as a new round and updates the synthesis', (tester) async {
    final ai = FakeAiRepository()..debateGate = Completer<void>();
    await _openArena(tester, ai: ai);

    await tester.tap(find.text('What if traffic doubles?'));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
    expect(find.text('Vori is weighing your question…'), findsOneWidget);
    expect(find.text('You asked'), findsOneWidget);
    // the debate so far and the first synthesis go with the question
    expect(ai.debateQuestions.single.question, 'What if traffic doubles?');
    expect(ai.debateQuestions.single.previousRounds.map((r) => r.argument), [
      'Memory is fast',
      'One less service to run',
    ]);
    expect(ai.debateQuestions.single.synthesis, '# Caching plan\n\nStart with Postgres.');

    ai.debateGate!.complete();
    await tester.pumpAndSettle();

    expect(find.text('Vori is weighing your question…'), findsNothing);
    expect(find.text('Round 3 · Your question'), findsOneWidget);
    expect(find.text('Round 4 · Your question'), findsOneWidget);
    expect(find.text('A on "What if traffic doubles?"'), findsOneWidget);
    expect(find.text('B on "What if traffic doubles?"'), findsOneWidget);
    expect(find.text('Vori on your question'), findsOneWidget);
    expect(find.text('Updated with 1 answer'), findsOneWidget);
    // an asked suggestion leaves the bar
    expect(find.widgetWithText(QelvoriPill, 'What if traffic doubles?'), findsNothing);
    expect(find.widgetWithText(QelvoriPill, 'What if the team is one person?'), findsOneWidget);
  });

  testWidgets('a typed question knows the earlier answers and the save keeps the latest synthesis', (tester) async {
    final notes = FakeNotesRepository([
      testNote(id: 'a', title: 'Redis', content: 'Fast'),
      testNote(id: 'b', title: 'Postgres', content: 'Simple'),
    ]);
    final ai = FakeAiRepository();
    await _openArena(tester, notes: notes, ai: ai);

    await tester.tap(find.text('What if traffic doubles?'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'What if the budget is tight?');
    await tester.pump();
    await tester.tap(find.byTooltip('Ask'));
    await tester.pumpAndSettle();

    final second = ai.debateQuestions.last;
    expect(second.question, 'What if the budget is tight?');
    expect(second.previousRounds, hasLength(4));
    expect(second.previousRounds.last.roundTitle, 'Question: What if traffic doubles?');
    expect(second.synthesis, '# Caching plan\n\nAnswered: What if traffic doubles?');
    expect(find.text('Updated with 2 answers'), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, isEmpty);

    await tester.tap(find.byTooltip('Save synthesis note'));
    await tester.pumpAndSettle();

    expect(notes.lastCreate, {
      'title': 'Caching plan',
      'content': 'Answered: What if the budget is tight?',
      'folderId': null,
      'tagIds': <String>[],
    });
    expect(find.text('Synthesis note saved'), findsOneWidget);
  });

  testWidgets('a failed question keeps the debate and gives the typed text back', (tester) async {
    final ai = FakeAiRepository();
    await _openArena(tester, ai: ai);
    ai.failuresLeft = 1;

    await tester.enterText(find.byType(TextField), 'What if we skip caching?');
    await tester.pump();
    await tester.tap(find.byTooltip('Ask'));
    await tester.pumpAndSettle();

    expect(find.text('AI unavailable right now.'), findsOneWidget);
    expect(find.text('You asked'), findsNothing);
    expect(find.text('Vori is weighing your question…'), findsNothing);
    // the debate is still there and was not loaded again
    expect(find.text('Synthesis'), findsOneWidget);
    expect(ai.debates, hasLength(1));
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, 'What if we skip caching?');
  });

  testWidgets('saving the synthesis creates a note and opens it', (tester) async {
    final notes = FakeNotesRepository([
      testNote(id: 'a', title: 'Redis', content: 'Fast'),
      testNote(id: 'b', title: 'Postgres', content: 'Simple'),
    ]);
    await _openArena(tester, notes: notes);

    await scrollTo(tester, find.widgetWithText(FilledButton, 'Save synthesis note'));
    await tester.tap(find.widgetWithText(FilledButton, 'Save synthesis note'));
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
    expect(find.text('Raw speed against operational simplicity.'), findsOneWidget);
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
