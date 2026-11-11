import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../shared/widgets/relative_time.dart';
import '../../auth/presentation/auth_controller.dart';
import '../domain/note.dart';
import '../domain/notes_view.dart';
import 'notes_drawer.dart';
import 'notes_list_controller.dart';

class NotesListScreen extends ConsumerWidget {
  const NotesListScreen({super.key});

  /// Opens another screen and reloads the list afterwards, since notes may have changed there.
  Future<void> _open(BuildContext context, WidgetRef ref, String path, {Object? extra}) async {
    await context.push(path, extra: extra);
    await ref.read(notesListProvider.notifier).refresh();
  }

  void _showError(BuildContext context, Object error) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ApiException.from(error).message)));
  }

  Future<void> _moveToTrash(BuildContext context, WidgetRef ref, Note note) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(notesListProvider.notifier).moveToTrash(note);
      messenger.showSnackBar(
        SnackBar(
          // with an action the message would otherwise stay until tapped
          persist: false,
          content: Text('"${note.title}" moved to trash'),
          action: SnackBarAction(label: 'Undo', onPressed: () => ref.read(notesListProvider.notifier).restore(note)),
        ),
      );
    } catch (e) {
      if (context.mounted) {
        _showError(context, e);
      }
    }
  }

  Future<void> _setArchived(BuildContext context, WidgetRef ref, Note note, bool archived) async {
    final messenger = ScaffoldMessenger.of(context);
    final controller = ref.read(notesListProvider.notifier);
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
      if (context.mounted) {
        _showError(context, e);
      }
    }
  }

  void _toggleFavorite(BuildContext context, WidgetRef ref, Note note) {
    ref.read(notesListProvider.notifier).toggleFavorite(note).catchError((Object e) {
      if (context.mounted) {
        _showError(context, e);
      }
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(notesViewProvider);
    final notes = ref.watch(notesListProvider);
    final user = ref.watch(authControllerProvider).value;

    return Scaffold(
      drawer: NotesDrawer(onOpenTrash: () => _open(context, ref, '/trash')),
      appBar: AppBar(
        title: Text(view.title),
        actions: [
          IconButton(
            tooltip: 'Search',
            icon: const Icon(Icons.search),
            onPressed: () => _open(context, ref, '/search'),
          ),
          PopupMenuButton<String>(
            tooltip: 'Account',
            icon: const Icon(Icons.account_circle_outlined),
            onSelected: (_) => ref.read(authControllerProvider.notifier).logout(),
            itemBuilder: (context) => [
              if (user != null) PopupMenuItem(enabled: false, child: Text(user.email)),
              const PopupMenuItem(value: 'logout', child: Text('Sign out')),
            ],
          ),
        ],
      ),
      floatingActionButton: view.kind == NotesViewKind.archive
          ? null
          : FloatingActionButton.extended(
              // a note started in a folder or tag view lands in that folder or tag
              onPressed: () => _open(context, ref, '/notes/new', extra: view),
              icon: const Icon(Icons.edit_outlined),
              label: const Text('New note'),
            ),
      body: notes.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) =>
            _ErrorState(message: ApiException.from(error).message, onRetry: () => ref.invalidate(notesListProvider)),
        data: (items) => RefreshIndicator(
          onRefresh: () => ref.read(notesListProvider.notifier).refresh(),
          child: items.isEmpty
              ? _EmptyState(view)
              : ListView.separated(
                  padding: const EdgeInsets.only(bottom: 96),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final note = items[index];
                    return Dismissible(
                      key: ValueKey(note.id),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        color: Theme.of(context).colorScheme.errorContainer,
                        child: const Icon(Icons.delete_outline),
                      ),
                      onDismissed: (_) => _moveToTrash(context, ref, note),
                      child: _NoteTile(
                        note: note,
                        onTap: () => _open(context, ref, '/notes/${note.id}'),
                        onToggleFavorite: () => _toggleFavorite(context, ref, note),
                        onSetArchived: (archived) => _setArchived(context, ref, note, archived),
                        onMoveToTrash: () => _moveToTrash(context, ref, note),
                      ),
                    );
                  },
                ),
        ),
      ),
    );
  }
}

class _NoteTile extends StatelessWidget {
  const _NoteTile({
    required this.note,
    required this.onTap,
    required this.onToggleFavorite,
    required this.onSetArchived,
    required this.onMoveToTrash,
  });

  final Note note;
  final VoidCallback onTap;
  final VoidCallback onToggleFavorite;
  final ValueChanged<bool> onSetArchived;
  final VoidCallback onMoveToTrash;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final preview = note.preview;
    final details = [relativeTime(note.updatedAt), for (final tag in note.tags) '#${tag.name}'].join('  ');
    return ListTile(
      onTap: onTap,
      title: Text(note.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        [if (preview.isNotEmpty) preview, details].join('\n'),
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
      ),
      isThreeLine: preview.isNotEmpty,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: note.favorite ? 'Remove from favorites' : 'Add to favorites',
            icon: Icon(
              note.favorite ? Icons.star : Icons.star_border,
              color: note.favorite ? theme.colorScheme.primary : null,
            ),
            onPressed: onToggleFavorite,
          ),
          PopupMenuButton<VoidCallback>(
            tooltip: 'More options',
            onSelected: (action) => action(),
            itemBuilder: (context) => [
              PopupMenuItem(
                value: () => onSetArchived(!note.archived),
                child: ListTile(
                  leading: Icon(note.archived ? Icons.unarchive_outlined : Icons.archive_outlined),
                  title: Text(note.archived ? 'Unarchive' : 'Archive'),
                ),
              ),
              PopupMenuItem(
                value: onMoveToTrash,
                child: const ListTile(leading: Icon(Icons.delete_outline), title: Text('Move to trash')),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState(this.view);

  final NotesView view;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (icon, title, hint) = switch (view.kind) {
      NotesViewKind.all => (Icons.note_alt_outlined, 'No notes yet', 'Tap "New note" to write your first one.'),
      NotesViewKind.favorites => (Icons.star_outline, 'No favorites yet', 'Tap the star on a note to add it here.'),
      NotesViewKind.archive => (
        Icons.archive_outlined,
        'The archive is empty',
        'Archive notes you want to keep but not see every day.',
      ),
      NotesViewKind.folder => (
        Icons.folder_outlined,
        'This folder is empty',
        'Notes you write here go in this folder.',
      ),
      NotesViewKind.tag => (Icons.label_outline, 'No notes with this tag', 'Add the tag to a note in the editor.'),
    };
    // a scrollable child keeps pull-to-refresh working on an empty list
    return ListView(
      children: [
        const SizedBox(height: 120),
        Icon(icon, size: 64, color: theme.colorScheme.outline),
        const SizedBox(height: 16),
        Text(title, textAlign: TextAlign.center, style: theme.textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(hint, textAlign: TextAlign.center, style: theme.textTheme.bodyMedium),
      ],
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            OutlinedButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ),
      ),
    );
  }
}
