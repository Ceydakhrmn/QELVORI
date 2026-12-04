import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../data/guest_providers.dart';
import '../data/guest_store.dart';

/// On the home screen of a guest, in the last [GuestTrialBanner.warnDays] days of the trial ("2 days left
/// in your trial") and for good once it has ended ("Trial ended · Your notes are safe"), with a way to
/// create the account. Nothing for everyone else.
class GuestTrialBanner extends ConsumerWidget {
  const GuestTrialBanner({super.key});

  static const warnDays = 2;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(guestStatusProvider).value;
    if (!ref.watch(isGuestProvider) || status == null || !status.started) {
      return const SizedBox.shrink();
    }
    if (!status.expired && status.daysLeft > warnDays) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    final colors = context.colors;
    final text = status.expired
        ? 'Trial ended · Your notes are safe'
        : '${status.daysLeft} ${status.daysLeft == 1 ? 'day' : 'days'} left in your trial';
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: status.expired ? colors.primary : colors.primaryLight,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.sm, AppSpacing.xxs, AppSpacing.xxs, AppSpacing.xxs),
          child: Row(
            children: [
              Icon(
                status.expired ? Icons.lock_clock_outlined : Icons.hourglass_bottom_rounded,
                size: 20,
                color: status.expired ? colors.onPrimary : colors.onPrimaryLight,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  text,
                  key: const ValueKey('guest-trial-banner'),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: status.expired ? colors.onPrimary : colors.onPrimaryLight,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              TextButton(
                style: TextButton.styleFrom(foregroundColor: status.expired ? colors.onPrimary : colors.onPrimaryLight),
                onPressed: () => context.push('/register'),
                child: const Text('Create account'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
