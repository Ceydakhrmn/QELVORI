import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qelvori/core/theme/app_colors.dart';
import 'package:qelvori/features/ai/data/ai_repository.dart';
import 'package:qelvori/features/auth/presentation/mascot/fox_mascot.dart';
import 'package:qelvori/features/stress_test/domain/stress_test.dart';

import '../../support/app_harness.dart';
import '../../support/fake_http.dart';
import '../../support/fakes.dart';

FakeNotesRepository _plan({String content = stressNoteContent}) =>
    FakeNotesRepository([testNote(id: 'n1', title: 'Launch plan', content: content)]);

/// Opens "Launch plan", picks "Stress test" from the menu and, when given, a persona.
Future<void> _stressTest(
  WidgetTester tester, {
  required FakeNotesRepository notes,
  required FakeAiRepository ai,
  StressPersona? persona = StressPersona.toughInvestor,
}) async {
  reduceMotion(tester);
  await pumpSignedInApp(tester, notes: notes, ai: ai);
  await openNoteCard(tester, 'Launch plan');
  await tester.tap(find.byTooltip('More options').first);
  await tester.pumpAndSettle();
  await tester.tap(find.text('Stress test'));
  await tester.pumpAndSettle();
  if (persona != null) {
    await tester.tap(find.byKey(ValueKey('persona-${persona.apiName}')));
    await tester.pumpAndSettle();
  }
}

String _score(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const ValueKey('stress-score'))).textSpan!.toPlainText().split(' ').first;

const _critiques = [
  Critique(id: 'c1', quote: 'reach 10k', start: 8, end: 17, comment: 'From where?'),
  Critique(id: 'c2', quote: 'cost nothing', start: 46, end: 58, comment: 'Never.'),
];

void main() {
  group('domain', () {
    test('a passage is placed where the server put it, or found again when the text moved', () {
      const critique = Critique(id: 'c1', quote: 'cost nothing', start: 46, end: 58, comment: '');
      expect(critique.placeIn(stressNoteContent), (start: 46, end: 58));
      expect(critique.placeIn('Servers cost nothing.'), (start: 8, end: 20));
      expect(critique.placeIn('Something else'), isNull);
    });

    test('the note is split into plain runs and highlighted passages', () {
      final runs = highlightRuns(stressNoteContent, _critiques);

      expect(runs.map((r) => r.text).join(), stressNoteContent);
      expect(runs.where((r) => r.critiqueId != null).map((r) => (r.text, r.critiqueId)), [
        ('reach 10k', 'c1'),
        ('cost nothing', 'c2'),
      ]);
    });

    test('the estimate counts every real answer as "partly", so only the judge can go past 50', () {
      expect(estimateScore(_critiques, {}), 0);
      expect(estimateScore(_critiques, {'c1': 'too short'}), 0);
      expect(estimateScore(_critiques, {'c1': 'Three campus cafes, 4k students each.'}), 25);
      expect(
        estimateScore(_critiques, {'c1': 'Three campus cafes, 4k students.', 'c2': 'Free tier until 1k users.'}),
        50,
      );
    });

    test("Vori's face follows the score and never gets sleepy-happy", () {
      expect(moodForScore(0), -0.5);
      expect(moodForScore(100), 0.5);
      expect(moodForScore(150), 0.5);
      expect(moodForScore(50), 0);
    });

    test('the saved note has the score, every critique, the answers and the verdicts', () {
      const test = StressTest(
        sourceTitle: 'Launch plan',
        persona: StressPersona.seniorArchitect,
        critiques: _critiques,
      );
      final note = stressTestNote(
        test: test,
        answers: {'c1': 'Campus cafes.'},
        judgement: const StressJudgement(verdicts: {'c1': (verdict: Verdict.partly, note: 'How many?')}, score: 25),
        score: 25,
      );

      expect(note.title, 'Stress test · Launch plan');
      expect(note.content, contains('**Persona:** Senior architect'));
      expect(note.content, contains('**Resilience score:** 25/100 (judged by Vori)'));
      expect(
        note.content,
        contains('### Critique 1\n\n> reach 10k\n\n**Senior architect:** From where?\n\n**My answer:** Campus cafes.'),
      );
      expect(note.content, contains('**Vori:** Partly · How many?'));
      expect(note.content, contains('### Critique 2\n\n> cost nothing\n\n**Senior architect:** Never.'));
      expect(note.content, contains('**My answer:** _No answer yet._'));
    });
  });

  test('a long critique stays body text under a short heading', () {
    final long = 'Where do the users come from, what does each one cost and why would they stay? ' * 3;
    final note = stressTestNote(
      test: StressTest(
        sourceTitle: 'Plan',
        persona: StressPersona.toughInvestor,
        critiques: [Critique(id: 'c1', quote: 'reach 10k', start: 8, end: 17, comment: long.trim())],
      ),
      answers: const {},
      judgement: null,
      score: 0,
    );

    final headings = note.content.split('\n').where((line) => line.startsWith('#')).toList();
    expect(headings, ['### Critique 1']);
    expect(note.content, contains('**Tough investor:** ${long.trim()}'));
  });

  group('requests', () {
    test('a signed-in user sends only the persona; the judge gets the critiques and the answers', () async {
      final adapter = FakeHttpAdapter(
        (options) => options.path.endsWith('/judge')
            ? jsonBody({
                'verdicts': [
                  {'id': 'c1', 'verdict': 'resolved', 'note': 'Good.'},
                  {'id': 'c2', 'verdict': 'nonsense', 'note': ''},
                ],
                'score': 50,
              })
            : jsonBody({
                'sourceTitle': 'Plan',
                'persona': 'senior_architect',
                'critiques': [
                  {'id': 'c1', 'quote': 'reach 10k', 'start': 8, 'end': 17, 'comment': 'From where?'},
                ],
                'score': 0,
              }),
      );
      final repository = AiRepository(Dio(BaseOptions(baseUrl: 'http://api.test'))..httpClientAdapter = adapter);
      final note = testNote(id: 'n1', title: 'Plan', content: stressNoteContent);

      final stress = await repository.stressTest(note, StressPersona.seniorArchitect);
      final judgement = await repository.judgeStressTest(note, stress, {'c1': '  Campus cafes.  '});

      expect(adapter.requests.first.path, '/api/v1/ai/notes/n1/stress-test');
      expect(adapter.requests.first.data, {'persona': 'senior_architect'});
      expect(stress.persona, StressPersona.seniorArchitect);
      expect(stress.critiques.single.start, 8);
      expect(adapter.requests.last.path, '/api/v1/ai/notes/n1/stress-test/judge');
      expect(adapter.requests.last.data, {
        'persona': 'senior_architect',
        'critiques': [
          {'id': 'c1', 'quote': 'reach 10k', 'comment': 'From where?'},
        ],
        'answers': {'c1': 'Campus cafes.'},
      });
      expect(judgement.score, 50);
      expect(judgement.verdicts['c1']!.verdict, Verdict.resolved);
      expect(judgement.verdicts['c2']!.verdict, Verdict.open);
    });
  });

  testWidgets('the menu opens the persona picker and the critiques sit under their highlighted lines', (tester) async {
    final ai = FakeAiRepository();
    await _stressTest(tester, notes: _plan(), ai: ai, persona: null);

    expect(find.text('Who should test “Launch plan”?'), findsOneWidget);
    for (final persona in StressPersona.values) {
      expect(find.text(persona.label), findsOneWidget);
    }
    await tester.tap(find.byKey(const ValueKey('persona-senior_architect')));
    await tester.pumpAndSettle();

    expect(ai.stressTests, [('n1', StressPersona.seniorArchitect)]);
    expect(find.text('Where do 10k users come from?'), findsOneWidget);
    expect(find.text('Servers never cost nothing.'), findsOneWidget);
    expect(_score(tester), '0');
    // each card comes right after the line its passage is on
    final firstLine = tester.getRect(find.textContaining('in month one.', findRichText: true));
    final firstCard = tester.getRect(find.byKey(const ValueKey('critique-c1')));
    final secondLine = tester.getRect(find.textContaining('Servers cost nothing.', findRichText: true));
    expect(firstLine.bottom, lessThanOrEqualTo(firstCard.top));
    expect(firstCard.bottom, lessThanOrEqualTo(secondLine.top));
  });

  testWidgets('answers raise the estimate; the judge sets the real score and its verdicts', (tester) async {
    final ai = FakeAiRepository();
    await _stressTest(tester, notes: _plan(), ai: ai);

    final judge = find.widgetWithText(FilledButton, 'Ask Vori to judge');
    expect(tester.widget<FilledButton>(judge).onPressed, isNull);
    await tester.enterText(find.byKey(const ValueKey('answer-c1')), 'A partnership with 3 campus cafes.');
    await tester.pumpAndSettle();
    expect(_score(tester), '25');
    expect(find.textContaining('Estimate'), findsOneWidget);

    await tester.tap(judge);
    await tester.pumpAndSettle();

    expect(ai.judgedAnswers.single['c1'], 'A partnership with 3 campus cafes.');
    expect(_score(tester), '50');
    expect(find.text('Judged by Vori'), findsOneWidget);
    expect(find.text('Resolved'), findsOneWidget);
    expect(find.text('Vori: Concrete channel.'), findsOneWidget);

    // a changed answer is no longer judged
    await tester.enterText(find.byKey(const ValueKey('answer-c1')), 'Maybe ads.');
    await tester.pumpAndSettle();
    expect(find.text('Resolved'), findsNothing);
    expect(find.text('Answers changed · ask Vori to judge again'), findsOneWidget);
    expect(_score(tester), '0');
  });

  testWidgets('"Save" keeps the original and opens the stress test as a new note', (tester) async {
    final notes = _plan();
    await _stressTest(tester, notes: notes, ai: FakeAiRepository());
    await tester.enterText(find.byKey(const ValueKey('answer-c2')), 'Free tier covers us until 1k users.');
    await tester.pumpAndSettle();

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(notes.notes, hasLength(2));
    final saved = notes.notes.firstWhere((note) => note.id != 'n1');
    expect(saved.title, 'Stress test · Launch plan');
    expect(saved.content, contains('**Resilience score:** 25/100 (estimate)'));
    expect(saved.content, contains('Free tier covers us until 1k users.'));
    expect(notes.notes.firstWhere((note) => note.id == 'n1').content, stressNoteContent);
    expect(find.text('Saved as a new note'), findsOneWidget);
  });

  testWidgets('leaving with unsaved answers asks first', (tester) async {
    await _stressTest(tester, notes: _plan(), ai: FakeAiRepository());
    await tester.enterText(find.byKey(const ValueKey('answer-c1')), 'Campus cafes.');
    await tester.pumpAndSettle();

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Leave the stress test?'), findsOneWidget);
    await tester.tap(find.text('Stay'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('answer-c1')), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Leave'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('answer-c1')), findsNothing);
  });

  testWidgets('at the daily limit the failure offers Premium instead of trying again', (tester) async {
    final ai = FakeAiRepository()
      ..failuresLeft = 1
      ..failure = dailyAiLimit;
    await _stressTest(tester, notes: _plan(), ai: ai);

    expect(find.text('See Premium'), findsOneWidget);
    expect(find.text('Try again'), findsNothing);
    await tester.tap(find.text('Choose someone else'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('persona-tough_investor')), findsOneWidget);
  });

  testWidgets('an empty note is not stress tested', (tester) async {
    final ai = FakeAiRepository();
    await _stressTest(
      tester,
      notes: _plan(content: ''),
      ai: ai,
      persona: null,
    );

    expect(ai.stressTests, isEmpty);
    expect(find.text('Write something first, then stress test it.'), findsOneWidget);
  });

  for (final brightness in Brightness.values) {
    testWidgets('the highlights and Vori follow the ${brightness.name} theme', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await _stressTest(tester, notes: _plan(), ai: FakeAiRepository());
      final colors = brightness == Brightness.dark ? AppColors.dark : AppColors.light;

      final highlighted = tester.widgetList<RichText>(find.byType(RichText)).expand((text) {
        final spans = <TextSpan>[];
        text.text.visitChildren((span) {
          if (span is TextSpan && span.text == 'We will reach 10k users') {
            spans.add(span);
          }
          return true;
        });
        return spans;
      }).single;
      expect(highlighted.style?.backgroundColor, colors.primaryLight);
      expect(highlighted.style?.color, colors.onPrimaryLight);
      final vori = tester.widget<FoxMascot>(find.byType(FoxMascot).first);
      expect(vori.pose.mood, lessThan(0));
    });
  }
}
