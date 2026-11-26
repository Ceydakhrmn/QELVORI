/// One round of the debate: [speaker] ("A" or "B") makes [argument] and [weaknessExposed] names the gap
/// it found in the other note (empty when there is none).
class DebateRound {
  const DebateRound({
    required this.roundTitle,
    required this.speaker,
    required this.argument,
    this.weaknessExposed = '',
  });

  final String roundTitle;
  final String speaker;
  final String argument;
  final String weaknessExposed;

  bool get isA => speaker == 'A';

  factory DebateRound.fromJson(Map<String, dynamic> json) => DebateRound(
    roundTitle: json['roundTitle'] as String? ?? '',
    speaker: json['speaker'] as String,
    argument: json['argument'] as String,
    weaknessExposed: json['weaknessExposed'] as String? ?? '',
  );

  Map<String, dynamic> toJson() => {
    'roundTitle': roundTitle,
    'speaker': speaker,
    'argument': argument,
    if (weaknessExposed.isNotEmpty) 'weaknessExposed': weaknessExposed,
  };
}

/// The Idea Arena: two notes argue in rounds, Vori judges, and a new note brings them together.
class Debate {
  const Debate({
    required this.noteATitle,
    required this.noteBTitle,
    required this.coreConflict,
    required this.rounds,
    required this.voriVerdict,
    required this.suggestedQuestions,
    required this.synthesizedMarkdown,
  });

  final String noteATitle;
  final String noteBTitle;

  /// The fundamental disagreement between the two notes.
  final String coreConflict;
  final List<DebateRound> rounds;
  final String voriVerdict;

  /// Follow-up questions the user can ask with one tap.
  final List<String> suggestedQuestions;

  /// A whole note in Markdown, starting with a "# " title line.
  final String synthesizedMarkdown;

  factory Debate.fromJson(Map<String, dynamic> json) => Debate(
    noteATitle: json['noteATitle'] as String,
    noteBTitle: json['noteBTitle'] as String,
    coreConflict: json['coreConflict'] as String,
    rounds: [for (final round in json['rounds'] as List) DebateRound.fromJson(round as Map<String, dynamic>)],
    voriVerdict: json['voriVerdict'] as String,
    suggestedQuestions: [for (final q in json['suggestedQuestions'] as List? ?? const []) q as String],
    synthesizedMarkdown: json['synthesizedMarkdown'] as String,
  );

  /// The synthesis split into a title and the rest, ready to save as a note.
  ({String title, String content}) get synthesisNote => synthesisNoteOf(synthesizedMarkdown);

  /// [markdown] split into a title (its "# " line) and the rest; without one the title names both notes.
  ({String title, String content}) synthesisNoteOf(String markdown) {
    final lines = markdown.trim().split('\n');
    if (lines.isNotEmpty && lines.first.startsWith('# ')) {
      return (title: lines.first.substring(2).trim(), content: lines.skip(1).join('\n').trim());
    }
    return (title: 'Synthesis: $noteATitle × $noteBTitle', content: markdown.trim());
  }
}

/// Both notes' answers to a question put to the debate, Vori's comment and the updated synthesis.
class DebateReply {
  const DebateReply({
    required this.noteAResponse,
    required this.noteBResponse,
    required this.voriComment,
    required this.updatedSynthesizedMarkdown,
  });

  final String noteAResponse;
  final String noteBResponse;
  final String voriComment;
  final String updatedSynthesizedMarkdown;

  factory DebateReply.fromJson(Map<String, dynamic> json) => DebateReply(
    noteAResponse: json['noteAResponse'] as String,
    noteBResponse: json['noteBResponse'] as String,
    voriComment: json['voriComment'] as String,
    updatedSynthesizedMarkdown: json['updatedSynthesizedMarkdown'] as String,
  );
}

/// A question the user asked and the debate's answer to it.
class DebateExchange {
  const DebateExchange({required this.question, required this.reply});

  final String question;
  final DebateReply reply;

  /// The answer as two more rounds, so the next question knows what was already said.
  List<DebateRound> get asRounds => [
    DebateRound(roundTitle: 'Question: $question', speaker: 'A', argument: reply.noteAResponse),
    DebateRound(roundTitle: 'Question: $question', speaker: 'B', argument: reply.noteBResponse),
  ];
}

/// The request body of a question to the debate; the same for accounts and guests.
Map<String, dynamic> debateAskBody({
  required ({String title, String content}) noteA,
  required ({String title, String content}) noteB,
  required List<DebateRound> history,
  required String synthesis,
  required String question,
}) => {
  'noteATitle': noteA.title,
  'noteAContent': noteA.content,
  'noteBTitle': noteB.title,
  'noteBContent': noteB.content,
  'history': [for (final round in history) round.toJson()],
  'currentSynthesizedMarkdown': synthesis,
  'question': question,
};

/// A deep debate can take a free model most of a minute, and the server may try a second one.
const debateTimeout = Duration(minutes: 2);
