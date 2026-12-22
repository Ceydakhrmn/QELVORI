import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../ai/data/ai_repository.dart';
import '../../auth/presentation/mascot/fox_mascot.dart';
import '../../guest/domain/guest_limits.dart';
import '../../notes/domain/note.dart';
import '../../notes/presentation/notes_list_controller.dart';
import '../../organize/domain/folder.dart';
import '../../organize/presentation/organize_controllers.dart';
import '../../premium/presentation/see_premium.dart';
import '../data/ghost_repository.dart';
import '../domain/ghost_note.dart';

/// The folder's open ghosts; reloaded when notes change, so "Folder changed since the last scan" shows up.
final ghostsProvider = FutureProvider.autoDispose.family<GhostList, String>((ref, folderId) async {
  ref.watch(notesChangedProvider);
  final folders = await ref.watch(foldersProvider.future);
  final folder = folders.where((f) => f.id == folderId).firstOrNull;
  return folder == null ? GhostList.empty : ref.read(ghostRepositoryProvider).list(folder);
});

/// The folders Vori is scanning right now.
class GhostScanning extends Notifier<Set<String>> {
  @override
  Set<String> build() => const {};

  void set(String folderId, bool scanning) =>
      state = scanning ? {...state, folderId} : state.where((id) => id != folderId).toSet();
}

final ghostScanningProvider = NotifierProvider<GhostScanning, Set<String>>(GhostScanning.new);

/// Asks Vori for the topics the folder's notes never cover; one AI request.
Future<void> scanFolder(BuildContext context, WidgetRef ref, Folder folder, List<Note> notes) async {
  final messenger = ScaffoldMessenger.of(context);
  if (notesWithText(notes.where((n) => !n.archived).toList()) < minGhostScanNotes) {
    messenger.showSnackBar(const SnackBar(content: Text('Add at least two notes with text to find gaps.')));
    return;
  }
  final scanning = ref.read(ghostScanningProvider.notifier);
  if (ref.read(ghostScanningProvider).contains(folder.id)) {
    return;
  }
  scanning.set(folder.id, true);
  try {
    final result = await ref.read(ghostRepositoryProvider).scan(folder);
    ref
      ..invalidate(aiUsageProvider)
      ..invalidate(ghostsProvider(folder.id));
    if (result.ghosts.isEmpty) {
      messenger.showSnackBar(const SnackBar(content: Text('Vori found no gaps in this folder.')));
    }
  } catch (e) {
    if (e is! GuestLimitException && context.mounted) {
      messenger.showSnackBar(aiErrorSnackBar(context, e));
    }
  } finally {
    scanning.set(folder.id, false);
  }
}

/// "Find gaps" in the folder's app bar.
class FindGapsButton extends ConsumerWidget {
  const FindGapsButton({super.key, required this.folder, required this.notes});

  final Folder folder;
  final List<Note> notes;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scanning = ref.watch(ghostScanningProvider).contains(folder.id);
    return IconButton(
      tooltip: 'Find gaps',
      icon: const Icon(Icons.radar_rounded),
      onPressed: scanning ? null : () => scanFolder(context, ref, folder, notes),
    );
  }
}

/// Under the folder's notes: what Vori found missing, as translucent ghost cards, or an invitation to look.
class FolderGhosts extends ConsumerWidget {
  const FolderGhosts({super.key, required this.folder, required this.notes});

  final Folder folder;
  final List<Note> notes;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final scanning = ref.watch(ghostScanningProvider).contains(folder.id);
    final list = ref.watch(ghostsProvider(folder.id)).value ?? GhostList.empty;
    final enough = notesWithText(notes) >= minGhostScanNotes;

    final children = <Widget>[
      Row(
        children: [
          Icon(Icons.radar_rounded, size: 20, color: colors.primaryText),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              list.ghosts.isEmpty ? 'Ghost notes' : 'Ghost notes · ${list.ghosts.length}',
              style: theme.textTheme.titleSmall?.copyWith(color: colors.textPrimary),
            ),
          ),
          if (enough && !scanning)
            TextButton(
              onPressed: () => scanFolder(context, ref, folder, notes),
              child: Text(list.scanned ? 'Scan again' : 'Find gaps'),
            ),
        ],
      ),
    ];
    if (scanning) {
      children.add(
        Padding(
          key: const ValueKey('ghost-scanning'),
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          child: Row(
            children: [
              const FoxMascot(pose: FoxPose(lookX: 0.5, lookY: 0.2), size: 48),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Vori is looking for what’s missing…', style: theme.textTheme.bodyMedium),
                    const SizedBox(height: AppSpacing.xs),
                    const LinearProgressIndicator(),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    } else if (!list.scanned) {
      children.add(
        Text(
          enough
              ? 'Vori can read this folder and show the topics your notes never cover.'
              : 'Add at least two notes with text, then Vori can show what this folder is missing.',
          style: theme.textTheme.bodySmall?.copyWith(color: colors.textSecondary),
        ),
      );
    } else if (list.ghosts.isEmpty) {
      children.add(
        Text(
          'No gaps right now. Scan again after you add more notes.',
          style: theme.textTheme.bodySmall?.copyWith(color: colors.textSecondary),
        ),
      );
    }
    if (list.changedSinceScan && !scanning) {
      children.add(
        Container(
          key: const ValueKey('ghost-changed'),
          margin: const EdgeInsets.only(top: AppSpacing.xs),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
          decoration: BoxDecoration(color: colors.primaryLight, borderRadius: AppRadius.card),
          child: Row(
            children: [
              Icon(Icons.update_rounded, size: 18, color: colors.onPrimaryLight),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  'Folder changed since the last scan',
                  style: theme.textTheme.bodySmall?.copyWith(color: colors.onPrimaryLight),
                ),
              ),
            ],
          ),
        ),
      );
    }
    for (final ghost in list.ghosts) {
      children.add(
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.sm),
          child: GhostCard(ghost: ghost, onTap: () => showGhostSheet(context, folder, ghost)),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
    );
  }
}

/// A topic the folder is missing: see-through, with a dashed edge, so it never reads as a real note.
class GhostCard extends StatelessWidget {
  const GhostCard({super.key, required this.ghost, required this.onTap});

  final GhostNote ghost;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    return Opacity(
      key: ValueKey('ghost-${ghost.id}'),
      opacity: ghostCardOpacity,
      child: CustomPaint(
        foregroundPainter: _DashedBorder(color: colors.textSecondary, radius: AppRadius.md),
        child: Material(
          color: colors.surfaceMuted,
          borderRadius: AppRadius.card,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: AppSizes.noteIconTile,
                    height: AppSizes.noteIconTile,
                    decoration: BoxDecoration(color: colors.border, borderRadius: AppRadius.card),
                    child: Icon(Icons.blur_on_rounded, color: colors.textSecondary),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Missing', style: theme.textTheme.labelSmall?.copyWith(color: colors.textSecondary)),
                        Text(ghost.topic, style: theme.textTheme.titleMedium?.copyWith(color: colors.textPrimary)),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          ghost.reason,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(color: colors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: colors.textSecondary),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// How see-through a ghost card is.
const ghostCardOpacity = 0.6;

class _DashedBorder extends CustomPainter {
  _DashedBorder({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final path = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)).deflate(0.6));
    for (final metric in path.computeMetrics()) {
      for (var at = 0.0; at < metric.length; at += 10) {
        canvas.drawPath(metric.extractPath(at, at + 5), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorder old) => old.color != color || old.radius != radius;
}

/// The ghost's three questions with an answer box each; "Create draft" or "Not relevant".
Future<void> showGhostSheet(BuildContext context, Folder folder, GhostNote ghost) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => GhostSheet(folder: folder, ghost: ghost),
);

class GhostSheet extends ConsumerStatefulWidget {
  const GhostSheet({super.key, required this.folder, required this.ghost});

  final Folder folder;
  final GhostNote ghost;

  @override
  ConsumerState<GhostSheet> createState() => _GhostSheetState();
}

class _GhostSheetState extends ConsumerState<GhostSheet> {
  late final List<TextEditingController> _answers = [for (final _ in widget.ghost.questions) TextEditingController()];
  bool _busy = false;

  @override
  void dispose() {
    for (final controller in _answers) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _draft() async {
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    final navigator = Navigator.of(context);
    try {
      final note = await ref.read(ghostRepositoryProvider).draft(widget.folder, widget.ghost, [
        for (final c in _answers) c.text,
      ]);
      ref
        ..invalidate(aiUsageProvider)
        ..invalidate(ghostsProvider(widget.folder.id))
        ..read(notesChangedProvider.notifier).changed();
      navigator.pop();
      messenger.showSnackBar(const SnackBar(content: Text('Draft created from the ghost note')));
      router.push('/note/${note.id}');
    } catch (e) {
      if (e is! GuestLimitException && mounted) {
        messenger.showSnackBar(aiErrorSnackBar(context, e));
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _dismiss() async {
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      await ref.read(ghostRepositoryProvider).dismiss(widget.folder, widget.ghost);
      ref.invalidate(ghostsProvider(widget.folder.id));
      navigator.pop();
      messenger.showSnackBar(
        SnackBar(content: Text('Vori won’t suggest “${widget.ghost.topic}” for this folder again.')),
      );
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(ApiException.from(e).message)));
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final ghost = widget.ghost;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 0, AppSpacing.screen, AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const FoxMascot(pose: FoxPose(mood: 0.2, lookY: 0.3), size: 56),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Missing in ${widget.folder.name}',
                        style: theme.textTheme.labelMedium?.copyWith(color: colors.textSecondary),
                      ),
                      Text(ghost.topic, style: theme.textTheme.titleLarge),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(ghost.reason, style: theme.textTheme.bodyMedium?.copyWith(color: colors.textSecondary)),
            if (ghost.basedOn.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  for (final source in ghost.basedOn)
                    Chip(
                      avatar: Icon(Icons.description_outlined, size: 16, color: colors.onPrimaryLight),
                      label: Text(source.title),
                      backgroundColor: colors.primaryLight,
                      labelStyle: theme.textTheme.labelSmall?.copyWith(color: colors.onPrimaryLight),
                      side: BorderSide.none,
                      visualDensity: VisualDensity.compact,
                    ),
                ],
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            Text(
              'Answer what you can; Vori writes the first draft from it.',
              style: theme.textTheme.bodySmall?.copyWith(color: colors.textSecondary),
            ),
            for (final (i, question) in ghost.questions.indexed) ...[
              const SizedBox(height: AppSpacing.sm),
              Text('${i + 1}. $question', style: theme.textTheme.titleSmall),
              const SizedBox(height: AppSpacing.xxs),
              TextField(
                key: ValueKey('ghost-answer-$i'),
                controller: _answers[i],
                enabled: !_busy,
                minLines: 1,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(hintText: 'Your answer (optional)'),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            FilledButton.icon(
              onPressed: _busy ? null : _draft,
              icon: _busy
                  ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.auto_awesome_rounded),
              label: const Text('Create draft'),
            ),
            const SizedBox(height: AppSpacing.xs),
            TextButton(onPressed: _busy ? null : _dismiss, child: const Text('Not relevant')),
          ],
        ),
      ),
    );
  }
}
