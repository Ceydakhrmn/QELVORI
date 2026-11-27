import 'dart:async';

import 'package:flutter/material.dart';
import 'package:markdown_widget/markdown_widget.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../domain/context_blocks.dart';

/// An icon for each context, shown on its block.
IconData contextIcon(NoteContext context) => switch (context) {
  NoteContext.morning => Icons.wb_twilight_rounded,
  NoteContext.afternoon => Icons.wb_sunny_outlined,
  NoteContext.evening => Icons.nights_stay_outlined,
  NoteContext.night => Icons.bedtime_outlined,
  NoteContext.weekday => Icons.work_outline_rounded,
  NoteContext.weekend => Icons.weekend_outlined,
};

/// A note read in preview: smart time blocks that fit the current time are open, the others are folded
/// and faded until "Show all". The view follows the clock while it is open.
class ContextMarkdown extends StatefulWidget {
  const ContextMarkdown({super.key, required this.data, this.now, this.padding = EdgeInsets.zero});

  final String data;

  /// The clock; for tests.
  final DateTime Function()? now;
  final EdgeInsets padding;

  @override
  State<ContextMarkdown> createState() => _ContextMarkdownState();
}

class _ContextMarkdownState extends State<ContextMarkdown> {
  Timer? _tick;
  bool _showAll = false;

  DateTime _now() => (widget.now ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    // the contexts change on the hour at most; checking each minute keeps a block from lagging behind
    _tick = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final config = theme.brightness == Brightness.dark ? MarkdownConfig.darkConfig : MarkdownConfig.defaultConfig;
    final segments = parseContextBlocks(widget.data);
    final now = _now();
    final hidden = segments.whereType<ContextBlock>().where((b) => !b.isActiveAt(now)).length;
    return ListView(
      padding: widget.padding,
      children: [
        for (final segment in segments)
          switch (segment) {
            MarkdownSegment(:final markdown) => MarkdownBlock(data: markdown, config: config),
            ContextBlock() when segment.isActiveAt(now) => _ActiveBlock(block: segment, config: config),
            ContextBlock() => _InactiveBlock(
              block: segment,
              config: config,
              open: _showAll,
              hiddenCount: hidden,
              onToggle: () => setState(() => _showAll = !_showAll),
            ),
          },
      ],
    );
  }
}

/// A block that fits now: shown in full, with a coral rule and an "active now" pill.
class _ActiveBlock extends StatelessWidget {
  const _ActiveBlock({required this.block, required this.config});

  final ContextBlock block;
  final MarkdownConfig config;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(left: BorderSide(color: colors.primary, width: 3)),
        ),
        child: Padding(
          padding: const EdgeInsets.only(left: AppSpacing.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                label: 'Smart time block, ${block.label}, active now',
                excludeSemantics: true,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.primaryLight,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(contextIcon(block.contexts.first), size: 14, color: colors.onPrimaryLight),
                        const SizedBox(width: AppSpacing.xxs),
                        Flexible(
                          child: Text(
                            '${block.label} · active now',
                            style: theme.textTheme.labelSmall?.copyWith(color: colors.onPrimaryLight),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (block.markdown.isNotEmpty) MarkdownBlock(data: block.markdown, config: config),
            ],
          ),
        ),
      ),
    );
  }
}

/// A block for another time: folded, with when it becomes active and "Show all"; opened, it stays faded.
class _InactiveBlock extends StatelessWidget {
  const _InactiveBlock({
    required this.block,
    required this.config,
    required this.open,
    required this.hiddenCount,
    required this.onToggle,
  });

  final ContextBlock block;
  final MarkdownConfig config;
  final bool open;

  /// How many blocks "Show all" opens.
  final int hiddenCount;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Container(
        padding: const EdgeInsets.fromLTRB(AppSpacing.sm, AppSpacing.xxs, AppSpacing.xxs, AppSpacing.xxs),
        decoration: BoxDecoration(color: colors.surfaceMuted, borderRadius: BorderRadius.circular(AppRadius.md)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(contextIcon(block.contexts.first), size: 18, color: colors.textSecondary),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    block.inactiveText,
                    style: theme.textTheme.bodySmall?.copyWith(color: colors.textSecondary),
                  ),
                ),
                TextButton(
                  onPressed: onToggle,
                  child: Text(
                    open ? 'Hide' : 'Show all',
                    semanticsLabel: open
                        ? 'Hide blocks for other times'
                        : hiddenCount == 1
                        ? 'Show the block for another time'
                        : 'Show all $hiddenCount blocks for other times',
                  ),
                ),
              ],
            ),
            if (open && block.markdown.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(right: AppSpacing.sm, bottom: AppSpacing.xs),
                child: Opacity(
                  opacity: 0.5,
                  child: MarkdownBlock(data: block.markdown, config: config),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
