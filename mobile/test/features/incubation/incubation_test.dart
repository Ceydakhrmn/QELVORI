import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qelvori/features/guest/data/guest_local_data.dart';
import 'package:qelvori/features/guest/data/local_repositories.dart';
import 'package:qelvori/features/guest/domain/guest_limits.dart';
import 'package:qelvori/features/incubation/presentation/incubation_badge.dart';
import 'package:qelvori/features/notes/domain/note.dart';

import '../../support/app_harness.dart';
import '../../support/fakes.dart';

void main() {
  Future<void> openMenu(WidgetTester tester) async {
    await tester.tap(find.byTooltip('More options').first);
    await tester.pumpAndSettle();
  }

  testWidgets('"Incubate (3 days)" adds Day 1 right away and shows the progress', (tester) async {
    reduceMotion(tester);
    final notes = FakeNotesRepository([
      testNote(id: 'n1', title: 'Walk buddies', content: 'Neighbours walk together.'),
    ]);
    await pumpSignedInApp(tester, notes: notes);
    await openNoteCard(tester, 'Walk buddies');

    await openMenu(tester);
    expect(find.text('Stop incubation'), findsNothing);
    await tester.tap(find.text('Incubate (3 days)'));
    await tester.pumpAndSettle();

    expect(notes.calls, contains('incubate:n1'));
    final content = tester.widget<TextField>(find.byType(TextField).at(1)).controller!.text;
    expect(content, startsWith('Neighbours walk together.\n\n---\n\n## Day 1 · Problem & audience'));
    expect(find.text('Day 1 is in. Vori adds the next layer tomorrow.'), findsOneWidget);
    expect(find.text('Incubating · 1/3'), findsOneWidget);
    expect(find.textContaining('Next layer in 2'), findsOneWidget);

    // now the menu offers to stop (after the first message has gone)
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await openMenu(tester);
    expect(find.text('Incubate (3 days)'), findsNothing);
    await tester.tap(find.text('Stop incubation'));
    await tester.pumpAndSettle();
    expect(notes.calls, contains('stop-incubation:n1'));
    expect(find.text('Incubating · 1/3'), findsNothing);
    expect(find.text('Incubation stopped. The layers so far stay in the note.'), findsOneWidget);
    // the layer stays
    expect(notes.notes.single.content, contains('## Day 1'));
  });

  testWidgets('an empty note is not incubated', (tester) async {
    final notes = FakeNotesRepository([testNote(id: 'n1', title: 'Blank', content: '')]);
    await pumpSignedInApp(tester, notes: notes);
    await openNoteCard(tester, 'Blank');

    await openMenu(tester);
    await tester.tap(find.text('Incubate (3 days)'));
    await tester.pumpAndSettle();

    expect(find.text('Write the idea first, then let it incubate.'), findsOneWidget);
    expect(notes.calls, isNot(contains('incubate:n1')));
  });

  testWidgets('note cards wear Vori\'s badge: incubating and done', (tester) async {
    await pumpSignedInApp(
      tester,
      notes: FakeNotesRepository([
        testNote(
          id: 'a',
          title: 'Growing',
          incubationStage: 1,
          nextIncubationAt: DateTime.now().add(const Duration(hours: 20)),
        ),
        testNote(id: 'b', title: 'Ready', incubationStage: 3),
        testNote(id: 'c', title: 'Plain'),
      ]),
    );

    await scrollTo(tester, find.text('Plain'));
    expect(find.text('Incubating · 1/3'), findsOneWidget);
    expect(find.text('Incubated · 3/3'), findsOneWidget);
    expect(find.byType(VoriFace), findsNWidgets(2));
    expect(find.bySemanticsLabel(RegExp('Idea incubating, 1 of 3 layers')), findsOneWidget);
  });

  testWidgets('when the notes load, the app asks for layers that came due, once', (tester) async {
    final notes = FakeNotesRepository([
      testNote(
        id: 'due',
        title: 'Due idea',
        content: 'Idea',
        incubationStage: 1,
        nextIncubationAt: DateTime.now().subtract(const Duration(hours: 3)),
      ),
      testNote(
        id: 'later',
        title: 'Later idea',
        incubationStage: 1,
        nextIncubationAt: DateTime.now().add(const Duration(hours: 3)),
      ),
    ]);
    await pumpSignedInApp(tester, notes: notes);

    expect(notes.calls.where((c) => c.startsWith('incubate-step')), ['incubate-step:due']);
    // the lists reload and show the new stage
    await scrollTo(tester, find.text('Incubating · 2/3'));
    expect(find.text('Incubating · 2/3'), findsOneWidget);
    expect(notes.notes.firstWhere((n) => n.id == 'due').content, contains('## Day 2 · Technical'));

    await goToTab(tester, 'Knowledge');
    await goToTab(tester, 'Home');
    expect(notes.calls.where((c) => c.startsWith('incubate-step')), hasLength(1));
  });

  test('guests need an account to incubate', () async {
    final limits = <GuestFeature>[];
    final local = LocalNotesRepository(GuestLocalData(), limits.add);

    await expectLater(local.startIncubation('x'), throwsA(isA<GuestLimitException>()));
    expect(limits, [GuestFeature.incubator]);
    expect(GuestFeature.incubator.reason, contains('needs an account'));
  });

  test('the incubation fields come from the server and go back with the note', () {
    final note = Note.fromJson({
      'id': 'n1',
      'title': 'Idea',
      'content': 'x',
      'createdAt': '2026-12-03T08:00:00Z',
      'updatedAt': '2026-12-03T08:00:00Z',
      'incubationStage': 2,
      'nextIncubationAt': '2026-12-04T08:00:00Z',
    });

    expect(note.incubationStage, 2);
    expect(note.isIncubating, isTrue);
    expect(note.incubationDueAt(DateTime.utc(2026, 12, 4, 9)), isTrue);
    expect(note.incubationDueAt(DateTime.utc(2026, 12, 4, 7)), isFalse);
    expect(Note.fromJson(note.toJson()).nextIncubationAt, note.nextIncubationAt);
  });

  test('labels', () {
    final now = DateTime(2026, 12, 3, 9);
    Note at(int stage, Duration? inHow) =>
        testNote(incubationStage: stage, nextIncubationAt: inHow == null ? null : now.add(inHow));

    expect(incubationLabel(1), 'Incubating · 1/3');
    expect(incubationLabel(3), 'Incubated · 3/3');
    expect(nextLayerLabel(at(1, const Duration(hours: 23, minutes: 40)), now), 'Next layer in 24 h');
    expect(nextLayerLabel(at(2, const Duration(minutes: 12)), now), 'Next layer in 12 min');
    expect(nextLayerLabel(at(2, const Duration(minutes: -5)), now), 'Next layer any moment');
    expect(nextLayerLabel(at(3, null), now), 'All 3 layers are in');
  });
}
