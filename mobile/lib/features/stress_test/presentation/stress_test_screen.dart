import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../ai/data/ai_repository.dart';
import '../../auth/presentation/mascot/fox_mascot.dart';
import '../../guest/domain/guest_limits.dart';
import '../../guest/presentation/guest_quota.dart';
import '../../notes/data/notes_repository.dart';
import '../../notes/domain/note.dart';
import '../../notes/presentation/notes_list_controller.dart';
import '../../premium/presentation/see_premium.dart';
import '../domain/stress_test.dart';

/// The note being stress tested, loaded once per visit.
final stressNoteProvider = FutureProvider.autoDispose.family<Note, String>(
  (ref, noteId) => ref.read(notesRepositoryProvider).get(noteId),
);

/// The Stress Test (devil's advocate): a persona picks at the weakest passages of the note, the user answers
/// each critique and Vori judges the answers. The note is never changed; the result can be saved as a new note.
class StressTestScreen extends ConsumerStatefulWidget {
  const StressTestScreen({super.key, required this.noteId});

  final String noteId;

  @override
  ConsumerState<StressTestScreen> createState() => _StressTestScreenState();
}

class _StressTestScreenState extends ConsumerState<StressTestScreen> {
  StressPersona? _persona;
  StressTest? _test;
  Object? _error;
  bool _loading = false;
  final Map<String, TextEditingController> _answers = {};

  /// The judge's verdicts that still match the answers; editing an answer drops its verdict.
  final Map<String, ({Verdict verdict, String note})> _verdicts = {};

  /// The judged score, until an answer changes.
  int? _judgedScore;
  bool _judgedOnce = false;
  bool _judging = false;
  bool _saving = false;
  bool _saved = false;

  @override
  void dispose() {
    for (final controller in _answers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Map<String, String> get _answerTexts => {for (final e in _answers.entries) e.key: e.value.text};

  bool get _hasAnswers => _answers.values.any((c) => c.text.trim().isNotEmpty);

  int get _score => _judgedScore ?? estimateScore(_test?.critiques ?? const [], _answerTexts);

  Future<void> _start(Note note, StressPersona persona) async {
    setState(() {
      _persona = persona;
      _loading = true;
      _error = null;
    });
    try {
      final test = await ref.read(aiRepositoryProvider).stressTest(note, persona);
      ref.invalidate(aiUsageProvider);
      if (!mounted) {
        return;
      }
      setState(() {
        _test = test;
        for (final critique in test.critiques) {
          _answers[critique.id] = TextEditingController();
        }
      });
    } catch (e) {
      if (mounted) {
        setState(() => _error = e);
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  void _answerChanged(String id) => setState(() {
    _saved = false;
    if (_verdicts.remove(id) != null || _judgedScore != null) {
      _judgedScore = null;
    }
  });

  Future<void> _judge(Note note) async {
    final test = _test!;
    FocusScope.of(context).unfocus();
    setState(() => _judging = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final judgement = await ref.read(aiRepositoryProvider).judgeStressTest(note, test, _answerTexts);
      ref.invalidate(aiUsageProvider);
      if (mounted) {
        setState(() {
          _verdicts
            ..clear()
            ..addAll(judgement.verdicts);
          _judgedScore = judgement.score;
          _judgedOnce = true;
          _saved = false;
        });
      }
    } catch (e) {
      if (e is! GuestLimitException && mounted) {
        messenger.showSnackBar(aiErrorSnackBar(context, e));
      }
    } finally {
      if (mounted) {
        setState(() => _judging = false);
      }
    }
  }

  Future<void> _save() async {
    if (await guestAtLimit(ref, GuestFeature.notes) || !mounted) {
      return;
    }
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final draft = stressTestNote(
        test: _test!,
        answers: _answerTexts,
        judgement: _judgedScore == null ? null : StressJudgement(verdicts: Map.of(_verdicts), score: _judgedScore!),
        score: _score,
      );
      final note = await ref.read(notesRepositoryProvider).create(title: draft.title, content: draft.content);
      ref.read(notesChangedProvider.notifier).changed();
      _saved = true;
      messenger.showSnackBar(const SnackBar(content: Text('Saved as a new note')));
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

  /// Answers are only on this screen, so leaving with unsaved ones asks first.
  Future<void> _confirmLeave() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Leave the stress test?'),
        content: const Text('Your answers are not saved. Save the stress test as a note to keep them.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Stay')),
          TextButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Leave')),
        ],
      ),
    );
    if (leave == true && mounted) {
      setState(() => _saved = true);
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final noteValue = ref.watch(stressNoteProvider(widget.noteId));
    final test = _test;
    return PopScope(
      canPop: _saved || !_hasAnswers,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _confirmLeave();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Stress test'),
          actions: [
            if (test != null)
              IconButton(
                tooltip: 'Save as new note',
                icon: const Icon(Icons.bookmark_add_outlined),
                onPressed: _saving ? null : _save,
              ),
          ],
        ),
        body: switch (noteValue) {
          AsyncData(value: final note) =>
            _loading
                ? _Working(persona: _persona!)
                : _error != null
                ? _Failed(
                    message: ApiException.from(_error!).message,
                    dailyLimit: isDailyAiLimit(_error),
                    onRetry: _error is GuestLimitException ? null : () => _start(note, _persona!),
                    onBack: () => setState(() => _error = null),
                  )
                : test == null
                ? _PersonaPicker(note: note, onPick: (persona) => _start(note, persona))
                : _results(context, note, test),
          AsyncError(:final error) => _Failed(message: ApiException.from(error).message, onRetry: null),
          _ => const Center(child: CircularProgressIndicator()),
        },
      ),
    );
  }

  Widget _results(BuildContext context, Note note, StressTest test) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final label = _judgedScore != null
        ? 'Judged by Vori'
        : _judgedOnce
        ? 'Answers changed · ask Vori to judge again'
        : 'Estimate · answers count half until Vori judges them';
    return Column(
      children: [
        _ScoreHeader(score: _score, label: label),
        Divider(height: 1, color: colors.divider),
        Expanded(
          child: ListView(
            key: const ValueKey('stress-results'),
            padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.md, AppSpacing.screen, AppSpacing.xl),
            children: [
              Text(
                '${test.persona.label} left ${test.critiques.length} '
                '${test.critiques.length == 1 ? 'critique' : 'critiques'} on your note. '
                'Answer them, then ask Vori to judge.',
                style: theme.textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
              ),
              const SizedBox(height: AppSpacing.md),
              ..._annotatedNote(context, note, test),
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.xs, AppSpacing.screen, AppSpacing.sm),
            child: Row(
              children: [
                OutlinedButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: const Icon(Icons.note_add_outlined),
                  label: const Text('Save'),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _judging || !_hasAnswers ? null : () => _judge(note),
                    icon: _judging
                        ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.gavel_rounded),
                    label: const Text('Ask Vori to judge'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// The note's text with each critiqued passage highlighted and its card right under the line it ends on.
  List<Widget> _annotatedNote(BuildContext context, Note note, StressTest test) {
    final colors = context.colors;
    final style = Theme.of(context).textTheme.bodyLarge?.copyWith(color: colors.textPrimary, height: 1.5);
    final numbers = {for (final (i, c) in test.critiques.indexed) c.id: i + 1};
    final byId = {for (final c in test.critiques) c.id: c};
    final widgets = <Widget>[];
    var spans = <InlineSpan>[];
    final pending = <String>[];
    final shown = <String>{};

    void flushText() {
      if (spans.isNotEmpty) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: Text.rich(TextSpan(style: style, children: spans)),
          ),
        );
        spans = [];
      }
    }

    void flushCards() {
      for (final id in pending) {
        widgets.add(_card(context, byId[id]!, numbers[id]!, test.persona));
      }
      pending.clear();
    }

    for (final run in highlightRuns(note.content, test.critiques)) {
      final id = run.critiqueId;
      if (id != null) {
        spans
          ..add(
            TextSpan(
              text: run.text,
              style: TextStyle(backgroundColor: colors.primaryLight, color: colors.onPrimaryLight),
            ),
          )
          ..add(
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: _Badge(number: numbers[id]!),
            ),
          );
        pending.add(id);
        shown.add(id);
        continue;
      }
      var text = run.text;
      // the cards go under the line their passage ends on
      while (pending.isNotEmpty && text.contains('\n')) {
        final cut = text.indexOf('\n');
        if (cut > 0) {
          spans.add(TextSpan(text: text.substring(0, cut)));
        }
        flushText();
        flushCards();
        text = text.substring(cut + 1);
      }
      if (text.isNotEmpty) {
        spans.add(TextSpan(text: text));
      }
    }
    flushText();
    flushCards();
    // a critique whose passage the note no longer has is still shown, at the end
    for (final critique in test.critiques.where((c) => !shown.contains(c.id))) {
      widgets.add(_card(context, critique, numbers[critique.id]!, test.persona));
    }
    return widgets;
  }

  Widget _card(BuildContext context, Critique critique, int number, StressPersona persona) => _CritiqueCard(
    key: ValueKey('critique-${critique.id}'),
    critique: critique,
    number: number,
    persona: persona,
    controller: _answers[critique.id]!,
    verdict: _verdicts[critique.id],
    onChanged: () => _answerChanged(critique.id),
  );
}

/// The resilience score with Vori, worried while it is low.
class _ScoreHeader extends StatelessWidget {
  const _ScoreHeader({required this.score, required this.label});

  final int score;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final color = score < 34
        ? colors.error
        : score < 67
        ? colors.warning
        : colors.success;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.sm, AppSpacing.screen, AppSpacing.sm),
      child: Row(
        children: [
          FoxMascot(pose: FoxPose(mood: moodForScore(score)), size: 64),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Resilience score', style: theme.textTheme.labelLarge?.copyWith(color: colors.textSecondary)),
                Text.rich(
                  key: const ValueKey('stress-score'),
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '$score',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      TextSpan(
                        text: ' / 100',
                        style: theme.textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
                ClipRRect(
                  borderRadius: const BorderRadius.all(Radius.circular(AppRadius.pill)),
                  child: LinearProgressIndicator(
                    value: score / 100,
                    minHeight: 8,
                    color: color,
                    backgroundColor: colors.border,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(label, style: theme.textTheme.bodySmall?.copyWith(color: colors.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The critique's number, next to its passage and on its card.
class _Badge extends StatelessWidget {
  const _Badge({required this.number});

  final int number;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.xxs),
      width: 20,
      height: 20,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: colors.primary, shape: BoxShape.circle),
      child: Text(
        '$number',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(color: colors.onPrimary, fontWeight: FontWeight.w700),
      ),
    );
  }
}

/// One critique, like a comment in the margin, with the answer box and, once judged, Vori's verdict.
class _CritiqueCard extends StatelessWidget {
  const _CritiqueCard({
    super.key,
    required this.critique,
    required this.number,
    required this.persona,
    required this.controller,
    required this.verdict,
    required this.onChanged,
  });

  final Critique critique;
  final int number;
  final StressPersona persona;
  final TextEditingController controller;
  final ({Verdict verdict, String note})? verdict;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final verdict = this.verdict;
    return Container(
      margin: const EdgeInsets.only(top: AppSpacing.xxs, bottom: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadius.card,
        border: Border.all(color: colors.primary.withValues(alpha: 0.35)),
        boxShadow: AppShadows.soft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _Badge(number: number),
              const SizedBox(width: AppSpacing.xxs),
              Icon(persona.icon, size: 18, color: colors.primaryText),
              const SizedBox(width: AppSpacing.xxs),
              Expanded(
                child: Text(persona.label, style: theme.textTheme.labelLarge?.copyWith(color: colors.primaryText)),
              ),
              if (verdict != null) _VerdictChip(verdict: verdict.verdict),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(critique.comment, style: theme.textTheme.bodyLarge?.copyWith(color: colors.textPrimary)),
          if (verdict != null && verdict.note.trim().isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.gavel_rounded, size: 16, color: colors.textSecondary),
                const SizedBox(width: AppSpacing.xxs),
                Expanded(
                  child: Text(
                    'Vori: ${verdict.note.trim()}',
                    style: theme.textTheme.bodySmall?.copyWith(color: colors.textSecondary),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          TextField(
            key: ValueKey('answer-${critique.id}'),
            controller: controller,
            minLines: 2,
            maxLines: 6,
            maxLength: 4000,
            buildCounter: (_, {required currentLength, required isFocused, maxLength}) => null,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) => onChanged(),
            decoration: const InputDecoration(hintText: 'Your answer…'),
          ),
        ],
      ),
    );
  }
}

class _VerdictChip extends StatelessWidget {
  const _VerdictChip({required this.verdict});

  final Verdict verdict;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final (background, foreground, icon) = switch (verdict) {
      Verdict.resolved => (colors.successLight, colors.success, Icons.check_circle_outline),
      Verdict.partly => (colors.primaryLight, colors.onPrimaryLight, Icons.timelapse_rounded),
      Verdict.open => (colors.errorLight, colors.error, Icons.error_outline),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs, vertical: AppSpacing.xxs),
      decoration: BoxDecoration(
        color: background,
        borderRadius: const BorderRadius.all(Radius.circular(AppRadius.pill)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: foreground),
          const SizedBox(width: AppSpacing.xxs),
          Text(verdict.label, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: foreground)),
        ],
      ),
    );
  }
}

/// Who should test the note.
class _PersonaPicker extends StatelessWidget {
  const _PersonaPicker({required this.note, required this.onPick});

  final Note note;
  final ValueChanged<StressPersona> onPick;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final title = note.title.trim().isEmpty ? 'Untitled' : note.title.trim();
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.screen),
      children: [
        const Center(child: FoxMascot(pose: FoxPose(mood: 0.3), size: 96)),
        const SizedBox(height: AppSpacing.md),
        Text('Who should test “$title”?', textAlign: TextAlign.center, style: theme.textTheme.titleLarge),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Vori plays the part and points at the weakest lines of your note. '
          'Answer the critiques to raise its resilience score. Uses one AI request.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.lg),
        for (final persona in StressPersona.values)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Material(
              color: colors.surface,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: AppRadius.card,
                side: BorderSide(color: colors.border),
              ),
              child: ListTile(
                key: ValueKey('persona-${persona.apiName}'),
                contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xxs),
                leading: CircleAvatar(
                  backgroundColor: colors.primaryLight,
                  child: Icon(persona.icon, color: colors.onPrimaryLight),
                ),
                title: Text(persona.label),
                subtitle: Text(persona.focus),
                trailing: Icon(Icons.chevron_right_rounded, color: colors.textSecondary),
                onTap: () => onPick(persona),
              ),
            ),
          ),
      ],
    );
  }
}

class _Working extends StatelessWidget {
  const _Working({required this.persona});

  final StressPersona persona;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const FoxMascot(pose: FoxPose(lookX: -0.4, lookY: 0.4, mood: -0.3), size: 120),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Vori is playing the ${persona.label.toLowerCase()}…',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Looking for the weakest lines of your note.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: context.colors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.md),
          const CircularProgressIndicator(),
        ],
      ),
    ),
  );
}

class _Failed extends StatelessWidget {
  const _Failed({required this.message, required this.onRetry, this.onBack, this.dailyLimit = false});

  final String message;
  final VoidCallback? onRetry;
  final VoidCallback? onBack;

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
          if (onBack != null) TextButton(onPressed: onBack, child: const Text('Choose someone else')),
        ],
      ),
    ),
  );
}
