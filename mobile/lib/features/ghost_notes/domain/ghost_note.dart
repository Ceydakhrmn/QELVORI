import '../../notes/domain/note.dart';

/// A scan reads the whole folder, so it can take as long as a debate.
const ghostTimeout = Duration(minutes: 2);

/// A folder needs this many notes with text before Vori can look for gaps.
const minGhostScanNotes = 2;

/// A topic the folder's notes never cover, with three starting questions and the notes it was inferred from.
class GhostNote {
  const GhostNote({
    required this.id,
    required this.topic,
    required this.reason,
    required this.questions,
    required this.basedOn,
  });

  final String id;
  final String topic;
  final String reason;
  final List<String> questions;
  final List<({String id, String title})> basedOn;

  factory GhostNote.fromJson(Map<String, dynamic> json) => GhostNote(
    id: json['id'] as String,
    topic: json['topic'] as String? ?? '',
    reason: json['reason'] as String? ?? '',
    questions: [for (final q in json['questions'] as List? ?? const []) q as String],
    basedOn: [
      for (final source in (json['basedOn'] as List? ?? const []).cast<Map<String, dynamic>>())
        (id: source['id'] as String, title: source['title'] as String? ?? ''),
    ],
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'topic': topic,
    'reason': reason,
    'questions': questions,
    'basedOn': [
      for (final source in basedOn) {'id': source.id, 'title': source.title},
    ],
  };
}

/// The folder's open ghosts; [scannedAt] is null when the folder was never scanned.
class GhostList {
  const GhostList({required this.ghosts, this.scannedAt, this.changedSinceScan = false});

  static const empty = GhostList(ghosts: []);

  final List<GhostNote> ghosts;
  final DateTime? scannedAt;

  /// Notes were added, edited, moved or deleted since the last scan.
  final bool changedSinceScan;

  bool get scanned => scannedAt != null;

  factory GhostList.fromJson(Map<String, dynamic> json) => GhostList(
    ghosts: [
      for (final ghost in (json['ghosts'] as List? ?? const []).cast<Map<String, dynamic>>()) GhostNote.fromJson(ghost),
    ],
    scannedAt: json['scannedAt'] == null ? null : DateTime.parse(json['scannedAt'] as String),
    changedSinceScan: json['changedSinceScan'] as bool? ?? false,
  );
}

/// The notes of a folder Vori can read: not archived, with some text.
int notesWithText(List<Note> notes) => notes.where((n) => n.content.trim().isNotEmpty).length;

/// Changes when a note of the folder is added, edited, moved out or deleted; the device's version of the
/// server's check, for a guest's folders.
String folderFingerprint(List<Note> notes) {
  final parts = [for (final n in notes) '${n.id}:${n.updatedAt.toUtc().toIso8601String()}']..sort();
  return parts.join('|');
}
