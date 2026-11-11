import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qelvori/features/notes/domain/note.dart';
import 'package:qelvori/features/organize/domain/folder.dart';

import '../../support/app_harness.dart';
import '../../support/fakes.dart';

Future<FakeNotesRepository> _pumpSignedIn(
  WidgetTester tester,
  FakeNotesRepository notes, {
  FakeFoldersRepository? folders,
  FakeTagsRepository? tags,
}) async {
  await pumpSignedInApp(tester, notes: notes, folders: folders, tags: tags);
  return notes;
}

void main() {
  testWidgets('shows notes with a preview of their content', (tester) async {
    await _pumpSignedIn(
      tester,
      FakeNotesRepository([
        testNote(id: 'a', title: 'Redis', content: '# Cache\nIn-memory store'),
        testNote(id: 'b', title: 'Flutter'),
      ]),
    );

    expect(find.text('Redis'), findsOneWidget);
    expect(find.text('Flutter'), findsOneWidget);
    expect(find.textContaining('Cache · In-memory store'), findsOneWidget);
  });

  testWidgets('shows an empty state', (tester) async {
    await _pumpSignedIn(tester, FakeNotesRepository());

    expect(find.text('No notes yet'), findsOneWidget);
  });

  testWidgets('toggles a favorite', (tester) async {
    final notes = await _pumpSignedIn(tester, FakeNotesRepository([testNote(id: 'a')]));

    await tester.tap(find.byIcon(Icons.star_border));
    await tester.pumpAndSettle();

    expect(notes.calls, contains('favorite:a:true'));
    expect(find.byIcon(Icons.star), findsOneWidget);
  });

  testWidgets('swiping moves a note to the trash with undo', (tester) async {
    final notes = await _pumpSignedIn(tester, FakeNotesRepository([testNote(id: 'a', title: 'Old idea')]));

    await tester.drag(find.text('Old idea'), const Offset(-600, 0));
    await tester.pumpAndSettle();

    expect(notes.calls, contains('trash:a'));
    expect(find.text('"Old idea" moved to trash'), findsOneWidget);
    expect(find.text('Undo'), findsOneWidget);

    // the message goes away on its own
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('"Old idea" moved to trash'), findsNothing);
  });

  testWidgets('new note opens the editor and saves what is typed', (tester) async {
    final notes = await _pumpSignedIn(tester, FakeNotesRepository());

    await tester.tap(find.text('New note'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Title'), 'Spring Boot');
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(notes.calls, contains('create:Spring Boot'));
    expect(find.text('Saved'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Spring Boot'), findsOneWidget);
  });

  testWidgets('signing out returns to the login screen', (tester) async {
    await _pumpSignedIn(tester, FakeNotesRepository());

    await tester.tap(find.byTooltip('Account'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets('archiving a note moves it to the archive', (tester) async {
    final notes = await _pumpSignedIn(
      tester,
      FakeNotesRepository([testNote(id: 'a', title: 'Old idea'), testNote(id: 'b', title: 'Keep')]),
    );

    await tester.tap(find.byTooltip('More options').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Archive'));
    await tester.pumpAndSettle();

    expect(notes.calls, contains('archive:a:true'));
    expect(find.text('Old idea'), findsNothing);
    expect(find.text('"Old idea" archived'), findsOneWidget);

    await openDrawer(tester);
    await tester.tap(find.text('Archive'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(AppBar, 'Archive'), findsOneWidget);
    expect(find.text('Old idea'), findsOneWidget);
    expect(find.text('Keep'), findsNothing);
    expect(find.text('New note'), findsNothing);
  });

  testWidgets('undo brings an archived note back', (tester) async {
    final notes = await _pumpSignedIn(tester, FakeNotesRepository([testNote(id: 'a', title: 'Old idea')]));

    await tester.tap(find.byTooltip('More options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Archive'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();

    expect(notes.calls, containsAllInOrder(['archive:a:true', 'archive:a:false']));
    expect(find.text('Old idea'), findsOneWidget);
  });

  testWidgets('the favorites view only lists starred notes', (tester) async {
    await _pumpSignedIn(
      tester,
      FakeNotesRepository([testNote(id: 'a', title: 'Starred', favorite: true), testNote(id: 'b', title: 'Plain')]),
    );

    await openDrawer(tester);
    await tester.tap(find.text('Favorites'));
    await tester.pumpAndSettle();

    expect(find.text('Starred'), findsOneWidget);
    expect(find.text('Plain'), findsNothing);

    // unstarring takes it out of the view
    await tester.tap(find.byIcon(Icons.star));
    await tester.pumpAndSettle();
    expect(find.text('Starred'), findsNothing);
    expect(find.text('No favorites yet'), findsOneWidget);
  });

  testWidgets('choosing a folder shows its notes, and new notes go in it', (tester) async {
    final notes = await _pumpSignedIn(
      tester,
      FakeNotesRepository([testNote(id: 'a', title: 'In folder', folderId: 'f1'), testNote(id: 'b', title: 'Loose')]),
      folders: FakeFoldersRepository([const Folder(id: 'f1', name: 'Work')]),
    );

    await openDrawer(tester);
    await tester.tap(find.text('Work'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(AppBar, 'Work'), findsOneWidget);
    expect(find.text('In folder'), findsOneWidget);
    expect(find.text('Loose'), findsNothing);

    await tester.tap(find.text('New note'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(ActionChip, 'Work'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'Title'), 'Meeting');
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(notes.lastCreate, containsPair('folderId', 'f1'));
  });

  testWidgets('choosing a tag shows the notes with that tag', (tester) async {
    const tag = NoteTag(id: 't1', name: 'redis');
    await _pumpSignedIn(
      tester,
      FakeNotesRepository([
        testNote(id: 'a', title: 'Tagged', tags: [tag]),
        testNote(id: 'b', title: 'Other'),
      ]),
      tags: FakeTagsRepository([tag]),
    );

    expect(find.textContaining('#redis'), findsOneWidget);

    await openDrawer(tester);
    await tester.tap(find.text('redis'));
    await tester.pumpAndSettle();

    expect(find.text('Tagged'), findsOneWidget);
    expect(find.text('Other'), findsNothing);
  });

  testWidgets('creates, renames and deletes a folder from the menu', (tester) async {
    final folders = FakeFoldersRepository();
    await _pumpSignedIn(tester, FakeNotesRepository(), folders: folders);

    await openDrawer(tester);
    expect(find.text('No folders yet'), findsOneWidget);
    await tester.tap(find.byTooltip('New folder'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Name'), 'Work');
    await tester.pump();
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();
    expect(find.text('Work'), findsOneWidget);

    // open it, then rename it: the title follows
    await tester.tap(find.text('Work'));
    await tester.pumpAndSettle();
    await openDrawer(tester);
    await tester.tap(find.byTooltip('Options for Work'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rename'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Name'), 'Job');
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(folders.calls, contains('rename:f1:Job'));

    // deleting the open folder goes back to all notes
    await tester.tap(find.byTooltip('Options for Job'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Delete "Job"?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(folders.calls, contains('delete:f1'));
    expect(find.text('No folders yet'), findsOneWidget);
    Navigator.of(tester.element(find.text('No folders yet'))).pop();
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Notes'), findsOneWidget);
  });
}
