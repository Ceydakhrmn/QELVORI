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

Future<FakeAuthRepository> _openChangePassword(WidgetTester tester) async {
  final auth = FakeAuthRepository(signedIn: testUser);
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
  await goToTab(tester, 'Profile');
  await tapVisible(tester, find.text('Change password'));
  return auth;
}

Future<void> _fill(WidgetTester tester, String current, String next, String confirm) async {
  await tester.enterText(find.widgetWithText(TextFormField, 'Current password'), current);
  await tester.enterText(find.widgetWithText(TextFormField, 'New password'), next);
  await tester.enterText(find.widgetWithText(TextFormField, 'Confirm new password'), confirm);
  await tester.tap(find.text('Save new password'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the new password must be typed the same twice', (tester) async {
    final auth = await _openChangePassword(tester);

    await _fill(tester, 'supersecret1', 'brandnew123', 'brandnew124');

    expect(find.text("Passwords don't match"), findsOneWidget);
    expect(auth.changedTo, isNull);
  });

  testWidgets('a wrong current password is shown and nothing changes', (tester) async {
    final auth = await _openChangePassword(tester);

    await _fill(tester, 'wrongpass1', 'brandnew123', 'brandnew123');

    expect(find.text('Current password is incorrect.'), findsOneWidget);
    expect(auth.changedTo, isNull);
  });

  testWidgets('changes the password and goes back to Profile', (tester) async {
    final auth = await _openChangePassword(tester);

    await _fill(tester, 'supersecret1', 'brandnew123', 'brandnew123');

    expect(auth.changedTo, 'brandnew123');
    expect(find.text('Password changed. Other devices were signed out.'), findsOneWidget);
    expect(find.text('Appearance'), findsOneWidget);
  });
}
