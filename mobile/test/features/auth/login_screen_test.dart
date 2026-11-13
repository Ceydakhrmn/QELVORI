import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qelvori/app.dart';
import 'package:qelvori/features/auth/data/auth_repository.dart';
import 'package:qelvori/features/notes/data/notes_repository.dart';
import 'package:qelvori/features/organize/data/folders_repository.dart';
import 'package:qelvori/features/organize/data/tags_repository.dart';

import '../../support/app_harness.dart';
import '../../support/fakes.dart';

Future<void> _pumpApp(WidgetTester tester, FakeAuthRepository auth, [FakeNotesRepository? notes]) async {
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        notesRepositoryProvider.overrideWithValue(notes ?? FakeNotesRepository()),
        foldersRepositoryProvider.overrideWithValue(FakeFoldersRepository()),
        tagsRepositoryProvider.overrideWithValue(FakeTagsRepository()),
      ],
      child: const QelvoriApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a signed-out user sees the login screen', (tester) async {
    await _pumpApp(tester, FakeAuthRepository());

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
  });

  testWidgets('shows validation errors before calling the server', (tester) async {
    final auth = FakeAuthRepository();
    await _pumpApp(tester, auth);

    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('Enter your email'), findsOneWidget);
    expect(find.text('Enter your password'), findsOneWidget);
    expect(auth.lastLoginEmail, isNull);
  });

  testWidgets('shows the server error when sign-in fails', (tester) async {
    final auth = FakeAuthRepository()..loginError = 'Invalid email or password.';
    await _pumpApp(tester, auth);

    await tester.enterText(find.widgetWithText(TextFormField, 'Email'), 'ceyda@example.com');
    await tester.enterText(find.widgetWithText(TextFormField, 'Password'), 'wrong-password');
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('Invalid email or password.'), findsOneWidget);
    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets('signing in opens the notes', (tester) async {
    final auth = FakeAuthRepository();
    await _pumpApp(tester, auth, FakeNotesRepository([testNote(title: 'Spring Security')]));

    await tester.enterText(find.widgetWithText(TextFormField, 'Email'), ' ceyda@example.com ');
    await tester.enterText(find.widgetWithText(TextFormField, 'Password'), 'supersecret1');
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(auth.lastLoginEmail, 'ceyda@example.com');
    expect(find.text('What are we exploring today?'), findsOneWidget);
    await scrollTo(tester, find.text('Spring Security'));
  });

  testWidgets('register screen checks the password length', (tester) async {
    await _pumpApp(tester, FakeAuthRepository());
    await tester.tap(find.text('No account yet? Create one'));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextFormField, 'Password'), 'short');
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();

    expect(find.text('At least 8 characters'), findsOneWidget);
    expect(find.text('Enter your name'), findsOneWidget);
  });
}
