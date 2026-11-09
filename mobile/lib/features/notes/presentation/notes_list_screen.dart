import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../shared/widgets/relative_time.dart';
import '../../auth/presentation/auth_controller.dart';
import '../domain/note.dart';
import 'notes_list_controller.dart';

class NotesListScreen extends ConsumerWidget {
  const NotesListScreen({super.key});

  Future<void> _open(BuildContext context, WidgetRef ref, String path) async {
    await context.push(path);
    // the editor saves on its own; reload to show the changes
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notes = ref.watch(notesListProvider);
    final user = ref.watch(authControllerProvider).value;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notes'),
        actions: [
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _open(context, ref, '/notes/new'),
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
              ? const _EmptyState()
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
                        onToggleFavorite: () =>
                            ref.read(notesListProvider.notifier).toggleFavorite(note).catchError((Object e) {
                              if (context.mounted) {
                                _showError(context, e);
                              }
                            }),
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
  const _NoteTile({required this.note, required this.onTap, required this.onToggleFavorite});

  final Note note;
  final VoidCallback onTap;
  final VoidCallback onToggleFavorite;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final preview = note.preview;
    return ListTile(
      onTap: onTap,
      title: Text(note.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        [if (preview.isNotEmpty) preview, relativeTime(note.updatedAt)].join('\n'),
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
      ),
      isThreeLine: preview.isNotEmpty,
      trailing: IconButton(
        tooltip: note.favorite ? 'Remove from favorites' : 'Add to favorites',
        icon: Icon(
          note.favorite ? Icons.star : Icons.star_border,
          color: note.favorite ? theme.colorScheme.primary : null,
        ),
        onPressed: onToggleFavorite,
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // a scrollable child keeps pull-to-refresh working on an empty list
    return ListView(
      children: [
        const SizedBox(height: 120),
        Icon(Icons.note_alt_outlined, size: 64, color: theme.colorScheme.outline),
        const SizedBox(height: 16),
        Text('No notes yet', textAlign: TextAlign.center, style: theme.textTheme.titleMedium),
        const SizedBox(height: 4),
        Text('Tap "New note" to write your first one.', textAlign: TextAlign.center, style: theme.textTheme.bodyMedium),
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
