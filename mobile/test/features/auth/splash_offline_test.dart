import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qelvori/app.dart';
import 'package:qelvori/core/network/api_exception.dart';
import 'package:qelvori/core/theme/app_colors.dart';
import 'package:qelvori/features/ai/data/ai_repository.dart';
import 'package:qelvori/features/auth/data/auth_repository.dart';
import 'package:qelvori/features/auth/presentation/mascot/fox_mascot.dart';
import 'package:qelvori/features/notes/data/notes_repository.dart';
import 'package:qelvori/features/organize/data/folders_repository.dart';
import 'package:qelvori/features/organize/data/tags_repository.dart';
import 'package:qelvori/features/search/data/search_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fakes.dart';

const _unreachable = 'Could not reach the server. Check your connection and try again.';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({'onboarding_seen': true, 'remember_me': true}));

  /// Starts the app as `main.dart` does: with Riverpod's own retrying left on, unlike the other app tests.
  Future<void> startApp(WidgetTester tester, FakeAuthRepository auth) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(auth),
          notesRepositoryProvider.overrideWithValue(FakeNotesRepository()),
          foldersRepositoryProvider.overrideWithValue(FakeFoldersRepository()),
          tagsRepositoryProvider.overrideWithValue(FakeTagsRepository()),
          searchRepositoryProvider.overrideWithValue(FakeSearchRepository()),
          aiRepositoryProvider.overrideWithValue(FakeAiRepository()),
        ],
        child: const QelvoriApp(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
  }

  Finder tryAgain() => find.widgetWithText(FilledButton, 'Try again');

  testWidgets('a saved session that cannot be checked does not leave the app waiting forever', (tester) async {
    final auth = FakeAuthRepository(signedIn: testUser)..currentUserFailures = 100;
    await startApp(tester, auth);

    expect(find.text(_unreachable), findsOneWidget);
    expect(find.text('You are still signed in. Vori will pick up where you left off.'), findsOneWidget);
    expect(tryAgain(), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    // Vori looks a little worried, eyes open
    final pose = tester.widget<FoxMascot>(find.byType(FoxMascot)).pose;
    expect(pose.mood, inInclusiveRange(-0.5, 0));
    expect(pose.cover, 0);

    // nothing retries behind the user's back; the screen stays as it is
    await tester.pump(const Duration(minutes: 2));
    expect(auth.currentUserCalls, 1);
    expect(tryAgain(), findsOneWidget);
    // the session is kept, not signed out
    expect(auth.sessionForgotten, isFalse);
    expect(find.text('Sign in'), findsNothing);
  });

  testWidgets('"Try again" checks once more and opens the app when the server is back', (tester) async {
    final auth = FakeAuthRepository(signedIn: testUser)..currentUserFailures = 2;
    await startApp(tester, auth);

    await tester.tap(tryAgain());
    await tester.pump(const Duration(milliseconds: 500));
    expect(auth.currentUserCalls, 2);
    expect(tryAgain(), findsOneWidget);

    await tester.tap(tryAgain());
    await tester.pumpAndSettle();
    expect(auth.currentUserCalls, 3);
    expect(find.text('Try again'), findsNothing);
    expect(find.bySemanticsLabel('Home'), findsWidgets);
  });

  testWidgets('a server that answers too slowly is named as such', (tester) async {
    final auth = FakeAuthRepository(signedIn: testUser)
      ..currentUserFailures = 1
      ..currentUserError = const ApiException(ApiException.timeoutMessage);
    await startApp(tester, auth);

    expect(find.text(ApiException.timeoutMessage), findsOneWidget);
    expect(tryAgain(), findsOneWidget);
  });

  for (final brightness in Brightness.values) {
    testWidgets('the splash error follows the ${brightness.name} theme', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      final colors = brightness == Brightness.dark ? AppColors.dark : AppColors.light;
      await startApp(tester, FakeAuthRepository(signedIn: testUser)..currentUserFailures = 1);

      expect(tester.widget<Text>(find.byKey(const ValueKey('splash-error'))).style?.color, colors.textPrimary);
      expect(
        tester.widget<Text>(find.text('You are still signed in. Vori will pick up where you left off.')).style?.color,
        colors.textSecondary,
      );
      final button = Theme.of(tester.element(tryAgain())).filledButtonTheme.style;
      expect(button?.backgroundColor?.resolve({}), colors.primary);
    });
  }
}
