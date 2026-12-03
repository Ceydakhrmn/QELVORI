import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../incubation/data/incubation_runner.dart';

import '../data/notes_repository.dart';
import '../domain/note.dart';
import '../domain/notes_view.dart';

/// The notes in one view (all, favorites, archive, a folder or a tag). Several can be open at once,
/// e.g. the favorites tab and a folder.
class NotesListController extends AsyncNotifier<List<Note>> {
  NotesListController(this.view);

  final NotesView view;

  @override
  Future<List<Note>> build() {
    ref.listen(notesChangedProvider, (_, change) {
      if (change.source != view) {
        refresh();
      }
    });
    return _load();
  }

  Future<List<Note>> _load() async {
    final notes = await ref.read(notesRepositoryProvider).list(view: view);
    // layers that came due while the server was off are asked for once the notes are in
    if (view == NotesView.all) {
      unawaited(ref.read(incubationRunnerProvider).runDue(notes));
    }
    return notes;
  }

  Future<void> refresh() async {
    state = await AsyncValue.guard(_load);
  }

  /// Updates the star right away and reverts it if the server call fails.
  Future<void> toggleFavorite(Note note) async {
    _replace(note.copyWith(favorite: !note.favorite));
    try {
      _replace(await ref.read(notesRepositoryProvider).setFavorite(note.id, !note.favorite));
    } catch (_) {
      _restore(note);
      rethrow;
    } finally {
      _notifyOtherViews();
    }
  }

  /// Archives or unarchives a note. It leaves the list right away, and comes back when undone.
  Future<void> setArchived(Note note, bool archived) async {
    _replace(note.copyWith(archived: archived));
    try {
      final updated = await ref.read(notesRepositoryProvider).setArchived(note.id, archived);
      final listed = state.value?.any((n) => n.id == note.id) ?? true;
      if (!listed && view.includes(updated)) {
        await refresh();
      }
    } catch (_) {
      _restore(note);
      rethrow;
    } finally {
      _notifyOtherViews();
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
    } finally {
      _notifyOtherViews();
    }
  }

  Future<void> restore(Note note) async {
    await ref.read(notesRepositoryProvider).restore(note.id);
    await refresh();
    _notifyOtherViews();
  }

  /// Other open lists (e.g. the home screen while a folder is shown) reload in the background.
  void _notifyOtherViews() => ref.read(notesChangedProvider.notifier).changed(except: view);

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

  /// Swaps in the changed note, or drops it when it no longer belongs in this view.
  void _replace(Note note) {
    final notes = state.value;
    if (notes == null) {
      return;
    }
    state = AsyncData([
      for (final n in notes)
        if (n.id != note.id) n else if (view.includes(note)) note,
    ]);
  }
}

final notesListProvider = AsyncNotifierProvider.family<NotesListController, List<Note>, NotesView>(
  NotesListController.new,
);

/// Counts changes to notes, so lists other than the one that made a change can reload.
class NotesChanged extends Notifier<({int version, NotesView? source})> {
  @override
  ({int version, NotesView? source}) build() => (version: 0, source: null);

  void changed({NotesView? except}) => state = (version: state.version + 1, source: except);
}

final notesChangedProvider = NotifierProvider<NotesChanged, ({int version, NotesView? source})>(NotesChanged.new);
