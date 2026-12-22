import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qelvori/core/network/api_exception.dart';
import 'package:qelvori/core/theme/app_colors.dart';
import 'package:qelvori/features/auth/presentation/mascot/fox_mascot.dart';
import 'package:qelvori/features/ghost_notes/domain/ghost_note.dart';
import 'package:qelvori/features/ghost_notes/presentation/ghost_notes.dart';
import 'package:qelvori/features/guest/data/guest_api.dart';
import 'package:qelvori/features/guest/data/guest_ghosts.dart';
import 'package:qelvori/features/guest/data/guest_local_data.dart';
import 'package:qelvori/features/guest/data/guest_store.dart';
import 'package:qelvori/features/guest/data/local_repositories.dart';
import 'package:qelvori/features/guest/domain/guest_limits.dart';
import 'package:qelvori/features/organize/domain/folder.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/app_harness.dart';
import '../../support/fakes.dart';

const _folder = Folder(id: 'f1', name: 'Coffee app');

FakeNotesRepository _coffeeApp({int notes = 2}) => FakeNotesRepository([
  testNote(id: 'n1', title: 'Database', content: 'Postgres with three tables', folderId: 'f1'),
  if (notes > 1) testNote(id: 'n2', title: 'Screens', content: 'Home, cart and checkout', folderId: 'f1'),
  testNote(id: 'n3', title: 'Elsewhere', content: 'Not in the folder'),
]);

/// Opens the "Coffee app" folder from the Knowledge tab.
Future<void> _openFolder(WidgetTester tester, {required FakeNotesRepository notes, FakeGhostRepository? ghosts}) async {
  await pumpSignedInApp(tester, notes: notes, folders: FakeFoldersRepository([_folder]), ghosts: ghosts);
  await goToTab(tester, 'Knowledge');
  await tester.tap(find.text('Coffee app'));
  await tester.pumpAndSettle();
}

Future<void> _scan(WidgetTester tester) async {
  await scrollTo(tester, find.widgetWithText(TextButton, 'Find gaps'));
  await tester.tap(find.widgetWithText(TextButton, 'Find gaps'));
  await tester.pumpAndSettle();
}

Future<void> _openGhost(WidgetTester tester, String topic) async {
  await scrollTo(tester, find.text(topic));
  await tester.tap(find.text(topic));
  await tester.pumpAndSettle();
}

void main() {
  group('domain', () {
    test('a list is read from the server answer', () {
      final list = GhostList.fromJson({
        'ghosts': [
          {
            'id': 'g1',
            'folderId': 'f1',
            'topic': 'Security',
            'reason': 'Nothing on it.',
            'questions': ['a?', 'b?', 'c?'],
            'basedOn': [
              {'id': 'n1', 'title': 'Database'},
            ],
            'status': 'open',
          },
        ],
        'scannedAt': '2026-12-22T10:00:00Z',
        'changedSinceScan': true,
      });

      expect(list.scanned, isTrue);
      expect(list.changedSinceScan, isTrue);
      expect(list.ghosts.single.topic, 'Security');
      expect(list.ghosts.single.basedOn.single, (id: 'n1', title: 'Database'));
      expect(GhostNote.fromJson(list.ghosts.single.toJson()).questions, ['a?', 'b?', 'c?']);
      expect(GhostList.fromJson({'ghosts': []}).scanned, isFalse);
    });

    test('the fingerprint changes when a note is edited, added or removed, not when they are reordered', () {
      final a = testNote(id: 'a', folderId: 'f1');
      final b = testNote(id: 'b', folderId: 'f1');
      final edited = testNote(id: 'b', folderId: 'f1', updatedAt: DateTime(2027));

      expect(folderFingerprint([a, b]), folderFingerprint([b, a]));
      expect(folderFingerprint([a, b]), isNot(folderFingerprint([a, edited])));
      expect(folderFingerprint([a, b]), isNot(folderFingerprint([a])));
      expect(notesWithText([a, testNote(id: 'c', content: '  ')]), 1);
    });
  });

  testWidgets('Vori scans the folder and shows the missing topics as see-through cards', (tester) async {
    reduceMotion(tester);
    final ghosts = FakeGhostRepository()..scanGate = Completer<void>();
    await _openFolder(tester, notes: _coffeeApp(), ghosts: ghosts);

    expect(find.text('Ghost notes'), findsOneWidget);
    await scrollTo(tester, find.widgetWithText(TextButton, 'Find gaps'));
    await tester.tap(find.widgetWithText(TextButton, 'Find gaps'));
    await tester.pump();
    expect(find.text('Vori is looking for what’s missing…'), findsOneWidget);
    final vori = tester.widget<FoxMascot>(find.byType(FoxMascot).first);
    expect(vori.pose.lookY, greaterThanOrEqualTo(0), reason: 'Vori looks ahead, never sleepy');

    ghosts.scanGate!.complete();
    await tester.pumpAndSettle();
    expect(ghosts.scans, ['f1']);
    expect(find.text('Ghost notes · 2'), findsOneWidget);
    await scrollTo(tester, find.text('Testing'));
    expect(find.text('Security'), findsOneWidget);
    expect(find.text('Nothing says how the app is tested.'), findsOneWidget);
    expect(tester.widget<Opacity>(find.byKey(const ValueKey('ghost-g1'))).opacity, ghostCardOpacity);
    expect(find.widgetWithText(TextButton, 'Scan again'), findsOneWidget);
  });

  testWidgets('a folder with one note asks for another one and is not scanned', (tester) async {
    final ghosts = FakeGhostRepository();
    await _openFolder(tester, notes: _coffeeApp(notes: 1), ghosts: ghosts);

    await scrollTo(tester, find.textContaining('Add at least two notes with text'));
    expect(find.widgetWithText(TextButton, 'Find gaps'), findsNothing);
    await tester.tap(find.byTooltip('Find gaps'));
    await tester.pump();
    expect(find.text('Add at least two notes with text to find gaps.'), findsOneWidget);
    expect(ghosts.scans, isEmpty);
  });

  testWidgets('the answers become a draft note in the folder, opened in the editor', (tester) async {
    final notes = _coffeeApp();
    final ghosts = FakeGhostRepository(notes: notes);
    await _openFolder(tester, notes: notes, ghosts: ghosts);
    await _scan(tester);
    await _openGhost(tester, 'Security');

    expect(find.text('Missing in Coffee app'), findsOneWidget);
    expect(find.text('1. Who can see the data?'), findsOneWidget);
    expect(find.text('3. What if a phone is lost?'), findsOneWidget);
    expect(find.widgetWithText(Chip, 'Database'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('ghost-answer-0')), 'Only the owner');
    await tester.enterText(find.byKey(const ValueKey('ghost-answer-2')), 'Remote wipe');
    await tester.tap(find.text('Create draft'));
    await tester.pumpAndSettle();

    expect(ghosts.drafts.single.ghost, 'g1');
    expect(ghosts.drafts.single.answers, ['Only the owner', '', 'Remote wipe']);
    final draft = notes.notes.singleWhere((n) => n.title == 'Security plan');
    expect(draft.folderId, 'f1');
    expect(draft.content, startsWith('> **Draft**'));
    // the editor opens on the new note
    expect(find.widgetWithText(TextField, 'Title'), findsOneWidget);
    expect(find.text('Security plan'), findsWidgets);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Ghost notes · 1'), findsOneWidget);
  });

  testWidgets('"Not relevant" takes the card away', (tester) async {
    final ghosts = FakeGhostRepository();
    await _openFolder(tester, notes: _coffeeApp(), ghosts: ghosts);
    await _scan(tester);
    await _openGhost(tester, 'Testing');

    await tester.tap(find.text('Not relevant'));
    await tester.pumpAndSettle();

    expect(ghosts.dismissed, ['Testing']);
    expect(find.text('Vori won’t suggest “Testing” for this folder again.'), findsOneWidget);
    expect(find.text('Ghost notes · 1'), findsOneWidget);
    expect(find.byKey(const ValueKey('ghost-g2')), findsNothing);
  });

  testWidgets('a folder that changed since the last scan says so', (tester) async {
    final ghosts = FakeGhostRepository()
      ..lists['f1'] = GhostList(ghosts: sampleGhosts, scannedAt: DateTime(2026, 12, 20), changedSinceScan: true);
    await _openFolder(tester, notes: _coffeeApp(), ghosts: ghosts);

    await scrollTo(tester, find.text('Folder changed since the last scan'));
    expect(find.text('Folder changed since the last scan'), findsOneWidget);
    expect(find.widgetWithText(TextButton, 'Scan again'), findsOneWidget);
    expect(ghosts.scans, isEmpty, reason: 'opening the folder costs no AI request');
  });

  testWidgets('at the daily limit the error offers Premium', (tester) async {
    final ghosts = FakeGhostRepository()
      ..failuresLeft = 1
      ..failure = const ApiException('You have used today’s AI requests.', statusCode: 429, limit: 'daily');
    await _openFolder(tester, notes: _coffeeApp(), ghosts: ghosts);
    await _scan(tester);

    expect(find.text('You have used today’s AI requests.'), findsOneWidget);
    expect(find.widgetWithText(SnackBarAction, 'See Premium'), findsOneWidget);
    expect(find.text('Ghost notes'), findsOneWidget);
  });

  for (final brightness in Brightness.values) {
    testWidgets('ghost cards follow the ${brightness.name} theme', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      final colors = brightness == Brightness.dark ? AppColors.dark : AppColors.light;
      final ghosts = FakeGhostRepository()
        ..lists['f1'] = GhostList(ghosts: sampleGhosts, scannedAt: DateTime(2026, 12, 20), changedSinceScan: true);
      await _openFolder(tester, notes: _coffeeApp(), ghosts: ghosts);
      await scrollTo(tester, find.text('Security'));

      final card = tester.widget<Material>(
        find.descendant(of: find.byKey(const ValueKey('ghost-g1')), matching: find.byType(Material)).first,
      );
      expect(card.color, colors.surfaceMuted);
      final banner = tester.widget<Container>(find.byKey(const ValueKey('ghost-changed')));
      expect((banner.decoration! as BoxDecoration).color, colors.primaryLight);
      final title = tester.widget<Text>(find.text('Security'));
      expect(title.style?.color, colors.textPrimary);
    });
  }

  group('a guest', () {
    late _Adapter adapter;
    late GuestLocalData data;
    late LocalNotesRepository notes;
    late GuestGhostRepository ghosts;
    late List<GuestFeature> limits;
    const folder = Folder(id: 'local-folder-1', name: 'Coffee app');

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      limits = [];
      adapter = _Adapter((options) {
        if (options.path.endsWith('/gaps')) {
          return (
            200,
            {
              'ghosts': [
                for (final ghost in sampleGhosts) {...ghost.toJson(), 'status': 'open'},
              ],
              'scannedAt': '2026-12-22T10:00:00Z',
              'changedSinceScan': false,
            },
          );
        }
        return (200, {'title': 'Security plan', 'content': '> **Draft** · Vori wrote this.\n\nBody'});
      });
      final dio = Dio(BaseOptions(baseUrl: 'http://test'))..httpClientAdapter = adapter;
      data = GuestLocalData();
      notes = LocalNotesRepository(data, (_) {});
      ghosts = GuestGhostRepository(GuestAiRepository(dio, const GuestStore(), notes, limits.add), data, notes);
      await notes.create(title: 'Database', content: 'Postgres', folderId: folder.id);
      await notes.create(title: 'Screens', content: 'Home, cart', folderId: folder.id);
      await notes.create(title: 'Elsewhere', content: 'Not here');
    });

    test('sends only the folder notes, keeps the ghosts on the device and counts the request', () async {
      final result = await ghosts.scan(folder);

      final sent = adapter.requests.single.data as Map;
      expect(adapter.requests.single.path, '/api/v1/ai/folders/gaps');
      expect(sent['folderName'], 'Coffee app');
      expect([for (final n in sent['notes'] as List) (n as Map)['title']], unorderedEquals(['Database', 'Screens']));
      expect(sent['dismissedTopics'], isEmpty);
      expect(result.ghosts.map((g) => g.topic), ['Security', 'Testing']);
      expect(result.changedSinceScan, isFalse);
      expect(await const GuestStore().aiUsedToday(), 1);

      // kept on the device: a fresh load reads them back
      final again = GuestGhostRepository(
        GuestAiRepository(Dio(), const GuestStore(), notes, (_) {}),
        GuestLocalData(),
        notes,
      );
      expect((await again.list(folder)).ghosts, hasLength(2));
    });

    test('an edited note marks the folder as changed; a draft does not', () async {
      await ghosts.scan(folder);
      final note = (await ghosts.draft(folder, sampleGhosts.first, ['Only me']));

      expect(note.folderId, folder.id);
      expect(note.title, 'Security plan');
      expect((adapter.requests.last.data as Map)['answers'], ['Only me']);
      final list = await ghosts.list(folder);
      expect(list.ghosts.map((g) => g.topic), ['Testing']);
      expect(list.changedSinceScan, isFalse);
      expect(await const GuestStore().aiUsedToday(), 2);

      final database = data.notes.firstWhere((n) => n.title == 'Database');
      await Future<void>.delayed(const Duration(milliseconds: 2));
      await notes.update(
        database.id,
        title: 'Database',
        content: 'Postgres, four tables',
        folderId: folder.id,
        tagIds: const [],
      );
      expect((await ghosts.list(folder)).changedSinceScan, isTrue);
    });

    test('a dismissed topic is sent with the next scan, and deleting the folder forgets its ghosts', () async {
      await ghosts.scan(folder);
      await ghosts.dismiss(folder, sampleGhosts.last);
      expect((await ghosts.list(folder)).ghosts.map((g) => g.topic), ['Security']);

      await ghosts.scan(folder);
      expect((adapter.requests.last.data as Map)['dismissedTopics'], ['Testing']);

      await LocalFoldersRepository(data, (_) {}).delete(folder.id);
      expect((await ghosts.list(folder)).scanned, isFalse);
    });

    test('a folder with too few notes is refused without a request, and the daily limit applies', () async {
      await expectLater(
        ghosts.scan(const Folder(id: 'empty', name: 'Empty')),
        throwsA(isA<ApiException>().having((e) => e.message, 'message', contains('two notes'))),
      );
      expect(adapter.requests, isEmpty);

      for (var i = 0; i < GuestLimits.aiPerDay; i++) {
        await ghosts.scan(folder);
      }
      await expectLater(ghosts.scan(folder), throwsA(isA<GuestLimitException>()));
      expect(limits, [GuestFeature.ai]);
      expect(adapter.requests, hasLength(GuestLimits.aiPerDay));
    });
  });
}

/// Answers requests with fixed responses, so the guest scan can be tested without a server.
class _Adapter implements HttpClientAdapter {
  _Adapter(this.respond);

  final (int, Map<String, dynamic>) Function(RequestOptions options) respond;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final (status, body) = respond(options);
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
