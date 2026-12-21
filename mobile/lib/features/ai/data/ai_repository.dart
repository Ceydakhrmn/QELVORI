import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../arena/domain/debate.dart';
import '../../cv_tailor/data/cv_tailor_api.dart';
import '../../cv_tailor/domain/cv_tailoring.dart';
import '../../inversion/domain/inversion.dart';
import '../../notes/domain/note.dart';
import '../../stress_test/data/stress_test_api.dart';
import '../../stress_test/domain/stress_test.dart';
import '../domain/ai_operation.dart';
import '../domain/ai_result.dart';
import '../domain/ai_usage.dart';
import '../domain/assistant_answer.dart';
import '../../guest/data/guest_providers.dart';

class AiRepository {
  AiRepository(this._dio);

  final Dio _dio;

  /// Runs [operation] on [selectedText], or on the whole note when [selectedText] is null.
  /// The note itself is never changed by the server.
  Future<AiResult> execute({
    required AiOperation operation,
    required String noteId,
    String? selectedText,
    String? question,
  }) async {
    final scope = selectedText == null ? AiScope.currentNote : AiScope.selectedText;
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/v1/ai/execute',
        data: {
          'scope': scope.apiName,
          'operation': operation.apiName,
          'noteId': noteId,
          'selectedText': ?selectedText,
          'question': ?question,
        },
      );
      return AiResult.fromJson(response.data!);
    } on DioException catch (e) {
      throw ApiException.from(e);
    }
  }

  /// Asks the assistant; with [AssistantScope.myKnowledge] it answers only from the user's notes.
  Future<AssistantAnswer> ask(String question, AssistantScope scope) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/v1/ai/ask',
        data: {'question': question, 'scope': scope.apiName},
      );
      return AssistantAnswer.fromJson(response.data!);
    } on DioException catch (e) {
      throw ApiException.from(e);
    }
  }

  /// The Idea Arena: lets two of the user's notes debate in rounds. Counts as one AI request.
  Future<Debate> debate(Note a, Note b) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/v1/ai/notes/debate',
        options: Options(receiveTimeout: debateTimeout),
        data: {'noteAId': a.id, 'noteBId': b.id},
      );
      return Debate.fromJson(response.data!);
    } on DioException catch (e) {
      throw ApiException.from(e);
    }
  }

  /// A question to a finished debate: both notes answer it and the synthesis is updated. Counts as one
  /// AI request.
  Future<DebateReply> askDebate({
    required Note a,
    required Note b,
    required List<DebateRound> history,
    required String synthesis,
    required String question,
  }) async {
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
      return DebateReply.fromJson(response.data!);
    } on DioException catch (e) {
      throw ApiException.from(e);
    }
  }

  /// The Opposite Universe: the note with its logical polarity inverted. The server reads the note by its
  /// id; nothing is saved. Counts as one AI request.
  Future<Inversion> invert(Note note) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/v1/ai/notes/${note.id}/invert',
        options: Options(receiveTimeout: inversionTimeout),
      );
      return Inversion.fromJson(response.data!);
    } on DioException catch (e) {
      throw ApiException.from(e);
    }
  }

  /// Stress Test: [persona] critiques the note, each critique anchored to a passage of it. The server reads
  /// the note by its id; nothing is saved. Counts as one AI request.
  Future<StressTest> stressTest(Note note, StressPersona persona) async {
    try {
      return await postStressTest(_dio, note, persona);
    } on DioException catch (e) {
      throw ApiException.from(e);
    }
  }

  /// Stress Test: Vori judges the answers; the score comes from the verdicts. Counts as one AI request.
  Future<StressJudgement> judgeStressTest(Note note, StressTest test, Map<String, String> answers) async {
    try {
      return await postStressJudge(_dio, note, test, answers);
    } on DioException catch (e) {
      throw ApiException.from(e);
    }
  }

  /// CV Tailor: suggests surgical edits that tune a CV to a job posting. Nothing is saved; counts as one
  /// AI request.
  Future<CvTailoring> tailorCv(CvTailorInput input) async {
    try {
      return await postCvTailor(_dio, input);
    } on DioException catch (e) {
      throw ApiException.from(e);
    }
  }

  Future<AiUsage> usage() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>('/api/v1/ai/usage');
      return AiUsage.fromJson(response.data!);
    } on DioException catch (e) {
      throw ApiException.from(e);
    }
  }
}

/// AI with the account's limits, or a guest's small daily quota.
final aiRepositoryProvider = Provider<AiRepository>(
  (ref) => ref.watch(isGuestProvider) ? ref.watch(guestAiRepositoryProvider) : AiRepository(ref.watch(dioProvider)),
);

/// Today's AI usage; reloaded after every AI request.
final aiUsageProvider = FutureProvider.autoDispose<AiUsage>((ref) => ref.watch(aiRepositoryProvider).usage());
