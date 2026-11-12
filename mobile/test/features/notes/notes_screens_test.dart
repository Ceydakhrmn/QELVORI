import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qelvori/features/home/presentation/home_screen.dart';
import 'package:qelvori/features/notes/domain/note.dart';
import 'package:qelvori/features/organize/domain/folder.dart';

import '../../support/app_harness.dart';
import '../../support/fakes.dart';

void main() {
  group('home', () {
    testWidgets('greets the user and shows the latest notes', (tester) async {
      await pumpSignedInApp(
        tester,
        notes: FakeNotesRepository([
          for (var i = 1; i <= 7; i++)
            testNote(id: 'n$i', title: 'Note $i', content: i == 1 ? '# Cache\nIn-memory store' : ''),
        ]),
      );

      expect(find.textContaining(', Ceyda 👋'), findsOneWidget);
      expect(find.text('Ask your AI assistant'), findsOneWidget);
      expect(find.text('Recent notes'), findsOneWidget);
      expect(find.textContaining('Cache · In-memory store'), findsOneWidget);
      // only the latest few
      await tester.scrollUntilVisible(find.text('Note 5'), 300, scrollable: find.byType(Scrollable).first);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -2000));
      await tester.pumpAndSettle();
      expect(find.text('Note 6'), findsNothing);
    });

    test('greeting follows the time of day', () {
      expect(greeting(DateTime(2026, 1, 1, 8)), 'Good morning');
      expect(greeting(DateTime(2026, 1, 1, 14)), 'Good afternoon');
      expect(greeting(DateTime(2026, 1, 1, 21)), 'Good evening');
      expect(greeting(DateTime(2026, 1, 1, 2)), 'Good evening');
    });

    testWidgets('shows a starting point when there are no notes', (tester) async {
      await pumpSignedInApp(tester, notes: FakeNotesRepository());

      expect(find.text('No notes yet'), findsOneWidget);
      expect(find.text('Write a note'), findsOneWidget);
    });

    testWidgets('the assistant card says what is coming', (tester) async {
      await pumpSignedInApp(tester, notes: FakeNotesRepository());

      await tester.tap(find.text('Ask your AI assistant'));
      await tester.pump();

      expect(find.text('Coming next: an assistant that answers from your own notes.'), findsOneWidget);
    });

    testWidgets('the + button writes a new note and saves it', (tester) async {
      final notes = FakeNotesRepository();
      await pumpSignedInApp(tester, notes: notes);

      await tester.tap(find.byTooltip('New note'));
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

    testWidgets('toggles a favorite and swipes a note into the trash', (tester) async {
      final notes = FakeNotesRepository([testNote(id: 'a', title: 'Old idea'), testNote(id: 'b', title: 'Keep')]);
      await pumpSignedInApp(tester, notes: notes);

      await tester.tap(find.byTooltip('Add to favorites').last);
      await tester.pumpAndSettle();
      expect(notes.calls, contains('favorite:b:true'));
      expect(find.byTooltip('Remove from favorites'), findsOneWidget);

      await tester.drag(find.text('Old idea'), const Offset(-600, 0));
      await tester.pumpAndSettle();
      expect(notes.calls, contains('trash:a'));
      expect(find.text('"Old idea" moved to trash'), findsOneWidget);

      // the message goes away on its own
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(find.text('"Old idea" moved to trash'), findsNothing);
    });

    testWidgets('archiving moves a note to the archive, and undo brings it back', (tester) async {
      final notes = FakeNotesRepository([testNote(id: 'a', title: 'Old idea'), testNote(id: 'b', title: 'Keep')]);
      await pumpSignedInApp(tester, notes: notes);

      await tester.tap(find.byTooltip('More options').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Archive'));
      await tester.pumpAndSettle();

      expect(notes.calls, contains('archive:a:true'));
      expect(find.text('Old idea'), findsNothing);

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(notes.calls, contains('archive:a:false'));
      expect(find.text('Old idea'), findsOneWidget);
    });
  });

  group('my knowledge', () {
    testWidgets('shows folders with their note counts and all notes', (tester) async {
      await pumpSignedInApp(
        tester,
        notes: FakeNotesRepository([
          testNote(id: 'a', title: 'In folder', folderId: 'f1'),
          testNote(id: 'b', title: 'Also in folder', folderId: 'f1'),
          testNote(id: 'c', title: 'Loose'),
        ]),
        folders: FakeFoldersRepository([const Folder(id: 'f1', name: 'Work'), const Folder(id: 'f2', name: 'Empty')]),
      );

      await goToTab(tester, 'Knowledge');

      expect(find.text('My Knowledge'), findsOneWidget);
      expect(find.text('2 notes'), findsOneWidget);
      expect(find.text('0 notes'), findsOneWidget);
      expect(find.text('All notes (3)'), findsOneWidget);

      await tester.tap(find.text('Folders'));
      await tester.pumpAndSettle();
      expect(find.text('All notes (3)'), findsNothing);
      expect(find.text('Work'), findsOneWidget);
    });

    testWidgets('a folder shows its notes, and new notes go in it', (tester) async {
      final notes = FakeNotesRepository([
        testNote(id: 'a', title: 'In folder', folderId: 'f1'),
        testNote(id: 'b', title: 'Loose'),
      ]);
      await pumpSignedInApp(
        tester,
        notes: notes,
        folders: FakeFoldersRepository([const Folder(id: 'f1', name: 'Work')]),
      );

      await goToTab(tester, 'Knowledge');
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

    testWidgets('a tag shows the notes with that tag, and new notes get it', (tester) async {
      const tag = NoteTag(id: 't1', name: 'redis');
      final notes = FakeNotesRepository([
        testNote(id: 'a', title: 'Tagged', tags: [tag]),
        testNote(id: 'b', title: 'Other'),
      ]);
      await pumpSignedInApp(tester, notes: notes, tags: FakeTagsRepository([tag]));

      await goToTab(tester, 'Knowledge');
      await tester.tap(find.text('Tags'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('#redis  ·  1'));
      await tester.pumpAndSettle();

      expect(find.widgetWithText(AppBar, '#redis'), findsOneWidget);
      expect(find.text('Tagged'), findsOneWidget);
      expect(find.text('Other'), findsNothing);

      await tester.tap(find.text('New note'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(ActionChip, '#redis'), findsOneWidget);
    });

    testWidgets('creates, renames and deletes a folder', (tester) async {
      final folders = FakeFoldersRepository();
      await pumpSignedInApp(tester, notes: FakeNotesRepository(), folders: folders);
      await goToTab(tester, 'Knowledge');

      await tester.tap(find.text('New folder'));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, 'Name'), 'Work');
      await tester.pump();
      await tester.tap(find.text('Create'));
      await tester.pumpAndSettle();
      expect(folders.calls, ['create:Work']);
      expect(find.text('Work'), findsOneWidget);

      await tester.tap(find.byTooltip('Options for Work'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rename'));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, 'Name'), 'Job');
      await tester.pump();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Job'), findsOneWidget);

      await tester.tap(find.byTooltip('Options for Job'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Delete "Job"?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();

      expect(folders.calls, contains('delete:f1'));
      expect(find.text('Job'), findsNothing);
    });

    testWidgets('creates a tag', (tester) async {
      final tags = FakeTagsRepository();
      await pumpSignedInApp(tester, notes: FakeNotesRepository(), tags: tags);
      await goToTab(tester, 'Knowledge');
      await tester.tap(find.text('Tags'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('New tag'));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, 'Name'), 'java');
      await tester.pump();
      await tester.tap(find.text('Create'));
      await tester.pumpAndSettle();

      expect(find.text('#java  ·  0'), findsOneWidget);
    });

    testWidgets('opens the archive from the menu', (tester) async {
      await pumpSignedInApp(
        tester,
        notes: FakeNotesRepository([
          testNote(id: 'a', title: 'Old idea', archived: true),
          testNote(id: 'b', title: 'Keep'),
        ]),
      );
      await goToTab(tester, 'Knowledge');

      await tester.tap(find.byTooltip('Archive and trash'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Archive'));
      await tester.pumpAndSettle();

      expect(find.widgetWithText(AppBar, 'Archive'), findsOneWidget);
      expect(find.text('Old idea'), findsOneWidget);
      expect(find.text('Keep'), findsNothing);
      expect(find.text('New note'), findsNothing);
    });
  });

  testWidgets('the favorites tab lists starred notes; unstarring takes a note out', (tester) async {
    await pumpSignedInApp(
      tester,
      notes: FakeNotesRepository([
        testNote(id: 'a', title: 'Starred', favorite: true),
        testNote(id: 'b', title: 'Plain'),
      ]),
    );

    await goToTab(tester, 'Favorites');
    expect(find.text('Starred'), findsOneWidget);
    expect(find.text('Plain'), findsNothing);

    await tester.tap(find.byTooltip('Remove from favorites'));
    await tester.pumpAndSettle();
    expect(find.text('No favorites yet'), findsOneWidget);

    // the home screen heard about it too
    await goToTab(tester, 'Home');
    expect(find.byTooltip('Remove from favorites'), findsNothing);
  });

  testWidgets('signing out from the profile returns to the login screen', (tester) async {
    await pumpSignedInApp(tester, notes: FakeNotesRepository());

    await goToTab(tester, 'Profile');
    expect(find.text('ceyda@example.com'), findsOneWidget);
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets('the appearance setting switches to the dark theme', (tester) async {
    await pumpSignedInApp(tester, notes: FakeNotesRepository());

    await goToTab(tester, 'Profile');
    expect(Theme.of(tester.element(find.text('Appearance'))).brightness, Brightness.light);

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();

    expect(Theme.of(tester.element(find.text('Appearance'))).brightness, Brightness.dark);
  });
}
