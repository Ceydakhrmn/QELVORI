import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../notes/data/notes_repository.dart';
import '../../organize/data/folders_repository.dart';
import '../../organize/data/tags_repository.dart';
import 'guest_local_data.dart';
import 'guest_store.dart';

/// Moves a guest's notes, folders and tags from the device into the account that just signed in or
/// signed up. Folders and tags are matched by name, so nothing is created twice. What could not be
/// moved stays on the device and is tried again at the next sign-in.
class GuestImport {
  GuestImport(this._data, this._store, this._notes, this._folders, this._tags);

  final GuestLocalData _data;
  final GuestStore _store;
  final NotesRepository _notes;
  final FoldersRepository _folders;
  final TagsRepository _tags;

  /// Returns how many notes were moved.
  Future<int> run() async {
    await _data.load();
    if (_data.isEmpty) {
      await _store.clearToken();
      return 0;
    }
    final folderIds = await _matchFolders();
    final tagIds = await _matchTags();
    var moved = 0;
    final left = [..._data.notes];
    for (final note in [..._data.notes]) {
      try {
        var created = await _notes.create(
          title: note.title,
          content: note.content,
          folderId: note.folderId == null ? null : folderIds[note.folderId],
          tagIds: [for (final tag in note.tags) ?tagIds[tag.id]],
          createdAt: note.createdAt,
          updatedAt: note.updatedAt,
        );
        if (note.favorite) {
          created = await _notes.setFavorite(created.id, true);
        }
        if (note.archived) {
          await _notes.setArchived(created.id, true);
        }
        left.remove(note);
        moved++;
      } catch (_) {
        // kept on the device; tried again next time
      }
    }
    _data.notes = left;
    if (left.isEmpty) {
      // the trash of a guest is not moved: like the account's trash it would be emptied anyway
      await _data.clear();
      await _store.clearToken();
    } else {
      await _data.save();
    }
    return moved;
  }

  Future<Map<String, String>> _matchFolders() async {
    final existing = {for (final f in await _folders.list()) f.name.toLowerCase(): f.id};
    final ids = <String, String>{};
    for (final folder in _data.folders) {
      ids[folder.id] = existing[folder.name.toLowerCase()] ?? (await _folders.create(folder.name)).id;
    }
    return ids;
  }

  Future<Map<String, String>> _matchTags() async {
    final existing = {for (final t in await _tags.list()) t.name.toLowerCase(): t.id};
    final ids = <String, String>{};
    for (final tag in _data.tags) {
      ids[tag.id] = existing[tag.name.toLowerCase()] ?? (await _tags.create(tag.name)).id;
    }
    return ids;
  }
}

/// Uses the account's repositories directly: right after signing in, the app is no longer a guest.
final guestImportProvider = Provider<GuestImport>(
  (ref) => GuestImport(
    ref.watch(guestLocalDataProvider),
    ref.watch(guestStoreProvider),
    ref.watch(accountNotesRepositoryProvider),
    ref.watch(accountFoldersRepositoryProvider),
    ref.watch(accountTagsRepositoryProvider),
  ),
);
