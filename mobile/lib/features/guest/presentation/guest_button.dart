import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/guest_providers.dart';
import '../data/guest_store.dart';
import '../domain/guest_limits.dart';

/// "Continue as guest" on the sign-in screen: "7 days free" before the first visit, the days left
/// after that, and "View my notes (read only)" once the trial is over.
class GuestButton extends ConsumerStatefulWidget {
  const GuestButton({super.key, required this.onError});

  /// Shows a failure, e.g. too many new guests from this network today.
  final ValueChanged<String> onError;

  @override
  ConsumerState<GuestButton> createState() => _GuestButtonState();
}

class _GuestButtonState extends ConsumerState<GuestButton> {
  bool _busy = false;

  Future<void> _continue() async {
    setState(() => _busy = true);
    try {
      await ref.read(authControllerProvider.notifier).continueAsGuest();
      if (mounted) {
        context.go('/home');
      }
    } catch (e) {
      if (mounted) {
        widget.onError(ApiException.from(e).message);
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final status = ref.watch(guestStatusProvider).value;
    final expired = status?.expired ?? false;
    final label = switch (status) {
      null => 'Continue as guest',
      GuestStatus(expired: true) => 'View my notes (read only)',
      GuestStatus(started: false) => 'Continue as guest (${GuestLimits.days} days free)',
      final s => 'Continue as guest (${s.daysLeft} ${s.daysLeft == 1 ? 'day' : 'days'} left)',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Divider(color: colors.divider)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              child: Text('or', style: theme.textTheme.bodySmall?.copyWith(color: colors.textSecondary)),
            ),
            Expanded(child: Divider(color: colors.divider)),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        OutlinedButton.icon(
          key: const ValueKey('guest-button'),
          onPressed: _busy || status == null ? null : _continue,
          icon: _busy
              ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : Icon(expired ? Icons.visibility_outlined : Icons.person_outline),
          label: Text(label, textAlign: TextAlign.center),
        ),
      ],
    );
  }
}

/// At the top of the sign-in screen once the guest trial is over: the notes are waiting, and signing
/// up or in brings them along.
class GuestTrialEndedNotice extends ConsumerWidget {
  const GuestTrialEndedNotice({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(guestStatusProvider).value;
    if (status == null || !status.expired) {
      return const SizedBox.shrink();
    }
    final notes = ref.watch(guestNoteCountProvider).value ?? 0;
    final theme = Theme.of(context);
    final colors = context.colors;
    final waiting = notes == 0
        ? 'Your ${GuestLimits.days}-day trial has ended.'
        : 'Your $notes ${notes == 1 ? 'note is' : 'notes are'} waiting.';
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: DecoratedBox(
        decoration: BoxDecoration(color: colors.primaryLight, borderRadius: BorderRadius.circular(AppRadius.md)),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Row(
            children: [
              Icon(Icons.inventory_2_outlined, color: colors.onPrimaryLight),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  '$waiting Create a free account to keep writing; your notes move into it automatically.',
                  key: const ValueKey('guest-trial-ended'),
                  style: theme.textTheme.bodySmall?.copyWith(color: colors.onPrimaryLight),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// How many notes a guest has on this device, outside the trash.
final guestNoteCountProvider = FutureProvider.autoDispose<int>(
  (ref) => ref.watch(localNotesRepositoryProvider).stored(),
);
