import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/notes_repository.dart';
import '../domain/note.dart';
import '../domain/notes_view.dart';

/// Which notes the list shows. Changing it reloads the list.
class NotesViewController extends Notifier<NotesView> {
  @override
  NotesView build() => NotesView.all;

  void show(NotesView view) => state = view;
}

final notesViewProvider = NotifierProvider<NotesViewController, NotesView>(NotesViewController.new);

class NotesListController extends AsyncNotifier<List<Note>> {
  NotesView get _view => ref.read(notesViewProvider);

  @override
  Future<List<Note>> build() => ref.read(notesRepositoryProvider).list(view: ref.watch(notesViewProvider));

  Future<void> refresh() async {
    state = await AsyncValue.guard(() => ref.read(notesRepositoryProvider).list(view: _view));
  }

  /// Updates the star right away and reverts it if the server call fails.
  Future<void> toggleFavorite(Note note) async {
    _replace(note.copyWith(favorite: !note.favorite));
    try {
      _replace(await ref.read(notesRepositoryProvider).setFavorite(note.id, !note.favorite));
    } catch (_) {
      _restore(note);
      rethrow;
    }
  }

  /// Archives or unarchives a note. It leaves the list right away, and comes back when undone.
  Future<void> setArchived(Note note, bool archived) async {
    _replace(note.copyWith(archived: archived));
    try {
      final updated = await ref.read(notesRepositoryProvider).setArchived(note.id, archived);
      final listed = state.value?.any((n) => n.id == note.id) ?? true;
      if (!listed && _view.includes(updated)) {
        await refresh();
      }
    } catch (_) {
      _restore(note);
      rethrow;
    }
  }

  Future<void> moveToTrash(Note note) async {
    final before = state.value ?? const <Note>[];
    state = AsyncData(before.where((n) => n.id != note.id).toList());
    try {
      await ref.read(notesRepositoryProvider).moveToTrash(note.id);
    } catch (_) {
      state = AsyncData(before);
      rethrow;
    }
  }

  Future<void> restore(Note note) async {
    await ref.read(notesRepositoryProvider).restore(note.id);
    await refresh();
  }

  /// Puts [note] back where it was, after a failed change.
  void _restore(Note note) {
    final notes = state.value;
    if (notes == null) {
      return;
    }
    if (notes.any((n) => n.id == note.id)) {
      _replace(note);
    } else {
      // it had left the list; the server order decides where it goes back
      refresh();
    }
  }

  /// Swaps in the changed note, or drops it when it no longer belongs in the current view.
  void _replace(Note note) {
    final notes = state.value;
    if (notes == null) {
      return;
    }
    final view = _view;
    state = AsyncData([
      for (final n in notes)
        if (n.id != note.id) n else if (view.includes(note)) note,
    ]);
  }
}

final notesListProvider = AsyncNotifierProvider<NotesListController, List<Note>>(NotesListController.new);
