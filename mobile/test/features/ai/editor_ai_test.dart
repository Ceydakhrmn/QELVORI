import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qelvori/app.dart';
import 'package:qelvori/features/ai/data/ai_repository.dart';
import 'package:qelvori/features/ai/domain/ai_operation.dart';
import 'package:qelvori/features/auth/data/auth_repository.dart';
import 'package:qelvori/features/notes/data/notes_repository.dart';
import 'package:qelvori/features/organize/data/folders_repository.dart';
import 'package:qelvori/features/organize/data/tags_repository.dart';
import 'package:qelvori/features/premium/data/premium_repository.dart';

import '../../support/app_harness.dart';
import '../../support/fakes.dart';

const _content = 'Redis is an in-memory data store.\n\nIt is used for caching.';

/// Signs in, opens the note and returns the editor's content field controller.
Future<TextEditingController> _openNote(
  WidgetTester tester,
  FakeNotesRepository notes,
  FakeAiRepository ai, {
  FakePremiumRepository? premium,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        authRepositoryProvider.overrideWithValue(FakeAuthRepository(signedIn: testUser)),
        notesRepositoryProvider.overrideWithValue(notes),
        foldersRepositoryProvider.overrideWithValue(FakeFoldersRepository()),
        tagsRepositoryProvider.overrideWithValue(FakeTagsRepository()),
        aiRepositoryProvider.overrideWithValue(ai),
        premiumRepositoryProvider.overrideWithValue(premium ?? FakePremiumRepository()),
      ],
      child: const QelvoriApp(),
    ),
  );
  await tester.pumpAndSettle();
  await openNoteCard(tester, 'Redis');
  return tester.widget<TextField>(find.byType(TextField).at(1)).controller!;
}

Future<void> _chooseAi(WidgetTester tester, String label) async {
  await tester.tap(find.text('Edit with AI'));
  await tester.pumpAndSettle();
  // some actions are also quick buttons under the note; pick the one in the menu
  final item = find.descendant(of: find.byType(BottomSheet), matching: find.text(label));
  // the menu is longer than the test screen
  await tester.ensureVisible(item);
  await tester.pumpAndSettle();
  await tester.tap(item);
  await tester.pumpAndSettle();
}

/// The Markdown preview starts short visibility timers; let them finish before the test ends.
Future<void> _closeApp(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  late FakeNotesRepository notes;
  late FakeAiRepository ai;

  setUp(() {
    notes = FakeNotesRepository([testNote(id: 'n1', title: 'Redis', content: _content)]);
    ai = FakeAiRepository();
  });

  testWidgets('whole note: asks first, previews, then replaces and saves', (tester) async {
    final content = await _openNote(tester, notes, ai);

    await _chooseAi(tester, 'Bullet points');
    expect(find.text('Apply to entire note?'), findsOneWidget);
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();

    expect(ai.calls.single, {
      'operation': AiOperation.bulletPoints,
      'noteId': 'n1',
      'selectedText': null,
      'question': null,
    });
    // previewed, the note is still unchanged
    expect(content.text, _content);
    expect(find.text('Replace'), findsOneWidget);

    await tester.tap(find.text('Replace'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(content.text, '- Fast\n- In memory');
    expect(notes.lastUpdate!['content'], '- Fast\n- In memory');
    await _closeApp(tester);
  });

  testWidgets('cancelling the confirmation sends nothing', (tester) async {
    await _openNote(tester, notes, ai);

    await _chooseAi(tester, 'Rewrite');
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(ai.calls, isEmpty);
  });

  testWidgets('selected text: no confirmation, result inserted after the selection', (tester) async {
    final content = await _openNote(tester, notes, ai);
    content.selection = const TextSelection(baseOffset: 0, extentOffset: 33);
    ai.answer = 'In-memory means data lives in RAM.';

    await _chooseAi(tester, 'Explain');

    expect(find.text('Apply to entire note?'), findsNothing);
    expect(ai.calls.single['selectedText'], 'Redis is an in-memory data store.');
    // an explanation can be inserted but should not replace the text
    expect(find.text('Replace'), findsNothing);

    await tester.tap(find.text('Insert'));
    await tester.pumpAndSettle();

    expect(
      content.text,
      'Redis is an in-memory data store.\n\nIn-memory means data lives in RAM.\n\nIt is used for caching.',
    );
    await _closeApp(tester);
  });

  testWidgets('ask AI sends the question', (tester) async {
    await _openNote(tester, notes, ai);

    await _chooseAi(tester, 'Ask AI');
    await tester.enterText(find.byType(TextField).last, 'What is it used for?');
    await tester.tap(find.text('Ask'));
    await tester.pumpAndSettle();

    expect(ai.calls.single['question'], 'What is it used for?');
    expect(ai.calls.single['operation'], AiOperation.ask);
    await _closeApp(tester);
  });

  testWidgets('shows a failure and retries', (tester) async {
    ai.failuresLeft = 1;
    await _openNote(tester, notes, ai);

    await _chooseAi(tester, 'Summarize');
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();

    expect(find.text("AI couldn't complete this request."), findsOneWidget);
    expect(find.text('AI unavailable right now.'), findsOneWidget);

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(ai.calls, hasLength(2));
    expect(find.text('Insert'), findsOneWidget);
    await _closeApp(tester);
  });

  testWidgets('when today\'s AI uses are spent, Premium is offered instead of trying again', (tester) async {
    ai
      ..failuresLeft = 1
      ..failure = dailyAiLimit;
    final premium = FakePremiumRepository();
    await _openNote(tester, notes, ai, premium: premium);

    await _chooseAi(tester, 'Summarize');
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();

    expect(find.text('Daily AI limit of 50 requests reached. Try again tomorrow.'), findsOneWidget);
    expect(find.text('Try again'), findsNothing);
    await tester.tap(find.text('See Premium'));
    await tester.pumpAndSettle();

    await scrollTo(tester, find.text('Notify me when it launches'));
    await tester.tap(find.text('Notify me when it launches'));
    await tester.pumpAndSettle();
    // the server learns the daily limit brought this user
    expect(premium.joined, [PremiumSource.dailyLimit]);
    await _closeApp(tester);
  });

  testWidgets('an empty note asks the user to write something first', (tester) async {
    notes = FakeNotesRepository([testNote(id: 'n1', title: 'Redis', content: '')]);
    await _openNote(tester, notes, ai);

    await tester.tap(find.text('Edit with AI'));
    await tester.pumpAndSettle();

    expect(find.text('Write something first, then ask AI about it.'), findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);
  });

  testWidgets('a quick action under the note skips the menu', (tester) async {
    await _openNote(tester, notes, ai);

    await tester.tap(find.widgetWithText(InkWell, 'Summarize'));
    await tester.pumpAndSettle();
    expect(find.text('Apply to entire note?'), findsOneWidget);
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();

    expect(ai.calls.single['operation'], AiOperation.summarize);
    expect(find.text('Insert'), findsOneWidget);
    await _closeApp(tester);
  });

  testWidgets('"Edit with AI" opens the full menu', (tester) async {
    await _openNote(tester, notes, ai);

    await tester.tap(find.text('Edit with AI'));
    await tester.pumpAndSettle();

    expect(find.text('On the whole note'), findsOneWidget);
    expect(
      find.descendant(of: find.byType(BottomSheet), matching: find.text('Make more professional')),
      findsOneWidget,
    );
  });
}
