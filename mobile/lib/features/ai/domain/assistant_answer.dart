/// Where the assistant looks for its answer.
enum AssistantScope {
  /// Only the user's own notes; the answer lists them as sources.
  myKnowledge('MY_KNOWLEDGE', 'My Knowledge'),

  /// A general question, without the notes.
  general('GENERAL', 'General AI');

  const AssistantScope(this.apiName, this.label);

  final String apiName;
  final String label;
}

/// A note the assistant's answer is based on.
class AnswerSource {
  const AnswerSource({required this.id, required this.title});

  final String id;
  final String title;

  factory AnswerSource.fromJson(Map<String, dynamic> json) =>
      AnswerSource(id: json['id'] as String, title: json['title'] as String);
}

/// The assistant's reply to a question (`POST /api/v1/ai/ask`).
class AssistantAnswer {
  const AssistantAnswer({required this.answer, required this.sources, this.provider});

  final String answer;
  final List<AnswerSource> sources;

  /// `null` when no AI was needed, e.g. nothing in the notes matched.
  final String? provider;

  factory AssistantAnswer.fromJson(Map<String, dynamic> json) => AssistantAnswer(
    answer: json['answer'] as String,
    sources: ((json['sources'] as List?) ?? const [])
        .map((source) => AnswerSource.fromJson(source as Map<String, dynamic>))
        .toList(),
    provider: json['provider'] as String?,
  );
}
