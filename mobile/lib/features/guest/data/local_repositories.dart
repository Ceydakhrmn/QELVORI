import '../../../core/network/api_exception.dart';
import '../../notes/data/notes_repository.dart';
import '../../notes/domain/note.dart';
import '../../notes/domain/notes_view.dart';
import '../../organize/data/folders_repository.dart';
import '../../organize/data/tags_repository.dart';
import '../../organize/domain/folder.dart';
import '../../search/data/search_repository.dart';
import '../../search/domain/search_hit.dart';
import '../domain/guest_limits.dart';
import 'guest_local_data.dart';

/// Called when a guest hits a limit, to open the upgrade prompt.
typedef OnGuestLimit = void Function(GuestFeature feature);

/// Whether the guest trial has ended; the notes are then read only.
typedef TrialEnded = Future<bool> Function();

Future<bool> _never() async => false;

void _ignore(GuestFeature _) {}

/// Stops a change once the trial has ended: opens the upgrade prompt and throws.
Future<void> _requireTrial(TrialEnded ended, OnGuestLimit onLimit) async {
  if (await ended()) {
    onLimit(GuestFeature.expired);
    throw GuestLimitException(GuestFeature.expired);
  }
}

/// A guest's notes, on the device only. At most [GuestLimits.notes] notes outside the trash.
class LocalNotesRepository implements NotesRepository {
  LocalNotesRepository(this._data, this._onLimit, {TrialEnded? ended}) : _ended = ended ?? _never;

  final GuestLocalData _data;
  final OnGuestLimit _onLimit;
  final TrialEnded _ended;

  Future<void> _writable() => _requireTrial(_ended, _onLimit);

  Never _limit(GuestFeature feature) {
    _onLimit(feature);
    throw GuestLimitException(feature);
  }

  int _index(String id) {
    final index = _data.notes.indexWhere((n) => n.id == id);
    if (index < 0) {
      throw const ApiException('This note no longer exists.', statusCode: 404);
    }
    return index;
  }

  List<NoteTag> _tags(List<String> ids) => [for (final id in ids) ?_data.tags.where((t) => t.id == id).firstOrNull];

  Note _with(Note note, {bool? favorite, bool? archived, DateTime? deletedAt, bool clearDeleted = false}) => Note(
    id: note.id,
    title: note.title,
    content: note.content,
    folderId: note.folderId,
    tags: note.tags,
    favorite: favorite ?? note.favorite,
    archived: archived ?? note.archived,
    createdAt: note.createdAt,
    updatedAt: DateTime.now(),
    deletedAt: clearDeleted ? null : (deletedAt ?? note.deletedAt),
  );

  /// Notes as the lists show them: the most recently edited first.
  List<Note> _sorted(Iterable<Note> notes) => notes.toList()..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

  @override
  Future<List<Note>> list({NotesView view = NotesView.all, int size = 100}) async {
    await _data.load();
    return _sorted(_data.notes.where(view.includes)).take(size).toList();
  }

  @override
  Future<List<Note>> listTrash({int size = 100}) async {
    await _data.load();
    final trash = _data.trash.toList()
      ..sort((a, b) => (b.deletedAt ?? b.updatedAt).compareTo(a.deletedAt ?? a.updatedAt));
    return trash.take(size).toList();
  }

  @override
  Future<int> count(NotesView view) async {
    await _data.load();
    return _data.notes.where(view.includes).length;
  }

  @override
  Future<List<DateTime>> createdSince(DateTime since, {NotesView view = NotesView.all}) async {
    await _data.load();
    return _data.notes.where(view.includes).map((n) => n.createdAt).where((d) => !d.isBefore(since)).toList()
      ..sort((a, b) => b.compareTo(a));
  }

  /// Notes that count toward the guest limit: everything outside the trash.
  Future<int> stored() async {
    await _data.load();
    return _data.notes.length;
  }

  @override
  Future<Note> get(String id) async {
    await _data.load();
    return _data.notes[_index(id)];
  }

  @override
  Future<Note> create({
    required String title,
    required String content,
    String? folderId,
    List<String> tagIds = const [],
    DateTime? createdAt,
    DateTime? updatedAt,
  }) async {
    await _writable();
    await _data.load();
    if (_data.notes.length >= GuestLimits.notes) {
      _limit(GuestFeature.notes);
    }
    final now = DateTime.now();
    final note = Note(
      id: _data.newId('note'),
      title: title,
      content: content,
      folderId: folderId,
      tags: _tags(tagIds),
      favorite: false,
      archived: false,
      createdAt: createdAt ?? now,
      updatedAt: updatedAt ?? createdAt ?? now,
    );
    _data.notes.add(note);
    await _data.save();
    return note;
  }

  @override
  Future<Note> update(
    String id, {
    required String title,
    required String content,
    required String? folderId,
    required List<String> tagIds,
  }) async {
    await _writable();
    await _data.load();
    final index = _index(id);
    final note = _data.notes[index];
    final updated = Note(
      id: id,
      title: title,
      content: content,
      folderId: folderId,
      tags: _tags(tagIds),
      favorite: note.favorite,
      archived: note.archived,
      createdAt: note.createdAt,
      updatedAt: DateTime.now(),
    );
    _data.notes[index] = updated;
    await _data.save();
    return updated;
  }

  @override
  Future<Note> setFavorite(String id, bool favorite) async {
    await _writable();
    await _data.load();
    final index = _index(id);
    final note = _data.notes[index] = _with(_data.notes[index], favorite: favorite);
    await _data.save();
    return note;
  }

  @override
  Future<Note> setArchived(String id, bool archived) async {
    await _writable();
    await _data.load();
    final index = _index(id);
    final note = _data.notes[index] = _with(_data.notes[index], archived: archived);
    await _data.save();
    return note;
  }

  @override
  Future<Note> startIncubation(String id) async => _limit(GuestFeature.incubator);

  @override
  Future<Note> stopIncubation(String id) async => _limit(GuestFeature.incubator);

  @override
  Future<Note> incubateStep(String id) async => _limit(GuestFeature.incubator);

  @override
  Future<void> moveToTrash(String id) async {
    await _writable();
    await _data.load();
    final note = _data.notes.removeAt(_index(id));
    _data.trash.insert(0, _with(note, deletedAt: DateTime.now()));
    await _data.save();
  }

  @override
  Future<Note> restore(String id) async {
    await _writable();
    await _data.load();
    if (_data.notes.length >= GuestLimits.notes) {
      _limit(GuestFeature.notes);
    }
    final note = _data.trash.firstWhere((n) => n.id == id);
    _data.trash.remove(note);
    final restored = _with(note, clearDeleted: true);
    _data.notes.add(restored);
    await _data.save();
    return restored;
  }

  @override
  Future<void> deleteForever(String id) async {
    await _writable();
    await _data.load();
    _data.trash.removeWhere((n) => n.id == id);
    await _data.save();
  }

  @override
  Future<void> emptyTrash() async {
    await _writable();
    await _data.load();
    _data.trash.clear();
    await _data.save();
  }
}

/// A guest's folders, on the device only. At most [GuestLimits.folders].
class LocalFoldersRepository implements FoldersRepository {
  LocalFoldersRepository(this._data, this._onLimit, {TrialEnded? ended}) : _ended = ended ?? _never;

  final GuestLocalData _data;
  final OnGuestLimit _onLimit;
  final TrialEnded _ended;

  Future<void> _writable() => _requireTrial(_ended, _onLimit);

  @override
  Future<List<Folder>> list() async {
    await _data.load();
    return List.of(_data.folders);
  }

  @override
  Future<Folder> create(String name) async {
    await _writable();
    await _data.load();
    if (_data.folders.length >= GuestLimits.folders) {
      _onLimit(GuestFeature.folders);
      throw GuestLimitException(GuestFeature.folders);
    }
    final folder = Folder(id: _data.newId('folder'), name: name);
    _data.folders.add(folder);
    await _data.save();
    return folder;
  }

  @override
  Future<Folder> rename(Folder folder, String name) async {
    await _writable();
    await _data.load();
    final renamed = Folder(id: folder.id, name: name, color: folder.color);
    _data.folders[_data.folders.indexWhere((f) => f.id == folder.id)] = renamed;
    await _data.save();
    return renamed;
  }

  @override
  Future<void> delete(String id) async {
    await _writable();
    await _data.load();
    _data.folders.removeWhere((f) => f.id == id);
    _data.ghosts.remove(id);
    // like the server: the folder's notes stay, outside any folder
    Note unfiled(Note n) => n.folderId == id
        ? Note(
            id: n.id,
            title: n.title,
            content: n.content,
            folderId: null,
            tags: n.tags,
            favorite: n.favorite,
            archived: n.archived,
            createdAt: n.createdAt,
            updatedAt: n.updatedAt,
            deletedAt: n.deletedAt,
          )
        : n;
    _data.notes = _data.notes.map(unfiled).toList();
    _data.trash = _data.trash.map(unfiled).toList();
    await _data.save();
  }
}

/// A guest's tags, on the device only.
class LocalTagsRepository implements TagsRepository {
  LocalTagsRepository(this._data, {OnGuestLimit? onLimit, TrialEnded? ended})
    : _onLimit = onLimit ?? _ignore,
      _ended = ended ?? _never;

  final GuestLocalData _data;
  final OnGuestLimit _onLimit;
  final TrialEnded _ended;

  Future<void> _writable() => _requireTrial(_ended, _onLimit);

  @override
  Future<List<NoteTag>> list() async {
    await _data.load();
    return List.of(_data.tags);
  }

  @override
  Future<NoteTag> create(String name) async {
    await _writable();
    await _data.load();
    final tag = NoteTag(id: _data.newId('tag'), name: name);
    _data.tags.add(tag);
    await _data.save();
    return tag;
  }

  @override
  Future<NoteTag> rename(String id, String name) async {
    await _writable();
    await _data.load();
    final renamed = NoteTag(id: id, name: name);
    _data.tags[_data.tags.indexWhere((t) => t.id == id)] = renamed;
    Note retag(Note n) => Note(
      id: n.id,
      title: n.title,
      content: n.content,
      folderId: n.folderId,
      tags: [for (final t in n.tags) t.id == id ? renamed : t],
      favorite: n.favorite,
      archived: n.archived,
      createdAt: n.createdAt,
      updatedAt: n.updatedAt,
      deletedAt: n.deletedAt,
    );
    _data.notes = _data.notes.map(retag).toList();
    _data.trash = _data.trash.map(retag).toList();
    await _data.save();
    return renamed;
  }

  @override
  Future<void> delete(String id) async {
    await _writable();
    await _data.load();
    _data.tags.removeWhere((t) => t.id == id);
    Note untag(Note n) => Note(
      id: n.id,
      title: n.title,
      content: n.content,
      folderId: n.folderId,
      tags: n.tags.where((t) => t.id != id).toList(),
      favorite: n.favorite,
      archived: n.archived,
      createdAt: n.createdAt,
      updatedAt: n.updatedAt,
      deletedAt: n.deletedAt,
    );
    _data.notes = _data.notes.map(untag).toList();
    _data.trash = _data.trash.map(untag).toList();
    await _data.save();
  }
}

/// Searches a guest's notes on the device: every word of the query must appear in the title or the
/// text, ignoring case and Turkish dotted/dotless letters.
class LocalSearchRepository implements SearchRepository {
  LocalSearchRepository(this._data);

  final GuestLocalData _data;

  @override
  Future<List<SearchHit>> search(String query, {int size = 50}) async {
    await _data.load();
    final words = fold(query).split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words.isEmpty) {
      return const [];
    }
    final hits = <(int, SearchHit)>[];
    for (final note in _data.notes) {
      final title = fold(note.title);
      final text = fold(note.content);
      if (!words.every((w) => title.contains(w) || text.contains(w))) {
        continue;
      }
      final score = words.where(title.contains).length * 10 + words.where(text.contains).length;
      hits.add((
        score,
        SearchHit(id: note.id, title: note.title, snippet: _snippet(note.content, words), archived: note.archived),
      ));
    }
    hits.sort((a, b) => b.$1.compareTo(a.$1));
    return hits.take(size).map((h) => h.$2).toList();
  }

  /// Lower case, with Turkish letters folded the way people type them: "İstanbul" and "istanbul" match.
  static String fold(String text) {
    const from = 'İIıŞşĞğÜüÖöÇç';
    const to = 'iiissgguuoocc';
    final buffer = StringBuffer();
    for (final char in text.split('')) {
      final i = from.indexOf(char);
      buffer.write(i >= 0 ? to[i] : char.toLowerCase());
    }
    return buffer.toString();
  }

  /// A short piece of the text around the first match, with the matched words marked.
  static String _snippet(String content, List<String> words) {
    final plain = content.replaceAll(RegExp(r'[#>*`_~\[\]]'), '').replaceAll(RegExp(r'\s+'), ' ').trim();
    final folded = fold(plain);
    var start = 0;
    for (final w in words) {
      final at = folded.indexOf(w);
      if (at >= 0) {
        start = (at - 40).clamp(0, plain.length);
        break;
      }
    }
    final end = (start + 160).clamp(0, plain.length);
    var piece = plain.substring(start, end);
    final foldedPiece = folded.substring(start, end);
    // mark from the end, so earlier positions stay valid
    final marks = <(int, int)>[];
    for (final w in words) {
      var from = 0;
      while (true) {
        final at = foldedPiece.indexOf(w, from);
        if (at < 0) {
          break;
        }
        marks.add((at, at + w.length));
        from = at + w.length;
      }
    }
    marks.sort((a, b) => b.$1.compareTo(a.$1));
    var lastStart = piece.length + 1;
    for (final (s, e) in marks) {
      if (e > lastStart) {
        continue;
      }
      piece = '${piece.substring(0, s)}<mark>${piece.substring(s, e)}</mark>${piece.substring(e)}';
      lastStart = s;
    }
    return '${start > 0 ? '…' : ''}$piece${end < plain.length ? '…' : ''}';
  }
}
