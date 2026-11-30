import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/striped.dart';
import 'statistics_controller.dart';

const _weekdays = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

/// Counts, the last seven days and a heatmap of the notes the user wrote.
class StatisticsScreen extends ConsumerWidget {
  const StatisticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(statisticsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Statistics')),
      body: switch (stats) {
        AsyncData(:final value) => RefreshIndicator(
          onRefresh: () => ref.refresh(statisticsProvider.future),
          child: _Body(stats: value),
        ),
        AsyncError() => Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Could not load your statistics.', textAlign: TextAlign.center),
                const SizedBox(height: AppSpacing.sm),
                FilledButton(onPressed: () => ref.invalidate(statisticsProvider), child: const Text('Try again')),
              ],
            ),
          ),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.stats});

  final NoteStatistics stats;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final streak = stats.streak;
    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.xs, AppSpacing.screen, AppSpacing.xxl),
      children: [
        Row(
          children: [
            Expanded(
              child: _StatCard(icon: Icons.description_outlined, label: 'Notes', value: stats.notes, accent: true),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _StatCard(icon: Icons.folder_outlined, label: 'Folders', value: stats.folders),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Expanded(
              child: _StatCard(icon: Icons.star_outline_rounded, label: 'Favorites', value: stats.favorites),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _StatCard(icon: Icons.archive_outlined, label: 'Archived', value: stats.archived),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xl),
        _Section(
          title: 'Last 7 days',
          trailing: '${stats.createdThisWeek} new',
          child: _WeekChart(stats: stats),
        ),
        const SizedBox(height: AppSpacing.md),
        _Section(
          title: 'Activity',
          trailing: streak == 0 ? 'Last $heatmapWeeks weeks' : '$streak-day streak',
          child: _Heatmap(stats: stats),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Counts include notes you wrote yourself and notes saved from the assistant. The trash is not counted.',
          style: theme.textTheme.bodySmall?.copyWith(color: context.colors.textSecondary),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.icon, required this.label, required this.value, this.accent = false});

  final IconData icon;
  final String label;
  final int value;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final foreground = accent ? colors.onPrimary : colors.textPrimary;
    return Semantics(
      container: true,
      label: '$label: $value',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: accent ? colors.primary : colors.surface,
          borderRadius: AppRadius.largeCard,
          boxShadow: theme.brightness == Brightness.light ? AppShadows.soft : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: accent ? colors.onPrimary.withValues(alpha: 0.2) : colors.primaryLight,
                borderRadius: BorderRadius.circular(AppRadius.sm - 2),
              ),
              child: Icon(icon, size: 18, color: accent ? colors.onPrimary : colors.primaryText),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text('$value', style: theme.textTheme.headlineSmall?.copyWith(color: foreground)),
            Text(label, style: theme.textTheme.bodySmall?.copyWith(color: foreground.withValues(alpha: 0.7))),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.trailing, required this.child});

  final String title;
  final String trailing;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(title, style: theme.textTheme.titleMedium)),
                Text(trailing, style: theme.textTheme.labelMedium?.copyWith(color: context.colors.primaryText)),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            child,
          ],
        ),
      ),
    );
  }
}

/// One bar per day; past days striped, today solid.
class _WeekChart extends StatelessWidget {
  const _WeekChart({required this.stats});

  final NoteStatistics stats;

  static const _height = 120.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final week = stats.week;
    final most = week.map(stats.createdOn).fold(0, (a, b) => a > b ? a : b);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final day in week)
          Expanded(
            child: Semantics(
              label: '${_months[day.month - 1]} ${day.day}: ${stats.createdOn(day)} notes',
              excludeSemantics: true,
              child: Column(
                children: [
                  Text(
                    '${stats.createdOn(day)}',
                    style: theme.textTheme.labelSmall?.copyWith(color: colors.textSecondary),
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    height: _height,
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: _Bar(fraction: most == 0 ? 0 : stats.createdOn(day) / most, today: day == stats.today),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _weekdays[day.weekday - 1],
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: day == stats.today ? colors.primaryText : colors.textSecondary,
                      fontWeight: day == stats.today ? FontWeight.w700 : null,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.fraction, required this.today});

  final double fraction;
  final bool today;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return LayoutBuilder(
      builder: (context, constraints) {
        // An empty day still shows a small stub so the row reads as a chart.
        final height = 8 + (constraints.maxHeight - 8) * fraction;
        return SizedBox(
          width: 26,
          height: height,
          child: fraction == 0
              ? DecoratedBox(
                  decoration: BoxDecoration(color: colors.surfaceMuted, borderRadius: BorderRadius.circular(8)),
                )
              : today
              ? DecoratedBox(
                  decoration: BoxDecoration(color: colors.primary, borderRadius: BorderRadius.circular(8)),
                )
              : StripedBox(background: colors.primaryLight, stripes: colors.primary.withValues(alpha: 0.35), radius: 8),
        );
      },
    );
  }
}

/// A GitHub-style grid: one column per week, Monday at the top.
class _Heatmap extends StatelessWidget {
  const _Heatmap({required this.stats});

  final NoteStatistics stats;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final today = stats.today;
    final firstMonday = today.subtract(Duration(days: today.weekday - 1 + (heatmapWeeks - 1) * 7));
    final most = stats.perDay.values.fold(0, (a, b) => a > b ? a : b);

    Color shade(int count) {
      if (count == 0) {
        return colors.surfaceMuted;
      }
      final level = most <= 1 ? 1.0 : (count / most).clamp(0.25, 1.0);
      return Color.lerp(colors.primaryLight, colors.primary, level)!;
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 3.0;
        final cell = ((constraints.maxWidth - 20 - gap * (heatmapWeeks - 1)) / heatmapWeeks).clamp(6.0, 18.0);
        return Semantics(
          container: true,
          label: '${stats.perDay.values.fold(0, (a, b) => a + b)} notes in the last $heatmapWeeks weeks',
          excludeSemantics: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 20,
                    child: Column(
                      children: [
                        for (var d = 0; d < 7; d++)
                          SizedBox(
                            height: cell + (d == 6 ? 0 : gap),
                            child: d.isEven
                                ? Text(_weekdays[d], style: theme.textTheme.labelSmall?.copyWith(fontSize: 9))
                                : null,
                          ),
                      ],
                    ),
                  ),
                  for (var w = 0; w < heatmapWeeks; w++)
                    Padding(
                      padding: EdgeInsets.only(right: w == heatmapWeeks - 1 ? 0 : gap),
                      child: Column(
                        children: [
                          for (var d = 0; d < 7; d++)
                            Builder(
                              builder: (context) {
                                final day = firstMonday.add(Duration(days: w * 7 + d));
                                final future = day.isAfter(today);
                                return Container(
                                  width: cell,
                                  height: cell,
                                  margin: EdgeInsets.only(bottom: d == 6 ? 0 : gap),
                                  decoration: BoxDecoration(
                                    color: future ? Colors.transparent : shade(stats.createdOn(day)),
                                    borderRadius: BorderRadius.circular(3),
                                    border: day == today ? Border.all(color: colors.primaryText, width: 1.5) : null,
                                  ),
                                );
                              },
                            ),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Row(
                children: [
                  Text(
                    '${_months[firstMonday.month - 1]} ${firstMonday.day}',
                    style: theme.textTheme.labelSmall?.copyWith(color: colors.textSecondary),
                  ),
                  const Spacer(),
                  Text('Less', style: theme.textTheme.labelSmall?.copyWith(color: colors.textSecondary)),
                  const SizedBox(width: 4),
                  for (final level in [0, 1, 2, 3])
                    Container(
                      width: 10,
                      height: 10,
                      margin: const EdgeInsets.only(right: 2),
                      decoration: BoxDecoration(
                        color: level == 0
                            ? colors.surfaceMuted
                            : Color.lerp(colors.primaryLight, colors.primary, level / 3),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  const SizedBox(width: 2),
                  Text('More', style: theme.textTheme.labelSmall?.copyWith(color: colors.textSecondary)),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
