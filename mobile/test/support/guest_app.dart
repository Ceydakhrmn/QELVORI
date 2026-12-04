import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qelvori/app.dart';
import 'package:qelvori/core/network/api_exception.dart';
import 'package:qelvori/features/auth/data/auth_repository.dart';
import 'package:qelvori/features/guest/data/guest_api.dart';
import 'package:qelvori/features/guest/data/guest_local_data.dart';
import 'package:qelvori/features/guest/data/local_repositories.dart';
import 'package:qelvori/features/notes/data/notes_repository.dart';
import 'package:qelvori/features/organize/data/folders_repository.dart';
import 'package:qelvori/features/organize/data/tags_repository.dart';

import 'fakes.dart';

/// The server's "start a guest trial", counting the starts. With [failWith] set, starting fails.
class FakeGuestApi implements GuestApi {
  int starts = 0;
  String? failWith;

  @override
  Future<({String token, DateTime createdAt})> start() async {
    if (failWith != null) {
      throw ApiException(failWith!);
    }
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

/// The whole app with a fake server for accounts and guests; the guest's data is the real on-device one.
class GuestTestApp {
  final auth = FakeAuthRepository();
  final guestApi = FakeGuestApi();
  final accountNotes = FakeNotesRepository();

  /// Starts the app; calling it again is like closing and opening the app.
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

/// Puts [count] notes on the device, as a guest would have written them.
Future<void> storeGuestNotes(int count) async {
  final notes = LocalNotesRepository(GuestLocalData(), (_) {});
  for (var i = 0; i < count; i++) {
    await notes.create(title: 'Guest note ${i + 1}', content: 'Written as a guest');
  }
}
