import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../notes/data/notes_repository.dart';
import '../../notes/domain/note.dart';

/// Lets the user pick two notes, then opens the Idea Arena with them.
Future<void> openArena(BuildContext context, WidgetRef ref) async {
  final notes = await ref.read(notesRepositoryProvider).list();
  if (!context.mounted) {
    return;
  }
  if (notes.length < 2) {
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('You need at least two notes to start a debate.')));
    return;
  }
  final pair = await showModalBottomSheet<(Note, Note)>(
    context: context,
    // above the floating bottom bar
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => ArenaPicker(notes: notes),
  );
  if (pair != null && context.mounted) {
    context.push('/arena?a=${pair.$1.id}&b=${pair.$2.id}');
  }
}

/// The sheet: the first tapped note is A, the second is B; tapping a chosen note frees its place.
class ArenaPicker extends StatefulWidget {
  const ArenaPicker({super.key, required this.notes});

  final List<Note> notes;

  @override
  State<ArenaPicker> createState() => _ArenaPickerState();
}

class _ArenaPickerState extends State<ArenaPicker> {
  final List<Note> _chosen = [];

  void _toggle(Note note) {
    setState(() {
      if (!_chosen.remove(note) && _chosen.length < 2) {
        _chosen.add(note);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final hint = switch (_chosen.length) {
      0 => 'Pick the first note.',
      1 => 'Pick a note to debate "${_chosen.first.title}".',
      _ => '"${_chosen[0].title}" vs "${_chosen[1].title}"',
    };
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.75),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Idea Arena', style: theme.textTheme.titleLarge),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    hint,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Flexible(
              child: ListView(shrinkWrap: true, children: [for (final note in widget.notes) _row(context, note)]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.xs, AppSpacing.screen, AppSpacing.sm),
              child: FilledButton.icon(
                onPressed: _chosen.length == 2 ? () => Navigator.of(context).pop((_chosen[0], _chosen[1])) : null,
                icon: const Icon(Icons.forum_outlined),
                label: const Text('Start debate'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(BuildContext context, Note note) {
    final colors = context.colors;
    final place = _chosen.indexOf(note);
    final chosen = place >= 0;
    final full = _chosen.length == 2 && !chosen;
    return ListTile(
      enabled: !full,
      selected: chosen,
      leading: CircleAvatar(
        radius: 14,
        backgroundColor: chosen ? (place == 0 ? colors.primary : colors.inverseSurface) : colors.surfaceMuted,
        child: chosen
            ? Text(
                place == 0 ? 'A' : 'B',
                style: TextStyle(
                  color: place == 0 ? colors.onPrimary : colors.onInverseSurface,
                  fontWeight: FontWeight.w700,
                ),
              )
            : Icon(Icons.description_outlined, size: 16, color: colors.textSecondary),
      ),
      title: Text(note.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: note.preview.isEmpty ? null : Text(note.preview, maxLines: 1, overflow: TextOverflow.ellipsis),
      onTap: () => _toggle(note),
    );
  }
}
