import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qelvori/features/ai/data/ai_repository.dart';
import 'package:qelvori/features/inversion/domain/inversion.dart';

import '../../support/app_harness.dart';
import '../../support/fake_http.dart';
import '../../support/fakes.dart';

/// Opens "Launch plan" in the editor and picks "Opposite universe" from its menu.
Future<void> _invert(
  WidgetTester tester, {
  required FakeNotesRepository notes,
  required FakeAiRepository ai,
  Size? screen,
}) async {
  reduceMotion(tester);
  await pumpSignedInApp(tester, notes: notes, ai: ai);
  if (screen != null) {
    tester.view.physicalSize = screen;
    tester.view.devicePixelRatio = 2;
    await tester.pumpAndSettle();
  }
  await openNoteCard(tester, 'Launch plan');
  await tester.tap(find.byTooltip('More options').first);
  await tester.pumpAndSettle();
  await tester.tap(find.text('Opposite universe'));
  await tester.pumpAndSettle();
}

FakeNotesRepository _launchPlan() =>
    FakeNotesRepository([testNote(id: 'n1', title: 'Launch plan', content: 'Users love it, so it will succeed.')]);

void main() {
  test('the inverted note is saved with its "# " line as the title', () {
    const inversion = Inversion(
      sourceTitle: 'Plan',
      title: 'Why it failed',
      invertedMarkdown: '# Why it failed\n\nNobody came.',
    );
    expect(inversion.asNote, (title: 'Why it failed', content: 'Nobody came.'));
    const untitled = Inversion(sourceTitle: 'Plan', title: '', invertedMarkdown: 'Just text');
    expect(untitled.asNote, (title: 'Opposite of Plan', content: 'Just text'));
  });

  test('a signed-in user sends only the note id', () async {
    final adapter = FakeHttpAdapter(
      (_) => jsonBody({'sourceTitle': 'Plan', 'title': 'Failure', 'invertedMarkdown': '# Failure\n\nIt broke.'}),
    );
    final repository = AiRepository(Dio(BaseOptions(baseUrl: 'http://api.test'))..httpClientAdapter = adapter);

    final inversion = await repository.invert(testNote(id: 'n1', title: 'Plan', content: 'It works'));

    final request = adapter.requests.single;
    expect(request.method, 'POST');
    expect(request.path, '/api/v1/ai/notes/n1/invert');
    expect(request.data, isNull);
    expect(inversion.title, 'Failure');
    expect(inversion.invertedMarkdown, '# Failure\n\nIt broke.');
  });

  testWidgets('the menu shows the note next to its opposite universe', (tester) async {
    final ai = FakeAiRepository()..inversionGate = Completer<void>();
    reduceMotion(tester);
    await pumpSignedInApp(tester, notes: _launchPlan(), ai: ai);
    await openNoteCard(tester, 'Launch plan');
    await tester.tap(find.byTooltip('More options').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Opposite universe'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Vori is turning your note inside out…'), findsOneWidget);
    ai.inversionGate!.complete();
    await tester.pumpAndSettle();

    expect(ai.inversions, ['n1']);
    expect(find.byKey(const ValueKey('original-pane')), findsOneWidget);
    expect(find.byKey(const ValueKey('inverted-pane')), findsOneWidget);
    expect(find.textContaining('Users love it', findRichText: true), findsOneWidget);
    expect(find.textContaining('The launch failed because nobody wanted it.', findRichText: true), findsOneWidget);
    // on a phone the original sits above its inversion
    final original = tester.getRect(find.byKey(const ValueKey('original-pane')));
    final inverted = tester.getRect(find.byKey(const ValueKey('inverted-pane')));
    expect(original.bottom, lessThanOrEqualTo(inverted.top));

    // one side at a time
    await tester.tap(find.text('Inverted'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('original-pane')), findsNothing);
    expect(find.byKey(const ValueKey('inverted-pane')), findsOneWidget);
  });

  testWidgets('a wide screen puts the two side by side', (tester) async {
    await _invert(tester, notes: _launchPlan(), ai: FakeAiRepository(), screen: const Size(2400, 1600));

    expect(find.text('Split'), findsNothing);
    final original = tester.getRect(find.byKey(const ValueKey('original-pane')));
    final inverted = tester.getRect(find.byKey(const ValueKey('inverted-pane')));
    expect(original.right, lessThanOrEqualTo(inverted.left));
  });

  testWidgets('"Save as new note" keeps the original and opens the new note', (tester) async {
    final notes = _launchPlan();
    final ai = FakeAiRepository();
    await _invert(tester, notes: notes, ai: ai);

    await tester.tap(find.text('Save as new note'));
    await tester.pumpAndSettle();

    expect(notes.notes, hasLength(2));
    final saved = notes.notes.firstWhere((note) => note.id != 'n1');
    expect(saved.title, 'Launch post-mortem');
    expect(saved.content, 'The launch failed because nobody wanted it.');
    expect(notes.notes.firstWhere((note) => note.id == 'n1').content, 'Users love it, so it will succeed.');
    expect(find.text('Saved as a new note'), findsOneWidget);
  });

  testWidgets('a failure can be tried again', (tester) async {
    final ai = FakeAiRepository()..failuresLeft = 1;
    await _invert(tester, notes: _launchPlan(), ai: ai);

    expect(find.text('AI unavailable right now.'), findsOneWidget);
    expect(find.text('Save as new note'), findsNothing);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(ai.inversions, ['n1', 'n1']);
    expect(find.text('Save as new note'), findsOneWidget);
  });

  testWidgets('an empty note is not inverted', (tester) async {
    final ai = FakeAiRepository();
    await _invert(
      tester,
      notes: FakeNotesRepository([testNote(id: 'n1', title: 'Launch plan', content: '')]),
      ai: ai,
    );

    expect(ai.inversions, isEmpty);
    expect(find.text('Write something first, then invert it.'), findsOneWidget);
  });
}
