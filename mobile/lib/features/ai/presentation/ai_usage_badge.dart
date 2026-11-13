import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../data/ai_repository.dart';

/// A small badge with the AI requests left today, e.g. "47 / 50 left". Hidden while unknown.
class AiUsageBadge extends ConsumerWidget {
  const AiUsageBadge({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usage = ref.watch(aiUsageProvider).value;
    if (usage == null || usage.dailyLimit <= 0) {
      return const SizedBox.shrink();
    }
    final colors = context.colors;
    final low = usage.remainingToday <= 5;
    return Tooltip(
      message: 'AI requests left today',
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: low ? colors.errorLight : colors.inverseSurface,
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.bolt_rounded, size: 14, color: low ? colors.error : colors.onInverseSurface),
              const SizedBox(width: 4),
              Text(
                '${usage.remainingToday} / ${usage.dailyLimit} left',
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: low ? colors.error : colors.onInverseSurface, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
