/// One turn of the debate: [speaker] is "A" or "B".
class DebateRound {
  const DebateRound({required this.speaker, required this.argument});

  final String speaker;
  final String argument;

  bool get isA => speaker == 'A';

  factory DebateRound.fromJson(Map<String, dynamic> json) =>
      DebateRound(speaker: json['speaker'] as String, argument: json['argument'] as String);
}

/// The Idea Arena: two notes argue, the fox judges, and a new note brings them together.
class Debate {
  const Debate({
    required this.noteATitle,
    required this.noteBTitle,
    required this.noteAThesis,
    required this.noteBCounter,
    required this.rounds,
    required this.foxVerdict,
    required this.synthesizedMarkdown,
  });

  final String noteATitle;
  final String noteBTitle;
  final String noteAThesis;
  final String noteBCounter;
  final List<DebateRound> rounds;
  final String foxVerdict;

  /// A whole note in Markdown, starting with a "# " title line.
  final String synthesizedMarkdown;

  factory Debate.fromJson(Map<String, dynamic> json) => Debate(
    noteATitle: json['noteATitle'] as String,
    noteBTitle: json['noteBTitle'] as String,
    noteAThesis: json['noteAThesis'] as String,
    noteBCounter: json['noteBCounter'] as String,
    rounds: [for (final round in json['rounds'] as List) DebateRound.fromJson(round as Map<String, dynamic>)],
    foxVerdict: json['foxVerdict'] as String,
    synthesizedMarkdown: json['synthesizedMarkdown'] as String,
  );

  /// The synthesis split into a title (its "# " line) and the rest, ready to save as a note.
  ({String title, String content}) get synthesisNote {
    final lines = synthesizedMarkdown.trim().split('\n');
    if (lines.isNotEmpty && lines.first.startsWith('# ')) {
      return (title: lines.first.substring(2).trim(), content: lines.skip(1).join('\n').trim());
    }
    return (title: 'Synthesis: $noteATitle × $noteBTitle', content: synthesizedMarkdown.trim());
  }
}
