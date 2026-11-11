/// A note that matches a search, with a short piece of its text.
class SearchHit {
  const SearchHit({required this.id, required this.title, required this.snippet, required this.archived});

  final String id;
  final String title;

  /// Plain text with the matched words wrapped in `<mark>` and `</mark>`.
  final String snippet;
  final bool archived;

  factory SearchHit.fromJson(Map<String, dynamic> json) => SearchHit(
    id: json['id'] as String,
    title: json['title'] as String,
    snippet: (json['snippet'] as String?) ?? '',
    archived: (json['archived'] as bool?) ?? false,
  );
}

/// Splits a snippet into pieces, marking the ones the search matched.
List<({String text, bool match})> splitMarks(String snippet) {
  final parts = <({String text, bool match})>[];
  final pattern = RegExp('<mark>(.*?)</mark>', dotAll: true);
  var start = 0;
  for (final m in pattern.allMatches(snippet)) {
    if (m.start > start) {
      parts.add((text: snippet.substring(start, m.start), match: false));
    }
    parts.add((text: m.group(1)!, match: true));
    start = m.end;
  }
  if (start < snippet.length) {
    parts.add((text: snippet.substring(start), match: false));
  }
  return parts;
}
