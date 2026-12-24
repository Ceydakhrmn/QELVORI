import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../auth/presentation/mascot/fox_mascot.dart';

/// The Idea Arena opened without two different notes, e.g. from a web address typed by hand: says what is
/// missing and leads back, instead of an empty screen.
class ArenaMissingNotesScreen extends StatelessWidget {
  const ArenaMissingNotesScreen({super.key});

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      // the arena starts from My Knowledge, where the two notes are picked
      context.go('/knowledge');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    return Scaffold(
      appBar: AppBar(title: const Text('Idea Arena')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.screen),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const FoxMascot(pose: FoxPose(lookY: 0.2), size: 120),
              const SizedBox(height: AppSpacing.lg),
              Text('Pick two notes to compare', textAlign: TextAlign.center, style: theme.textTheme.titleLarge),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Open the Idea Arena from My Knowledge and choose two different notes for Vori to referee.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
              ),
              const SizedBox(height: AppSpacing.lg),
              FilledButton.icon(
                onPressed: () => _back(context),
                icon: const Icon(Icons.arrow_back_rounded),
                label: const Text('Go back'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The arena needs two different note ids, `?a=<id>&b=<id>`.
bool hasArenaPair(String? a, String? b) => a != null && b != null && a.isNotEmpty && b.isNotEmpty && a != b;
