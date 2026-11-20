import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/guest_store.dart';
import '../domain/guest_limits.dart';

/// "Continue as guest" on the sign-in screen: "7 days free" before the first visit, the days left
/// after that, and locked once the trial is over.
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
      GuestStatus(expired: true) => 'Guest period ended — sign in or sign up',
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
          onPressed: expired || _busy || status == null ? null : _continue,
          icon: _busy
              ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : Icon(expired ? Icons.lock_outline : Icons.person_outline),
          label: Text(label, textAlign: TextAlign.center),
        ),
        if (expired) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Your ${GuestLimits.days}-day guest period has ended. Sign in or create a free account to keep '
            'your notes; they move into your account automatically.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(color: colors.textSecondary),
          ),
        ],
      ],
    );
  }
}
