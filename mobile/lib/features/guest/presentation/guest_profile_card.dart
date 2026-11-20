import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../domain/guest_limits.dart';
import 'guest_quota.dart';
import 'upgrade_prompt.dart';

/// On the profile of a guest: what is left of the trial, with the ways to keep the notes.
class GuestProfileCard extends ConsumerWidget {
  const GuestProfileCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final quota = ref.watch(guestQuotaProvider).value;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.hourglass_bottom_rounded, color: colors.primaryText),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    quota?.summary ?? 'Guest mode',
                    key: const ValueKey('guest-quota'),
                    style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            if (quota != null) ...[
              const SizedBox(height: AppSpacing.sm),
              _Meter(label: 'Notes', used: quota.notes, limit: GuestLimits.notes),
              const SizedBox(height: AppSpacing.xs),
              _Meter(label: 'AI today', used: quota.aiUsedToday, limit: GuestLimits.aiPerDay),
            ],
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Your notes are only on this device. Create a free account to keep them safe; they move into it '
              'automatically.',
              style: theme.textTheme.bodySmall?.copyWith(color: colors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.md),
            FilledButton(onPressed: () => context.push('/register'), child: const Text('Create a free account')),
            const SizedBox(height: AppSpacing.xs),
            OutlinedButton(onPressed: () => context.push('/login'), child: const Text('Sign in')),
          ],
        ),
      ),
    );
  }
}

class _Meter extends StatelessWidget {
  const _Meter({required this.label, required this.used, required this.limit});

  final String label;
  final int used;
  final int limit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    return Row(
      children: [
        SizedBox(width: 72, child: Text(label, style: theme.textTheme.bodySmall)),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: LinearProgressIndicator(
              value: (used / limit).clamp(0.0, 1.0),
              minHeight: 6,
              backgroundColor: colors.primaryLight,
              color: used >= limit ? colors.error : colors.primary,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Text('$used/$limit', style: theme.textTheme.bodySmall),
      ],
    );
  }
}

/// "Cloud backup" for a guest: locked, it opens the upgrade prompt.
class CloudBackupTile extends ConsumerWidget {
  const CloudBackupTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Card(
    child: ListTile(
      leading: const Icon(Icons.cloud_sync_outlined),
      title: const Text('Cloud sync & backup'),
      subtitle: const Text('Needs a free account'),
      trailing: const Icon(Icons.lock_outline),
      onTap: () => ref.read(upgradePromptProvider.notifier).show(GuestFeature.cloudBackup),
    ),
  );
}
