import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../shared/widgets/search_pill.dart';
import '../../notes/domain/note.dart';
import '../../notes/domain/notes_view.dart';
import '../../notes/presentation/note_actions.dart';
import '../../notes/presentation/notes_list_controller.dart';
import '../../organize/domain/folder.dart';
import '../../organize/presentation/organize_actions.dart';
import '../../organize/presentation/organize_controllers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';

enum KnowledgeSection { all, folders, tags }

/// Everything the user has collected: folders, tags and all notes.
class KnowledgeScreen extends ConsumerStatefulWidget {
  const KnowledgeScreen({super.key});

  @override
  ConsumerState<KnowledgeScreen> createState() => _KnowledgeScreenState();
}

class _KnowledgeScreenState extends ConsumerState<KnowledgeScreen> {
  KnowledgeSection _section = KnowledgeSection.all;

  Future<void> _refresh() async {
    ref.invalidate(foldersProvider);
    ref.invalidate(tagsProvider);
    await ref.read(notesListProvider(NotesView.all).notifier).refresh();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final notes = ref.watch(notesListProvider(NotesView.all));
    final folders = ref.watch(foldersProvider);
    final tags = ref.watch(tagsProvider);
    final allNotes = notes.value ?? const <Note>[];

    return Scaffold(
      appBar: AppBar(
        title: Text('My Knowledge', style: theme.textTheme.headlineSmall),
        toolbarHeight: 64,
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Archive and trash',
            icon: const Icon(Icons.tune),
            onSelected: (path) => context.push(path),
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: '/archive',
                child: ListTile(leading: Icon(Icons.archive_outlined), title: Text('Archive')),
              ),
              PopupMenuItem(
                value: '/trash',
                child: ListTile(leading: Icon(Icons.delete_outline), title: Text('Trash')),
              ),
            ],
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              sliver: SliverList.list(
                children: [
                  const SearchPill(hint: 'Search...'),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final (section, label) in const [
                        (KnowledgeSection.all, 'All'),
                        (KnowledgeSection.folders, 'Folders'),
                        (KnowledgeSection.tags, 'Tags'),
                      ])
                        ChoiceChip(
                          label: Text(label),
                          showCheckmark: false,
                          selected: _section == section,
                          labelStyle: TextStyle(
                            color: _section == section ? theme.colorScheme.onPrimary : theme.colorScheme.onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                          onSelected: (_) => setState(() => _section = section),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
            if (_section != KnowledgeSection.tags) ..._folderGrid(folders, allNotes),
            if (_section == KnowledgeSection.tags) _tagList(tags, allNotes),
            if (_section == KnowledgeSection.all) ..._allNotes(notes),
            const SliverToBoxAdapter(child: SizedBox(height: 32)),
          ],
        ),
      ),
    );
  }

  List<Widget> _folderGrid(AsyncValue<List<Folder>> folders, List<Note> notes) {
    return folders.when(
      skipLoadingOnRefresh: true,
      loading: () => const [SliverToBoxAdapter(child: LinearProgressIndicator())],
      error: (error, _) => [
        SliverToBoxAdapter(
          child: _InlineError(ApiException.from(error).message, onRetry: () => ref.invalidate(foldersProvider)),
        ),
      ],
      data: (list) => [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverGrid.builder(
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 220,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.45,
            ),
            itemCount: list.length + 1,
            itemBuilder: (context, index) => index == list.length
                ? _NewFolderCard(onTap: () => OrganizeActions(context, ref).createFolder())
                : _FolderCard(folder: list[index], noteCount: notes.where((n) => n.folderId == list[index].id).length),
          ),
        ),
      ],
    );
  }

  Widget _tagList(AsyncValue<List<NoteTag>> tags, List<Note> notes) {
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      sliver: SliverToBoxAdapter(
        child: tags.when(
          skipLoadingOnRefresh: true,
          loading: () => const LinearProgressIndicator(),
          error: (error, _) =>
              _InlineError(ApiException.from(error).message, onRetry: () => ref.invalidate(tagsProvider)),
          data: (list) => Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final tag in list)
                _TagChip(tag: tag, noteCount: notes.where((n) => n.tags.any((t) => t.id == tag.id)).length),
              ActionChip(
                avatar: const Icon(Icons.add, size: 18),
                label: const Text('New tag'),
                onPressed: () => OrganizeActions(context, ref).createTag(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _allNotes(AsyncValue<List<Note>> notes) {
    final theme = Theme.of(context);
    final actions = NoteActions(context, ref, NotesView.all);
    final count = notes.value?.length;
    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 10),
        sliver: SliverToBoxAdapter(
          child: Text(count == null ? 'All notes' : 'All notes ($count)', style: theme.textTheme.titleMedium),
        ),
      ),
      ...notes.when(
        skipLoadingOnRefresh: true,
        loading: () => const [
          SliverToBoxAdapter(
            child: Center(
              child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()),
            ),
          ),
        ],
        error: (error, _) => [
          SliverToBoxAdapter(
            child: _InlineError(
              ApiException.from(error).message,
              onRetry: () => ref.invalidate(notesListProvider(NotesView.all)),
            ),
          ),
        ],
        data: (items) => [
          if (items.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'No notes yet. Tap + to write your first one.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
              ),
            ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverList.separated(
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) => actions.card(items[index]),
            ),
          ),
        ],
      ),
    ];
  }
}

class _FolderCard extends ConsumerWidget {
  const _FolderCard({required this.folder, required this.noteCount});

  final Folder folder;
  final int noteCount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final color = AppColors.folderColor(folder.id, folder.color);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/folder/${folder.id}'),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.folder_rounded, size: 36, color: color),
                  const Spacer(),
                  PopupMenuButton<String>(
                    tooltip: 'Options for ${folder.name}',
                    icon: Icon(Icons.more_horiz, color: theme.colorScheme.onSurfaceVariant),
                    onSelected: (action) {
                      final organize = OrganizeActions(context, ref);
                      action == 'rename' ? organize.renameFolder(folder) : organize.deleteFolder(folder);
                    },
                    itemBuilder: (context) => const [
                      PopupMenuItem(value: 'rename', child: Text('Rename')),
                      PopupMenuItem(value: 'delete', child: Text('Delete')),
                    ],
                  ),
                ],
              ),
              const Spacer(),
              Text(
                folder.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
              ),
              Text(
                noteCount == 1 ? '1 note' : '$noteCount notes',
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NewFolderCard extends StatelessWidget {
  const _NewFolderCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.primaryContainer.withValues(alpha: 0.5),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: BorderSide(color: colors.primary.withValues(alpha: 0.3)),
      ),
      child: InkWell(
        customBorder: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.lg)),
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.create_new_folder_outlined, color: context.colors.primaryText, size: 30),
            const SizedBox(height: 6),
            Text(
              'New folder',
              style: TextStyle(color: context.colors.primaryText, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

class _TagChip extends ConsumerWidget {
  const _TagChip({required this.tag, required this.noteCount});

  final NoteTag tag;
  final int noteCount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GestureDetector(
      onLongPress: () => _showOptions(context, ref),
      child: InputChip(
        label: Text('#${tag.name}  ·  $noteCount'),
        onPressed: () => context.push('/tag/${tag.id}'),
        deleteIcon: const Icon(Icons.more_horiz, size: 18),
        deleteButtonTooltipMessage: 'Options for ${tag.name}',
        onDeleted: () => _showOptions(context, ref),
      ),
    );
  }

  Future<void> _showOptions(BuildContext context, WidgetRef ref) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Rename'),
              onTap: () => Navigator.of(context).pop('rename'),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: const Text('Delete'),
              onTap: () => Navigator.of(context).pop('delete'),
            ),
          ],
        ),
      ),
    );
    if (action == null || !context.mounted) {
      return;
    }
    final organize = OrganizeActions(context, ref);
    action == 'rename' ? await organize.renameTag(tag) : await organize.deleteTag(tag);
  }
}

class _InlineError extends StatelessWidget {
  const _InlineError(this.message, {required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(child: Text(message)),
          TextButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}
