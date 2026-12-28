import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qelvori/core/network/api_exception.dart';
import 'package:qelvori/features/cv_tailor/data/cv_pickers.dart';
import 'package:qelvori/features/cv_tailor/domain/cv_tailoring.dart';
import 'package:qelvori/features/notes/data/note_sharer.dart';

import '../../support/app_harness.dart';
import '../../support/fakes.dart';

class _FakePickers extends CvPickers {
  final List<String> asked = [];

  @override
  Future<CvUpload?> picture(PictureSource source) async {
    asked.add(source.name);
    return CvUpload(name: 'posting.png', bytes: Uint8List.fromList([0x89, 0x50]));
  }

  @override
  Future<CvUpload?> cvFile() async {
    asked.add('file');
    return CvUpload(name: 'my-cv.pdf', bytes: Uint8List.fromList(List.filled(2048, 1)));
  }
}

void main() {
  Future<void> openTailor(WidgetTester tester) async {
    await goToTab(tester, 'Knowledge');
    await tester.tap(find.text('CV Tailor'));
    await tester.pumpAndSettle();
  }

  Finder button(String label) => find.widgetWithText(FilledButton, label);

  /// A button on the card of edit [id], scrolled into view first.
  Future<void> tapOnCard(WidgetTester tester, String id, String label) async {
    final card = find.byKey(ValueKey(id));
    await scrollTo(tester, card);
    await tapVisible(tester, find.descendant(of: card, matching: find.widgetWithText(OutlinedButton, label)));
  }

  FakeNotesRepository notesWithCv() => FakeNotesRepository([
    testNote(id: 'cv', title: 'My CV', content: sampleCv),
    testNote(id: 'other', title: 'Groceries', content: 'Milk'),
  ]);

  Future<void> fillAndTailor(WidgetTester tester) async {
    await tester.enterText(find.byKey(const ValueKey('posting-text')), 'Backend Engineer: Java, Spring Boot.');
    await tester.tap(find.text('Choose the note with your CV'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('My CV').last);
    await tester.pumpAndSettle();
    await tester.tap(button('Tailor my CV'));
    await tester.pumpAndSettle();
  }

  testWidgets('from Knowledge: a posting and a CV note give Vori\'s score and the suggested changes', (tester) async {
    reduceMotion(tester);
    final ai = FakeAiRepository();
    await pumpSignedInApp(tester, notes: notesWithCv(), ai: ai);
    await openTailor(tester);

    expect(find.text('Step 1 of 3 · Posting and CV'), findsOneWidget);
    // nothing to send yet
    expect(tester.widget<FilledButton>(button('Tailor my CV')).onPressed, isNull);
    expect(find.text('Add the job posting to continue.'), findsOneWidget);

    await fillAndTailor(tester);

    final input = ai.cvInputs.single;
    expect(input.jobPostingText, 'Backend Engineer: Java, Spring Boot.');
    expect(input.cvMarkdown, sampleCv);
    expect(find.text('Step 2 of 3 · Review the changes'), findsOneWidget);
    expect(find.text('Backend Engineer (Java)'), findsOneWidget);
    expect(find.text('60%'), findsOneWidget);
    expect(find.text('Keyword match · up to 80% with every change'), findsOneWidget);
    expect(find.text('Kubernetes'), findsOneWidget);
    expect(find.text('REST API'), findsOneWidget);
    expect(find.text('3 suggested changes · 0 accepted'), findsOneWidget);
    expect(find.text('Backend developer who builds reliable web services.'), findsOneWidget);
    expect(find.text('Java backend developer who builds reliable REST API services.'), findsOneWidget);
    expect(find.text('The posting asks for REST API work in Java.'), findsOneWidget);
    // nothing wrong with the CV's form: no ATS check
    expect(find.text('ATS check'), findsNothing);
  });

  testWidgets('the ATS check lists what the CV\'s form needs', (tester) async {
    reduceMotion(tester);
    final ai = FakeAiRepository()
      ..cvAnswer = CvTailoring(
        role: 'Backend Engineer (Java)',
        keywords: const ['Java'],
        matchScoreBefore: 100,
        matchScoreAfter: 100,
        missingKeywords: const [],
        edits: const [],
        originalCvMarkdown: sampleCv,
        tailoredFullMarkdown: sampleCv,
        atsWarnings: const ['Skills are rated with stars; list them as plain text.', 'Add a link to GitHub.'],
      );
    await pumpSignedInApp(tester, notes: notesWithCv(), ai: ai);
    await openTailor(tester);
    await fillAndTailor(tester);

    expect(find.text('ATS check'), findsOneWidget);
    expect(find.text('Skills are rated with stars; list them as plain text.'), findsOneWidget);
    expect(find.text('Add a link to GitHub.'), findsOneWidget);
  });

  testWidgets('a gap left in an accepted change is pointed out before the CV is built', (tester) async {
    reduceMotion(tester);
    final notes = notesWithCv();
    final ai = FakeAiRepository();
    final sample = sampleCvTailoring();
    final bullet = sample.edits[1];
    ai.cvAnswer = CvTailoring(
      role: sample.role,
      keywords: sample.keywords,
      matchScoreBefore: sample.matchScoreBefore,
      matchScoreAfter: sample.matchScoreAfter,
      missingKeywords: sample.missingKeywords,
      edits: [
        sample.edits[0],
        CvEdit(
          id: bullet.id,
          section: bullet.section,
          originalText: bullet.originalText,
          suggestedText: 'Built Java REST API services for the payments team, [X% faster] responses.',
          reason: bullet.reason,
          start: bullet.start,
          end: bullet.end,
        ),
        sample.edits[2],
      ],
      originalCvMarkdown: sampleCv,
      tailoredFullMarkdown: '',
    );
    await pumpSignedInApp(tester, notes: notes, ai: ai);
    await openTailor(tester);
    await fillAndTailor(tester);

    await tester.tap(find.text('Accept all'));
    await tester.pumpAndSettle();
    await tester.tap(button('Build my CV · 3 changes'));
    await tester.pumpAndSettle();

    expect(find.text('Fill in the gaps first?'), findsOneWidget);
    expect(find.textContaining('[X% faster]'), findsWidgets);
    await tester.tap(find.text('Go back'));
    await tester.pumpAndSettle();
    // nothing saved; still reviewing
    expect(notes.lastCreate, isNull);
    expect(find.text('Step 2 of 3 · Review the changes'), findsOneWidget);

    await tester.tap(button('Build my CV · 3 changes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Build anyway'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('cv-build-note')));
    await tester.pumpAndSettle();
    expect(notes.lastCreate!['content'] as String, contains('[X% faster] responses.'));
  });

  testWidgets('accept, reject and own words; only the accepted changes reach the new note', (tester) async {
    reduceMotion(tester);
    final notes = notesWithCv();
    await pumpSignedInApp(tester, notes: notes);
    await openTailor(tester);
    await fillAndTailor(tester);

    // accept the summary: REST API is in now
    await tapOnCard(tester, 'e1', 'Accept');
    await tester.drag(mainScrollable, const Offset(0, 2000));
    await tester.pumpAndSettle();
    expect(find.text('80%'), findsOneWidget);
    expect(find.text('60%'), findsOneWidget);
    expect(find.text('REST API'), findsNothing);
    expect(find.text('3 suggested changes · 1 accepted'), findsOneWidget);

    // reject the bullet
    await tapOnCard(tester, 'e2', 'Reject');
    expect(find.text('Rejected'), findsOneWidget);

    // the skills line in the user's own words
    await tapOnCard(tester, 'e3', 'Edit');
    await tester.enterText(find.widgetWithText(TextField, 'Your words'), 'Java, Spring Boot, Docker, Python, Git');
    await tapVisible(tester, button('Use my words'));
    expect(find.text('Java, Spring Boot, Docker, Python, Git'), findsOneWidget);
    expect(find.text('Your words'), findsNWidgets(2));
    expect(button('Build my CV · 2 changes'), findsOneWidget);

    await tester.tap(button('Build my CV · 2 changes'));
    await tester.pumpAndSettle();
    // Vori asks first; nothing is made yet
    expect(find.text('How should Vori prepare your CV?'), findsOneWidget);
    expect(find.text('Only the 2 changes you accepted are used.'), findsOneWidget);
    expect(notes.lastCreate, isNull);
    await tester.tap(find.text('Save as a note'));
    await tester.pumpAndSettle();

    expect(notes.calls, contains('create:CV · Backend Engineer (Java)'));
    final content = notes.lastCreate!['content'] as String;
    expect(content, contains('Java backend developer who builds reliable REST API services.'));
    expect(content, contains('- Wrote services in Java for the payments team.'));
    expect(content, contains('Java, Spring Boot, Docker, Python, Git'));
    expect(content, startsWith('# Ceyda Kahraman\n\n## Summary'));
    // the editor opens on it
    expect(find.text('Your tailored CV is saved as a new note. Edit or share it here.'), findsOneWidget);
    expect(find.byTooltip('More options'), findsOneWidget);
  });

  testWidgets('a picture of the posting and an uploaded CV file go to the server', (tester) async {
    reduceMotion(tester);
    final ai = FakeAiRepository();
    final pickers = _FakePickers();
    await pumpSignedInApp(
      tester,
      notes: notesWithCv(),
      ai: ai,
      overrides: [cvPickersProvider.overrideWithValue(pickers)],
    );
    await openTailor(tester);

    await tester.tap(find.text('Picture'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Camera'));
    await tester.pumpAndSettle();
    expect(find.text('posting.png'), findsOneWidget);

    await tester.tap(find.text('Upload'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Upload a PDF, DOCX or Markdown file'));
    await tester.pumpAndSettle();
    expect(find.text('my-cv.pdf'), findsOneWidget);
    expect(find.text('2 KB'), findsOneWidget);

    await tester.tap(button('Tailor my CV'));
    await tester.pumpAndSettle();

    expect(pickers.asked, ['camera', 'file']);
    final input = ai.cvInputs.single;
    expect(input.jobPostingImage!.name, 'posting.png');
    expect(input.jobPostingText, isNull);
    expect(input.cvFile!.name, 'my-cv.pdf');
    expect(input.cvMarkdown, isNull);
  });

  testWidgets('while Vori reads, then an error keeps the inputs', (tester) async {
    reduceMotion(tester);
    final ai = FakeAiRepository()
      ..cvGate = Completer<void>()
      ..failuresLeft = 1;
    await pumpSignedInApp(tester, notes: notesWithCv(), ai: ai);
    await openTailor(tester);

    await tester.tap(find.text('Paste'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('posting-text')), 'Java role');
    await tester.enterText(find.byKey(const ValueKey('cv-text')), sampleCv);
    await tester.pump();
    await tester.tap(button('Tailor my CV'));
    await tester.pump();
    expect(find.text('Vori is reading the posting and your CV…'), findsOneWidget);

    ai.cvGate!.complete();
    await tester.pumpAndSettle();
    expect(find.text('AI unavailable right now.'), findsOneWidget);
    expect(find.text('Java role'), findsOneWidget);

    // back from the review returns to the inputs
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.tap(button('Tailor my CV'));
    await tester.pumpAndSettle();
    expect(find.text('Step 2 of 3 · Review the changes'), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Step 1 of 3 · Posting and CV'), findsOneWidget);
    expect(find.text('Java role'), findsOneWidget);
  });

  testWidgets('a slow answer says so instead of blaming the connection', (tester) async {
    reduceMotion(tester);
    final ai = FakeAiRepository()
      ..failuresLeft = 1
      // what the app gets when the server takes longer than the app waits
      ..failure = ApiException.from(
        DioException(
          requestOptions: RequestOptions(path: '/ai/cv/tailor'),
          type: DioExceptionType.receiveTimeout,
        ),
      );
    await pumpSignedInApp(tester, notes: notesWithCv(), ai: ai);
    await openTailor(tester);
    await fillAndTailor(tester);

    expect(find.text('This is taking longer than usual. Please try again in a moment.'), findsOneWidget);
    expect(find.textContaining('Could not reach the server'), findsNothing);
    // still on the inputs, ready to try again
    expect(find.text('Step 1 of 3 · Posting and CV'), findsOneWidget);
  });

  testWidgets('a note that is not a CV is caught before it uses an AI use', (tester) async {
    reduceMotion(tester);
    final ai = FakeAiRepository();
    final notes = FakeNotesRepository([
      testNote(
        id: 'plans',
        title: 'Weekend',
        content:
            'Saturday: farmers market, then a long walk by the sea with the dog. Sunday: finish the book, '
            'call grandma, cook lentil soup for the week and water the plants on the balcony.',
      ),
      testNote(id: 'cv', title: 'My CV', content: sampleCv),
    ]);
    await pumpSignedInApp(tester, notes: notes, ai: ai);
    await openTailor(tester);

    await tester.enterText(find.byKey(const ValueKey('posting-text')), 'Backend Engineer: Java, Spring Boot.');
    await tester.tap(find.text('Choose the note with your CV'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Weekend').last);
    await tester.pumpAndSettle();
    await tester.tap(button('Tailor my CV'));
    await tester.pumpAndSettle();

    expect(find.text('This doesn\'t look like a CV'), findsOneWidget);
    expect(ai.cvInputs, isEmpty);

    // choosing another note opens the list again
    await tester.tap(find.text('Choose another note'));
    await tester.pumpAndSettle();
    expect(find.text('Which note is your CV?'), findsOneWidget);
    await tester.tap(find.text('My CV').last);
    await tester.pumpAndSettle();
    expect(ai.cvInputs, isEmpty);

    // a real CV goes through without a question
    await tester.tap(button('Tailor my CV'));
    await tester.pumpAndSettle();
    expect(find.text('This doesn\'t look like a CV'), findsNothing);
    expect(ai.cvInputs.single.cvMarkdown, sampleCv);
  });

  testWidgets('pasted text that is not a CV can still be sent on purpose', (tester) async {
    reduceMotion(tester);
    final ai = FakeAiRepository();
    await pumpSignedInApp(tester, notes: notesWithCv(), ai: ai);
    await openTailor(tester);

    await tester.tap(find.text('Paste'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('posting-text')), 'Java role');
    await tester.enterText(find.byKey(const ValueKey('cv-text')), 'Milk, eggs, bread');
    await tester.pump();
    await tester.tap(button('Tailor my CV'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Go back'));
    await tester.pumpAndSettle();
    expect(ai.cvInputs, isEmpty);
    expect(find.text('Step 1 of 3 · Posting and CV'), findsOneWidget);
    expect(find.text('Milk, eggs, bread'), findsOneWidget);

    await tester.tap(button('Tailor my CV'));
    await tester.pumpAndSettle();
    await tester.tap(button('Use it anyway'));
    await tester.pumpAndSettle();
    expect(ai.cvInputs.single.cvMarkdown, 'Milk, eggs, bread');
    expect(find.text('Step 2 of 3 · Review the changes'), findsOneWidget);
  });

  testWidgets('a spent daily limit offers Premium in the message', (tester) async {
    reduceMotion(tester);
    final ai = FakeAiRepository()
      ..failuresLeft = 1
      ..failure = dailyAiLimit;
    await pumpSignedInApp(tester, notes: notesWithCv(), ai: ai);
    await openTailor(tester);
    await fillAndTailor(tester);

    expect(find.text('Daily AI limit of 50 requests reached. Try again tomorrow.'), findsOneWidget);
    expect(find.widgetWithText(SnackBarAction, 'See Premium'), findsOneWidget);
    expect(find.text('Step 1 of 3 · Posting and CV'), findsOneWidget);
  });

  testWidgets('a note can be shared from the editor menu', (tester) async {
    final shared = <String>[];
    await pumpSignedInApp(
      tester,
      notes: FakeNotesRepository([testNote(id: 'n1', title: 'CV · Backend', content: '## Summary\n\nJava.')]),
      overrides: [
        noteSharerProvider.overrideWithValue(({required title, required text}) async => shared.add('$title|$text')),
      ],
    );
    await openNoteCard(tester, 'CV · Backend');

    await tester.tap(find.byTooltip('More options').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Share'));
    await tester.pumpAndSettle();

    expect(shared, ['CV · Backend|# CV · Backend\n\n## Summary\n\nJava.']);
  });
}
