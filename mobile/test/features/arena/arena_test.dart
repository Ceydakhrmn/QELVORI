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
  await openNoteCard(tester, 'Redis');
  await tester.tap(find.byTooltip('More options'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Compare in Idea Arena'));
  await tester.pumpAndSettle();
  // the sheet lists the other notes
  expect(find.text('"Redis" against which note?'), findsOneWidget);
  await tester.tap(find.widgetWithText(ListTile, 'Postgres'));
  await tester.pumpAndSettle();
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
}
