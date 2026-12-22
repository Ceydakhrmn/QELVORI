import 'package:flutter/material.dart';

/// A stress test reads the whole note, so it can take as long as an inversion.
const stressTestTimeout = Duration(minutes: 2);

/// An answer this long counts as a real try in the score estimate; shorter ones do not count yet.
const minAnswerChars = 20;

/// Who critiques the note.
enum StressPersona {
  toughInvestor('tough_investor', 'Tough investor', 'Budget, revenue, market and the numbers', Icons.trending_up),
  pickyCustomer('picky_customer', 'Picky customer', 'Real benefit, price and ease of use', Icons.shopping_bag_outlined),
  seniorArchitect(
    'senior_architect',
    'Senior architect',
    'Scale, security, cost and technical risk',
    Icons.architecture,
  );

  const StressPersona(this.apiName, this.label, this.focus, this.icon);

  final String apiName;
  final String label;
  final String focus;
  final IconData icon;

  static StressPersona fromApiName(String? value) =>
      values.firstWhere((persona) => persona.apiName == value, orElse: () => toughInvestor);
}

/// One critique, anchored to [quote], the passage of the note at [start, end) in its text.
class Critique {
  const Critique({
    required this.id,
    required this.quote,
    required this.start,
    required this.end,
    required this.comment,
  });

  final String id;
  final String quote;
  final int start;
  final int end;
  final String comment;

  factory Critique.fromJson(Map<String, dynamic> json) => Critique(
    id: json['id'] as String,
    quote: json['quote'] as String? ?? '',
    start: (json['start'] as num?)?.toInt() ?? -1,
    end: (json['end'] as num?)?.toInt() ?? -1,
    comment: json['comment'] as String? ?? '',
  );

  Map<String, Object?> toJson() => {'id': id, 'quote': quote, 'comment': comment};

  /// Where the passage is in [content]: the server's place when it still holds the quote, otherwise the
  /// quote's first occurrence; null when the note no longer has it.
  ({int start, int end})? placeIn(String content) {
    if (start >= 0 && end <= content.length && start < end && content.substring(start, end) == quote) {
      return (start: start, end: end);
    }
    final at = quote.isEmpty ? -1 : content.indexOf(quote);
    return at < 0 ? null : (start: at, end: at + quote.length);
  }
}

/// The persona's critiques of a note.
class StressTest {
  const StressTest({required this.sourceTitle, required this.persona, required this.critiques});

  final String sourceTitle;
  final StressPersona persona;
  final List<Critique> critiques;

  factory StressTest.fromJson(Map<String, dynamic> json) => StressTest(
    sourceTitle: json['sourceTitle'] as String? ?? '',
    persona: StressPersona.fromApiName(json['persona'] as String?),
    critiques: [
      for (final critique in json['critiques'] as List? ?? const [])
        Critique.fromJson(critique as Map<String, dynamic>),
    ],
  );
}

/// What the judge decided about one answer.
enum Verdict {
  resolved('resolved', 'Resolved'),
  partly('partly', 'Partly'),
  open('open', 'Still open');

  const Verdict(this.apiName, this.label);

  final String apiName;
  final String label;

  static Verdict fromApiName(String? value) =>
      values.firstWhere((verdict) => verdict.apiName == value, orElse: () => open);
}

/// The judge's verdicts by critique id and the score the server worked out from them.
class StressJudgement {
  const StressJudgement({required this.verdicts, required this.score});

  final Map<String, ({Verdict verdict, String note})> verdicts;
  final int score;

  factory StressJudgement.fromJson(Map<String, dynamic> json) => StressJudgement(
    verdicts: {
      for (final item in (json['verdicts'] as List? ?? const []).cast<Map<String, dynamic>>())
        item['id'] as String: (
          verdict: Verdict.fromApiName(item['verdict'] as String?),
          note: item['note'] as String? ?? '',
        ),
    },
    score: (json['score'] as num?)?.toInt() ?? 0,
  );
}

/// The score before the judge has spoken, worked out on the device: every real answer counts as "partly",
/// so the estimate tops out at 50 and only the judge can raise it further. Same scale as the server's.
int estimateScore(List<Critique> critiques, Map<String, String> answers) {
  if (critiques.isEmpty) {
    return 0;
  }
  final answered = critiques.where((c) => (answers[c.id] ?? '').trim().length >= minAnswerChars).length;
  return (100 * 0.5 * answered / critiques.length).round();
}

/// Vori's face for a score: worried when it is low, pleased (never sleepy) when it is high.
double moodForScore(int score) => ((score.clamp(0, 100) - 50) / 100).toDouble();

/// The note's text split into plain runs and the passages the critiques point at, in order.
List<({String text, String? critiqueId})> highlightRuns(String content, List<Critique> critiques) {
  final places = <({int start, int end, String id})>[];
  for (final critique in critiques) {
    final place = critique.placeIn(content);
    if (place != null && places.every((p) => place.end <= p.start || p.end <= place.start)) {
      places.add((start: place.start, end: place.end, id: critique.id));
    }
  }
  places.sort((a, b) => a.start.compareTo(b.start));
  final runs = <({String text, String? critiqueId})>[];
  var at = 0;
  for (final place in places) {
    if (place.start > at) {
      runs.add((text: content.substring(at, place.start), critiqueId: null));
    }
    runs.add((text: content.substring(place.start, place.end), critiqueId: place.id));
    at = place.end;
  }
  if (at < content.length) {
    runs.add((text: content.substring(at), critiqueId: null));
  }
  return runs;
}

/// The stress test written out as a note: the score, then for every critique a short heading, the passage,
/// the critique, the answer and the verdict. The critique stays body text, so a long one is not a huge heading.
({String title, String content}) stressTestNote({
  required StressTest test,
  required Map<String, String> answers,
  required StressJudgement? judgement,
  required int score,
}) {
  final source = test.sourceTitle.trim().isEmpty ? 'Untitled' : test.sourceTitle.trim();
  final out = StringBuffer()
    ..writeln('**Persona:** ${test.persona.label}  ')
    ..writeln('**Resilience score:** $score/100 (${judgement == null ? 'estimate' : 'judged by Vori'})');
  for (final (i, critique) in test.critiques.indexed) {
    final answer = (answers[critique.id] ?? '').trim();
    final verdict = judgement?.verdicts[critique.id];
    out
      ..writeln()
      ..writeln('### Critique ${i + 1}')
      ..writeln()
      ..writeln('> ${critique.quote.replaceAll('\n', '\n> ')}')
      ..writeln()
      ..writeln('**${test.persona.label}:** ${critique.comment}')
      ..writeln()
      ..writeln('**My answer:** ${answer.isEmpty ? '_No answer yet._' : answer}');
    if (verdict != null) {
      final note = verdict.note.trim();
      out
        ..writeln()
        ..writeln('**Vori:** ${verdict.verdict.label}${note.isEmpty ? '' : ' · $note'}');
    }
  }
  return (title: 'Stress test · $source', content: out.toString().trim());
}
