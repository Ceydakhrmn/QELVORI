import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/pill.dart';
import '../domain/ai_operation.dart';
import 'ai_usage_badge.dart';

/// The menu's sections: horizontally scrolling pills under a short title.
const aiMenuSections = [
  ('Summary', [AiOperation.summarize, AiOperation.shortSummary, AiOperation.extractMainIdea, AiOperation.bulletPoints]),
  ('Edit', [AiOperation.rewrite, AiOperation.improve, AiOperation.simplify]),
  ('Generate', [AiOperation.expand, AiOperation.continueWriting, AiOperation.explain, AiOperation.ask]),
];

/// Lets the user pick an AI action. Returns `null` when dismissed.
Future<AiOperation?> showAiMenu(BuildContext context, {required bool hasSelection}) {
  return showModalBottomSheet<AiOperation>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) {
      final theme = Theme.of(context);
      final colors = context.colors;
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.xxs),
                child: Row(
                  children: [
                    Icon(Icons.auto_awesome, color: colors.primary),
                    const SizedBox(width: AppSpacing.xs),
                    Text('AI', style: theme.textTheme.titleLarge),
                    const Spacer(),
                    const AiUsageBadge(),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                child: Text(
                  hasSelection ? 'On the selected text' : 'On the whole note',
                  style: theme.textTheme.bodySmall,
                ),
              ),
              for (final (title, operations) in aiMenuSections) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.lg, AppSpacing.xl, AppSpacing.xs),
                  child: Text(title, style: theme.textTheme.labelMedium?.copyWith(color: colors.textSecondary)),
                ),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                  child: Row(
                    children: [
                      for (final operation in operations) ...[
                        QelvoriPill(
                          label: operation.label,
                          icon: operation.icon,
                          onTap: () => Navigator.of(context).pop(operation),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    },
  );
}

/// Asks for the question of an "Ask AI" request. Returns `null` when cancelled.
Future<String?> askQuestion(BuildContext context) =>
    showDialog<String>(context: context, builder: (context) => const _AskDialog());

/// Owns its text controller so it is only disposed after the closing animation.
class _AskDialog extends StatefulWidget {
  const _AskDialog();

  @override
  State<_AskDialog> createState() => _AskDialogState();
}

class _AskDialogState extends State<_AskDialog> {
  final _question = TextEditingController();

  @override
  void dispose() {
    _question.dispose();
    super.dispose();
  }

  void _submit() {
    final question = _question.text.trim();
    if (question.isNotEmpty) {
      Navigator.of(context).pop(question);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Ask AI'),
      content: TextField(
        controller: _question,
        autofocus: true,
        maxLength: 2000,
        minLines: 1,
        maxLines: 4,
        textInputAction: TextInputAction.send,
        onSubmitted: (_) => _submit(),
        decoration: const InputDecoration(hintText: 'e.g. Why is JWT used here?'),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
        FilledButton(onPressed: _submit, child: const Text('Ask')),
      ],
    );
  }
}

/// Changing a whole note is a big step, so it is confirmed first.
Future<bool> confirmWholeNote(BuildContext context, AiOperation operation) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Apply to entire note?'),
      content: Text(
        'No text is selected, so "${operation.label}" will use the whole note. '
        'You will see the result before anything changes.',
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Apply')),
      ],
    ),
  );
  return confirmed ?? false;
}
