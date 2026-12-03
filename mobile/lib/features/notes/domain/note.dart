import 'context_blocks.dart';

class NoteTag {
  const NoteTag({required this.id, required this.name});

  final String id;
  final String name;

  factory NoteTag.fromJson(Map<String, dynamic> json) =>
      NoteTag(id: json['id'] as String, name: json['name'] as String);

  Map<String, dynamic> toJson() => {'id': id, 'name': name};
}

class Note {
  const Note({
    required this.id,
    required this.title,
    required this.content,
    required this.folderId,
    required this.tags,
    required this.favorite,
    required this.archived,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    this.incubationStage,
    this.nextIncubationAt,
  });

  /// How many layers an incubation adds.
  static const incubationStages = 3;

  /// The idea incubator: null when the note is not incubating, otherwise how many layers it has.
  final int? incubationStage;

  /// When the next incubation layer is due; null when none is.
  final DateTime? nextIncubationAt;

  bool get isIncubating => incubationStage != null && incubationStage! < incubationStages;
  bool get incubationDone => incubationStage != null && incubationStage! >= incubationStages;

  /// Whether the next layer can be asked for now.
  bool incubationDueAt(DateTime now) => isIncubating && nextIncubationAt != null && !nextIncubationAt!.isAfter(now);

  final String id;
  final String title;

  /// Markdown, exactly as the user wrote it.
  final String content;
  final String? folderId;
  final List<NoteTag> tags;
  final bool favorite;
  final bool archived;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// When the note was moved to the trash; `null` for notes that are not in the trash.
  final DateTime? deletedAt;

  factory Note.fromJson(Map<String, dynamic> json) => Note(
    id: json['id'] as String,
    title: json['title'] as String,
    content: (json['content'] as String?) ?? '',
    folderId: json['folderId'] as String?,
    tags: ((json['tags'] as List?) ?? const []).map((tag) => NoteTag.fromJson(tag as Map<String, dynamic>)).toList(),
    favorite: (json['favorite'] as bool?) ?? false,
    archived: (json['archived'] as bool?) ?? false,
    createdAt: DateTime.parse(json['createdAt'] as String),
    updatedAt: DateTime.parse(json['updatedAt'] as String),
    deletedAt: json['deletedAt'] == null ? null : DateTime.parse(json['deletedAt'] as String),
    incubationStage: (json['incubationStage'] as num?)?.toInt(),
    nextIncubationAt: json['nextIncubationAt'] == null ? null : DateTime.parse(json['nextIncubationAt'] as String),
  );

  /// The same shape the server sends, so notes kept on the device read back with [Note.fromJson].
  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'content': content,
    'folderId': folderId,
    'tags': [for (final tag in tags) tag.toJson()],
    'favorite': favorite,
    'archived': archived,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'updatedAt': updatedAt.toUtc().toIso8601String(),
    'deletedAt': deletedAt?.toUtc().toIso8601String(),
    'incubationStage': incubationStage,
    'nextIncubationAt': nextIncubationAt?.toUtc().toIso8601String(),
  };

  Note copyWith({bool? favorite, bool? archived}) => Note(
    id: id,
    title: title,
    content: content,
    folderId: folderId,
    tags: tags,
    favorite: favorite ?? this.favorite,
    archived: archived ?? this.archived,
    createdAt: createdAt,
    updatedAt: updatedAt,
    deletedAt: deletedAt,
    incubationStage: incubationStage,
    nextIncubationAt: nextIncubationAt,
  );

  /// A short plain-text preview of the content for lists.
  String get preview {
    final lines = content
        .split('\n')
        // smart time block markers (:::context[morning] … :::) are not content
        .where((line) => !isContextMarker(line))
        .map(
          (line) => line
              // list, heading and quote markers at the start of a line
              .replaceAll(RegExp(r'^[#>\-*+\s]+'), '')
              // emphasis and code markers, but not the underscores inside words like go_router
              .replaceAll(RegExp(r'[*`~]|(?<!\w)_+|_+(?!\w)'), '')
              .trim(),
        )
        .where((line) => line.isNotEmpty);
    return lines.take(2).join(' · ');
  }
}
