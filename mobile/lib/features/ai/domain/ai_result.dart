class AiResult {
  const AiResult({required this.content, required this.provider});

  /// Markdown produced by the AI.
  final String content;

  /// Which service answered, e.g. "groq".
  final String provider;

  factory AiResult.fromJson(Map<String, dynamic> json) =>
      AiResult(content: json['content'] as String, provider: (json['provider'] as String?) ?? '');
}
