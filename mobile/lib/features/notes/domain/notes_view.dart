import '../../organize/domain/folder.dart';
import 'note.dart';

enum NotesViewKind { all, favorites, archive, folder, tag }

/// Which notes the list shows: everything, favorites, the archive, one folder or one tag.
class NotesView {
  const NotesView._(this.kind, {this.id, this.name});

  factory NotesView.folder(Folder folder) => NotesView._(NotesViewKind.folder, id: folder.id, name: folder.name);

  factory NotesView.tag(NoteTag tag) => NotesView._(NotesViewKind.tag, id: tag.id, name: tag.name);

  /// A folder or tag known only by its id, e.g. from a link; the screen looks up its name.
  const NotesView.byId(this.kind, String this.id) : name = null;

  static const all = NotesView._(NotesViewKind.all);
  static const favorites = NotesView._(NotesViewKind.favorites);
  static const archive = NotesView._(NotesViewKind.archive);

  final NotesViewKind kind;

  /// The folder or tag id.
  final String? id;

  /// The folder or tag name.
  final String? name;

  String get title => switch (kind) {
    NotesViewKind.all => 'All notes',
    NotesViewKind.favorites => 'Favorites',
    NotesViewKind.archive => 'Archive',
    NotesViewKind.folder => name ?? 'Folder',
    NotesViewKind.tag => name == null ? 'Tag' : '#$name',
  };

  /// Query parameters for `GET /api/v1/notes`.
  Map<String, Object> get query => switch (kind) {
    NotesViewKind.all => const {},
    NotesViewKind.favorites => const {'favorite': true},
    NotesViewKind.archive => const {'archived': true},
    NotesViewKind.folder => {'folderId': id!},
    NotesViewKind.tag => {'tagId': id!},
  };

  /// Whether [note] belongs in this view, e.g. after it was archived or unstarred.
  bool includes(Note note) => switch (kind) {
    NotesViewKind.all => !note.archived,
    NotesViewKind.favorites => note.favorite && !note.archived,
    NotesViewKind.archive => note.archived,
    NotesViewKind.folder => note.folderId == id && !note.archived,
    NotesViewKind.tag => note.tags.any((tag) => tag.id == id) && !note.archived,
  };

  /// Two views are the same list of notes even if the folder or tag was renamed since.
  @override
  bool operator ==(Object other) => other is NotesView && other.kind == kind && other.id == id;

  @override
  int get hashCode => Object.hash(kind, id);
}
