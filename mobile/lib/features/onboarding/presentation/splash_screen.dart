import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../auth/presentation/mascot/fox_mascot.dart';

/// Shown for the moment it takes to check the saved session. When the check fails (no connection, the
/// server is down or too slow), it says why and offers "Try again"; the session stays saved.
class SplashScreen extends ConsumerWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final auth = ref.watch(authControllerProvider);
    final failed = auth.hasError && !auth.isLoading && !auth.hasValue;
    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [colors.background, colors.primaryLight],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // a little worried when the server cannot be reached, eyes open
                  FoxMascot(pose: failed ? const FoxPose(mood: -0.3, lookY: 0.3) : FoxPose.idle, size: 170),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'QELVORI',
                    style: theme.textTheme.displaySmall?.copyWith(color: colors.primaryText, letterSpacing: 3),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Your knowledge, always with you.',
                    style: theme.textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  if (failed) ...[
                    Text(
                      ApiException.from(auth.error!).message,
                      key: const ValueKey('splash-error'),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyLarge?.copyWith(color: colors.textPrimary),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'You are still signed in. Vori will pick up where you left off.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(color: colors.textSecondary),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    FilledButton.icon(
                      onPressed: () => ref.invalidate(authControllerProvider),
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Try again'),
                    ),
                  ] else
                    const SizedBox.square(dimension: 24, child: CircularProgressIndicator(strokeWidth: 2)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
