import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../ai/data/ai_repository.dart';
import '../../ai/domain/ai_operation.dart';
import '../../ai/domain/ai_result.dart';
import '../../ai/domain/ai_usage.dart';
import '../../ai/domain/assistant_answer.dart';
import '../../arena/domain/debate.dart';
import '../../cv_tailor/data/cv_tailor_api.dart';
import '../../cv_tailor/domain/cv_tailoring.dart';
import '../../inversion/domain/inversion.dart';
import '../../notes/domain/note.dart';
import '../../stress_test/data/stress_test_api.dart';
import '../../stress_test/domain/stress_test.dart';
import '../domain/guest_limits.dart';
import 'guest_store.dart';
import 'local_repositories.dart';

/// Starts a guest on the server: an anonymous id whose token opens the AI endpoints only.
class GuestApi {
  GuestApi(this._dio);

  final Dio _dio;

  Future<({String token, DateTime createdAt})> start() async {
    try {
      final response = await _dio.post<Map<String, dynamic>>('/api/v1/auth/guest');
      final data = response.data!;
      return (token: data['guestToken'] as String, createdAt: DateTime.parse(data['createdAt'] as String));
    } on DioException catch (e) {
      throw ApiException.from(e);
    }
  }
}

final guestApiProvider = Provider<GuestApi>((ref) => GuestApi(ref.watch(dioProvider)));

/// A client that sends the guest token instead of an account's.
final guestDioProvider = Provider<Dio>((ref) {
  final store = ref.watch(guestStoreProvider);
  final dio = Dio(
    BaseOptions(
      baseUrl: AppConfig.apiBaseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 60),
      contentType: Headers.jsonContentType,
    ),
  );
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await store.token();
        if (token != null) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
    ),
  );
  return dio;
});

/// AI for a guest: the note's text is sent as is (the server has no guest notes), only general
/// questions go to the assistant, and at most [GuestLimits.aiPerDay] requests a day. The count is kept
/// on the device and corrected by the server's answer.
class GuestAiRepository implements AiRepository {
  GuestAiRepository(this._dio, this._store, this._notes, this._onLimit);

  final Dio _dio;
  final GuestStore _store;
  final LocalNotesRepository _notes;
  final OnGuestLimit _onLimit;

  Never _limit(GuestFeature feature) {
    _onLimit(feature);
    throw GuestLimitException(feature);
  }

  Future<void> _requireRequestLeft() async {
    if (GuestStatus(startedAt: await _store.startedAt(), now: DateTime.now()).expired) {
      _limit(GuestFeature.expired);
    }
    if (await _store.aiUsedToday() >= GuestLimits.aiPerDay) {
      _limit(GuestFeature.ai);
    }
  }

  /// Turns the server's guest answers into the matching limit, so the device count catches up.
  Future<Never> _fail(DioException e) async {
    final data = e.response?.data;
    final code = data is Map ? data['code'] : null;
    if (code == 'GUEST_AI_LIMIT_EXCEEDED') {
      await _store.setAiUsedToday(GuestLimits.aiPerDay);
      _limit(GuestFeature.ai);
    }
    if (code == 'GUEST_EXPIRED') {
      _limit(GuestFeature.expired);
    }
    throw ApiException.from(e);
  }

  Future<void> _countOne() async => _store.setAiUsedToday(await _store.aiUsedToday() + 1);

  /// One AI request of another feature (ghost notes), under the same daily limit and counting.
  Future<T> request<T>(Future<T> Function(Dio dio) call) async {
    await _requireRequestLeft();
    try {
      final result = await call(_dio);
      await _countOne();
      return result;
    } on DioException catch (e) {
      return _fail(e);
    }
  }

  @override
  Future<AiResult> execute({
    required AiOperation operation,
    required String noteId,
    String? selectedText,
    String? question,
  }) async {
    await _requireRequestLeft();
    final text = selectedText ?? (await _notes.get(noteId)).content;
    if (text.trim().isEmpty) {
      throw const ApiException('The note is empty.');
    }
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/v1/ai/execute',
        data: {
          'scope': AiScope.selectedText.apiName,
          'operation': operation.apiName,
          'selectedText': text,
          'question': ?question,
        },
      );
      await _countOne();
      return AiResult.fromJson(response.data!);
    } on DioException catch (e) {
      return _fail(e);
    }
  }

  @override
  Future<AssistantAnswer> ask(String question, AssistantScope scope) async {
    if (scope == AssistantScope.myKnowledge) {
      _limit(GuestFeature.myKnowledge);
    }
    await _requireRequestLeft();
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/v1/ai/ask',
        data: {'question': question, 'scope': AssistantScope.general.apiName},
      );
      await _countOne();
      return AssistantAnswer.fromJson(response.data!);
    } on DioException catch (e) {
      return _fail(e);
    }
  }

  /// A guest's notes are only on the device, so their text is sent instead of their ids.
  @override
  Future<Debate> debate(Note a, Note b) async {
    await _requireRequestLeft();
    Map<String, String> text(Note note) => {'title': note.title, 'content': note.content};
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/v1/ai/notes/debate',
        options: Options(receiveTimeout: debateTimeout),
        data: {'noteA': text(a), 'noteB': text(b)},
      );
      await _countOne();
      return Debate.fromJson(response.data!);
    } on DioException catch (e) {
      return _fail(e);
    }
  }

  @override
  Future<DebateReply> askDebate({
    required Note a,
    required Note b,
    required List<DebateRound> history,
    required String synthesis,
    required String question,
  }) async {
    await _requireRequestLeft();
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/v1/ai/notes/debate/ask',
        options: Options(receiveTimeout: debateTimeout),
        data: debateAskBody(
          noteA: (title: a.title, content: a.content),
          noteB: (title: b.title, content: b.content),
          history: history,
          synthesis: synthesis,
          question: question,
        ),
      );
      await _countOne();
      return DebateReply.fromJson(response.data!);
    } on DioException catch (e) {
      return _fail(e);
    }
  }

  /// A guest's note is only on the device, so its text is sent along.
  @override
  Future<Inversion> invert(Note note) async {
    await _requireRequestLeft();
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/v1/ai/notes/${note.id}/invert',
        options: Options(receiveTimeout: inversionTimeout),
        data: {'title': note.title, 'content': note.content},
      );
      await _countOne();
      return Inversion.fromJson(response.data!);
    } on DioException catch (e) {
      return _fail(e);
    }
  }

  /// A guest's note is only on the device, so its text is sent along.
  @override
  Future<StressTest> stressTest(Note note, StressPersona persona) async {
    await _requireRequestLeft();
    try {
      final test = await postStressTest(_dio, note, persona, sendText: true);
      await _countOne();
      return test;
    } on DioException catch (e) {
      return _fail(e);
    }
  }

  @override
  Future<StressJudgement> judgeStressTest(Note note, StressTest test, Map<String, String> answers) async {
    await _requireRequestLeft();
    try {
      final judgement = await postStressJudge(_dio, note, test, answers, sendText: true);
      await _countOne();
      return judgement;
    } on DioException catch (e) {
      return _fail(e);
    }
  }

  /// A guest's notes are only on the device, so the CV goes as text or a file.
  @override
  Future<CvTailoring> tailorCv(CvTailorInput input) async {
    await _requireRequestLeft();
    try {
      final tailoring = await postCvTailor(_dio, input);
      await _countOne();
      return tailoring;
    } on DioException catch (e) {
      return _fail(e);
    }
  }

  @override
  Future<AiUsage> usage() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>('/api/v1/ai/usage');
      final usage = AiUsage.fromJson(response.data!);
      // the server's count wins: it is the one that cannot be reset by clearing the app
      await _store.setAiUsedToday(usage.usedToday);
      return usage;
    } on DioException {
      final used = await _store.aiUsedToday();
      return AiUsage(
        available: true,
        usedToday: used,
        dailyLimit: GuestLimits.aiPerDay,
        remainingToday: GuestLimits.aiPerDay - used,
      );
    }
  }
}
