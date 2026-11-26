import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:markdown_widget/markdown_widget.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/pill.dart';
import '../../../shared/widgets/striped.dart';
import '../../ai/data/ai_repository.dart';
import '../../auth/presentation/mascot/fox_mascot.dart';
import '../../guest/domain/guest_limits.dart';
import '../../guest/presentation/guest_quota.dart';
import '../../notes/data/notes_repository.dart';
import '../../notes/domain/note.dart';
import '../../notes/presentation/notes_list_controller.dart';
import '../domain/debate.dart';

/// Everything the arena shows: the two notes, the debate, the questions asked so far and the latest
/// synthesis. [asking] is the question Vori is weighing right now, if any.
class ArenaState {
  const ArenaState({
    required this.a,
    required this.b,
    required this.debate,
    this.exchanges = const [],
    required this.synthesis,
    this.asking,
  });

  final Note a;
  final Note b;
  final Debate debate;
  final List<DebateExchange> exchanges;
  final String synthesis;
  final String? asking;

  /// The rounds so far, answers to earlier questions included, in the order they happened.
  List<DebateRound> get history => [...debate.rounds, for (final exchange in exchanges) ...exchange.asRounds];

  /// The suggested questions not asked yet.
  List<String> get openQuestions => [
    for (final q in debate.suggestedQuestions)
      if (!exchanges.any((e) => e.question == q) && q != asking) q,
  ];

  ArenaState copyWith({List<DebateExchange>? exchanges, String? synthesis, String? asking, bool clearAsking = false}) =>
      ArenaState(
        a: a,
        b: b,
        debate: debate,
        exchanges: exchanges ?? this.exchanges,
        synthesis: synthesis ?? this.synthesis,
        asking: clearAsking ? null : asking ?? this.asking,
      );
}

/// Loads the notes [ids] and lets them debate, then takes the user's questions one at a time.
class ArenaController extends AsyncNotifier<ArenaState> {
  ArenaController(this.ids);

  final (String, String) ids;

  @override
  Future<ArenaState> build() async {
    final notes = ref.read(notesRepositoryProvider);
    final a = await notes.get(ids.$1);
    final b = await notes.get(ids.$2);
    final debate = await ref.read(aiRepositoryProvider).debate(a, b);
    return ArenaState(a: a, b: b, debate: debate, synthesis: debate.synthesizedMarkdown);
  }

  /// Puts [question] to the debate; the answer becomes a new round and the synthesis is replaced by the
  /// updated one. Throws when the question could not be answered (the debate stays as it was).
  Future<void> ask(String question) async {
    final current = state.value;
    if (current == null || current.asking != null) {
      return;
    }
    state = AsyncData(current.copyWith(asking: question));
    try {
      final reply = await ref
          .read(aiRepositoryProvider)
          .askDebate(
            a: current.a,
            b: current.b,
            previousRounds: current.history,
            synthesis: current.synthesis,
            question: question,
          );
      state = AsyncData(
        current.copyWith(
          exchanges: [
            ...current.exchanges,
            DebateExchange(question: question, reply: reply),
          ],
          synthesis: reply.updatedSynthesizedMarkdown,
          clearAsking: true,
        ),
      );
    } catch (_) {
      state = AsyncData(current.copyWith(clearAsking: true));
      rethrow;
    }
  }
}

final arenaProvider = AsyncNotifierProvider.autoDispose.family<ArenaController, ArenaState, (String, String)>(
  ArenaController.new,
);

/// The Idea Arena: Vori referees two notes debating in rounds, the user can put questions to the debate,
/// and the latest synthesis can be saved as a note.
class ArenaScreen extends ConsumerStatefulWidget {
  const ArenaScreen({super.key, required this.aId, required this.bId});

  final String aId;
  final String bId;

  @override
  ConsumerState<ArenaScreen> createState() => _ArenaScreenState();
}

class _ArenaScreenState extends ConsumerState<ArenaScreen> {
  final _scroll = ScrollController();

  /// The newest question's bubble: an answer is read from there.
  final _latestQuestion = GlobalKey();
  bool _saving = false;

  (String, String) get _ids => (widget.aId, widget.bId);

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// Brings the newest question to the top, so its answer is read from the start.
  void _showLatestQuestion() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _latestQuestion.currentContext;
      if (target != null && target.mounted) {
        Scrollable.ensureVisible(target, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
      }
    });
  }

  Future<bool> _ask(String question) async {
    final messenger = ScaffoldMessenger.of(context);
    _showLatestQuestion();
    try {
      await ref.read(arenaProvider(_ids).notifier).ask(question);
      _showLatestQuestion();
      return true;
    } catch (e) {
      // a guest at the limit already sees the upgrade sheet
      if (e is! GuestLimitException) {
        messenger.showSnackBar(SnackBar(content: Text(ApiException.from(e).message)));
      }
      return false;
    }
  }

  Future<void> _save(ArenaState arena) async {
    if (await guestAtLimit(ref, GuestFeature.notes) || !mounted) {
      return;
    }
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final synthesis = arena.debate.synthesisNoteOf(arena.synthesis);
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
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final arena = ref.watch(arenaProvider(_ids));
    return Scaffold(
      appBar: AppBar(
        title: const Text('Idea Arena'),
        actions: [
          if (arena case AsyncData(:final value))
            IconButton(
              tooltip: 'Save synthesis note',
              icon: const Icon(Icons.bookmark_add_outlined),
              onPressed: _saving ? null : () => _save(value),
            ),
        ],
      ),
      body: switch (arena) {
        AsyncData(:final value) => Column(
          children: [
            Expanded(
              child: _Debate(
                arena: value,
                controller: _scroll,
                latestQuestion: _latestQuestion,
                saving: _saving,
                onSave: () => _save(value),
              ),
            ),
            _AskBar(arena: value, onAsk: _ask),
          ],
        ),
        AsyncError(:final error) => _Failed(
          message: ApiException.from(error).message,
          onRetry: error is GuestLimitException ? null : () => ref.invalidate(arenaProvider(_ids)),
        ),
        _ => const _Listening(),
      },
    );
  }
}

/// While the AI is thinking: Vori on the referee's chair, listening.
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
            Text('Vori is listening to both sides…', style: Theme.of(context).textTheme.titleMedium),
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
  const _Debate({
    required this.arena,
    required this.controller,
    required this.latestQuestion,
    required this.saving,
    required this.onSave,
  });

  final ArenaState arena;
  final ScrollController controller;
  final GlobalKey latestQuestion;
  final bool saving;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final debate = arena.debate;
    var number = 0;
    // not a lazy list: every round is built, so a new question can be scrolled to exactly
    return SingleChildScrollView(
      controller: controller,
      padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.xs, AppSpacing.screen, AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Referee(debate: debate),
          const SizedBox(height: AppSpacing.lg),
          for (final round in debate.rounds) ...[
            _RoundCard(number: ++number, round: round, debate: debate),
            const SizedBox(height: AppSpacing.sm),
          ],
          const SizedBox(height: AppSpacing.xs),
          _VoriCard(title: "Vori's verdict", text: debate.voriVerdict, foxSize: 56),
          for (final (i, exchange) in arena.exchanges.indexed) ...[
            const SizedBox(height: AppSpacing.lg),
            _Question(
              key: arena.asking == null && i == arena.exchanges.length - 1 ? latestQuestion : null,
              text: exchange.question,
            ),
            const SizedBox(height: AppSpacing.sm),
            for (final round in exchange.asRounds) ...[
              _RoundCard(number: ++number, round: round, debate: debate, title: 'Your question'),
              const SizedBox(height: AppSpacing.sm),
            ],
            _VoriCard(title: 'Vori on your question', text: exchange.reply.voriComment, foxSize: 44),
          ],
          if (arena.asking case final question?) ...[
            const SizedBox(height: AppSpacing.lg),
            _Question(key: latestQuestion, text: question),
            const SizedBox(height: AppSpacing.md),
            const _Weighing(),
          ],
          const SizedBox(height: AppSpacing.xl),
          Row(
            children: [
              Expanded(child: Text('Synthesis', style: theme.textTheme.titleMedium)),
              if (arena.exchanges.isNotEmpty)
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.primaryLight,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    child: Text(
                      arena.exchanges.length == 1
                          ? 'Updated with 1 answer'
                          : 'Updated with ${arena.exchanges.length} answers',
                      style: theme.textTheme.labelSmall?.copyWith(color: colors.onPrimaryLight),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: MarkdownBlock(
                data: arena.synthesis,
                config: theme.brightness == Brightness.dark ? MarkdownConfig.darkConfig : MarkdownConfig.defaultConfig,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          FilledButton.icon(
            onPressed: saving ? null : onSave,
            icon: saving
                ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.merge_type_rounded),
            label: const Text('Save synthesis note'),
          ),
        ],
      ),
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

/// Vori in the referee's chair, the two notes and what they really disagree about.
class _Referee extends StatelessWidget {
  const _Referee({required this.debate});

  final Debate debate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    Widget note(String side, String title) => Expanded(
      child: Row(
        children: [
          _Side(side),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleSmall),
          ),
        ],
      ),
    );
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ExcludeSemantics(child: FoxMascot(pose: FoxPose.idle, size: 72)),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: colors.inverseSurface,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 2),
                        child: Text(
                          'Referee · Vori',
                          style: theme.textTheme.labelSmall?.copyWith(color: colors.onInverseSurface),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text('Core conflict', style: theme.textTheme.titleSmall?.copyWith(color: colors.primaryText)),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(debate.coreConflict, style: theme.textTheme.bodyMedium),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              note('A', debate.noteATitle),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                child: Text('vs', style: theme.textTheme.titleMedium?.copyWith(color: colors.primaryText)),
              ),
              note('B', debate.noteBTitle),
            ],
          ),
        ],
      ),
    );
  }
}

/// One round: A's cards lean left in peach, B's lean right in anthracite. The weak spot the speaker found
/// in the other note sits at the bottom as a badge.
class _RoundCard extends StatelessWidget {
  const _RoundCard({required this.number, required this.round, required this.debate, this.title});

  final int number;
  final DebateRound round;
  final Debate debate;

  /// Shown instead of the round's own title (e.g. for answers to the user's questions).
  final String? title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final a = round.isA;
    final fg = a ? colors.onPrimaryLight : colors.onInverseSurface;
    final speakerTitle = a ? debate.noteATitle : debate.noteBTitle;
    final other = a ? 'B' : 'A';
    final heading = 'Round $number · ${title ?? round.roundTitle}';
    return Semantics(
      container: true,
      label:
          '$heading. Note ${round.speaker}, $speakerTitle: ${round.argument}'
          '${round.weaknessExposed.isEmpty ? '' : ' Weak spot in $other: ${round.weaknessExposed}'}',
      excludeSemantics: true,
      child: Padding(
        padding: EdgeInsets.only(left: a ? 0 : AppSpacing.xl, right: a ? AppSpacing.xl : 0),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.sm),
          decoration: BoxDecoration(
            color: a ? colors.primaryLight : colors.inverseSurface,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(a ? 4 : AppRadius.md),
              topRight: Radius.circular(a ? AppRadius.md : 4),
              bottomLeft: const Radius.circular(AppRadius.md),
              bottomRight: const Radius.circular(AppRadius.md),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _Side(round.speaker),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(heading, style: theme.textTheme.labelLarge?.copyWith(color: fg)),
                        Text(
                          speakerTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(color: fg.withValues(alpha: 0.75)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(round.argument, style: theme.textTheme.bodyMedium?.copyWith(color: fg)),
              if (round.weaknessExposed.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.sm),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
                  decoration: BoxDecoration(
                    color: a ? colors.surface : colors.onInverseSurface.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.gps_fixed_rounded, size: 16, color: colors.primary),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: 'Weak spot in $other  ',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: a ? colors.primaryText : colors.primary,
                                ),
                              ),
                              TextSpan(text: round.weaknessExposed),
                            ],
                          ),
                          style: theme.textTheme.bodySmall?.copyWith(color: a ? colors.textPrimary : fg),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Vori speaking: the verdict, or a comment on the user's question.
class _VoriCard extends StatelessWidget {
  const _VoriCard({required this.title, required this.text, required this.foxSize});

  final String title;
  final String text;
  final double foxSize;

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
          ExcludeSemantics(
            child: FoxMascot(pose: FoxPose.idle, size: foxSize),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.titleSmall?.copyWith(color: colors.primaryText)),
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

/// The user's question, on the right like a sent message.
class _Question extends StatelessWidget {
  const _Question({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    return Semantics(
      label: 'You asked: $text',
      excludeSemantics: true,
      child: Align(
        alignment: Alignment.centerRight,
        child: Container(
          margin: const EdgeInsets.only(left: AppSpacing.xxxl),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
          decoration: BoxDecoration(
            color: colors.primary,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(AppRadius.md),
              topRight: Radius.circular(AppRadius.md),
              bottomLeft: Radius.circular(AppRadius.md),
              bottomRight: Radius.circular(4),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'You asked',
                style: theme.textTheme.labelSmall?.copyWith(color: colors.onPrimary.withValues(alpha: 0.8)),
              ),
              const SizedBox(height: 2),
              Text(text, style: theme.textTheme.bodyMedium?.copyWith(color: colors.onPrimary)),
            ],
          ),
        ),
      ),
    );
  }
}

/// While a question is being answered.
class _Weighing extends StatelessWidget {
  const _Weighing();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      children: [
        const ExcludeSemantics(child: FoxMascot(pose: FoxPose(lookY: -0.3), size: 52)),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Vori is weighing your question…', style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: AppSpacing.xs),
              StripedProgressBar(color: colors.primary, track: colors.primaryLight),
            ],
          ),
        ),
      ],
    );
  }
}

/// At the bottom: the suggested questions and a field to ask one's own.
class _AskBar extends StatefulWidget {
  const _AskBar({required this.arena, required this.onAsk});

  final ArenaState arena;

  /// Asks the question; true when it was answered.
  final Future<bool> Function(String question) onAsk;

  @override
  State<_AskBar> createState() => _AskBarState();
}

class _AskBarState extends State<_AskBar> {
  final _field = TextEditingController();

  @override
  void initState() {
    super.initState();
    _field.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  bool get _busy => widget.arena.asking != null;

  Future<void> _send(String text, {bool typed = false}) async {
    final question = text.trim();
    if (question.isEmpty || _busy) {
      return;
    }
    FocusScope.of(context).unfocus();
    if (typed) {
      _field.clear();
    }
    final answered = await widget.onAsk(question);
    // a typed question that failed comes back, so it need not be written again
    if (!answered && typed && mounted && _field.text.isEmpty) {
      _field.text = question;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final questions = widget.arena.openQuestions;
    return Material(
      color: colors.surface,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: colors.border)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm, bottom: AppSpacing.sm),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (questions.isNotEmpty) ...[
                  SizedBox(
                    height: AppSizes.filterChip,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
                      itemCount: questions.length,
                      separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.xs),
                      itemBuilder: (context, index) => ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 300),
                        child: QelvoriPill(
                          label: questions[index],
                          icon: Icons.auto_awesome_outlined,
                          onTap: _busy ? null : () => _send(questions[index]),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _field,
                          enabled: !_busy,
                          minLines: 1,
                          maxLines: 3,
                          maxLength: 500,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (text) => _send(text, typed: true),
                          decoration: const InputDecoration(
                            hintText: 'Ask the debate a question (e.g. "What if the budget is tight?")',
                            counterText: '',
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      IconButton.filled(
                        tooltip: 'Ask',
                        onPressed: _busy || _field.text.trim().isEmpty ? null : () => _send(_field.text, typed: true),
                        icon: const Icon(Icons.arrow_upward_rounded),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
