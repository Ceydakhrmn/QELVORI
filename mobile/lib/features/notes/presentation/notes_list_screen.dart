import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_spacing.dart';
import '../../ghost_notes/presentation/ghost_notes.dart';
import '../../organize/domain/folder.dart';
import '../../organize/presentation/organize_actions.dart';
import '../../organize/presentation/organize_controllers.dart';
import '../domain/note.dart';
import '../domain/notes_view.dart';
import 'note_actions.dart';
import 'note_navigation.dart';
import 'notes_list_controller.dart';

/// The notes of one view: the favorites tab, the archive, a folder or a tag.
class NotesListScreen extends ConsumerWidget {
  const NotesListScreen({super.key, required this.view});

  final NotesView view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notes = ref.watch(notesListProvider(view));
    final actions = NoteActions(context, ref, view);

    // the folder or tag as it is now, so a rename shows up right away
    final folder = view.kind == NotesViewKind.folder
        ? ref.watch(foldersProvider).value?.where((f) => f.id == view.id).firstOrNull
        : null;
    final tag = view.kind == NotesViewKind.tag
        ? ref.watch(tagsProvider).value?.where((t) => t.id == view.id).firstOrNull
        : null;
    final title = switch (view.kind) {
      NotesViewKind.folder => folder?.name ?? view.title,
      NotesViewKind.tag => tag == null ? view.title : '#${tag.name}',
      _ => view.title,
    };

    return Scaffold(
      appBar: AppBar(
        // the favorites tab gets the large title of the main tabs
        title: Text(
          title,
          style: view.kind == NotesViewKind.favorites ? Theme.of(context).textTheme.headlineSmall : null,
        ),
        toolbarHeight: view.kind == NotesViewKind.favorites ? 64 : null,
        actions: [
          if (folder != null && notes.value != null) FindGapsButton(folder: folder, notes: notes.value!),
          if (folder != null) _FolderMenu(folder: folder),
          if (tag != null) _TagMenu(tag: tag),
        ],
      ),
      floatingActionButton: view.kind == NotesViewKind.archive || view.kind == NotesViewKind.favorites
          ? null
          : FloatingActionButton.extended(
              // a note started in a folder or tag lands in that folder or gets that tag
              onPressed: () => openNote(context, ref, startIn: view),
              icon: const Icon(Icons.edit_outlined),
              label: const Text('New note'),
            ),
      body: notes.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => ListErrorState(
          message: ApiException.from(error).message,
          onRetry: () => ref.invalidate(notesListProvider(view)),
        ),
        data: (items) => RefreshIndicator(
          onRefresh: () => ref.read(notesListProvider(view).notifier).refresh(),
          child: items.isEmpty
              ? _EmptyState(view)
              : ListView.separated(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    8,
                    16,
                    view.kind == NotesViewKind.favorites ? AppSpacing.navClearance : AppSpacing.listEnd,
                  ),
                  // a folder ends with its ghost notes: the topics its notes never cover
                  itemCount: items.length + (folder == null ? 0 : 1),
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) =>
                      index < items.length ? actions.card(items[index]) : FolderGhosts(folder: folder!, notes: items),
                ),
        ),
      ),
    );
  }
}

class _FolderMenu extends ConsumerWidget {
  const _FolderMenu({required this.folder});

  final Folder folder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PopupMenuButton<String>(
      tooltip: 'Folder options',
      onSelected: (action) async {
        final organize = OrganizeActions(context, ref);
        if (action == 'rename') {
          await organize.renameFolder(folder);
        } else if (await organize.deleteFolder(folder) && context.mounted) {
          Navigator.of(context).pop();
        }
      },
      itemBuilder: (context) => const [
        PopupMenuItem(value: 'rename', child: Text('Rename folder')),
        PopupMenuItem(value: 'delete', child: Text('Delete folder')),
      ],
    );
  }
}

class _TagMenu extends ConsumerWidget {
  const _TagMenu({required this.tag});

  final NoteTag tag;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PopupMenuButton<String>(
      tooltip: 'Tag options',
      onSelected: (action) async {
        final organize = OrganizeActions(context, ref);
        if (action == 'rename') {
          await organize.renameTag(tag);
        } else if (await organize.deleteTag(tag) && context.mounted) {
          Navigator.of(context).pop();
        }
      },
      itemBuilder: (context) => const [
        PopupMenuItem(value: 'rename', child: Text('Rename tag')),
        PopupMenuItem(value: 'delete', child: Text('Delete tag')),
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState(this.view);

  final NotesView view;

  @override
  Widget build(BuildContext context) {
    final (icon, title, hint) = switch (view.kind) {
      NotesViewKind.all => (Icons.note_alt_outlined, 'No notes yet', 'Tap + to write your first one.'),
      NotesViewKind.favorites => (
        Icons.star_outline_rounded,
        'No favorites yet',
        'Tap the star on a note to add it here.',
      ),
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
    return EmptyListState(icon: icon, title: title, hint: hint);
  }
}

/// A friendly message for an empty list; scrollable so pull-to-refresh still works.
class EmptyListState extends StatelessWidget {
  const EmptyListState({super.key, required this.icon, required this.title, required this.hint});

  final IconData icon;
  final String title;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      children: [
        const SizedBox(height: 100),
        Center(
          child: Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(color: theme.colorScheme.primaryContainer, shape: BoxShape.circle),
            child: Icon(icon, size: 40, color: theme.colorScheme.primary),
          ),
        ),
        const SizedBox(height: 20),
        Text(title, textAlign: TextAlign.center, style: theme.textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(
          hint,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

class ListErrorState extends StatelessWidget {
  const ListErrorState({super.key, required this.message, required this.onRetry});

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
