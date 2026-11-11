import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../organize/domain/folder.dart';
import '../../organize/presentation/dialogs.dart';
import '../../organize/presentation/organize_controllers.dart';
import '../domain/note.dart';
import '../domain/notes_view.dart';
import 'notes_list_controller.dart';

/// Switches between all notes, favorites, the archive, folders and tags, and opens the trash.
class NotesDrawer extends ConsumerWidget {
  const NotesDrawer({super.key, required this.onOpenTrash});

  final VoidCallback onOpenTrash;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(notesViewProvider);
    final folders = ref.watch(foldersProvider);
    final tags = ref.watch(tagsProvider);

    void show(NotesView view) {
      ref.read(notesViewProvider.notifier).show(view);
      Navigator.of(context).pop();
    }

    Widget viewTile(NotesView view, IconData icon) =>
        ListTile(leading: Icon(icon), title: Text(view.title), selected: current.sameAs(view), onTap: () => show(view));

    return NavigationDrawer(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(28, 16, 16, 8),
          child: Text('QELVORI', style: Theme.of(context).textTheme.titleMedium),
        ),
        viewTile(NotesView.all, Icons.notes_outlined),
        viewTile(NotesView.favorites, Icons.star_outline),
        viewTile(NotesView.archive, Icons.archive_outlined),
        const Divider(),
        _SectionHeader(title: 'Folders', addTooltip: 'New folder', onAdd: () => _createFolder(context, ref)),
        ..._items(
          folders,
          empty: 'No folders yet',
          onRetry: () => ref.invalidate(foldersProvider),
          build: (folder) => _OrganizeTile(
            icon: Icons.folder_outlined,
            label: folder.name,
            selected: current.sameAs(NotesView.folder(folder)),
            onTap: () => show(NotesView.folder(folder)),
            onRename: () => _renameFolder(context, ref, folder),
            onDelete: () => _deleteFolder(context, ref, folder),
          ),
        ),
        const Divider(),
        _SectionHeader(title: 'Tags', addTooltip: 'New tag', onAdd: () => _createTag(context, ref)),
        ..._items(
          tags,
          empty: 'No tags yet',
          onRetry: () => ref.invalidate(tagsProvider),
          build: (tag) => _OrganizeTile(
            icon: Icons.label_outline,
            label: tag.name,
            selected: current.sameAs(NotesView.tag(tag)),
            onTap: () => show(NotesView.tag(tag)),
            onRename: () => _renameTag(context, ref, tag),
            onDelete: () => _deleteTag(context, ref, tag),
          ),
        ),
        const Divider(),
        ListTile(
          leading: const Icon(Icons.delete_outline),
          title: const Text('Trash'),
          onTap: () {
            Navigator.of(context).pop();
            onOpenTrash();
          },
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  List<Widget> _items<T>(
    AsyncValue<List<T>> items, {
    required String empty,
    required VoidCallback onRetry,
    required Widget Function(T item) build,
  }) => items.when(
    loading: () => const [
      Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))),
      ),
    ],
    error: (error, _) => [
      ListTile(
        dense: true,
        title: Text(ApiException.from(error).message),
        trailing: TextButton(onPressed: onRetry, child: const Text('Retry')),
      ),
    ],
    data: (list) => list.isEmpty
        ? [ListTile(dense: true, enabled: false, title: Text(empty))]
        : [for (final item in list) build(item)],
  );

  Future<void> _run(BuildContext context, Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ApiException.from(e).message)));
      }
    }
  }

  Future<void> _createFolder(BuildContext context, WidgetRef ref) async {
    final name = await askName(context, title: 'New folder', action: 'Create', maxLength: folderNameMaxLength);
    if (name != null && context.mounted) {
      await _run(context, () => ref.read(foldersProvider.notifier).create(name));
    }
  }

  Future<void> _renameFolder(BuildContext context, WidgetRef ref, Folder folder) async {
    final name = await askName(context, title: 'Rename folder', initial: folder.name, maxLength: folderNameMaxLength);
    if (name == null || name == folder.name || !context.mounted) {
      return;
    }
    await _run(context, () async {
      final renamed = await ref.read(foldersProvider.notifier).rename(folder, name);
      if (ref.read(notesViewProvider).sameAs(NotesView.folder(folder))) {
        ref.read(notesViewProvider.notifier).show(NotesView.folder(renamed));
      }
    });
  }

  Future<void> _deleteFolder(BuildContext context, WidgetRef ref, Folder folder) async {
    final confirmed = await confirm(
      context,
      title: 'Delete "${folder.name}"?',
      message: 'The notes in this folder are kept; they just will not be in a folder any more.',
      action: 'Delete',
    );
    if (!confirmed || !context.mounted) {
      return;
    }
    await _run(context, () async {
      await ref.read(foldersProvider.notifier).delete(folder);
      if (ref.read(notesViewProvider).sameAs(NotesView.folder(folder))) {
        ref.read(notesViewProvider.notifier).show(NotesView.all);
      } else {
        await ref.read(notesListProvider.notifier).refresh();
      }
    });
  }

  Future<void> _createTag(BuildContext context, WidgetRef ref) async {
    final name = await askName(context, title: 'New tag', action: 'Create', maxLength: tagNameMaxLength);
    if (name != null && context.mounted) {
      await _run(context, () => ref.read(tagsProvider.notifier).create(name));
    }
  }

  Future<void> _renameTag(BuildContext context, WidgetRef ref, NoteTag tag) async {
    final name = await askName(context, title: 'Rename tag', initial: tag.name, maxLength: tagNameMaxLength);
    if (name == null || name == tag.name || !context.mounted) {
      return;
    }
    await _run(context, () async {
      final renamed = await ref.read(tagsProvider.notifier).rename(tag, name);
      if (ref.read(notesViewProvider).sameAs(NotesView.tag(tag))) {
        ref.read(notesViewProvider.notifier).show(NotesView.tag(renamed));
      } else {
        await ref.read(notesListProvider.notifier).refresh();
      }
    });
  }

  Future<void> _deleteTag(BuildContext context, WidgetRef ref, NoteTag tag) async {
    final confirmed = await confirm(
      context,
      title: 'Delete "${tag.name}"?',
      message: 'The tag is removed from every note that has it. The notes themselves are kept.',
      action: 'Delete',
    );
    if (!confirmed || !context.mounted) {
      return;
    }
    await _run(context, () async {
      await ref.read(tagsProvider.notifier).delete(tag);
      if (ref.read(notesViewProvider).sameAs(NotesView.tag(tag))) {
        ref.read(notesViewProvider.notifier).show(NotesView.all);
      } else {
        await ref.read(notesListProvider.notifier).refresh();
      }
    });
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.addTooltip, required this.onAdd});

  final String title;
  final String addTooltip;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 0, 12, 0),
      child: Row(
        children: [
          Expanded(
            child: Text(title, style: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          ),
          IconButton(tooltip: addTooltip, icon: const Icon(Icons.add), onPressed: onAdd),
        ],
      ),
    );
  }
}

class _OrganizeTile extends StatelessWidget {
  const _OrganizeTile({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    required this.onRename,
    required this.onDelete,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onRename;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
      selected: selected,
      onTap: onTap,
      trailing: PopupMenuButton<VoidCallback>(
        tooltip: 'Options for $label',
        icon: const Icon(Icons.more_vert, size: 20),
        onSelected: (action) => action(),
        itemBuilder: (context) => [
          PopupMenuItem(value: onRename, child: const Text('Rename')),
          PopupMenuItem(value: onDelete, child: const Text('Delete')),
        ],
      ),
    );
  }
}
