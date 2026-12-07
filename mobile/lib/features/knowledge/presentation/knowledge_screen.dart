import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../shared/widgets/search_pill.dart';
import '../../../shared/widgets/pill.dart';
import '../../../shared/widgets/dashed_border.dart';
import '../../arena/presentation/arena_picker.dart';
import '../../auth/presentation/mascot/fox_mascot.dart';
import '../../notes/domain/note.dart';
import '../../notes/domain/notes_view.dart';
import '../../notes/presentation/note_actions.dart';
import '../../notes/presentation/notes_list_controller.dart';
import '../../organize/domain/folder.dart';
import '../../organize/presentation/organize_actions.dart';
import '../../organize/presentation/organize_controllers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';

/// Everything the user has collected: folders, tags and all notes.
class KnowledgeScreen extends ConsumerWidget {
  const KnowledgeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final notes = ref.watch(notesListProvider(NotesView.all));
    final folders = ref.watch(foldersProvider);
    final tags = ref.watch(tagsProvider);
    final allNotes = notes.value ?? const <Note>[];
    final actions = NoteActions(context, ref, NotesView.all);

    Future<void> refresh() async {
      ref.invalidate(foldersProvider);
      ref.invalidate(tagsProvider);
      await ref.read(notesListProvider(NotesView.all).notifier).refresh();
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('My Knowledge', style: theme.textTheme.headlineSmall),
        toolbarHeight: AppSizes.tabAppBar,
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Archive and trash',
            icon: const Icon(Icons.tune_rounded),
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
        onRefresh: refresh,
        child: CustomScrollView(
          slivers: [
            const SliverPadding(
              padding: EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.xxs, AppSpacing.screen, AppSpacing.lg),
              sliver: SliverToBoxAdapter(child: SearchPill(hint: 'Search...')),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 0, AppSpacing.screen, AppSpacing.lg),
              sliver: SliverToBoxAdapter(
                child: Column(
                  children: [
                    _FeatureBanner(
                      title: 'Idea Arena',
                      subtitle: 'Let two notes debate. Vori referees.',
                      icon: Icons.forum_outlined,
                      onTap: () => openArena(context, ref),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    _FeatureBanner(
                      title: 'CV Tailor',
                      subtitle: 'Tune your CV to a job posting. Only what you approve changes.',
                      icon: Icons.work_outline_rounded,
                      onTap: () => context.push('/cv-tailor'),
                    ),
                  ],
                ),
              ),
            ),
            ...folders.when(
              skipLoadingOnRefresh: true,
              loading: () => const [SliverToBoxAdapter(child: LinearProgressIndicator())],
              error: (error, _) => [
                SliverToBoxAdapter(
                  child: _InlineError(ApiException.from(error).message, onRetry: () => ref.invalidate(foldersProvider)),
                ),
              ],
              data: (list) => [
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
                  sliver: SliverGrid.builder(
                    gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 240,
                      mainAxisSpacing: AppSpacing.sm,
                      crossAxisSpacing: AppSpacing.sm,
                      childAspectRatio: 0.95,
                    ),
                    itemCount: list.length + 1,
                    itemBuilder: (context, index) => index == 0
                        ? _NewFolderCard(onTap: () => OrganizeActions(context, ref).createFolder())
                        : _FolderCard(
                            folder: list[index - 1],
                            noteCount: allNotes.where((n) => n.folderId == list[index - 1].id).length,
                          ),
                  ),
                ),
              ],
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.xl, AppSpacing.screen, AppSpacing.sm),
              sliver: SliverToBoxAdapter(child: Text('Tags', style: theme.textTheme.titleMedium)),
            ),
            SliverToBoxAdapter(
              child: tags.when(
                skipLoadingOnRefresh: true,
                loading: () => const LinearProgressIndicator(),
                error: (error, _) =>
                    _InlineError(ApiException.from(error).message, onRetry: () => ref.invalidate(tagsProvider)),
                data: (list) => SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
                  child: Row(
                    children: [
                      for (final tag in list) ...[
                        _TagChip(tag: tag, noteCount: allNotes.where((n) => n.tags.any((t) => t.id == tag.id)).length),
                        const SizedBox(width: AppSpacing.xs),
                      ],
                      QelvoriPill(
                        label: 'New tag',
                        icon: Icons.add,
                        onTap: () => OrganizeActions(context, ref).createTag(),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.xl, AppSpacing.screen, AppSpacing.sm),
              sliver: SliverToBoxAdapter(
                child: Text(
                  notes.value == null ? 'All notes' : 'All notes (${allNotes.length})',
                  style: theme.textTheme.titleMedium,
                ),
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
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      child: Text(
                        'No notes yet. Tap + to write your first one.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(color: context.colors.textSecondary),
                      ),
                    ),
                  ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
                  sliver: SliverList.separated(
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (context, index) => actions.card(items[index]),
                  ),
                ),
              ],
            ),
            const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.navClearance)),
          ],
        ),
      ),
    );
  }
}

/// An icon that suits the folder's name, standing in for an illustration.
IconData folderIcon(String name) {
  final n = name.toLowerCase();
  bool has(List<String> words) => words.any(n.contains);
  if (has(['soft', 'code', 'dev', 'program', 'tech'])) return Icons.code_rounded;
  if (has(['uni', 'school', 'study', 'course', 'class', 'thesis', 'okul', 'ders'])) return Icons.school_outlined;
  if (has(['idea', 'fikir', 'brain'])) return Icons.lightbulb_outline_rounded;
  if (has(['research', 'arastir', 'araştır', 'science', 'lab'])) return Icons.science_outlined;
  if (has(['work', 'job', 'iş', 'meeting', 'toplant'])) return Icons.work_outline_rounded;
  if (has(['book', 'read', 'kitap'])) return Icons.menu_book_outlined;
  if (has(['travel', 'trip', 'seyahat'])) return Icons.flight_takeoff_rounded;
  if (has(['personal', 'life', 'kişisel', 'günlük', 'diary'])) return Icons.favorite_outline_rounded;
  return Icons.folder_outlined;
}

class _FolderCard extends ConsumerWidget {
  const _FolderCard({required this.folder, required this.noteCount});

  final Folder folder;
  final int noteCount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final color = AppColors.folderColor(folder.id, folder.color);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/folder/${folder.id}'),
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                children: [
                  const Spacer(),
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(color: color.withValues(alpha: 0.14), shape: BoxShape.circle),
                    child: Icon(folderIcon(folder.name), size: 30, color: color),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    folder.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 6),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: colors.primaryLight,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      child: Text(
                        noteCount == 1 ? '1 note' : '$noteCount notes',
                        style: theme.textTheme.labelSmall?.copyWith(color: colors.onPrimaryLight),
                      ),
                    ),
                  ),
                  const Spacer(),
                ],
              ),
            ),
            Positioned(
              top: 0,
              right: 0,
              child: PopupMenuButton<String>(
                tooltip: 'Options for ${folder.name}',
                icon: Icon(Icons.more_horiz, color: colors.textSecondary),
                onSelected: (action) {
                  final organize = OrganizeActions(context, ref);
                  action == 'rename' ? organize.renameFolder(folder) : organize.deleteFolder(folder);
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(value: 'rename', child: Text('Rename')),
                  PopupMenuItem(value: 'delete', child: Text('Delete')),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The first card of the grid: like the folder cards, with a coral dashed outline.
class _NewFolderCard extends StatelessWidget {
  const _NewFolderCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final fg = colors.textPrimary;
    return Material(
      color: colors.surface,
      borderRadius: BorderRadius.circular(AppRadius.md),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: CustomPaint(
          painter: DashedBorderPainter(color: colors.primary.withValues(alpha: 0.6), radius: AppRadius.md),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(color: colors.primary, shape: BoxShape.circle),
                  child: Icon(Icons.add_rounded, color: colors.onPrimary, size: 28),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text('New folder', style: Theme.of(context).textTheme.titleSmall?.copyWith(color: fg)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The way into a Vori feature (Idea Arena, CV Tailor): a wide card under the search bar, above the folders.
class _FeatureBanner extends StatelessWidget {
  const _FeatureBanner({required this.title, required this.subtitle, required this.icon, required this.onTap});

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    return Material(
      color: colors.primaryLight,
      borderRadius: BorderRadius.circular(AppRadius.md),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.sm, AppSpacing.md, AppSpacing.sm),
          child: Row(
            children: [
              const ExcludeSemantics(child: FoxMascot(pose: FoxPose.idle, size: 56)),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: theme.textTheme.titleSmall?.copyWith(color: colors.onPrimaryLight)),
                    const SizedBox(height: 2),
                    Text(subtitle, style: theme.textTheme.bodySmall?.copyWith(color: colors.onPrimaryLight)),
                  ],
                ),
              ),
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(color: colors.primary, shape: BoxShape.circle),
                child: Icon(icon, size: 18, color: colors.onPrimary),
              ),
            ],
          ),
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
        labelStyle: Theme.of(context).textTheme.labelMedium?.copyWith(color: context.colors.onPrimaryLight),
        onPressed: () => context.push('/tag/${tag.id}'),
        deleteIcon: Icon(Icons.more_horiz, size: 18, color: context.colors.onPrimaryLight),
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
