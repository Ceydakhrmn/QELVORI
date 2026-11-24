import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:markdown_widget/markdown_widget.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/striped.dart';
import '../../ai/data/ai_repository.dart';
import '../../auth/presentation/mascot/fox_mascot.dart';
import '../../guest/domain/guest_limits.dart';
import '../../guest/presentation/guest_quota.dart';
import '../../notes/data/notes_repository.dart';
import '../../notes/presentation/notes_list_controller.dart';
import '../domain/debate.dart';

/// Lets the notes [aId] and [bId] debate; loaded once per pair while the screen is open.
final debateProvider = FutureProvider.autoDispose.family<Debate, (String, String)>((ref, ids) async {
  final notes = ref.read(notesRepositoryProvider);
  final a = await notes.get(ids.$1);
  final b = await notes.get(ids.$2);
  return ref.read(aiRepositoryProvider).debate(a, b);
});

/// The Idea Arena: the fox referees two notes arguing, then offers to save a note that combines them.
class ArenaScreen extends ConsumerWidget {
  const ArenaScreen({super.key, required this.aId, required this.bId});

  final String aId;
  final String bId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final debate = ref.watch(debateProvider((aId, bId)));
    return Scaffold(
      appBar: AppBar(title: const Text('Idea Arena')),
      body: switch (debate) {
        AsyncData(:final value) => _Debate(debate: value),
        AsyncError(:final error) => _Failed(
          message: ApiException.from(error).message,
          onRetry: error is GuestLimitException ? null : () => ref.invalidate(debateProvider((aId, bId))),
        ),
        _ => const _Listening(),
      },
      bottomNavigationBar: switch (debate) {
        AsyncData(:final value) => _SaveBar(debate: value),
        _ => null,
      },
    );
  }
}

/// While the AI is thinking: the fox on the referee's chair, listening.
class _Listening extends StatelessWidget {
  const _Listening();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const FoxMascot(pose: FoxPose(lookY: -0.3), size: 140),
            const SizedBox(height: AppSpacing.lg),
            Text('The fox is listening to both sides…', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              width: 200,
              child: StripedProgressBar(color: colors.primary, track: colors.primaryLight),
            ),
          ],
        ),
      ),
    );
  }
}

class _Failed extends StatelessWidget {
  const _Failed({required this.message, required this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const FoxMascot(pose: FoxPose(mood: -1), size: 120),
          const SizedBox(height: AppSpacing.md),
          Text(message, textAlign: TextAlign.center),
          if (onRetry != null) ...[
            const SizedBox(height: AppSpacing.md),
            FilledButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ],
      ),
    ),
  );
}

class _Debate extends StatelessWidget {
  const _Debate({required this.debate});

  final Debate debate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.xs, AppSpacing.screen, AppSpacing.xl),
      children: [
        // the referee's chair
        Center(
          child: Column(
            children: [
              const FoxMascot(pose: FoxPose.idle, size: 110),
              const SizedBox(height: AppSpacing.xxs),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.inverseSurface,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xxs),
                  child: Text('Referee', style: theme.textTheme.labelMedium?.copyWith(color: colors.onInverseSurface)),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _Thesis(side: 'A', title: debate.noteATitle, text: debate.noteAThesis),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                child: Center(
                  child: Text('vs', style: theme.textTheme.titleMedium?.copyWith(color: colors.primaryText)),
                ),
              ),
              Expanded(
                child: _Thesis(side: 'B', title: debate.noteBTitle, text: debate.noteBCounter),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        for (final round in debate.rounds) ...[_Bubble(round: round), const SizedBox(height: AppSpacing.sm)],
        const SizedBox(height: AppSpacing.sm),
        _Verdict(text: debate.foxVerdict),
        const SizedBox(height: AppSpacing.md),
        Text('Synthesis', style: theme.textTheme.titleMedium),
        const SizedBox(height: AppSpacing.xs),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: MarkdownBlock(
              data: debate.synthesizedMarkdown,
              config: theme.brightness == Brightness.dark ? MarkdownConfig.darkConfig : MarkdownConfig.defaultConfig,
            ),
          ),
        ),
      ],
    );
  }
}

/// The badge of a side: A in coral, B in anthracite.
class _Side extends StatelessWidget {
  const _Side(this.side);

  final String side;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final a = side == 'A';
    return CircleAvatar(
      radius: 14,
      backgroundColor: a ? colors.primary : colors.inverseSurface,
      child: Text(
        side,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(color: a ? colors.onPrimary : colors.onInverseSurface),
      ),
    );
  }
}

class _Thesis extends StatelessWidget {
  const _Thesis({required this.side, required this.title, required this.text});

  final String side;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: side == 'A' ? colors.primaryLight : colors.surfaceMuted,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _Side(side),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleSmall),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(text, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}

/// One argument: A speaks from the left, B from the right.
class _Bubble extends StatelessWidget {
  const _Bubble({required this.round});

  final DebateRound round;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final a = round.isA;
    final bubble = Flexible(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs + 2),
        decoration: BoxDecoration(
          color: a ? colors.primaryLight : colors.inverseSurface,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(a ? 4 : AppRadius.md),
            topRight: Radius.circular(a ? AppRadius.md : 4),
            bottomLeft: const Radius.circular(AppRadius.md),
            bottomRight: const Radius.circular(AppRadius.md),
          ),
        ),
        child: Text(
          round.argument,
          style: theme.textTheme.bodyMedium?.copyWith(color: a ? colors.onPrimaryLight : colors.onInverseSurface),
        ),
      ),
    );
    return Semantics(
      label: 'Note ${round.speaker}: ${round.argument}',
      excludeSemantics: true,
      child: Row(
        mainAxisAlignment: a ? MainAxisAlignment.start : MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: a
            ? [_Side(round.speaker), const SizedBox(width: AppSpacing.xs), bubble, const SizedBox(width: 40)]
            : [const SizedBox(width: 40), bubble, const SizedBox(width: AppSpacing.xs), _Side(round.speaker)],
      ),
    );
  }
}

class _Verdict extends StatelessWidget {
  const _Verdict({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: colors.primary, width: 1.5),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const FoxMascot(pose: FoxPose.idle, size: 56),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("The fox's verdict", style: theme.textTheme.titleSmall?.copyWith(color: colors.primaryText)),
                const SizedBox(height: AppSpacing.xxs),
                Text(text, style: theme.textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// "Save synthesis note": saves the synthesis as a new note and opens it.
class _SaveBar extends ConsumerStatefulWidget {
  const _SaveBar({required this.debate});

  final Debate debate;

  @override
  ConsumerState<_SaveBar> createState() => _SaveBarState();
}

class _SaveBarState extends ConsumerState<_SaveBar> {
  bool _busy = false;

  Future<void> _save() async {
    if (await guestAtLimit(ref, GuestFeature.notes) || !mounted) {
      return;
    }
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final synthesis = widget.debate.synthesisNote;
      final note = await ref.read(notesRepositoryProvider).create(title: synthesis.title, content: synthesis.content);
      ref.read(notesChangedProvider.notifier).changed();
      messenger.showSnackBar(const SnackBar(content: Text('Synthesis note saved')));
      if (mounted) {
        context.pushReplacement('/note/${note.id}');
      }
    } catch (e) {
      if (e is! GuestLimitException) {
        messenger.showSnackBar(SnackBar(content: Text(ApiException.from(e).message)));
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    minimum: const EdgeInsets.fromLTRB(AppSpacing.screen, 0, AppSpacing.screen, AppSpacing.sm),
    child: FilledButton.icon(
      onPressed: _busy ? null : _save,
      icon: _busy
          ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
          : const Icon(Icons.merge_type_rounded),
      label: const Text('Save synthesis note'),
    ),
  );
}
