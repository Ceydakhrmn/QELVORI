import 'package:dio/dio.dart';

import '../../notes/domain/note.dart';
import '../domain/stress_test.dart';

/// Asks [persona] to critique [note]. A signed-in user's note is read on the server by its id; a guest's
/// note is only on the device, so [sendText] sends its title and text along.
Future<StressTest> postStressTest(Dio dio, Note note, StressPersona persona, {bool sendText = false}) async {
  final response = await dio.post<Map<String, dynamic>>(
    '/api/v1/ai/notes/${note.id}/stress-test',
    options: Options(receiveTimeout: stressTestTimeout),
    data: {
      'persona': persona.apiName,
      if (sendText) ...{'title': note.title, 'content': note.content},
    },
  );
  return StressTest.fromJson(response.data!);
}

/// Asks Vori to judge the [answers] (by critique id) to the critiques of [note].
Future<StressJudgement> postStressJudge(
  Dio dio,
  Note note,
  StressTest test,
  Map<String, String> answers, {
  bool sendText = false,
}) async {
  final response = await dio.post<Map<String, dynamic>>(
    '/api/v1/ai/notes/${note.id}/stress-test/judge',
    options: Options(receiveTimeout: stressTestTimeout),
    data: {
      'persona': test.persona.apiName,
      if (sendText) ...{'title': note.title, 'content': note.content},
      'critiques': [for (final critique in test.critiques) critique.toJson()],
      'answers': {for (final critique in test.critiques) critique.id: (answers[critique.id] ?? '').trim()},
    },
  );
  return StressJudgement.fromJson(response.data!);
}
