import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../domain/writing_tracker.dart';

/// "38 s", "2 min", "2 min 5 s"
String formatThinking(int ms) {
  final seconds = (ms / 1000).round();
  if (seconds < 60) {
    return '$seconds s';
  }
  final minutes = seconds ~/ 60;
  final rest = seconds % 60;
  return rest == 0 ? '$minutes min' : '$minutes min $rest s';
}

/// What the X-ray says about a line when it is tapped.
String xrayMessage(LineStats line) {
  final thought = line.pauseMs > 0 ? 'You thought for ${formatThinking(line.pauseMs)} on this line' : null;
  final rewrote = line.rewrites == 1 ? 'rewrote it once' : 'rewrote it ${line.rewrites} times';
  if (thought != null && line.rewrites > 0) {
    return '$thought and $rewrote.';
  }
  if (thought != null) {
    return '$thought.';
  }
  if (line.rewrites > 0) {
    return 'You ${rewrote.replaceFirst('it', 'this line')}.';
  }
  if (line.backspaces > 0) {
    return 'You deleted ${line.backspaces} ${line.backspaces == 1 ? 'character' : 'characters'} on this line.';
  }
  return 'You wrote this line in one go.';
}

/// How hot a line is, from 0 (nothing recorded) to 4 (the line the writer struggled with most).
int heatLevel(LineStats line, double maxScore) {
  if (line.score <= 0 || maxScore <= 0) {
    return 0;
  }
  return (line.score / maxScore * 4).ceil().clamp(1, 4);
}

/// The background of a heat level: amber for some hesitation, coral for the most.
Color heatColor(AppColors colors, int level) => switch (level) {
  1 => colors.warning.withValues(alpha: 0.16),
  2 => colors.warning.withValues(alpha: 0.32),
  3 => colors.primary.withValues(alpha: 0.30),
  4 => colors.primary.withValues(alpha: 0.52),
  _ => Colors.transparent,
};

/// "Writing X-ray": the note's lines, read-only, coloured by how long the writer paused on them and
/// how often they rewrote them. Tapping a line tells the numbers.
class WritingXray extends StatefulWidget {
  const WritingXray({super.key, required this.lines, required this.onClear});

  final List<LineStats> lines;

  /// Forgets everything recorded for this note.
  final VoidCallback onClear;

  @override
  State<WritingXray> createState() => _WritingXrayState();
}

class _WritingXrayState extends State<WritingXray> {
  int? _selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final lines = widget.lines;
    final maxScore = lines.fold<double>(0, (max, line) => line.score > max ? line.score : max);
    final selected = _selected != null && _selected! < lines.length ? lines[_selected!] : null;

    if (maxScore == 0) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(color: colors.primaryLight, shape: BoxShape.circle),
                child: Icon(Icons.thermostat_rounded, size: 30, color: colors.onPrimaryLight),
              ),
              const SizedBox(height: AppSpacing.md),
              Text('No writing data yet', style: theme.textTheme.titleMedium),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Write in this note on this device. The lines you pause on or rewrite will light up here.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.sm, bottom: AppSpacing.xs),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Tap a line to see how it was written.',
                  style: theme.textTheme.bodySmall?.copyWith(color: colors.textSecondary),
                ),
              ),
              Text('Less ', style: theme.textTheme.labelSmall?.copyWith(color: colors.textSecondary)),
              for (var level = 1; level <= 4; level++)
                Container(
                  width: 12,
                  height: 12,
                  margin: const EdgeInsets.symmetric(horizontal: 1.5),
                  decoration: BoxDecoration(color: heatColor(colors, level), borderRadius: BorderRadius.circular(3)),
                ),
              Text(' More', style: theme.textTheme.labelSmall?.copyWith(color: colors.textSecondary)),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            itemCount: lines.length,
            itemBuilder: (context, index) {
              final line = lines[index];
              final level = heatLevel(line, maxScore);
              final isSelected = index == _selected;
              return Semantics(
                button: true,
                selected: isSelected,
                label: '${line.text.isEmpty ? 'Empty line' : line.text}. ${xrayMessage(line)}',
                excludeSemantics: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => _selected = isSelected ? null : index),
                  child: Container(
                    key: ValueKey('xray-line-$index'),
                    margin: const EdgeInsets.symmetric(vertical: 1),
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs, vertical: 3),
                    decoration: BoxDecoration(
                      color: heatColor(colors, level),
                      borderRadius: BorderRadius.circular(AppRadius.sm - 6),
                      border: Border.all(color: isSelected ? colors.primary : Colors.transparent, width: 1.5),
                    ),
                    child: Text(line.text.isEmpty ? ' ' : line.text, style: theme.textTheme.bodyLarge),
                  ),
                ),
              );
            },
          ),
        ),
        if (selected != null)
          Container(
            margin: const EdgeInsets.only(bottom: AppSpacing.sm),
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: colors.primary),
            ),
            child: Row(
              children: [
                Icon(Icons.thermostat_rounded, color: colors.primary),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(xrayMessage(selected), style: theme.textTheme.bodyMedium),
                      if (selected.backspaces > 0 && (selected.pauseMs > 0 || selected.rewrites > 0))
                        Text(
                          '${selected.backspaces} ${selected.backspaces == 1 ? 'character' : 'characters'} deleted',
                          style: theme.textTheme.bodySmall?.copyWith(color: colors.textSecondary),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: widget.onClear,
            icon: const Icon(Icons.delete_sweep_outlined, size: 18),
            label: const Text('Clear X-ray data'),
          ),
        ),
      ],
    );
  }
}
