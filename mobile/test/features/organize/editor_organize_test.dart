import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qelvori/features/notes/domain/note.dart';
import 'package:qelvori/features/organize/domain/folder.dart';

import '../../support/app_harness.dart';
import '../../support/fakes.dart';

void main() {
  testWidgets('moves a note to a folder and tags it from the editor', (tester) async {
    final notes = FakeNotesRepository([testNote(id: 'n1', title: 'Redis')]);
    final tags = FakeTagsRepository([const NoteTag(id: 't1', name: 'cache')]);
    await pumpSignedInApp(
      tester,
      notes: notes,
      folders: FakeFoldersRepository([const Folder(id: 'f1', name: 'Work')]),
      tags: tags,
    );

    await tester.tap(find.text('Redis'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(ActionChip, 'No folder'), findsOneWidget);

    await tester.tap(find.widgetWithText(ActionChip, 'Add tags'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Work'));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilterChip, 'cache'));
    await tester.pump();

    // a tag made on the spot is selected right away
    await tester.tap(find.text('New tag'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Name'), 'redis');
    await tester.pump();
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(ActionChip, 'Work'), findsOneWidget);
    expect(find.widgetWithText(ActionChip, '#cache'), findsOneWidget);
    expect(find.widgetWithText(ActionChip, '#redis'), findsOneWidget);

    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(notes.lastUpdate, {
      'title': 'Redis',
      'content': 'In-memory data store',
      'folderId': 'f1',
      'tagIds': ['t1', 't2'],
    });
    expect(tags.calls, ['create:redis']);
    expect(find.text('Saved'), findsOneWidget);
  });

  testWidgets('taking a note out of its folder sends no folder', (tester) async {
    final notes = FakeNotesRepository([testNote(id: 'n1', title: 'Redis', folderId: 'f1')]);
    await pumpSignedInApp(
      tester,
      notes: notes,
      folders: FakeFoldersRepository([const Folder(id: 'f1', name: 'Work')]),
    );

    await tester.tap(find.text('Redis'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ActionChip, 'Work'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'No folder'));
    await tester.pump();
    await tester.tap(find.text('Done'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(notes.lastUpdate, containsPair('folderId', null));
  });
}
