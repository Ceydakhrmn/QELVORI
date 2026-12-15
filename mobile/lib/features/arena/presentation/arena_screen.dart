import 'dart:async';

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
import '../../premium/presentation/see_premium.dart';

/// Everything the arena shows. Until [debate] arrives (or [error] says it will not), the user can
/// already ask questions: they wait in [waiting] and are put to both sides one at a time. [asking] is
/// the question Vori is putting to both sides right now.
class ArenaState {
  const ArenaState({
    this.a,
    this.b,
    this.debate,
    this.error,
    this.exchanges = const [],
    this.synthesis = '',
    this.asking,
    this.waiting = const [],
  });

  final Note? a;
  final Note? b;
  final Debate? debate;

  /// Why the debate could not be loaded.
  final Object? error;
  final List<DebateExchange> exchanges;
  final String synthesis;
  final String? asking;
  final List<String> waiting;

  bool get loading => debate == null && error == null;

  /// The rounds so far, answers to earlier questions included, in the order they happened.
  List<DebateRound> get history => [...?debate?.rounds, for (final exchange in exchanges) ...exchange.asRounds];

  /// The suggested questions not asked yet.
  List<String> get openQuestions => [
    for (final q in debate?.suggestedQuestions ?? const <String>[])
      if (!exchanges.any((e) => e.question == q) && q != asking && !waiting.contains(q)) q,
  ];

  ArenaState copyWith({
    Note? a,
    Note? b,
    Debate? debate,
    Object? error,
    bool clearError = false,
    List<DebateExchange>? exchanges,
    String? synthesis,
    String? asking,
    bool clearAsking = false,
    List<String>? waiting,
  }) => ArenaState(
    a: a ?? this.a,
    b: b ?? this.b,
    debate: debate ?? this.debate,
    error: clearError ? null : error ?? this.error,
    exchanges: exchanges ?? this.exchanges,
    synthesis: synthesis ?? this.synthesis,
    asking: clearAsking ? null : asking ?? this.asking,
    waiting: waiting ?? this.waiting,
  );
}

/// A question that could not wait for the debate: it failed to load.
class DebateNotLoaded implements Exception {
  const DebateNotLoaded();
}

/// Loads the notes [ids] and lets them debate. Questions can be asked from the first moment; they are
/// queued and put to both sides one at a time, each with the whole debate so far.
class ArenaController extends Notifier<ArenaState> {
  ArenaController(this.ids);

  final (String, String) ids;
  final _queue = <(String, Completer<void>)>[];
  bool _draining = false;

  @override
  ArenaState build() {
    Future.microtask(_load);
    return const ArenaState();
  }

  /// Loads the debate again after it failed.
  Future<void> retry() async {
    state = state.copyWith(clearError: true);
    await _load();
  }

  Future<void> _load() async {
    try {
      final notes = ref.read(notesRepositoryProvider);
      final a = await notes.get(ids.$1);
      final b = await notes.get(ids.$2);
      final debate = await ref.read(aiRepositoryProvider).debate(a, b);
      if (!ref.mounted) {
        return;
      }
      state = state.copyWith(a: a, b: b, debate: debate, synthesis: debate.synthesizedMarkdown);
      unawaited(_drain());
    } catch (e) {
      if (!ref.mounted) {
        return;
      }
      state = state.copyWith(error: e, waiting: const []);
      _failAll(const DebateNotLoaded());
    }
  }

  /// Puts [question] to both sides as soon as the debate and the questions before it allow. The answer
  /// becomes a new round and replaces the synthesis. Throws when the question could not be answered;
  /// the debate stays as it was.
  Future<void> ask(String question) {
    final answered = Completer<void>();
    _queue.add((question, answered));
    state = state.copyWith(waiting: [...state.waiting, question]);
    unawaited(_drain());
    return answered.future;
  }

  Future<void> _drain() async {
    if (_draining || state.debate == null) {
      return;
    }
    _draining = true;
    try {
      while (_queue.isNotEmpty && ref.mounted) {
        final (question, answered) = _queue.removeAt(0);
        final current = state;
        state = current.copyWith(waiting: [...current.waiting]..remove(question), asking: question);
        try {
          final reply = await ref
              .read(aiRepositoryProvider)
              .askDebate(
                a: current.a!,
                b: current.b!,
                history: current.history,
                synthesis: current.synthesis,
                question: question,
              );
          if (!ref.mounted) {
            return;
          }
          state = state.copyWith(
            exchanges: [
              ...state.exchanges,
              DebateExchange(question: question, reply: reply),
            ],
            synthesis: reply.updatedSynthesizedMarkdown,
            clearAsking: true,
          );
          answered.complete();
        } catch (e) {
          if (!ref.mounted) {
            return;
          }
          state = state.copyWith(clearAsking: true);
          answered.completeError(e);
          // out of requests: the questions behind it would be refused too
          if (e is GuestLimitException) {
            state = state.copyWith(waiting: const []);
            _failAll(e);
          }
        }
      }
    } finally {
      _draining = false;
    }
  }

  void _failAll(Object error) {
    for (final (_, answered) in _queue) {
      answered.completeError(error);
    }
    _queue.clear();
  }
}

final arenaProvider = NotifierProvider.autoDispose.family<ArenaController, ArenaState, (String, String)>(
  ArenaController.new,
);

/// The Idea Arena: Vori referees two notes debating in rounds. The question bar at the bottom is always
/// there, so the user can step in as moderator at any moment, and the latest synthesis can be saved.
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

  /// Scrolls down to the newest question, so its answer is read from the start.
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
    final answer = ref.read(arenaProvider(_ids).notifier).ask(question);
    _showLatestQuestion();
    try {
      await answer;
      _showLatestQuestion();
      return true;
    } catch (e) {
      // a guest at the limit already sees the upgrade sheet; a failed debate shows its own message
      if (e is! GuestLimitException && e is! DebateNotLoaded && mounted) {
        messenger.showSnackBar(aiErrorSnackBar(context, e));
      }
      return false;
    }
  }

  Future<void> _save(ArenaState arena) async {
    final debate = arena.debate;
    if (debate == null || await guestAtLimit(ref, GuestFeature.notes) || !mounted) {
      return;
    }
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final synthesis = debate.synthesisNoteOf(arena.synthesis);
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
    final error = arena.error;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Idea Arena'),
        actions: [
          if (arena.debate != null)
            IconButton(
              tooltip: 'Save synthesis note',
              icon: const Icon(Icons.bookmark_add_outlined),
              onPressed: _saving ? null : () => _save(arena),
            ),
        ],
      ),
      // the question bar sits under the debate in every state, and rises with the keyboard
      body: Column(
        children: [
          Expanded(
            child: switch (arena) {
              ArenaState(debate: != null) => _Debate(
                arena: arena,
                controller: _scroll,
                latestQuestion: _latestQuestion,
                saving: _saving,
                onSave: () => _save(arena),
              ),
              ArenaState(error: != null) => _Failed(
                message: ApiException.from(error!).message,
                dailyLimit: isDailyAiLimit(error),
                onRetry: error is GuestLimitException ? null : () => ref.read(arenaProvider(_ids).notifier).retry(),
              ),
              _ => _Listening(waiting: arena.waiting, latestQuestion: _latestQuestion, controller: _scroll),
            },
          ),
          _AskBar(arena: arena, enabled: error == null, onAsk: _ask),
        ],
      ),
    );
  }
}

/// While the AI is thinking: Vori on the referee's chair, listening. Questions asked meanwhile wait
/// below.
class _Listening extends StatelessWidget {
  const _Listening({required this.waiting, required this.latestQuestion, required this.controller});

  final List<String> waiting;
  final GlobalKey latestQuestion;
  final ScrollController controller;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        controller: controller,
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight - 2 * AppSpacing.xl),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Center(child: FoxMascot(pose: FoxPose(lookY: -0.3), size: 140)),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Vori is listening to both sides…',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.md),
              Center(
                child: SizedBox(
                  width: 200,
                  child: StripedProgressBar(color: colors.primary, track: colors.primaryLight),
                ),
              ),
              for (final (i, question) in waiting.indexed) ...[
                const SizedBox(height: AppSpacing.lg),
                _Question(
                  key: i == waiting.length - 1 ? latestQuestion : null,
                  text: question,
                  status: 'Vori will put this to both sides once the debate is ready',
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Failed extends StatelessWidget {
  const _Failed({required this.message, required this.onRetry, this.dailyLimit = false});

  final String message;
  final VoidCallback? onRetry;

  /// Today's AI uses are spent: Premium instead of trying again.
  final bool dailyLimit;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const FoxMascot(pose: FoxPose(mood: -1), size: 120),
          const SizedBox(height: AppSpacing.md),
          Text(message, textAlign: TextAlign.center),
          if (dailyLimit) ...[
            const SizedBox(height: AppSpacing.md),
            const SeePremiumButton(),
          ] else if (onRetry != null) ...[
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
    final debate = arena.debate!;
    var number = 0;
    // the newest question carries the key the screen scrolls to
    final newest = arena.waiting.isNotEmpty
        ? arena.waiting.length - 1
        : arena.asking != null
        ? -1
        : null;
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
              key: newest == null && i == arena.exchanges.length - 1 ? latestQuestion : null,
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
            _Question(key: newest == -1 ? latestQuestion : null, text: question),
            const SizedBox(height: AppSpacing.md),
            const _Weighing(),
          ],
          for (final (i, question) in arena.waiting.indexed) ...[
            const SizedBox(height: AppSpacing.lg),
            _Question(key: newest == i ? latestQuestion : null, text: question, status: 'Waiting for its turn'),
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
      backgroundColor: a ? colors.primary : colors.primaryLight,
      child: Text(
        side,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(color: a ? colors.onPrimary : colors.onPrimaryLight),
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
                        color: colors.primaryLight,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 2),
                        child: Text(
                          'Referee · Vori',
                          style: theme.textTheme.labelSmall?.copyWith(color: colors.onPrimaryLight),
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
    final fg = a ? colors.onPrimaryLight : colors.textPrimary;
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
            color: a ? colors.primaryLight : colors.surface,
            border: a ? null : Border.all(color: colors.border),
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
                    color: a ? colors.surface : colors.surfaceMuted,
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
                                style: TextStyle(fontWeight: FontWeight.w700, color: colors.primaryText),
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

/// The user's question as moderator, on the right like a sent message. [status] tells a question that
/// is still waiting.
class _Question extends StatelessWidget {
  const _Question({super.key, required this.text, this.status});

  final String text;
  final String? status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    return Semantics(
      label: 'Your question, as moderator: $text${status == null ? '' : '. $status'}',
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
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.campaign_outlined, size: 14, color: colors.onPrimary.withValues(alpha: 0.85)),
                  const SizedBox(width: AppSpacing.xxs),
                  Flexible(
                    child: Text(
                      'Your question · Moderator',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(color: colors.onPrimary.withValues(alpha: 0.85)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(text, style: theme.textTheme.bodyMedium?.copyWith(color: colors.onPrimary)),
              if (status case final status?) ...[
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  status,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colors.onPrimary.withValues(alpha: 0.85),
                    fontStyle: FontStyle.italic,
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
              Text('Vori is putting your question to both sides…', style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: AppSpacing.xs),
              StripedProgressBar(color: colors.primary, track: colors.primaryLight),
            ],
          ),
        ),
      ],
    );
  }
}

/// Always at the bottom: the suggested questions and a field to step in with one's own question at any
/// moment. Questions asked while another is being answered wait for their turn.
class _AskBar extends StatefulWidget {
  const _AskBar({required this.arena, required this.enabled, required this.onAsk});

  final ArenaState arena;

  /// False only when the debate failed to load.
  final bool enabled;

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

  Future<void> _send(String text, {bool typed = false}) async {
    final question = text.trim();
    if (question.isEmpty || !widget.enabled) {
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
                          onTap: widget.enabled ? () => _send(questions[index]) : null,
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
                          enabled: widget.enabled,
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
                        onPressed: !widget.enabled || _field.text.trim().isEmpty
                            ? null
                            : () => _send(_field.text, typed: true),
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
