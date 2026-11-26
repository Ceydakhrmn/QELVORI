import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qelvori/core/network/api_exception.dart';
import 'package:qelvori/features/ai/data/ai_repository.dart';
import 'package:qelvori/features/ai/domain/ai_operation.dart';
import 'package:qelvori/features/arena/domain/debate.dart';

import '../../support/fake_http.dart';
import '../../support/fakes.dart';

void main() {
  late FakeHttpAdapter adapter;
  late AiRepository repository;

  void answer(ResponseBody Function(RequestOptions) handler) {
    adapter = FakeHttpAdapter(handler);
    repository = AiRepository(Dio(BaseOptions(baseUrl: 'http://api.test'))..httpClientAdapter = adapter);
  }

  test('sends selected text with its note', () async {
    answer((_) => jsonBody({'content': '- a\n- b', 'provider': 'groq'}));

    final result = await repository.execute(operation: AiOperation.bulletPoints, noteId: 'n1', selectedText: 'a and b');

    expect(result.content, '- a\n- b');
    expect(result.provider, 'groq');
    final request = adapter.requests.single;
    expect(request.path, '/api/v1/ai/execute');
    expect(request.data, {
      'scope': 'SELECTED_TEXT',
      'operation': 'BULLET_POINTS',
      'noteId': 'n1',
      'selectedText': 'a and b',
    });
  });

  test('works on the whole note and sends the question', () async {
    answer((_) => jsonBody({'content': 'Because it is stateless.', 'provider': 'gemini'}));

    await repository.execute(operation: AiOperation.ask, noteId: 'n1', question: 'Why JWT?');

    expect(adapter.requests.single.data, {
      'scope': 'CURRENT_NOTE',
      'operation': 'ASK',
      'noteId': 'n1',
      'question': 'Why JWT?',
    });
  });

  test('the Idea Arena posts both note ids to the debate endpoint', () async {
    answer(
      (_) => jsonBody({
        'noteATitle': 'Redis',
        'noteBTitle': 'Postgres',
        'coreConflict': 'Speed or simplicity',
        'rounds': [
          {'roundTitle': 'Opening Thesis', 'speaker': 'A', 'argument': 'Memory', 'weaknessExposed': 'B ignores load'},
        ],
        'voriVerdict': 'Even',
        'suggestedQuestions': ['What if traffic doubles?'],
        'synthesizedMarkdown': '# Plan',
      }),
    );

    final debate = await repository.debate(testNote(id: 'a'), testNote(id: 'b', title: 'Postgres'));

    final request = adapter.requests.single;
    expect(request.method, 'POST');
    expect(request.path, '/api/v1/ai/notes/debate');
    expect(request.data, {'noteAId': 'a', 'noteBId': 'b'});
    expect(debate.coreConflict, 'Speed or simplicity');
    expect(debate.voriVerdict, 'Even');
    expect(debate.rounds.single.isA, isTrue);
    expect(debate.rounds.single.roundTitle, 'Opening Thesis');
    expect(debate.rounds.single.weaknessExposed, 'B ignores load');
    expect(debate.suggestedQuestions, ['What if traffic doubles?']);
  });

  test('a question to the debate posts both notes, the rounds so far and the synthesis', () async {
    answer(
      (_) => jsonBody({
        'noteAResponse': 'A holds',
        'noteBResponse': 'B holds',
        'voriComment': 'B wins this one',
        'updatedSynthesizedMarkdown': '# Plan v2',
      }),
    );

    final reply = await repository.askDebate(
      a: testNote(id: 'a', title: 'Redis', content: 'Fast'),
      b: testNote(id: 'b', title: 'Postgres', content: 'Simple'),
      previousRounds: const [
        DebateRound(roundTitle: 'Opening Thesis', speaker: 'A', argument: 'Memory', weaknessExposed: 'No load test'),
        DebateRound(roundTitle: 'Counter-Attack', speaker: 'B', argument: 'Simpler'),
      ],
      synthesis: '# Plan',
      question: 'What if the budget is tight?',
    );

    final request = adapter.requests.single;
    expect(request.method, 'POST');
    expect(request.path, '/api/v1/ai/notes/debate/ask');
    expect(request.data, {
      'noteATitle': 'Redis',
      'noteAContent': 'Fast',
      'noteBTitle': 'Postgres',
      'noteBContent': 'Simple',
      'previousRounds': [
        {'roundTitle': 'Opening Thesis', 'speaker': 'A', 'argument': 'Memory', 'weaknessExposed': 'No load test'},
        {'roundTitle': 'Counter-Attack', 'speaker': 'B', 'argument': 'Simpler'},
      ],
      'currentSynthesizedMarkdown': '# Plan',
      'userQuestion': 'What if the budget is tight?',
    });
    expect(reply.voriComment, 'B wins this one');
    expect(reply.updatedSynthesizedMarkdown, '# Plan v2');
  });

  test('turns server errors into readable messages', () async {
    answer((_) => jsonBody({'detail': 'Daily AI limit of 50 requests reached. Try again tomorrow.'}, status: 429));

    await expectLater(
      repository.execute(operation: AiOperation.summarize, noteId: 'n1'),
      throwsA(isA<ApiException>().having((e) => e.message, 'message', contains('Daily AI limit'))),
    );
  });

  test('every operation maps to a backend name', () {
    expect(AiOperation.values.map((op) => op.apiName), [
      'SUMMARIZE',
      'SHORT_SUMMARY',
      'EXTRACT_MAIN_IDEA',
      'BULLET_POINTS',
      'REWRITE',
      'IMPROVE',
      'SIMPLIFY',
      'EXPAND',
      'CONTINUE_WRITING',
      'EXPLAIN',
      'ASK',
    ]);
    expect(AiOperation.groups.expand((group) => group).toSet(), AiOperation.values.toSet());
  });
}
