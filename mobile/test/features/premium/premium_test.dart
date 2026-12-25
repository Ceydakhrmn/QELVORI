import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qelvori/core/theme/app_colors.dart';
import 'package:qelvori/features/auth/presentation/mascot/fox_mascot.dart';
import 'package:qelvori/features/guest/data/guest_providers.dart';
import 'package:qelvori/features/premium/data/premium_repository.dart';

import '../../support/app_harness.dart';
import '../../support/fakes.dart';

void main() {
  Future<FakePremiumRepository> openFromProfile(
    WidgetTester tester, {
    FakePremiumRepository? premium,
    bool guest = false,
  }) async {
    final repository = premium ?? FakePremiumRepository();
    await pumpSignedInApp(
      tester,
      notes: FakeNotesRepository(),
      overrides: [
        premiumRepositoryProvider.overrideWithValue(repository),
        if (guest) isGuestProvider.overrideWithValue(true),
      ],
    );
    await goToTab(tester, 'Profile');
    await tester.tap(find.text('QELVORI Premium'));
    await tester.pumpAndSettle();
    return repository;
  }

  testWidgets('from the profile: what Premium adds, and joining and leaving the waiting list', (tester) async {
    final premium = await openFromProfile(tester);

    expect(find.text('Coming soon'), findsOneWidget);
    expect(find.text('Everything you use today stays free. Premium will add more on top of it.'), findsOneWidget);
    expect(find.text('AI requests a day'), findsOneWidget);
    expect(find.text('200'), findsOneWidget);
    await scrollTo(tester, find.text('No price yet, and nothing to pay now.'));
    await scrollTo(tester, find.text('Notify me when it launches'));
    await tester.tap(find.text('Notify me when it launches'));
    await tester.pumpAndSettle();
    expect(premium.joined, [PremiumSource.profile]);
    expect(find.text('You\'re on the list. Vori will let you know when Premium launches.'), findsOneWidget);

    await tapVisible(tester, find.text('Leave the list'));
    expect(premium.leaves, 1);
    expect(find.text('Notify me when it launches'), findsOneWidget);
  });

  testWidgets('a user already on the list sees it at once', (tester) async {
    await openFromProfile(tester, premium: FakePremiumRepository(onList: true));
    // Vori keeps a friendly pose with open eyes
    expect(tester.widget<FoxMascot>(find.byType(FoxMascot)).pose.mood, lessThanOrEqualTo(0.5));

    // no tap needed: the list state is there when the page opens, below the comparison
    await scrollTo(tester, find.text('You\'re on the list. Vori will let you know when Premium launches.'));
    expect(find.text('You\'re on the list. Vori will let you know when Premium launches.'), findsOneWidget);
    expect(find.text('Notify me when it launches'), findsNothing);
  });

  testWidgets('a failed load can be tried again', (tester) async {
    await openFromProfile(tester, premium: FakePremiumRepository()..failuresLeft = 1);

    await scrollTo(tester, find.text('Try again'));
    expect(find.text('Server unavailable'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text('Notify me when it launches'));
    expect(find.text('Notify me when it launches'), findsOneWidget);
  });

  testWidgets('a guest is asked to create an account; the list is not asked', (tester) async {
    final premium = await openFromProfile(tester, guest: true);

    await scrollTo(tester, find.text('Create an account to get notified'));
    expect(find.text('Create an account to get notified'), findsOneWidget);
    expect(find.text('Notify me when it launches'), findsNothing);
    expect(premium.joined, isEmpty);
  });

  for (final brightness in Brightness.values) {
    testWidgets('the comparison follows the ${brightness.name} theme', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await openFromProfile(tester);

      final colors = brightness == Brightness.dark ? AppColors.dark : AppColors.light;
      final card = tester.widget<Container>(
        find.ancestor(of: find.byType(Table), matching: find.byType(Container)).first,
      );
      expect((card.decoration! as BoxDecoration).color, colors.surface);
      expect(tester.widget<Text>(find.text('Premium')).style?.color, colors.primaryText);
      expect(tester.widget<Text>(find.text('Coming soon')).style?.color, colors.onPrimaryLight);
    });
  }
}
