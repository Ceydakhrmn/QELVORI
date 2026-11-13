import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../domain/ai_operation.dart';
import '../domain/ai_result.dart';
import '../domain/ai_usage.dart';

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

  Future<AiUsage> usage() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>('/api/v1/ai/usage');
      return AiUsage.fromJson(response.data!);
    } on DioException catch (e) {
      throw ApiException.from(e);
    }
  }
}

final aiRepositoryProvider = Provider<AiRepository>((ref) => AiRepository(ref.watch(dioProvider)));

/// Today's AI usage; reloaded after every AI request.
final aiUsageProvider = FutureProvider.autoDispose<AiUsage>((ref) => ref.watch(aiRepositoryProvider).usage());
