import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qelvori/features/search/domain/search_hit.dart';

import '../../support/app_harness.dart';
import '../../support/fakes.dart';

void main() {
  test('splits a snippet into matched and plain parts', () {
    expect(splitMarks('Use <mark>Redis</mark> for <mark>cache</mark>.'), [
      (text: 'Use ', match: false),
      (text: 'Redis', match: true),
      (text: ' for ', match: false),
      (text: 'cache', match: true),
      (text: '.', match: false),
    ]);
    expect(splitMarks('no matches'), [(text: 'no matches', match: false)]);
  });

  testWidgets('searches while typing and opens a result', (tester) async {
    final search = FakeSearchRepository()
      ..hits = [
        const SearchHit(id: 'n1', title: 'Redis', snippet: 'An <mark>in-memory</mark> store', archived: false),
        const SearchHit(id: 'n2', title: 'Old cache notes', snippet: '', archived: true),
      ];
    await pumpSignedInApp(
      tester,
      notes: FakeNotesRepository([testNote(id: 'n1', title: 'Redis', content: 'An in-memory store')]),
      search: search,
    );

    await tester.tap(find.text('Search notes...'));
    await tester.pumpAndSettle();
    expect(find.text('Type to search the titles and text of your notes.'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'mem');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(find.byType(TextField), 'memory');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    // only the last text is searched
    expect(search.queries, ['memory']);
    expect(find.text('Redis'), findsOneWidget);
    expect(find.textContaining('in-memory', findRichText: true), findsOneWidget);
    expect(find.byTooltip('Archived'), findsOneWidget);

    await tester.tap(find.text('Redis'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, 'Redis'), findsOneWidget);
  });

  testWidgets('says when nothing matches', (tester) async {
    await pumpSignedInApp(tester, notes: FakeNotesRepository(), search: FakeSearchRepository());

    await tester.tap(find.text('Search notes...'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'kafka');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(find.text('No notes match "kafka".'), findsOneWidget);
  });
}
