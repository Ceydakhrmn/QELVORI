import 'dart:typed_data';

import 'cv_keywords.dart';

/// Reading a posting (maybe a picture) and a whole CV can take a while.
const cvTailorTimeout = Duration(minutes: 2);

/// A file the user picked: a picture of a job posting or a CV (PDF, DOCX, Markdown).
class CvUpload {
  const CvUpload({required this.name, required this.bytes});

  final String name;
  final Uint8List bytes;
}

/// What goes to the server: the posting as text and/or a picture, and the CV as text or a file.
class CvTailorInput {
  const CvTailorInput({this.jobPostingText, this.jobPostingImage, this.cvMarkdown, this.cvFile});

  final String? jobPostingText;
  final CvUpload? jobPostingImage;
  final String? cvMarkdown;
  final CvUpload? cvFile;

  bool get hasPosting => (jobPostingText?.trim().isNotEmpty ?? false) || jobPostingImage != null;

  bool get hasCv => (cvMarkdown?.trim().isNotEmpty ?? false) || cvFile != null;
}

/// One surgical change the AI suggests: the CV's exact text, the new text and why.
class CvEdit {
  const CvEdit({
    required this.id,
    required this.section,
    required this.originalText,
    required this.suggestedText,
    required this.reason,
    required this.start,
    required this.end,
  });

  final String id;

  /// Summary, Experience, Projects, Skills or Other.
  final String section;
  final String originalText;
  final String suggestedText;
  final String reason;

  /// Where [originalText] is in [CvTailoring.originalCvMarkdown]: [start, end).
  final int start;
  final int end;

  factory CvEdit.fromJson(Map<String, dynamic> json) => CvEdit(
    id: json['id'] as String,
    section: json['section'] as String? ?? 'Other',
    originalText: json['originalText'] as String,
    suggestedText: json['suggestedText'] as String,
    reason: json['reason'] as String? ?? '',
    start: json['start'] as int,
    end: json['end'] as int,
  );
}

/// The server's answer: the role and keywords of the posting, the scores and the suggested edits.
class CvTailoring {
  const CvTailoring({
    required this.role,
    required this.keywords,
    required this.matchScoreBefore,
    required this.matchScoreAfter,
    required this.missingKeywords,
    required this.edits,
    required this.originalCvMarkdown,
    required this.tailoredFullMarkdown,
    this.atsWarnings = const [],
  });

  final String role;
  final List<String> keywords;
  final int matchScoreBefore;

  /// The score with every edit accepted.
  final int matchScoreAfter;
  final List<String> missingKeywords;
  final List<CvEdit> edits;

  /// The CV as the server read it (also from a file); the edits point into it.
  final String originalCvMarkdown;
  final String tailoredFullMarkdown;

  /// What in the CV goes against today's CV and ATS practice (form, cliches, structure) that no edit
  /// fixes, such as skill bars or a photo. Often empty; an older server does not send it.
  final List<String> atsWarnings;

  factory CvTailoring.fromJson(Map<String, dynamic> json) {
    final summary = json['extractedJobSummary'] as Map<String, dynamic>? ?? const {};
    return CvTailoring(
      role: summary['role'] as String? ?? '',
      keywords: [for (final k in summary['keywords'] as List? ?? const []) k as String],
      matchScoreBefore: json['matchScoreBefore'] as int? ?? 0,
      matchScoreAfter: json['matchScoreAfter'] as int? ?? 0,
      missingKeywords: [for (final k in json['missingKeywords'] as List? ?? const []) k as String],
      edits: [for (final e in json['edits'] as List? ?? const []) CvEdit.fromJson(e as Map<String, dynamic>)],
      originalCvMarkdown: json['originalCvMarkdown'] as String,
      tailoredFullMarkdown: json['tailoredFullMarkdown'] as String? ?? '',
      atsWarnings: [
        for (final w in json['atsWarnings'] as List? ?? const [])
          if (w is String && w.trim().isNotEmpty) w.trim(),
      ],
    );
  }
}

/// A gap Vori leaves for the user to fill, such as `[X% faster]`; a Markdown link `[GitHub](url)` is not one.
final _placeholder = RegExp(r'\[[^\[\]\n]{1,60}\](?!\()');

enum EditDecision { pending, accepted, rejected }

/// The user's choices on a tailoring: each edit is pending until accepted or rejected, and an accepted
/// edit may carry the user's own wording. Only accepted edits reach the final CV.
class CvReview {
  const CvReview(this.tailoring, {this.decisions = const {}, this.ownText = const {}});

  final CvTailoring tailoring;
  final Map<String, EditDecision> decisions;

  /// The user's own wording for an edit, in place of the suggestion.
  final Map<String, String> ownText;

  EditDecision decisionOf(CvEdit edit) => decisions[edit.id] ?? EditDecision.pending;

  /// The text that replaces [edit]'s original when it is accepted.
  String textOf(CvEdit edit) => ownText[edit.id] ?? edit.suggestedText;

  CvReview decide(CvEdit edit, EditDecision decision) =>
      CvReview(tailoring, decisions: {...decisions, edit.id: decision}, ownText: ownText);

  /// Accepts [edit] with the user's own [text].
  CvReview rewrite(CvEdit edit, String text) => CvReview(
    tailoring,
    decisions: {...decisions, edit.id: EditDecision.accepted},
    ownText: {...ownText, edit.id: text},
  );

  CvReview acceptAll() =>
      CvReview(tailoring, decisions: {for (final e in tailoring.edits) e.id: EditDecision.accepted}, ownText: ownText);

  List<CvEdit> get accepted => [
    for (final e in tailoring.edits)
      if (decisionOf(e) == EditDecision.accepted) e,
  ];

  /// The CV with only the accepted edits applied; everything else stays as it was.
  String get finalMarkdown {
    final cv = tailoring.originalCvMarkdown;
    final edits = [...accepted]..sort((a, b) => b.start.compareTo(a.start));
    var out = cv;
    for (final edit in edits) {
      if (edit.start < 0 || edit.end > out.length || edit.start > edit.end) {
        continue;
      }
      out = out.replaceRange(edit.start, edit.end, textOf(edit));
    }
    return out;
  }

  /// The match score of [finalMarkdown]; the server's before score while nothing is accepted.
  int get currentScore =>
      accepted.isEmpty ? tailoring.matchScoreBefore : keywordScore(finalMarkdown, tailoring.keywords);

  List<String> get missingNow => missingKeywords(finalMarkdown, tailoring.keywords);

  /// The placeholders still in the accepted changes, such as `[X% faster]`, in CV order, each once.
  List<String> get placeholders {
    final edits = [...accepted]..sort((a, b) => a.start.compareTo(b.start));
    return {
      for (final edit in edits)
        for (final match in _placeholder.allMatches(textOf(edit))) match.group(0)!,
    }.toList();
  }
}
