import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:markdown_widget/markdown_widget.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/striped.dart';
import '../data/ai_repository.dart';
import '../domain/ai_operation.dart';
import '../domain/ai_result.dart';
import 'ai_usage_badge.dart';
import '../../premium/presentation/see_premium.dart';

enum AiApply { insert, replace }

/// What the user chose to do with an AI result.
class AiDecision {
  const AiDecision(this.apply, this.content);

  final AiApply apply;
  final String content;
}

/// Runs the AI request and previews the result. Nothing changes in the note unless the user
/// picks Insert or Replace; the choice is returned to the editor.
Future<AiDecision?> showAiResult(
  BuildContext context, {
  required AiOperation operation,
  required Future<AiResult> Function() request,
}) {
  return showModalBottomSheet<AiDecision>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) => _AiResultSheet(operation: operation, request: request),
  );
}

class _AiResultSheet extends ConsumerStatefulWidget {
  const _AiResultSheet({required this.operation, required this.request});

  final AiOperation operation;
  final Future<AiResult> Function() request;

  @override
  ConsumerState<_AiResultSheet> createState() => _AiResultSheetState();
}

class _AiResultSheetState extends ConsumerState<_AiResultSheet> {
  AiResult? _result;
  String? _error;
  bool _dailyLimit = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    setState(() {
      _loading = true;
      _error = null;
      _dailyLimit = false;
    });
    try {
      final result = await widget.request();
      if (mounted) {
        setState(() => _result = result);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = ApiException.from(e).message;
          _dailyLimit = isDailyAiLimit(e);
        });
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
        // the request counted towards today's limit
        ref.invalidate(aiUsageProvider);
      }
    }
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: _result!.content));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Copied to clipboard')));
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final operation = widget.operation;
    final result = _result;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.8),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(Icons.auto_awesome, color: colors.primary, size: 22),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(child: Text(operation.label, style: theme.textTheme.titleLarge)),
                  const AiUsageBadge(),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              if (_loading)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxl),
                  child: Column(
                    children: [
                      StripedProgressBar(color: colors.primary, track: colors.primaryLight),
                      const SizedBox(height: AppSpacing.sm),
                      Text('Thinking…', style: theme.textTheme.bodySmall),
                    ],
                  ),
                )
              else if (_error != null)
                _ErrorBox(message: _error!, onRetry: _run, dailyLimit: _dailyLimit)
              else if (result != null) ...[
                Flexible(
                  child: Container(
                    decoration: BoxDecoration(
                      color: colors.primaryLight,
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                      border: Border.all(color: colors.primary.withValues(alpha: 0.35)),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                    child: MarkdownWidget(
                      data: result.content,
                      shrinkWrap: true,
                      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    if (operation.canReplace) ...[
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(context).pop(AiDecision(AiApply.replace, result.content)),
                          child: const Text('Replace'),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                    ],
                    Expanded(
                      child: FilledButton(
                        onPressed: () => Navigator.of(context).pop(AiDecision(AiApply.insert, result.content)),
                        child: const Text('Insert'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: AppSpacing.xs,
                  children: [
                    TextButton.icon(
                      onPressed: _copy,
                      icon: const Icon(Icons.copy_rounded, size: 18),
                      label: const Text('Copy'),
                    ),
                    TextButton.icon(
                      onPressed: _run,
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: const Text('Regenerate'),
                    ),
                    TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ErrorBox extends StatelessWidget {
  const _ErrorBox({required this.message, required this.onRetry, this.dailyLimit = false});

  final String message;
  final VoidCallback onRetry;

  /// Today's AI uses are spent: trying again would not help, Premium would.
  final bool dailyLimit;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: colors.errorContainer, borderRadius: BorderRadius.circular(12)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("AI couldn't complete this request.", style: TextStyle(color: colors.onErrorContainer)),
              const SizedBox(height: 4),
              Text(message, style: TextStyle(color: colors.onErrorContainer)),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Align(
          alignment: Alignment.centerRight,
          child: dailyLimit
              ? const SeePremiumButton()
              : FilledButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh), label: const Text('Try again')),
        ),
      ],
    );
  }
}
