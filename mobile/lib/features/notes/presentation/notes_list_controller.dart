import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/notes_repository.dart';
import '../domain/note.dart';

class NotesListController extends AsyncNotifier<List<Note>> {
  @override
  Future<List<Note>> build() => ref.read(notesRepositoryProvider).list();

  Future<void> refresh() async {
    state = await AsyncValue.guard(() => ref.read(notesRepositoryProvider).list());
  }

  /// Updates the star right away and reverts it if the server call fails.
  Future<void> toggleFavorite(Note note) async {
    _replace(note.copyWith(favorite: !note.favorite));
    try {
      _replace(await ref.read(notesRepositoryProvider).setFavorite(note.id, !note.favorite));
    } catch (_) {
      _replace(note);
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

  void _replace(Note note) {
    final notes = state.value;
    if (notes != null) {
      state = AsyncData([for (final n in notes) n.id == note.id ? note : n]);
    }
  }
}

final notesListProvider = AsyncNotifierProvider<NotesListController, List<Note>>(NotesListController.new);
