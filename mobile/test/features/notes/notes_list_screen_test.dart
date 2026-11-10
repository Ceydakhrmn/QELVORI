import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qelvori/app.dart';
import 'package:qelvori/features/auth/data/auth_repository.dart';
import 'package:qelvori/features/notes/data/notes_repository.dart';

import '../../support/fakes.dart';

Future<FakeNotesRepository> _pumpSignedIn(WidgetTester tester, FakeNotesRepository notes) async {
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        authRepositoryProvider.overrideWithValue(FakeAuthRepository(signedIn: testUser)),
        notesRepositoryProvider.overrideWithValue(notes),
      ],
      child: const QelvoriApp(),
    ),
  );
  await tester.pumpAndSettle();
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
}
