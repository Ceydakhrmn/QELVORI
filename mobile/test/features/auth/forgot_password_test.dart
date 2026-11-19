import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qelvori/app.dart';
import 'package:qelvori/features/auth/data/auth_repository.dart';
import 'package:qelvori/features/auth/presentation/mascot/fox_mascot.dart';
import 'package:qelvori/features/notes/data/notes_repository.dart';
import 'package:qelvori/features/organize/data/folders_repository.dart';
import 'package:qelvori/features/organize/data/tags_repository.dart';

import '../../support/app_harness.dart';
import '../../support/fakes.dart';

Future<FakeAuthRepository> _openForgotPassword(WidgetTester tester) async {
  final auth = FakeAuthRepository();
  // the fox's paw taps along while the email and the code have focus; keep it still here
  reduceMotion(tester);
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        notesRepositoryProvider.overrideWithValue(FakeNotesRepository()),
        foldersRepositoryProvider.overrideWithValue(FakeFoldersRepository()),
        tagsRepositoryProvider.overrideWithValue(FakeTagsRepository()),
      ],
      child: const QelvoriApp(),
    ),
  );
  await tester.pumpAndSettle();
  await tester.enterText(find.widgetWithText(TextFormField, 'Email'), 'ceyda@example.com');
  await tester.tap(find.text('Forgot password?'));
  await tester.pumpAndSettle();
  return auth;
}

Finder get _codeField => find.byKey(const ValueKey('reset-code'));

Future<void> _tapButton(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label));
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('email, code and a new password reset it and sign in', (tester) async {
    final auth = await _openForgotPassword(tester);

    // the email typed on the sign-in screen comes along
    expect(find.text('Forgot your password?'), findsOneWidget);
    expect(find.text('ceyda@example.com'), findsOneWidget);
    await _tapButton(tester, 'Send code');
    expect(auth.codesSentTo, ['ceyda@example.com']);
    expect(find.text('Check your email'), findsOneWidget);
    expect(find.textContaining('Resend code in'), findsOneWidget);

    // the whole code moves on by itself
    await tester.enterText(_codeField, '123456');
    await tester.pumpAndSettle();
    expect(find.text('Choose a new password'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextFormField, 'New password'), 'brandnew123');
    await tester.enterText(find.widgetWithText(TextFormField, 'Confirm new password'), 'brandnew123');
    await _tapButton(tester, 'Reset password');

    expect(auth.changedTo, 'brandnew123');
    expect(auth.signedIn, isNotNull);
    expect(find.text('Forgot your password?'), findsNothing);
    // let the resend countdown and the snackbar finish
    await tester.pump(const Duration(seconds: 61));
    await tester.pumpAndSettle();
  });

  testWidgets('a wrong code is shown and the fox is sad', (tester) async {
    await _openForgotPassword(tester);
    await _tapButton(tester, 'Send code');

    await tester.enterText(_codeField, '999999');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('The code is invalid or has expired.'), findsOneWidget);
    expect(find.text('Check your email'), findsOneWidget);
    expect(tester.widget<FoxMascot>(find.byType(FoxMascot)).pose.mood, -1);
    await tester.pump(const Duration(seconds: 61));
    await tester.pumpAndSettle();
  });

  testWidgets('the fox covers its eyes for the new password, and both must match', (tester) async {
    final auth = await _openForgotPassword(tester);
    await _tapButton(tester, 'Send code');
    await tester.enterText(_codeField, '123456');
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(TextFormField, 'New password'));
    await tester.pump();
    expect(tester.widget<FoxMascot>(find.byType(FoxMascot)).pose.cover, 1);

    await tester.enterText(find.widgetWithText(TextFormField, 'New password'), 'brandnew123');
    await tester.enterText(find.widgetWithText(TextFormField, 'Confirm new password'), 'brandnew999');
    await _tapButton(tester, 'Reset password');
    expect(find.text("Passwords don't match"), findsOneWidget);
    expect(auth.changedTo, isNull);
    await tester.pump(const Duration(seconds: 61));
    await tester.pumpAndSettle();
  });

  testWidgets('an invalid email is caught before sending', (tester) async {
    final auth = await _openForgotPassword(tester);
    await tester.enterText(find.widgetWithText(TextFormField, 'Email'), 'not-an-email');
    await _tapButton(tester, 'Send code');

    expect(find.text('Enter a valid email'), findsOneWidget);
    expect(auth.codesSentTo, isEmpty);
    await _tapButton(tester, 'Back to sign in');
    expect(find.text('No account yet? Create one'), findsOneWidget);
  });
}
