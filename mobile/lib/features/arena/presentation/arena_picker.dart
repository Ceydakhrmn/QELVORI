import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../notes/data/notes_repository.dart';
import '../../notes/domain/note.dart';

/// Asks which note should debate [first], then opens the Idea Arena with the two.
Future<void> openArena(BuildContext context, WidgetRef ref, Note first) async {
  final notes = (await ref.read(notesRepositoryProvider).list()).where((n) => n.id != first.id).toList();
  if (!context.mounted) {
    return;
  }
  if (notes.isEmpty) {
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Write one more note to compare it with.')));
    return;
  }
  final second = await showModalBottomSheet<Note>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => _Picker(first: first, notes: notes),
  );
  if (second != null && context.mounted) {
    context.push('/arena?a=${first.id}&b=${second.id}');
  }
}

class _Picker extends StatelessWidget {
  const _Picker({required this.first, required this.notes});

  final Note first;
  final List<Note> notes;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.7),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Compare in Idea Arena', style: theme.textTheme.titleLarge),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    '"${first.title}" against which note?',
                    style: theme.textTheme.bodyMedium?.copyWith(color: context.colors.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final note in notes)
                    ListTile(
                      leading: const Icon(Icons.description_outlined),
                      title: Text(note.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                      subtitle: note.preview.isEmpty
                          ? null
                          : Text(note.preview, maxLines: 1, overflow: TextOverflow.ellipsis),
                      onTap: () => Navigator.of(context).pop(note),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
