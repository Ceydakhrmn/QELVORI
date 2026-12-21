import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qelvori/features/ai/domain/ai_operation.dart';
import 'package:qelvori/features/ai/domain/assistant_answer.dart';
import 'package:qelvori/features/guest/data/guest_api.dart';
import 'package:qelvori/features/guest/data/guest_import.dart';
import 'package:qelvori/features/guest/data/guest_local_data.dart';
import 'package:qelvori/features/guest/data/guest_store.dart';
import 'package:qelvori/features/guest/data/local_repositories.dart';
import 'package:qelvori/features/guest/domain/guest_limits.dart';
import 'package:qelvori/features/stress_test/domain/stress_test.dart';
import 'package:qelvori/features/notes/domain/notes_view.dart';
import 'package:qelvori/features/organize/domain/folder.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fakes.dart';

/// Answers requests with fixed responses, so the guest AI can be tested without a server.
class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.respond);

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

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('GuestStatus', () {
    final now = DateTime(2026, 11, 20, 12);

    test('before the first visit the trial is 7 days and not started', () {
      final status = GuestStatus(startedAt: null, now: now);
      expect(status.started, isFalse);
      expect(status.expired, isFalse);
      expect(status.daysLeft, 7);
    });

    test('counts a started day as a day, and ends after exactly 7 days', () {
      expect(GuestStatus(startedAt: now, now: now).daysLeft, 7);
      expect(GuestStatus(startedAt: now.subtract(const Duration(days: 2, hours: 1)), now: now).daysLeft, 5);
      expect(GuestStatus(startedAt: now.subtract(const Duration(days: 6, hours: 23)), now: now).daysLeft, 1);
      final ended = GuestStatus(startedAt: now.subtract(const Duration(days: 7)), now: now);
      expect(ended.expired, isTrue);
      expect(ended.daysLeft, 0);
    });

    test('the start date is kept from the first visit', () async {
      const store = GuestStore();
      await store.saveStart(DateTime.utc(2026, 11, 1), 'first');
      await store.saveStart(DateTime.utc(2026, 11, 10), 'second');
      expect(await store.startedAt(), DateTime.utc(2026, 11, 1));
      expect(await store.token(), 'second');
    });
  });

  group('LocalNotesRepository', () {
    test('keeps notes on the device across app starts', () async {
      final first = LocalNotesRepository(GuestLocalData(), (_) {});
      final note = await first.create(title: 'Redis', content: 'In-memory store');
      await first.setFavorite(note.id, true);

      // a new instance, as after closing and opening the app
      final again = LocalNotesRepository(GuestLocalData(), (_) {});
      final notes = await again.list();
      expect(notes.single.title, 'Redis');
      expect(notes.single.favorite, isTrue);
      expect(await again.count(NotesView.favorites), 1);
    });

    test('allows 15 notes, then asks for an account', () async {
      final limits = <GuestFeature>[];
      final notes = LocalNotesRepository(GuestLocalData(), limits.add);
      for (var i = 0; i < GuestLimits.notes; i++) {
        await notes.create(title: 'Note $i', content: '');
      }
      await expectLater(
        notes.create(title: 'One too many', content: ''),
        throwsA(isA<GuestLimitException>().having((e) => e.feature, 'feature', GuestFeature.notes)),
      );
      expect(limits, [GuestFeature.notes]);

      // the trash does not count: moving one there makes room
      final first = (await notes.list()).last;
      await notes.moveToTrash(first.id);
      await notes.create(title: 'Fits again', content: '');
      // and restoring it would go over the limit
      await expectLater(notes.restore(first.id), throwsA(isA<GuestLimitException>()));
    });

    test('allows 3 folders, then asks for an account', () async {
      final limits = <GuestFeature>[];
      final folders = LocalFoldersRepository(GuestLocalData(), limits.add);
      for (final name in ['Work', 'Ideas', 'Thesis']) {
        await folders.create(name);
      }
      await expectLater(folders.create('Fourth'), throwsA(isA<GuestLimitException>()));
      expect(limits, [GuestFeature.folders]);
    });

    test('searches the device, ignoring case and Turkish letters', () async {
      final data = GuestLocalData();
      final notes = LocalNotesRepository(data, (_) {});
      await notes.create(title: 'İstanbul gezisi', content: 'Şehirde üç gün geçirdik.');
      await notes.create(title: 'Redis', content: 'Cache notes');
      final search = LocalSearchRepository(data);

      final hits = await search.search('istanbul sehir');
      expect(hits.single.title, 'İstanbul gezisi');
      expect(hits.single.snippet, contains('<mark>Şehir</mark>'));
      expect(await search.search('nothing here'), isEmpty);
    });
  });

  group('GuestImport', () {
    test('moves notes, folders and tags into the account, then clears the device', () async {
      const store = GuestStore();
      await store.saveStart(DateTime.now(), 'guest-token');
      final data = GuestLocalData();
      final folder = await LocalFoldersRepository(data, (_) {}).create('Work');
      final tag = await LocalTagsRepository(data).create('redis');
      final local = LocalNotesRepository(data, (_) {});
      final note = await local.create(title: 'Cache', content: 'Redis notes', folderId: folder.id, tagIds: [tag.id]);
      await local.setFavorite(note.id, true);
      final archived = await local.create(title: 'Old', content: '');
      await local.setArchived(archived.id, true);

      // the account already has a folder with the same name
      final accountNotes = FakeNotesRepository();
      final accountFolders = FakeFoldersRepository([const Folder(id: 'f-work', name: 'work')]);
      final accountTags = FakeTagsRepository();
      final moved = await GuestImport(data, store, accountNotes, accountFolders, accountTags).run();

      expect(moved, 2);
      expect(accountFolders.calls, isEmpty);
      expect(accountTags.calls, ['create:redis']);
      final cache = accountNotes.notes.firstWhere((n) => n.title == 'Cache');
      expect(cache.folderId, 'f-work');
      expect(cache.favorite, isTrue);
      expect(accountNotes.notes.firstWhere((n) => n.title == 'Old').archived, isTrue);
      expect(data.isEmpty, isTrue);
      expect(await store.token(), isNull);
      // the trial's start date stays, so it is not offered again on this device
      expect(await store.startedAt(), isNotNull);
    });

    test('notes that could not be moved stay on the device', () async {
      final data = GuestLocalData();
      await LocalNotesRepository(data, (_) {}).create(title: 'Kept', content: '');
      final accountNotes = FakeNotesRepository()..failNext = true;

      final moved = await GuestImport(
        data,
        const GuestStore(),
        accountNotes,
        FakeFoldersRepository(),
        FakeTagsRepository(),
      ).run();

      expect(moved, 0);
      expect((await LocalNotesRepository(GuestLocalData(), (_) {}).list()).single.title, 'Kept');
    });
  });

  group('GuestAiRepository', () {
    late _FakeAdapter adapter;
    late GuestAiRepository ai;
    late List<GuestFeature> limits;
    late LocalNotesRepository notes;
    var serverUsed = 0;

    setUp(() async {
      serverUsed = 0;
      limits = [];
      adapter = _FakeAdapter((options) {
        if (options.path == '/api/v1/ai/usage') {
          return (200, {'available': true, 'usedToday': serverUsed, 'dailyLimit': 3, 'remainingToday': 3 - serverUsed});
        }
        if (serverUsed >= 3) {
          return (429, {'detail': 'Limit', 'code': 'GUEST_AI_LIMIT_EXCEEDED'});
        }
        serverUsed++;
        if (options.path.endsWith('/debate')) {
          return (
            200,
            {
              'noteATitle': 'Redis',
              'noteBTitle': 'Postgres',
              'coreConflict': 'Speed or simplicity',
              'rounds': [
                {'roundTitle': 'Opening Thesis', 'speaker': 'A', 'argument': 'x'},
              ],
              'voriVerdict': 'Even',
              'suggestedQuestions': ['What if traffic doubles?'],
              'synthesizedMarkdown': '# Both',
            },
          );
        }
        if (options.path.endsWith('/debate/ask')) {
          return (
            200,
            {
              'noteAResponse': 'A holds',
              'noteBResponse': 'B holds',
              'voriComment': 'Close call',
              'updatedSynthesizedMarkdown': '# Both v2',
            },
          );
        }
        if (options.path.endsWith('/stress-test')) {
          return (
            200,
            {
              'sourceTitle': 'Plan',
              'persona': 'picky_customer',
              'critiques': [
                {'id': 'c1', 'quote': 'It will work', 'start': 0, 'end': 12, 'comment': 'Why would I pay?'},
              ],
              'score': 0,
            },
          );
        }
        if (options.path.endsWith('/invert')) {
          return (200, {'sourceTitle': 'Plan', 'title': 'Failure', 'invertedMarkdown': '# Failure\n\nIt broke.'});
        }
        return options.path.endsWith('/ask')
            ? (200, {'answer': 'General answer', 'scope': 'GENERAL', 'sources': <Object>[]})
            : (200, {'content': 'Summary', 'scope': 'SELECTED_TEXT', 'operation': 'SUMMARIZE'});
      });
      final dio = Dio(BaseOptions(baseUrl: 'http://test'))..httpClientAdapter = adapter;
      notes = LocalNotesRepository(GuestLocalData(), (_) {});
      ai = GuestAiRepository(dio, const GuestStore(), notes, limits.add);
    });

    test('sends the note text itself and allows three requests a day', () async {
      final note = await notes.create(title: 'Redis', content: 'Redis is an in-memory store.');

      for (var i = 0; i < 3; i++) {
        await ai.execute(operation: AiOperation.summarize, noteId: note.id);
      }
      final sent = adapter.requests.first.data as Map;
      expect(sent['scope'], 'SELECTED_TEXT');
      expect(sent['selectedText'], 'Redis is an in-memory store.');
      expect(sent.containsKey('noteId'), isFalse);

      // the fourth is stopped on the device, without asking the server
      final before = adapter.requests.length;
      await expectLater(
        ai.execute(operation: AiOperation.summarize, noteId: note.id),
        throwsA(isA<GuestLimitException>()),
      );
      expect(adapter.requests.length, before);
      expect(limits, [GuestFeature.ai]);
    });

    test("the server's count wins, so clearing the app does not give more requests", () async {
      serverUsed = 3;
      expect((await ai.usage()).usedToday, 3);
      await expectLater(ai.ask('Hi?', AssistantScope.general), throwsA(isA<GuestLimitException>()));

      // even if the device count is lost, the server's 429 brings it back
      await const GuestStore().setAiUsedToday(0);
      await expectLater(ai.ask('Hi?', AssistantScope.general), throwsA(isA<GuestLimitException>()));
      expect(await const GuestStore().aiUsedToday(), 3);
    });

    test('the Idea Arena sends both notes\' text and uses a daily request', () async {
      final a = await notes.create(title: 'Redis', content: 'Fast in memory');
      final b = await notes.create(title: 'Postgres', content: 'Simpler setup');

      final debate = await ai.debate(a, b);

      final sent = adapter.requests.single;
      expect(sent.method, 'POST');
      expect(sent.path, '/api/v1/ai/notes/debate');
      expect(sent.data, {
        'noteA': {'title': 'Redis', 'content': 'Fast in memory'},
        'noteB': {'title': 'Postgres', 'content': 'Simpler setup'},
      });
      expect(debate.voriVerdict, 'Even');
      expect(await const GuestStore().aiUsedToday(), 1);
    });

    test('the Opposite Universe sends the note text and uses a daily request', () async {
      final note = await notes.create(title: 'Plan', content: 'It will work');

      final inversion = await ai.invert(note);

      final sent = adapter.requests.single;
      expect(sent.method, 'POST');
      expect(sent.path, '/api/v1/ai/notes/${note.id}/invert');
      expect(sent.data, {'title': 'Plan', 'content': 'It will work'});
      expect(inversion.title, 'Failure');
      expect(await const GuestStore().aiUsedToday(), 1);

      await const GuestStore().setAiUsedToday(3);
      await expectLater(ai.invert(note), throwsA(isA<GuestLimitException>()));
      expect(adapter.requests, hasLength(1));
    });

    test('the Stress Test sends the note text and uses a daily request', () async {
      final note = await notes.create(title: 'Plan', content: 'It will work');

      final stress = await ai.stressTest(note, StressPersona.pickyCustomer);

      final sent = adapter.requests.single;
      expect(sent.path, '/api/v1/ai/notes/${note.id}/stress-test');
      expect(sent.data, {'persona': 'picky_customer', 'title': 'Plan', 'content': 'It will work'});
      expect(stress.critiques.single.comment, 'Why would I pay?');
      expect(await const GuestStore().aiUsedToday(), 1);

      await const GuestStore().setAiUsedToday(3);
      await expectLater(ai.stressTest(note, StressPersona.pickyCustomer), throwsA(isA<GuestLimitException>()));
      expect(adapter.requests, hasLength(1));
    });

    test('a question to the debate sends the text and uses a daily request too', () async {
      final a = await notes.create(title: 'Redis', content: 'Fast in memory');
      final b = await notes.create(title: 'Postgres', content: 'Simpler setup');

      final reply = await ai.askDebate(a: a, b: b, history: const [], synthesis: '# Both', question: 'Why?');

      final sent = adapter.requests.single;
      expect(sent.method, 'POST');
      expect(sent.path, '/api/v1/ai/notes/debate/ask');
      expect((sent.data as Map)['noteAContent'], 'Fast in memory');
      expect((sent.data as Map)['question'], 'Why?');
      expect(reply.updatedSynthesizedMarkdown, '# Both v2');
      expect(await const GuestStore().aiUsedToday(), 1);

      // with the day's requests used up, nothing is sent and the upgrade sheet is asked for
      await const GuestStore().setAiUsedToday(3);
      await expectLater(
        ai.askDebate(a: a, b: b, history: const [], synthesis: '# Both', question: 'Again?'),
        throwsA(isA<GuestLimitException>()),
      );
      expect(adapter.requests, hasLength(1));
      expect(limits, [GuestFeature.ai]);
    });

    test('asking about one\'s own notes needs an account', () async {
      await expectLater(ai.ask('What do I know?', AssistantScope.myKnowledge), throwsA(isA<GuestLimitException>()));
      expect(limits, [GuestFeature.myKnowledge]);
      expect(adapter.requests, isEmpty);
    });
  });
}
