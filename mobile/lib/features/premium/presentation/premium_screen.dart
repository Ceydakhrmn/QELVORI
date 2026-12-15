import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../auth/presentation/mascot/fox_mascot.dart';
import '../../guest/data/guest_providers.dart';
import '../data/premium_repository.dart';

/// QELVORI Premium, not for sale yet: what it will add, and a waiting list to be told when it launches.
/// [source] is where the user came from (the profile or the daily AI limit); the server counts it.
class PremiumScreen extends ConsumerStatefulWidget {
  const PremiumScreen({super.key, this.source});

  final PremiumSource? source;

  @override
  ConsumerState<PremiumScreen> createState() => _PremiumScreenState();
}

class _PremiumScreenState extends ConsumerState<PremiumScreen> {
  bool? _interested;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (!ref.read(isGuestProvider)) {
      _load();
    }
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final interested = await ref.read(premiumRepositoryProvider).interested();
      if (mounted) {
        setState(() => _interested = interested);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = ApiException.from(e).message);
      }
    }
  }

  Future<void> _change({required bool join}) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      final repository = ref.read(premiumRepositoryProvider);
      join ? await repository.join(widget.source) : await repository.leave();
      if (mounted) {
        setState(() => _interested = join);
      }
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(ApiException.from(e).message)));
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
    final guest = ref.watch(isGuestProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('QELVORI Premium')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.xs, AppSpacing.screen, AppSpacing.xl),
        children: [
          Center(
            child: FoxMascot(pose: FoxPose(mood: _interested == true ? 1 : 0.5), size: 112),
          ),
          const SizedBox(height: AppSpacing.md),
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xxs),
              decoration: BoxDecoration(
                color: colors.primaryLight,
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
              child: Text('Coming soon', style: theme.textTheme.labelMedium?.copyWith(color: colors.onPrimaryLight)),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text('More room for your ideas', textAlign: TextAlign.center, style: theme.textTheme.headlineSmall),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Everything you use today stays free. Premium will add more on top of it.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.lg),
          const _Comparison(),
          const SizedBox(height: AppSpacing.xl),
          if (guest)
            ..._guestAction(context)
          else if (_error != null)
            ..._failed(context)
          else if (_interested == null)
            const Center(child: CircularProgressIndicator())
          else if (_interested!)
            ..._onTheList(context)
          else
            SizedBox(
              height: AppSizes.primaryButton,
              child: FilledButton.icon(
                onPressed: _busy ? null : () => _change(join: true),
                icon: const Icon(Icons.notifications_active_outlined),
                label: const Text('Notify me when it launches'),
              ),
            ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'No price yet, and nothing to pay now.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(color: colors.textSecondary),
          ),
        ],
      ),
    );
  }

  List<Widget> _guestAction(BuildContext context) => [
    Text(
      'The waiting list needs an account, so we know whom to tell.',
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: context.colors.textSecondary),
    ),
    const SizedBox(height: AppSpacing.sm),
    SizedBox(
      height: AppSizes.primaryButton,
      child: FilledButton(
        onPressed: () => context.push('/register'),
        child: const Text('Create an account to get notified'),
      ),
    ),
  ];

  List<Widget> _onTheList(BuildContext context) {
    final colors = context.colors;
    return [
      Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(color: colors.successLight, borderRadius: AppRadius.card),
        child: Row(
          children: [
            Icon(Icons.check_circle_rounded, color: colors.success),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                'You\'re on the list. Vori will let you know when Premium launches.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: colors.textPrimary),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: AppSpacing.xs),
      Center(
        child: TextButton(onPressed: _busy ? null : () => _change(join: false), child: const Text('Leave the list')),
      ),
    ];
  }

  List<Widget> _failed(BuildContext context) => [
    Text(_error!, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium),
    const SizedBox(height: AppSpacing.sm),
    Center(
      child: OutlinedButton(onPressed: _load, child: const Text('Try again')),
    ),
  ];
}

/// What stays free and what Premium will add, side by side.
class _Comparison extends StatelessWidget {
  const _Comparison();

  static const _rows = [
    ('Notes, folders, tags and search', 'Unlimited', 'Unlimited'),
    ('AI requests a day', '50', '200'),
    ('CV Tailor, Idea Arena, Opposite universe', '✓', '✓'),
    ('Export to PDF', '—', '✓'),
    ('Extra themes', '—', '✓'),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    Widget cell(String text, {TextStyle? style, TextAlign align = TextAlign.center}) =>
        Text(text, textAlign: align, style: style ?? theme.textTheme.bodyMedium);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadius.card,
        border: Border.all(color: colors.border),
      ),
      child: Table(
        columnWidths: const {0: FlexColumnWidth(2.2), 1: FlexColumnWidth(), 2: FlexColumnWidth()},
        defaultVerticalAlignment: TableCellVerticalAlignment.middle,
        children: [
          TableRow(
            children: [
              const SizedBox.shrink(),
              cell('Free', style: theme.textTheme.titleSmall?.copyWith(color: colors.textSecondary)),
              cell('Premium', style: theme.textTheme.titleSmall?.copyWith(color: colors.primaryText)),
            ],
          ),
          for (final (feature, free, premium) in _rows)
            TableRow(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                  child: cell(feature, align: TextAlign.start),
                ),
                cell(free, style: theme.textTheme.bodyMedium?.copyWith(color: colors.textSecondary)),
                cell(premium, style: theme.textTheme.titleSmall?.copyWith(color: colors.primaryText)),
              ],
            ),
        ],
      ),
    );
  }
}
