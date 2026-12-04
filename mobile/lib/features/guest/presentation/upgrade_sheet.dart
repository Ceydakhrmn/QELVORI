import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../auth/presentation/mascot/fox_mascot.dart';
import '../domain/guest_limits.dart';
import 'upgrade_prompt.dart';

/// Shown when a guest reaches a limit or a feature that needs an account: Vori, why, a reminder that
/// the notes on the device come along, and the two ways forward.
class UpgradeSheet extends StatelessWidget {
  const UpgradeSheet({super.key, required this.feature});

  final GuestFeature feature;

  static Future<void> show(BuildContext context, GuestFeature feature) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => UpgradeSheet(feature: feature),
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    void go(String route) {
      Navigator.of(context).pop();
      GoRouter.of(rootNavigatorKey.currentContext ?? context).push(route);
    }

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Center(child: FoxMascot(pose: FoxPose.idle, size: 120)),
            const SizedBox(height: AppSpacing.md),
            Text(
              feature == GuestFeature.expired ? 'Your free trial has ended' : 'This feature is for registered users',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              feature.reason,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.md),
            DecoratedBox(
              decoration: BoxDecoration(color: colors.primaryLight, borderRadius: BorderRadius.circular(AppRadius.md)),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: Row(
                  children: [
                    Icon(Icons.cloud_upload_outlined, color: colors.onPrimaryLight),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        'The notes on this device move into your account automatically when you sign up or '
                        'sign in. Nothing is lost.',
                        style: theme.textTheme.bodySmall?.copyWith(color: colors.onPrimaryLight),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton(onPressed: () => go('/register'), child: const Text('Create a free account')),
            const SizedBox(height: AppSpacing.xs),
            OutlinedButton(onPressed: () => go('/login'), child: const Text('Sign in')),
          ],
        ),
      ),
    );
  }
}

/// Opens the upgrade sheet whenever any part of the app asks for it (see [upgradePromptProvider]).
class UpgradePromptHost extends ConsumerWidget {
  const UpgradePromptHost({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(upgradePromptProvider, (previous, next) {
      final sheetContext = rootNavigatorKey.currentContext;
      if (next != null && sheetContext != null) {
        UpgradeSheet.show(sheetContext, next.feature);
      }
    });
    return child;
  }
}
