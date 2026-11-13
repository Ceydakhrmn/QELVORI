import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../notes/domain/note.dart';

/// The last seven days; a filled orange circle marks a day on which a note was written.
class WeekStrip extends StatelessWidget {
  const WeekStrip({super.key, required this.today, required this.notes});

  final DateTime today;
  final List<Note> notes;

  static const _letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  /// The days (as dates without time) on which at least one of [notes] was created.
  static Set<DateTime> activeDays(List<Note> notes) => {
    for (final note in notes) DateUtils.dateOnly(note.createdAt.toLocal()),
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final theme = Theme.of(context);
    final active = activeDays(notes);
    final start = DateUtils.dateOnly(today).subtract(const Duration(days: 6));
    final days = [for (var i = 0; i < 7; i++) DateUtils.addDaysToDate(start, i)];
    final count = days.where(active.contains).length;

    return Semantics(
      label: 'Notes written on $count of the last 7 days',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm, horizontal: AppSpacing.xs),
        decoration: BoxDecoration(color: colors.surface, borderRadius: BorderRadius.circular(AppRadius.md)),
        child: Row(
          children: [
            for (final day in days)
              Expanded(
                child: Column(
                  children: [
                    Text(
                      _letters[day.weekday - 1],
                      style: theme.textTheme.labelSmall?.copyWith(color: colors.textSecondary),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      width: 34,
                      height: 34,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: active.contains(day) ? colors.primary : Colors.transparent,
                        border: DateUtils.isSameDay(day, today) && !active.contains(day)
                            ? Border.all(color: colors.primary, width: 1.5)
                            : null,
                      ),
                      child: Text(
                        '${day.day}',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: active.contains(day) ? colors.onPrimary : colors.textPrimary,
                        ),
                      ),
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
