import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qelvori/app.dart';
import 'package:qelvori/features/auth/data/auth_repository.dart';
import 'package:qelvori/features/auth/presentation/mascot/fox_mascot.dart';
import 'package:qelvori/features/notes/data/notes_repository.dart';
import 'package:qelvori/features/organize/data/folders_repository.dart';
import 'package:qelvori/features/organize/data/tags_repository.dart';
import 'package:qelvori/shared/widgets/password_field.dart';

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

    expect(find.text('No account yet? Create one'), findsOneWidget);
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
    expect(find.text('No account yet? Create one'), findsOneWidget);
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
    await tester.ensureVisible(find.text('Create account'));
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();

    expect(find.text('At least 8 characters'), findsOneWidget);
    expect(find.text('Enter your name'), findsOneWidget);
  });

  testWidgets('register asks for the password only once', (tester) async {
    await _pumpApp(tester, FakeAuthRepository());
    await tester.tap(find.text('No account yet? Create one'));
    await tester.pumpAndSettle();

    expect(find.byType(PasswordField), findsOneWidget);
    expect(find.text('Confirm password'), findsNothing);
  });

  testWidgets('the fox follows the email, hides for the password and peeks when it is shown', (tester) async {
    await _pumpApp(tester, FakeAuthRepository());
    FoxPose pose() => tester.widget<FoxMascot>(find.byType(FoxMascot)).pose;

    expect(pose().cover, 0);

    await tester.tap(find.widgetWithText(TextFormField, 'Email'));
    await tester.enterText(find.widgetWithText(TextFormField, 'Email'), 'ceyda@example.com');
    await tester.pump();
    expect(pose().lookX, greaterThan(-1));
    expect(pose().cover, 0);

    await tester.tap(find.widgetWithText(TextFormField, 'Password'));
    await tester.pump();
    expect(pose().cover, 1);
    expect(pose().peek, 0);

    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    expect(pose().peek, 1);

    // the open eye follows the shown password as it grows
    await tester.enterText(find.widgetWithText(TextFormField, 'Password'), 'abc');
    await tester.pump();
    final short = pose().lookX;
    expect(pose().lookY, greaterThan(0));
    await tester.enterText(find.widgetWithText(TextFormField, 'Password'), 'a-much-longer-password');
    await tester.pump();
    expect(pose().lookX, greaterThan(short));
    expect(pose().peek, 1);
    await tester.pumpAndSettle();
  });

  testWidgets('the paws hold the card in front of it, and the idle fox breathes', (tester) async {
    await _pumpApp(tester, FakeAuthRepository());
    List<FoxPainter> painters() => tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((paint) => paint.painter)
        .whereType<FoxPainter>()
        .toList();

    // the fox behind the card, the paws drawn after it, on the card's edge
    expect(painters().map((p) => p.layer), [FoxLayer.back, FoxLayer.front]);
    expect(painters().last.edgeY, isNotNull);

    final breaths = <double>{};
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 200));
      breaths.add(painters().first.breath);
    }
    expect(breaths.length, greaterThan(3));
  });

  testWidgets('the fox is sad after a failed sign-in', (tester) async {
    final auth = FakeAuthRepository()..loginError = 'Invalid email or password.';
    await _pumpApp(tester, auth);

    await tester.enterText(find.widgetWithText(TextFormField, 'Email'), 'ceyda@example.com');
    await tester.enterText(find.widgetWithText(TextFormField, 'Password'), 'wrong-password');
    await tester.tap(find.text('Sign in'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(tester.widget<FoxMascot>(find.byType(FoxMascot)).pose.mood, -1);
    // and calm again a little later
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(tester.widget<FoxMascot>(find.byType(FoxMascot)).pose.mood, 0);
  });
}
