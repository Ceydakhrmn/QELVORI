import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qelvori/app.dart';
import 'package:qelvori/features/auth/data/auth_repository.dart';
import 'package:qelvori/features/guest/data/guest_api.dart';
import 'package:qelvori/features/guest/data/guest_local_data.dart';
import 'package:qelvori/features/guest/data/guest_store.dart';
import 'package:qelvori/features/guest/data/local_repositories.dart';
import 'package:qelvori/features/notes/data/notes_repository.dart';
import 'package:qelvori/features/organize/data/folders_repository.dart';
import 'package:qelvori/features/organize/data/tags_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/app_harness.dart';
import '../../support/fakes.dart';

class _FakeGuestApi implements GuestApi {
  int starts = 0;

  @override
  Future<({String token, DateTime createdAt})> start() async {
    starts++;
    return (token: 'guest-token', createdAt: DateTime.now());
  }
}

/// The guest's AI usage, as the server would answer it.
class _UsageAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async => ResponseBody.fromString(
    jsonEncode({'available': true, 'usedToday': 1, 'dailyLimit': 3, 'remainingToday': 2}),
    200,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );

  @override
  void close({bool force = false}) {}
}

class _App {
  final auth = FakeAuthRepository();
  final guestApi = _FakeGuestApi();
  final accountNotes = FakeNotesRepository();

  Future<void> pump(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        // a new scope each time, like a fresh app start
        key: UniqueKey(),
        retry: (_, _) => null,
        overrides: [
          authRepositoryProvider.overrideWithValue(auth),
          guestApiProvider.overrideWithValue(guestApi),
          guestDioProvider.overrideWithValue(
            Dio(BaseOptions(baseUrl: 'http://test'))..httpClientAdapter = _UsageAdapter(),
          ),
          accountNotesRepositoryProvider.overrideWithValue(accountNotes),
          accountFoldersRepositoryProvider.overrideWithValue(FakeFoldersRepository()),
          accountTagsRepositoryProvider.overrideWithValue(FakeTagsRepository()),
        ],
        child: const QelvoriApp(),
      ),
    );
    await tester.pumpAndSettle();
  }
}

Finder get _guestButton => find.byKey(const ValueKey('guest-button'));

Future<void> _continueAsGuest(WidgetTester tester) async {
  await tester.ensureVisible(_guestButton);
  await tester.tap(_guestButton);
  await tester.pumpAndSettle();
}

Future<void> _storeNotes(int count) async {
  final notes = LocalNotesRepository(GuestLocalData(), (_) {});
  for (var i = 0; i < count; i++) {
    await notes.create(title: 'Guest note ${i + 1}', content: 'Written as a guest');
  }
}

void main() {
  // every test starts on a device that has never been used as a guest
  setUp(() => SharedPreferences.setMockInitialValues({'onboarding_seen': true}));

  testWidgets('a guest gets 7 free days, and has to choose guest again after every start', (tester) async {
    final app = _App();
    await app.pump(tester);

    expect(find.text('Continue as guest (7 days free)'), findsOneWidget);
    await _continueAsGuest(tester);
    expect(find.bySemanticsLabel('Profile'), findsOneWidget);
    expect(app.guestApi.starts, 1);
    expect(await const GuestStore().startedAt(), isNotNull);

    // closing and opening the app: back at the sign-in screen, with the same trial
    await app.pump(tester);
    expect(find.text('Continue as guest (7 days left)'), findsOneWidget);
    await _continueAsGuest(tester);
    expect(app.guestApi.starts, 1, reason: 'the token is kept, so no new guest is made');
  });

  testWidgets('after 7 days the guest button is locked', (tester) async {
    SharedPreferences.setMockInitialValues({
      'onboarding_seen': true,
      'guest_started_at': DateTime.now().subtract(const Duration(days: 8)).toUtc().toIso8601String(),
      'guest_token': 'old',
    });
    final app = _App();
    await app.pump(tester);

    expect(find.text('Guest period ended — sign in or sign up'), findsOneWidget);
    expect(tester.widget<ButtonStyleButton>(_guestButton).onPressed, isNull);
    expect(find.textContaining('Your 7-day guest period has ended'), findsOneWidget);
  });

  testWidgets('at 15 notes a new note opens the upgrade prompt', (tester) async {
    await _storeNotes(15);
    final app = _App();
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
    await _storeNotes(4);
    final app = _App();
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
    await _storeNotes(2);
    await const GuestStore().saveStart(DateTime.now(), 'guest-token');
    final app = _App();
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
}
