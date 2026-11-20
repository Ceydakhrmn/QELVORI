import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../shared/widgets/note_card.dart';
import '../domain/note.dart';
import '../domain/notes_view.dart';
import 'note_navigation.dart';
import 'notes_list_controller.dart';
import '../../guest/domain/guest_limits.dart';

/// Builds note cards for the list showing [view], with favorite, archive and trash actions
/// that update that list right away and offer an undo.
class NoteActions {
  const NoteActions(this.context, this.ref, this.view);

  final BuildContext context;
  final WidgetRef ref;
  final NotesView view;

  NotesListController get _controller => ref.read(notesListProvider(view).notifier);

  /// A card that can also be swiped away into the trash.
  Widget card(Note note) => Dismissible(
    key: ValueKey('note-${note.id}'),
    direction: DismissDirection.endToStart,
    background: Container(
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Icon(Icons.delete_outline),
    ),
    onDismissed: (_) => moveToTrash(note),
    child: NoteCard(
      note: note,
      onTap: () => openNote(context, ref, id: note.id),
      onToggleFavorite: () => toggleFavorite(note),
      onSetArchived: (archived) => setArchived(note, archived),
      onMoveToTrash: () => moveToTrash(note),
    ),
  );

  void _showError(Object error) {
    // a guest limit already opened the upgrade prompt
    if (error is GuestLimitException) {
      return;
    }
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ApiException.from(error).message)));
    }
  }

  void toggleFavorite(Note note) => _controller.toggleFavorite(note).catchError(_showError);

  Future<void> setArchived(Note note, bool archived) async {
    final messenger = ScaffoldMessenger.of(context);
    final controller = _controller;
    try {
      await controller.setArchived(note, archived);
      messenger.showSnackBar(
        SnackBar(
          // with an action the message would otherwise stay until tapped
          persist: false,
          content: Text(archived ? '"${note.title}" archived' : '"${note.title}" moved back to notes'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => controller.setArchived(note.copyWith(archived: archived), !archived).catchError((_) {}),
          ),
        ),
      );
    } catch (e) {
      _showError(e);
    }
  }

  Future<void> moveToTrash(Note note) async {
    final messenger = ScaffoldMessenger.of(context);
    final controller = _controller;
    try {
      await controller.moveToTrash(note);
      messenger.showSnackBar(
        SnackBar(
          persist: false,
          content: Text('"${note.title}" moved to trash'),
          action: SnackBarAction(label: 'Undo', onPressed: () => controller.restore(note).catchError((_) {})),
        ),
      );
    } catch (e) {
      _showError(e);
    }
  }
}
