import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../auth/presentation/mascot/fox_mascot.dart';
import '../domain/cv_tailoring.dart';
import 'cv_edit_card.dart';

/// Step 2: Vori with the match score and the keywords still missing, the ATS check when the CV's form needs
/// work, then one card per suggested change.
class CvReviewView extends StatelessWidget {
  const CvReviewView({super.key, required this.review, required this.onChanged, required this.onBuild});

  final CvReview review;
  final ValueChanged<CvReview> onChanged;
  final VoidCallback onBuild;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final tailoring = review.tailoring;
    final accepted = review.accepted.length;
    final total = tailoring.edits.length;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.xs, AppSpacing.screen, AppSpacing.lg),
            children: [
              _ScoreCard(review: review),
              if (tailoring.atsWarnings.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.sm),
                AtsWarningsCard(warnings: tailoring.atsWarnings),
              ],
              const SizedBox(height: AppSpacing.lg),
              if (total == 0)
                Text(
                  'Your CV already speaks the posting\'s language. Vori found nothing to change without inventing.',
                  style: theme.textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
                )
              else ...[
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '$total suggested ${total == 1 ? 'change' : 'changes'} · $accepted accepted',
                        style: theme.textTheme.titleSmall,
                      ),
                    ),
                    if (accepted < total)
                      TextButton(onPressed: () => onChanged(review.acceptAll()), child: const Text('Accept all')),
                  ],
                ),
                Text(
                  'Nothing changes unless you accept it. Edit a suggestion to put it in your own words.',
                  style: theme.textTheme.bodySmall?.copyWith(color: colors.textSecondary),
                ),
                const SizedBox(height: AppSpacing.sm),
                for (final edit in tailoring.edits) ...[
                  CvEditCard(
                    key: ValueKey(edit.id),
                    edit: edit,
                    decision: review.decisionOf(edit),
                    text: review.textOf(edit),
                    ownWords: review.ownText.containsKey(edit.id),
                    onDecide: (decision) => onChanged(review.decide(edit, decision)),
                    onRewrite: (text) => onChanged(review.rewrite(edit, text)),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
              ],
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.xs, AppSpacing.screen, AppSpacing.sm),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onBuild,
                icon: const Icon(Icons.description_outlined),
                label: Text(
                  accepted == 0 ? 'Build my CV' : 'Build my CV · $accepted ${accepted == 1 ? 'change' : 'changes'}',
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Vori, the role, the score before and now, and the keywords the CV still does not mention.
class _ScoreCard extends StatelessWidget {
  const _ScoreCard({required this.review});

  final CvReview review;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final tailoring = review.tailoring;
    final before = tailoring.matchScoreBefore;
    final now = review.currentScore;
    final missing = review.missingNow;
    // before anything is accepted there is one score; the arrow appears once the score moves
    final moved = review.accepted.isNotEmpty;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(color: colors.primaryLight, borderRadius: AppRadius.largeCard),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ExcludeSemantics(
                child: FoxMascot(pose: FoxPose(mood: now > before ? 1.0 : 0.0), size: 64),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tailoring.role.isEmpty ? 'The job posting' : tailoring.role,
                      style: theme.textTheme.titleMedium?.copyWith(color: colors.onPrimaryLight),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Semantics(
                      label: moved
                          ? 'Keyword match $before percent before, $now percent now'
                          : 'Keyword match $now percent',
                      excludeSemantics: true,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          if (moved) ...[
                            Text('$before%', style: theme.textTheme.titleLarge?.copyWith(color: colors.textSecondary)),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                              child: Icon(Icons.arrow_forward_rounded, size: 20, color: colors.onPrimaryLight),
                            ),
                          ],
                          TweenAnimationBuilder<int>(
                            tween: IntTween(end: now),
                            duration: const Duration(milliseconds: 400),
                            builder: (context, value, _) => Text(
                              '$value%',
                              style: theme.textTheme.headlineMedium?.copyWith(
                                color: colors.primaryText,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      now < tailoring.matchScoreAfter
                          ? 'Keyword match · up to ${tailoring.matchScoreAfter}% with every change'
                          : 'Keyword match with the posting',
                      style: theme.textTheme.bodySmall?.copyWith(color: colors.onPrimaryLight),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (missing.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Still missing from your CV',
              style: theme.textTheme.labelMedium?.copyWith(color: colors.onPrimaryLight, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: AppSpacing.xxs),
            Wrap(
              spacing: AppSpacing.xxs,
              runSpacing: AppSpacing.xxs,
              children: [
                for (final keyword in missing)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs, vertical: 2),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      border: Border.all(color: colors.border),
                    ),
                    child: Text(keyword, style: theme.textTheme.labelSmall?.copyWith(color: colors.textPrimary)),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              'Vori never adds a skill you do not have. If one of these is true, add it yourself.',
              style: theme.textTheme.bodySmall?.copyWith(color: colors.onPrimaryLight),
            ),
          ],
        ],
      ),
    );
  }
}

/// The ATS check: what in the CV's form goes against today's practice (skill bars, a photo, cliches…),
/// which the user fixes by hand. Shown only when there is something to say.
class AtsWarningsCard extends StatelessWidget {
  const AtsWarningsCard({super.key, required this.warnings});

  final List<String> warnings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadius.card,
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.fact_check_outlined, size: 20, color: colors.warning),
              const SizedBox(width: AppSpacing.xs),
              Expanded(child: Text('ATS check', style: theme.textTheme.titleSmall)),
            ],
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            'Fix these yourself: they are about how the CV is built, not its words.',
            style: theme.textTheme.bodySmall?.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.xs),
          for (final warning in warnings)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xxs),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(Icons.warning_amber_rounded, size: 16, color: colors.warning),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(child: Text(warning, style: theme.textTheme.bodyMedium)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
