import 'package:flutter_test/flutter_test.dart';
import 'package:qelvori/features/guest/data/guest_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/guest_app.dart';

Future<GuestTestApp> _pumpFirstLaunch(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({});
  final app = GuestTestApp();
  await app.pump(tester);
  return app;
}

void main() {
  testWidgets('the first launch shows the introduction, and Get started opens the app as a guest', (tester) async {
    final app = await _pumpFirstLaunch(tester);

    expect(find.text('Write it down'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Keep it organized'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Grow it with AI'), findsOneWidget);

    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Profile'), findsOneWidget);
    expect(find.text('What are we exploring today?'), findsOneWidget);
    expect(app.guestApi.starts, 1);
    expect(await const GuestStore().startedAt(), isNotNull);
    expect((await SharedPreferences.getInstance()).getBool('onboarding_seen'), isTrue);
  });

  testWidgets('Skip enters as a guest and the introduction is not shown again', (tester) async {
    final app = await _pumpFirstLaunch(tester);

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Profile'), findsOneWidget);
    expect((await SharedPreferences.getInstance()).getBool('onboarding_seen'), isTrue);

    await app.pump(tester);
    expect(find.text('Write it down'), findsNothing);
    expect(find.bySemanticsLabel('Profile'), findsOneWidget);
  });

  testWidgets('"I already have an account" goes to sign-in without starting a trial', (tester) async {
    final app = await _pumpFirstLaunch(tester);

    await tester.tap(find.text('I already have an account'));
    await tester.pumpAndSettle();
    expect(find.text('No account yet? Create one'), findsOneWidget);
    expect(app.guestApi.starts, 0);
    expect(await const GuestStore().startedAt(), isNull);
  });

  testWidgets('when the trial cannot start, sign-in opens and says why', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final app = GuestTestApp()..guestApi.failWith = 'Too many new guests from this network today.';
    await app.pump(tester);

    await tester.tap(find.text('Skip'));
    // not pumpAndSettle: waiting for Vori's breathing and random blinks on sign-in can outlast the snack bar
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('No account yet? Create one'), findsOneWidget);
    expect(find.text('Too many new guests from this network today.'), findsOneWidget);
  });
}
