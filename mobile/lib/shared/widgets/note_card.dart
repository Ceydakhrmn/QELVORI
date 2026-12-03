import 'package:flutter/material.dart';

import '../../features/incubation/presentation/incubation_badge.dart';
import '../../features/notes/domain/note.dart';
import 'relative_time.dart';
import '../../core/theme/app_colors.dart';

/// A note in a list: icon, title, a line of its text, when it changed and its tags.
class NoteCard extends StatelessWidget {
  const NoteCard({
    super.key,
    required this.note,
    required this.onTap,
    this.onToggleFavorite,
    this.onSetArchived,
    this.onMoveToTrash,
  });

  final Note note;
  final VoidCallback onTap;
  final VoidCallback? onToggleFavorite;
  final ValueChanged<bool>? onSetArchived;
  final VoidCallback? onMoveToTrash;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final preview = note.preview;
    final details = [relativeTime(note.updatedAt), for (final tag in note.tags) '#${tag.name}'].join('  ');
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: colors.primaryContainer, borderRadius: BorderRadius.circular(12)),
                child: Icon(Icons.description_outlined, size: 20, color: context.colors.primaryText),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      note.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    if (preview.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        preview,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                      ),
                    ],
                    if (note.incubationStage case final stage?) ...[
                      const SizedBox(height: 6),
                      IncubationBadge(stage: stage),
                    ],
                    const SizedBox(height: 4),
                    Text(
                      details,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              if (onToggleFavorite != null)
                IconButton(
                  tooltip: note.favorite ? 'Remove from favorites' : 'Add to favorites',
                  icon: Icon(
                    note.favorite ? Icons.star_rounded : Icons.star_border_rounded,
                    color: note.favorite ? context.colors.favorite : colors.onSurfaceVariant,
                  ),
                  onPressed: onToggleFavorite,
                ),
              if (onSetArchived != null || onMoveToTrash != null)
                PopupMenuButton<VoidCallback>(
                  tooltip: 'More options',
                  icon: Icon(Icons.more_vert, color: colors.onSurfaceVariant),
                  onSelected: (action) => action(),
                  itemBuilder: (context) => [
                    if (onSetArchived != null)
                      PopupMenuItem(
                        value: () => onSetArchived!(!note.archived),
                        child: ListTile(
                          leading: Icon(note.archived ? Icons.unarchive_outlined : Icons.archive_outlined),
                          title: Text(note.archived ? 'Unarchive' : 'Archive'),
                        ),
                      ),
                    if (onMoveToTrash != null)
                      PopupMenuItem(
                        value: onMoveToTrash!,
                        child: const ListTile(leading: Icon(Icons.delete_outline), title: Text('Move to trash')),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
