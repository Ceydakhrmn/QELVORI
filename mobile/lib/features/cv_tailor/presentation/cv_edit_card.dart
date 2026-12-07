import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../domain/cv_tailoring.dart';

/// One suggested change: the CV's text in red and struck through, the new text in green, the reason,
/// and Reject / Edit / Accept. Edit opens a field to write the line in the user's own words.
class CvEditCard extends StatefulWidget {
  const CvEditCard({
    super.key,
    required this.edit,
    required this.decision,
    required this.text,
    required this.ownWords,
    required this.onDecide,
    required this.onRewrite,
  });

  final CvEdit edit;
  final EditDecision decision;

  /// The text that goes in when accepted: the suggestion or the user's own.
  final String text;
  final bool ownWords;
  final ValueChanged<EditDecision> onDecide;
  final ValueChanged<String> onRewrite;

  @override
  State<CvEditCard> createState() => _CvEditCardState();
}

class _CvEditCardState extends State<CvEditCard> {
  TextEditingController? _editing;

  @override
  void dispose() {
    _editing?.dispose();
    super.dispose();
  }

  void _startEditing() => setState(() => _editing = TextEditingController(text: widget.text));

  void _stopEditing({required bool save}) {
    final text = _editing!.text.trim();
    if (save && text.isNotEmpty) {
      widget.onRewrite(text);
    }
    setState(() {
      _editing!.dispose();
      _editing = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final theme = Theme.of(context);
    final decision = widget.decision;
    final border = switch (decision) {
      EditDecision.accepted => colors.success,
      EditDecision.rejected => colors.border,
      EditDecision.pending => colors.border,
    };
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: decision == EditDecision.rejected ? 0.6 : 1,
      child: Container(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: AppRadius.card,
          border: Border.all(color: border, width: decision == EditDecision.accepted ? 1.5 : 1),
        ),
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                _Pill(text: widget.edit.section, background: colors.primaryLight, foreground: colors.onPrimaryLight),
                const Spacer(),
                if (decision != EditDecision.pending)
                  _Pill(
                    text: decision == EditDecision.accepted
                        ? (widget.ownWords ? 'Your words' : 'Accepted')
                        : 'Rejected',
                    background: decision == EditDecision.accepted ? colors.successLight : colors.surfaceMuted,
                    foreground: decision == EditDecision.accepted ? colors.success : colors.textSecondary,
                    icon: decision == EditDecision.accepted ? Icons.check_rounded : Icons.close_rounded,
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            _Change(
              label: 'Now',
              text: widget.edit.originalText,
              background: colors.errorLight,
              foreground: colors.error,
              struck: true,
            ),
            const SizedBox(height: AppSpacing.xs),
            if (_editing == null)
              _Change(
                label: widget.ownWords ? 'Your words' : 'Suggested',
                text: widget.text,
                background: colors.successLight,
                foreground: colors.success,
              )
            else
              TextField(
                controller: _editing,
                autofocus: true,
                minLines: 2,
                maxLines: 8,
                decoration: const InputDecoration(labelText: 'Your words'),
              ),
            if (widget.edit.reason.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.lightbulb_outline_rounded, size: 16, color: colors.textSecondary),
                  const SizedBox(width: AppSpacing.xxs),
                  Expanded(
                    child: Text(
                      widget.edit.reason,
                      style: theme.textTheme.bodySmall?.copyWith(color: colors.textSecondary),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            if (_editing != null)
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(onPressed: () => _stopEditing(save: false), child: const Text('Cancel')),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    flex: 2,
                    child: FilledButton(
                      onPressed: () => _stopEditing(save: true),
                      child: const FittedBox(fit: BoxFit.scaleDown, child: Text('Use my words')),
                    ),
                  ),
                ],
              )
            else
              Row(
                children: [
                  Expanded(
                    child: _ChoiceButton(
                      label: 'Reject',
                      icon: Icons.close_rounded,
                      selected: decision == EditDecision.rejected,
                      onPressed: () => widget.onDecide(
                        decision == EditDecision.rejected ? EditDecision.pending : EditDecision.rejected,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: _ChoiceButton(label: 'Edit', icon: Icons.edit_outlined, onPressed: _startEditing),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: _ChoiceButton(
                      label: 'Accept',
                      icon: Icons.check_rounded,
                      selected: decision == EditDecision.accepted,
                      primary: true,
                      onPressed: () => widget.onDecide(
                        decision == EditDecision.accepted ? EditDecision.pending : EditDecision.accepted,
                      ),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

/// "Now" or "Suggested": the label above, the text on its tinted box.
class _Change extends StatelessWidget {
  const _Change({
    required this.label,
    required this.text,
    required this.background,
    required this.foreground,
    this.struck = false,
  });

  final String label;
  final String text;
  final Color background;
  final Color foreground;
  final bool struck;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      label: '$label: $text',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(AppSpacing.sm, AppSpacing.xs, AppSpacing.sm, AppSpacing.xs),
        decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(AppRadius.sm)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(color: foreground, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 2),
            Text(
              text,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: foreground,
                decoration: struck ? TextDecoration.lineThrough : null,
                decorationColor: foreground,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.text, required this.background, required this.foreground, this.icon});

  final String text;
  final Color background;
  final Color foreground;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs, vertical: 2),
    decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(AppRadius.pill)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[Icon(icon, size: 14, color: foreground), const SizedBox(width: 2)],
        Text(
          text,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(color: foreground, fontWeight: FontWeight.w700),
        ),
      ],
    ),
  );
}

/// Reject, Edit and Accept: outlined; the chosen one is filled (Accept with the accent).
class _ChoiceButton extends StatelessWidget {
  const _ChoiceButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.selected = false,
    this.primary = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final bool selected;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final child = FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [Icon(icon, size: 18), const SizedBox(width: 4), Text(label)],
      ),
    );
    final padding = const EdgeInsets.symmetric(horizontal: AppSpacing.xs);
    if (selected) {
      return FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          padding: padding,
          backgroundColor: primary ? colors.primary : colors.surfaceMuted,
          foregroundColor: primary ? colors.onPrimary : colors.textPrimary,
        ),
        child: child,
      );
    }
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(padding: padding),
      child: child,
    );
  }
}
