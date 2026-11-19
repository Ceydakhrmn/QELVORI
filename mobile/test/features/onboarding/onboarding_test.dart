import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qelvori/app.dart';
import 'package:qelvori/features/auth/data/auth_repository.dart';
import 'package:qelvori/features/notes/data/notes_repository.dart';
import 'package:qelvori/features/organize/data/folders_repository.dart';
import 'package:qelvori/features/organize/data/tags_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fakes.dart';

Future<void> _pumpFirstLaunch(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({});
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
        notesRepositoryProvider.overrideWithValue(FakeNotesRepository()),
        foldersRepositoryProvider.overrideWithValue(FakeFoldersRepository()),
        tagsRepositoryProvider.overrideWithValue(FakeTagsRepository()),
      ],
      child: const QelvoriApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the first launch shows the introduction, and Next walks through it', (tester) async {
    await _pumpFirstLaunch(tester);

    expect(find.text('Write it down'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Keep it organized'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Grow it with AI'), findsOneWidget);

    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    expect(find.text('Create your account'), findsOneWidget);
    expect((await SharedPreferences.getInstance()).getBool('onboarding_seen'), isTrue);
  });

  testWidgets('Skip goes to sign-in and the introduction is not shown again', (tester) async {
    await _pumpFirstLaunch(tester);

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(find.text('Sign in to your knowledge space.'), findsOneWidget);
    expect((await SharedPreferences.getInstance()).getBool('onboarding_seen'), isTrue);
  });
}
