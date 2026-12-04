/// An inversion reads and rewrites the whole note, so it can take as long as a debate.
const inversionTimeout = Duration(minutes: 2);

/// The Opposite Universe of a note: every assumption, thesis and cause and effect turned around.
class Inversion {
  const Inversion({required this.sourceTitle, required this.title, required this.invertedMarkdown});

  /// The title of the note that was inverted.
  final String sourceTitle;

  /// The inverted note's title (its "# " line).
  final String title;

  /// The whole inverted note in Markdown, starting with a "# " title line.
  final String invertedMarkdown;

  factory Inversion.fromJson(Map<String, dynamic> json) => Inversion(
    sourceTitle: json['sourceTitle'] as String? ?? '',
    title: json['title'] as String? ?? '',
    invertedMarkdown: json['invertedMarkdown'] as String,
  );

  /// The inverted note split into a title and the rest, ready to save as a new note.
  ({String title, String content}) get asNote {
    final lines = invertedMarkdown.trim().split('\n');
    if (lines.isNotEmpty && lines.first.startsWith('# ')) {
      return (title: lines.first.substring(2).trim(), content: lines.skip(1).join('\n').trim());
    }
    final fallback = title.isNotEmpty ? title : 'Opposite of ${sourceTitle.isEmpty ? 'Untitled' : sourceTitle}';
    return (title: fallback, content: invertedMarkdown.trim());
  }
}
