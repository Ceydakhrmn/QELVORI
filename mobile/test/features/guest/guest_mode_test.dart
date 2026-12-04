import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qelvori/features/guest/data/guest_api.dart';
import 'package:qelvori/features/guest/data/guest_local_data.dart';
import 'package:qelvori/features/guest/data/guest_store.dart';
import 'package:qelvori/features/guest/data/local_repositories.dart';
import 'package:qelvori/features/ai/domain/ai_operation.dart';
import 'package:qelvori/features/guest/domain/guest_limits.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/app_harness.dart';
import '../../support/guest_app.dart';

Finder get _guestButton => find.byKey(const ValueKey('guest-button'));

Future<void> _continueAsGuest(WidgetTester tester) async {
  await tester.ensureVisible(_guestButton);
  await tester.tap(_guestButton);
  await tester.pumpAndSettle();
}

void main() {
  // every test starts on a device that has never been used as a guest
  setUp(() => SharedPreferences.setMockInitialValues({'onboarding_seen': true}));

  testWidgets('a guest gets 7 free days, and goes straight back into the app on the next start', (tester) async {
    final app = GuestTestApp();
    await app.pump(tester);

    expect(find.text('Continue as guest (7 days free)'), findsOneWidget);
    await _continueAsGuest(tester);
    expect(find.bySemanticsLabel('Profile'), findsOneWidget);
    expect(app.guestApi.starts, 1);
    expect(await const GuestStore().startedAt(), isNotNull);

    // closing and opening the app: still a guest, with the same trial and no sign-in screen
    await app.pump(tester);
    expect(find.bySemanticsLabel('Profile'), findsOneWidget);
    expect(find.text('Sign in'), findsNothing);
    expect(app.guestApi.starts, 1, reason: 'the token is kept, so no new guest is made');
  });

  testWidgets('leaving guest mode brings the sign-in screen back on the next start', (tester) async {
    final app = GuestTestApp();
    await app.pump(tester);
    await _continueAsGuest(tester);
    await goToTab(tester, 'Profile');
    await scrollTo(tester, find.text('Leave guest mode'));
    await tester.tap(find.text('Leave guest mode'));
    await tester.pumpAndSettle();

    await app.pump(tester);
    expect(find.text('Continue as guest (7 days left)'), findsOneWidget);
  });

  testWidgets('when the trial ends, the first start shows sign-in with the notes waiting', (tester) async {
    SharedPreferences.setMockInitialValues({
      'onboarding_seen': true,
      'guest_started_at': DateTime.now().subtract(const Duration(days: 8)).toUtc().toIso8601String(),
      'guest_token': 'old',
      'guest_active': true,
    });
    await storeGuestNotes(3);
    final app = GuestTestApp();
    await app.pump(tester);

    expect(find.textContaining('Your 3 notes are waiting.'), findsOneWidget);
    expect(find.text('View my notes (read only)'), findsOneWidget);
    expect(tester.widget<ButtonStyleButton>(_guestButton).onPressed, isNotNull);

    await _continueAsGuest(tester);
    expect(find.text('Trial ended · Your notes are safe'), findsOneWidget);
    await scrollTo(tester, find.text('Guest note 1'));
    expect(find.text('Guest note 1'), findsOneWidget);
    expect(app.guestApi.starts, 0, reason: 'an ended trial is not started again');

    // later starts go straight to the notes; the banner keeps asking
    await app.pump(tester);
    expect(find.text('Sign in'), findsNothing);
    expect(find.text('Trial ended · Your notes are safe'), findsOneWidget);
  });

  testWidgets('after the trial notes open read only, and writing opens the upgrade prompt', (tester) async {
    SharedPreferences.setMockInitialValues({
      'onboarding_seen': true,
      'guest_started_at': DateTime.now().subtract(const Duration(days: 8)).toUtc().toIso8601String(),
      'guest_token': 'old',
      'guest_active': true,
      'guest_end_shown': true,
    });
    await storeGuestNotes(2);
    final app = GuestTestApp();
    await app.pump(tester);

    await openNoteCard(tester, 'Guest note 1');
    expect(find.text('Written as a guest'), findsOneWidget);
    expect(find.byTooltip('Edit'), findsNothing);
    expect(find.byTooltip('Writing X-ray'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('New note'));
    await tester.pumpAndSettle();
    expect(find.text('Your free trial has ended'), findsOneWidget);
    expect(find.textContaining('you can still read them'), findsOneWidget);
    await tester.tap(find.text('Create a free account'));
    await tester.pumpAndSettle();
    expect(find.text('Create your account'), findsOneWidget);
  });

  testWidgets('the home screen warns in the last 2 days of the trial', (tester) async {
    SharedPreferences.setMockInitialValues({
      'onboarding_seen': true,
      'guest_started_at': DateTime.now().subtract(const Duration(days: 5, hours: 1)).toUtc().toIso8601String(),
      'guest_token': 'guest-token',
      'guest_active': true,
    });
    final app = GuestTestApp();
    await app.pump(tester);

    expect(find.text('2 days left in your trial'), findsOneWidget);
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();
    expect(find.text('Create your account'), findsOneWidget);
  });

  testWidgets('earlier in the trial the home screen has no warning', (tester) async {
    final app = GuestTestApp();
    await app.pump(tester);
    await _continueAsGuest(tester);

    expect(find.byKey(const ValueKey('guest-trial-banner')), findsNothing);
  });

  test('once the trial has ended, guest notes, folders and tags can be read but not changed', () async {
    await storeGuestNotes(1);
    final limits = <GuestFeature>[];
    Future<bool> ended() async => true;
    final notes = LocalNotesRepository(GuestLocalData(), limits.add, ended: ended);
    final id = (await notes.list()).single.id;
    final blocked = throwsA(isA<GuestLimitException>());

    await expectLater(notes.create(title: 'New', content: ''), blocked);
    await expectLater(notes.update(id, title: 'Changed', content: '', folderId: null, tagIds: const []), blocked);
    await expectLater(notes.setFavorite(id, true), blocked);
    await expectLater(notes.moveToTrash(id), blocked);
    await expectLater(LocalFoldersRepository(GuestLocalData(), limits.add, ended: ended).create('Work'), blocked);
    await expectLater(LocalTagsRepository(GuestLocalData(), onLimit: limits.add, ended: ended).create('x'), blocked);

    expect(limits, hasLength(6));
    expect(limits, everyElement(GuestFeature.expired));
    expect((await notes.list()).single.title, 'Guest note 1');
  });

  test('once the trial has ended, AI is stopped on the device without asking the server', () async {
    SharedPreferences.setMockInitialValues({
      'guest_started_at': DateTime.now().subtract(const Duration(days: 8)).toUtc().toIso8601String(),
    });
    await storeGuestNotes(1);
    final notes = LocalNotesRepository(GuestLocalData(), (_) {});
    var requests = 0;
    final dio = Dio()
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            requests++;
            handler.resolve(Response(requestOptions: options, statusCode: 200, data: <String, dynamic>{}));
          },
        ),
      );
    final limits = <GuestFeature>[];
    final ai = GuestAiRepository(dio, const GuestStore(), notes, limits.add);

    await expectLater(
      ai.execute(operation: AiOperation.summarize, noteId: (await notes.list()).single.id),
      throwsA(isA<GuestLimitException>()),
    );
    expect(limits, [GuestFeature.expired]);
    expect(requests, 0);
  });

  testWidgets('at 15 notes a new note opens the upgrade prompt', (tester) async {
    await storeGuestNotes(15);
    final app = GuestTestApp();
    await app.pump(tester);
    await _continueAsGuest(tester);

    await tester.tap(find.byTooltip('New note'));
    await tester.pumpAndSettle();

    expect(find.text('This feature is for registered users'), findsOneWidget);
    expect(find.text('You have reached the guest limit of 15 notes.'), findsOneWidget);
    expect(find.textContaining('move into your account automatically'), findsOneWidget);
    await tester.tap(find.text('Create a free account'));
    await tester.pumpAndSettle();
    expect(find.text('Create your account'), findsOneWidget);
  });

  testWidgets('the profile shows the days, notes and AI left, and cloud backup is locked', (tester) async {
    await storeGuestNotes(4);
    final app = GuestTestApp();
    await app.pump(tester);
    await _continueAsGuest(tester);
    await goToTab(tester, 'Profile');

    expect(find.text('Guest mode: 7 days left • 4/15 notes • 0/3 AI today'), findsOneWidget);
    expect(find.text('Change password'), findsNothing);
    await scrollTo(tester, find.text('Cloud sync & backup'));
    await tester.tap(find.text('Cloud sync & backup'));
    await tester.pumpAndSettle();
    expect(find.text('Cloud sync and backup need an account.'), findsOneWidget);
  });

  testWidgets('signing in moves the guest notes into the account', (tester) async {
    await storeGuestNotes(2);
    await const GuestStore().saveStart(DateTime.now(), 'guest-token');
    final app = GuestTestApp();
    await app.pump(tester);

    await tester.enterText(find.widgetWithText(TextFormField, 'Email'), 'ceyda@example.com');
    await tester.enterText(find.widgetWithText(TextFormField, 'Password'), 'supersecret1');
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(app.accountNotes.notes.map((n) => n.title), containsAll(['Guest note 1', 'Guest note 2']));
    expect(find.text('2 guest notes moved to your account'), findsOneWidget);
    expect(await LocalNotesRepository(GuestLocalData(), (_) {}).list(), isEmpty);
    expect(await const GuestStore().token(), isNull);
  });

  testWidgets('moved notes keep the days they were written on', (tester) async {
    final written = DateTime.utc(2026, 11, 26, 18, 55);
    final edited = DateTime.utc(2026, 11, 27, 9);
    await LocalNotesRepository(
      GuestLocalData(),
      (_) {},
    ).create(title: 'Weekend plans', content: 'Farmers market', createdAt: written, updatedAt: edited);
    await const GuestStore().saveStart(DateTime.now(), 'guest-token');
    final app = GuestTestApp();
    await app.pump(tester);

    await tester.enterText(find.widgetWithText(TextFormField, 'Email'), 'ceyda@example.com');
    await tester.enterText(find.widgetWithText(TextFormField, 'Password'), 'supersecret1');
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    final moved = app.accountNotes.notes.singleWhere((n) => n.title == 'Weekend plans');
    expect(moved.createdAt, written);
    expect(moved.updatedAt, edited);
  });

  testWidgets('creating the account from the home banner moves the notes and opens home', (tester) async {
    SharedPreferences.setMockInitialValues({
      'onboarding_seen': true,
      'guest_started_at': DateTime.now().subtract(const Duration(days: 8)).toUtc().toIso8601String(),
      'guest_token': 'guest-token',
      'guest_active': true,
      'guest_end_shown': true,
    });
    await storeGuestNotes(2);
    final app = GuestTestApp();
    await app.pump(tester);

    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Name'), 'Ceyda');
    await tester.enterText(find.widgetWithText(TextFormField, 'Email'), 'ceyda@example.com');
    await tester.enterText(find.widgetWithText(TextFormField, 'Password'), 'supersecret1');
    await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
    await tester.pumpAndSettle();

    expect(app.accountNotes.notes.map((n) => n.title), containsAll(['Guest note 1', 'Guest note 2']));
    expect(find.text('Create your account'), findsNothing);
    expect(find.text('What are we exploring today?'), findsOneWidget);
    expect(find.byKey(const ValueKey('guest-trial-banner')), findsNothing);
  });
}
