import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:markdown_widget/markdown_widget.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/pill.dart';
import '../../../shared/widgets/striped.dart';
import '../../ai/domain/assistant_answer.dart';
import '../../ai/presentation/ai_usage_badge.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../auth/presentation/mascot/fox_mascot.dart';
import '../../notes/data/notes_repository.dart';
import '../../notes/domain/notes_view.dart';
import '../../notes/presentation/note_navigation.dart';
import '../../notes/presentation/notes_list_controller.dart';
import '../../organize/presentation/organize_controllers.dart';
import 'assistant_controller.dart';
import '../../premium/presentation/see_premium.dart';

/// Ask questions; with "My Knowledge" the answers come only from the user's notes, with the notes
/// they are based on shown underneath.
class AssistantScreen extends ConsumerStatefulWidget {
  const AssistantScreen({super.key});

  @override
  ConsumerState<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends ConsumerState<AssistantScreen> {
  final _question = TextEditingController();
  final _scroll = ScrollController();

  @override
  void dispose() {
    _question.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send([String? text]) async {
    final question = (text ?? _question.text).trim();
    if (question.isEmpty) {
      return;
    }
    _question.clear();
    final asking = ref.read(assistantProvider.notifier).ask(question);
    _scrollToEnd();
    await asking;
    _scrollToEnd();
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final state = ref.watch(assistantProvider);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Icon(Icons.auto_awesome, color: colors.primary),
            const SizedBox(width: AppSpacing.xs),
            const Flexible(child: Text('AI Assistant', overflow: TextOverflow.ellipsis)),
          ],
        ),
        actions: [
          const Padding(
            padding: EdgeInsets.only(right: AppSpacing.xxs),
            child: AiUsageBadge(),
          ),
          PopupMenuButton<String>(
            tooltip: 'More options',
            onSelected: (_) => ref.read(assistantProvider.notifier).clear(),
            itemBuilder: (context) => const [PopupMenuItem(value: 'clear', child: Text('Clear chat'))],
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.xxs, AppSpacing.screen, AppSpacing.xs),
              child: SizedBox(
                width: double.infinity,
                child: SegmentedButton<AssistantScope>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(
                      value: AssistantScope.myKnowledge,
                      icon: Icon(Icons.folder_open_outlined, size: 18),
                      label: Text('My Knowledge'),
                    ),
                    ButtonSegment(
                      value: AssistantScope.general,
                      icon: Icon(Icons.public, size: 18),
                      label: Text('General AI'),
                    ),
                  ],
                  selected: {state.scope},
                  onSelectionChanged: (selection) => ref.read(assistantProvider.notifier).setScope(selection.first),
                ),
              ),
            ),
            Expanded(
              child: state.turns.isEmpty
                  ? _Welcome(scope: state.scope, onAsk: _send)
                  : ListView.builder(
                      controller: _scroll,
                      padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.xs, AppSpacing.md, AppSpacing.md),
                      itemCount: state.turns.length,
                      itemBuilder: (context, index) => _Turn(turn: state.turns[index], index: index),
                    ),
            ),
            _Composer(controller: _question, busy: state.busy, scope: state.scope, onSend: () => _send()),
          ],
        ),
      ),
      backgroundColor: theme.scaffoldBackgroundColor,
    );
  }
}

/// The empty chat: Vori, a greeting and a few questions made from the user's own tags and notes.
class _Welcome extends ConsumerWidget {
  const _Welcome({required this.scope, required this.onAsk});

  final AssistantScope scope;
  final ValueChanged<String> onAsk;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final name = ref.watch(authControllerProvider).value?.name.trim().split(' ').first ?? '';
    final tags = ref.watch(tagsProvider).value ?? const [];
    final notes = ref.watch(notesListProvider(NotesView.all)).value ?? const [];
    final suggestions = scope == AssistantScope.myKnowledge
        ? <String>{
            for (final tag in tags.take(2)) 'What do I know about ${tag.name}?',
            for (final note in notes.take(2)) 'What did I write about ${note.title}?',
          }.take(4).toList()
        : const ['Explain JWT in simple words', 'Give me a study plan for this week'];

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      children: [
        const Center(child: FoxMascot(pose: FoxPose(mood: 1), size: 150)),
        const SizedBox(height: AppSpacing.md),
        Text(
          name.isEmpty ? 'Hi! 👋' : 'Hi $name! 👋',
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall,
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          scope == AssistantScope.myKnowledge
              ? 'Ask anything about your notes. I only answer from what you wrote, and show you where it came from.'
              : 'Ask me anything. In this mode I do not look at your notes.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.xl),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            for (final suggestion in suggestions) QelvoriPill(label: suggestion, onTap: () => onAsk(suggestion)),
          ],
        ),
      ],
    );
  }
}

class _Turn extends ConsumerWidget {
  const _Turn({required this.turn, required this.index});

  final AssistantTurn turn;
  final int index;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final maxWidth = MediaQuery.sizeOf(context).width * 0.82;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // the question, on the right
        Align(
          alignment: Alignment.centerRight,
          child: Container(
            constraints: BoxConstraints(maxWidth: maxWidth),
            margin: const EdgeInsets.only(bottom: AppSpacing.xs, top: AppSpacing.xs),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: colors.primary,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
                bottomLeft: Radius.circular(20),
                bottomRight: Radius.circular(6),
              ),
            ),
            child: Text(turn.question, style: theme.textTheme.bodyLarge?.copyWith(color: colors.onPrimary)),
          ),
        ),
        // the answer, on the left
        Align(
          alignment: Alignment.centerLeft,
          child: Container(
            constraints: BoxConstraints(maxWidth: maxWidth),
            margin: const EdgeInsets.only(bottom: AppSpacing.md),
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
            decoration: BoxDecoration(
              color: colors.surface,
              border: Border.all(color: colors.border),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
                bottomLeft: Radius.circular(6),
                bottomRight: Radius.circular(20),
              ),
            ),
            child: _AnswerBody(turn: turn, index: index),
          ),
        ),
      ],
    );
  }
}

class _AnswerBody extends ConsumerWidget {
  const _AnswerBody({required this.turn, required this.index});

  final AssistantTurn turn;
  final int index;

  Future<void> _saveAsNote(BuildContext context, WidgetRef ref, AssistantAnswer answer) async {
    final messenger = ScaffoldMessenger.of(context);
    final title = turn.question.length > 200 ? turn.question.substring(0, 200) : turn.question;
    final sources = answer.sources.isEmpty ? '' : '\n\nSources: ${answer.sources.map((s) => s.title).join(', ')}';
    try {
      final note = await ref.read(notesRepositoryProvider).create(title: title, content: '${answer.answer}$sources');
      ref.read(notesChangedProvider.notifier).changed();
      messenger.showSnackBar(
        SnackBar(
          persist: false,
          content: const Text('Saved as a note'),
          action: SnackBarAction(
            label: 'Open',
            onPressed: () {
              if (context.mounted) {
                openNote(context, ref, id: note.id);
              }
            },
          ),
        ),
      );
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(ApiException.from(e).message)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final controller = ref.read(assistantProvider.notifier);

    if (turn.waiting) {
      return Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.xs),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              turn.scope == AssistantScope.myKnowledge ? 'Searching your notes…' : 'Thinking…',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: AppSpacing.xs),
            SizedBox(
              width: 160,
              child: StripedProgressBar(color: colors.primary, track: colors.primaryLight),
            ),
          ],
        ),
      );
    }

    final error = turn.error;
    if (error != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(error, style: theme.textTheme.bodyMedium?.copyWith(color: colors.error)),
          if (turn.dailyLimit)
            const SeePremiumButton()
          else
            TextButton.icon(
              onPressed: () => controller.retry(index),
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Try again'),
            ),
        ],
      );
    }

    final answer = turn.answer!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MarkdownWidget(data: answer.answer, shrinkWrap: true, padding: EdgeInsets.zero),
        if (answer.sources.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          Text('Sources', style: theme.textTheme.labelSmall),
          const SizedBox(height: AppSpacing.xxs),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              for (final (i, source) in answer.sources.indexed)
                QelvoriPill(
                  icon: Icons.description_outlined,
                  label: '${i + 1}  ${source.title}',
                  onTap: () => openNote(context, ref, id: source.id),
                ),
            ],
          ),
        ],
        const SizedBox(height: AppSpacing.xxs),
        Row(
          children: [
            IconButton(
              tooltip: 'Copy',
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.copy_rounded, size: 18),
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: answer.answer));
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Copied to clipboard')));
                }
              },
            ),
            IconButton(
              tooltip: 'Save as note',
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.note_add_outlined, size: 18),
              onPressed: () => _saveAsNote(context, ref, answer),
            ),
            IconButton(
              tooltip: 'Ask again',
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              onPressed: () => controller.retry(index),
            ),
          ],
        ),
      ],
    );
  }
}

/// The message field and the send button.
class _Composer extends StatelessWidget {
  const _Composer({required this.controller, required this.busy, required this.scope, required this.onSend});

  final TextEditingController controller;
  final bool busy;
  final AssistantScope scope;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.xs, AppSpacing.sm, AppSpacing.sm),
      decoration: BoxDecoration(
        color: colors.background,
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              minLines: 1,
              maxLines: 4,
              maxLength: 2000,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => onSend(),
              decoration: InputDecoration(
                hintText: scope == AssistantScope.myKnowledge ? 'Ask about your notes...' : 'Ask anything...',
                counterText: '',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  borderSide: BorderSide(color: colors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  borderSide: BorderSide(color: colors.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  borderSide: BorderSide(color: colors.primary, width: 1.5),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          ListenableBuilder(
            listenable: controller,
            builder: (context, _) {
              final enabled = !busy && controller.text.trim().isNotEmpty;
              return Tooltip(
                message: 'Send',
                child: Material(
                  color: enabled ? colors.primary : colors.disabledSurface,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: enabled ? onSend : null,
                    child: SizedBox.square(
                      dimension: AppSizes.touchTarget,
                      child: Icon(Icons.arrow_upward_rounded, color: enabled ? colors.onPrimary : colors.textDisabled),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
