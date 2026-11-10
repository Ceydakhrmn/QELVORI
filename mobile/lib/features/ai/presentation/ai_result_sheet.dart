import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:markdown_widget/markdown_widget.dart';

import '../../../core/network/api_exception.dart';
import '../domain/ai_operation.dart';
import '../domain/ai_result.dart';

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

class _AiResultSheet extends StatefulWidget {
  const _AiResultSheet({required this.operation, required this.request});

  final AiOperation operation;
  final Future<AiResult> Function() request;

  @override
  State<_AiResultSheet> createState() => _AiResultSheetState();
}

class _AiResultSheetState extends State<_AiResultSheet> {
  AiResult? _result;
  String? _error;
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
    });
    try {
      final result = await widget.request();
      if (mounted) {
        setState(() => _result = result);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = ApiException.from(e).message);
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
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
    final operation = widget.operation;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.8),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(Icons.auto_awesome, color: theme.colorScheme.primary, size: 20),
                  const SizedBox(width: 8),
                  Text(operation.label, style: theme.textTheme.titleMedium),
                ],
              ),
              const SizedBox(height: 16),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 48),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_error != null)
                _ErrorBox(message: _error!, onRetry: _run)
              else ...[
                Flexible(
                  child: Container(
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: MarkdownWidget(
                      data: _result!.content,
                      shrinkWrap: true,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.end,
                  children: [
                    TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
                    TextButton.icon(onPressed: _run, icon: const Icon(Icons.refresh), label: const Text('Regenerate')),
                    TextButton.icon(onPressed: _copy, icon: const Icon(Icons.copy), label: const Text('Copy')),
                    if (operation.canReplace)
                      OutlinedButton(
                        onPressed: () => Navigator.of(context).pop(AiDecision(AiApply.replace, _result!.content)),
                        child: const Text('Replace'),
                      ),
                    FilledButton(
                      onPressed: () => Navigator.of(context).pop(AiDecision(AiApply.insert, _result!.content)),
                      child: const Text('Insert'),
                    ),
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
  const _ErrorBox({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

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
          child: FilledButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh), label: const Text('Try again')),
        ),
      ],
    );
  }
}
