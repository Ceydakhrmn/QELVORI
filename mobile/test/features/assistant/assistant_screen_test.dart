import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qelvori/core/network/api_exception.dart';
import 'package:qelvori/features/ai/domain/assistant_answer.dart';
import 'package:qelvori/features/notes/domain/note.dart';

import '../../support/app_harness.dart';

import '../../support/fakes.dart';

Future<void> _openAssistant(
  WidgetTester tester, {
  FakeNotesRepository? notes,
  FakeAiRepository? ai,
  FakeTagsRepository? tags,
}) async {
  await pumpSignedInApp(
    tester,
    notes: notes ?? FakeNotesRepository([testNote(id: 'n1', title: 'Redis', content: 'In-memory data store')]),
    ai: ai,
    tags: tags,
  );
  await tester.tap(find.text('Ask your AI assistant'));
  await tester.pumpAndSettle();
}

Future<void> _ask(WidgetTester tester, String question) async {
  await tester.enterText(find.byType(TextField), question);
  await tester.pump();
  await tester.tap(find.byTooltip('Send'));
  await tester.pumpAndSettle();
}

/// The Markdown answer starts short visibility timers; let them finish before the test ends.
Future<void> _closeApp(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  testWidgets('suggests questions from the user\'s tags and notes', (tester) async {
    await _openAssistant(
      tester,
      tags: FakeTagsRepository([const NoteTag(id: 't1', name: 'java')]),
    );

    expect(find.text('Hi Ceyda! 👋'), findsOneWidget);
    expect(find.text('What do I know about java?'), findsOneWidget);
    expect(find.text('What did I write about Redis?'), findsOneWidget);
  });

  testWidgets('answers from the notes and opens a source', (tester) async {
    final ai = FakeAiRepository();
    await _openAssistant(tester, ai: ai);

    await _ask(tester, 'What is Redis?');

    expect(ai.questions.single, ('What is Redis?', AssistantScope.myKnowledge));
    expect(find.text('What is Redis?'), findsOneWidget);
    expect(find.textContaining('in-memory cache', findRichText: true), findsOneWidget);
    expect(find.text('Sources'), findsOneWidget);

    await tester.tap(find.text('1  Redis'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, 'Redis'), findsOneWidget);
  });

  testWidgets('General AI sends the question without the notes', (tester) async {
    final ai = FakeAiRepository()
      ..assistantAnswer = const AssistantAnswer(answer: 'JWT is a signed token.', sources: [], provider: 'groq');
    await _openAssistant(tester, ai: ai);

    await tester.tap(find.text('General AI'));
    await tester.pumpAndSettle();
    await _ask(tester, 'What is JWT?');

    expect(ai.questions.single.$2, AssistantScope.general);
    expect(find.text('Sources'), findsNothing);
    await _closeApp(tester);
  });

  testWidgets('shows a failure and asks again', (tester) async {
    final ai = FakeAiRepository()..failuresLeft = 1;
    await _openAssistant(tester, ai: ai);

    await _ask(tester, 'What is Redis?');
    expect(find.text('AI unavailable right now.'), findsOneWidget);

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(ai.questions, hasLength(2));
    expect(find.text('Sources'), findsOneWidget);
    await _closeApp(tester);
  });

  testWidgets('a spent daily limit offers Premium, the per-minute one does not', (tester) async {
    final ai = FakeAiRepository()
      ..failuresLeft = 2
      ..failure = dailyAiLimit;
    await _openAssistant(tester, ai: ai);

    await _ask(tester, 'What is Redis?');
    expect(find.text('Daily AI limit of 50 requests reached. Try again tomorrow.'), findsOneWidget);
    expect(find.text('See Premium'), findsOneWidget);
    expect(find.text('Try again'), findsNothing);

    ai.failure = const ApiException('Too many AI requests.', statusCode: 429, limit: 'per_minute');
    await _ask(tester, 'And Kafka?');
    expect(find.text('Too many AI requests.'), findsOneWidget);
    expect(find.text('See Premium'), findsOneWidget, reason: 'only under the first answer');
    expect(find.text('Try again'), findsOneWidget);
    await _closeApp(tester);
  });

  testWidgets('saves an answer as a note', (tester) async {
    final notes = FakeNotesRepository([testNote(id: 'n1', title: 'Redis')]);
    await _openAssistant(tester, notes: notes);

    await _ask(tester, 'What is Redis?');
    await tester.tap(find.byTooltip('Save as note'));
    await tester.pumpAndSettle();

    expect(notes.lastCreate, containsPair('title', 'What is Redis?'));
    expect(notes.lastCreate!['content'], contains('Sources: Redis'));
    expect(find.text('Saved as a note'), findsOneWidget);
    await _closeApp(tester);
  });
}
