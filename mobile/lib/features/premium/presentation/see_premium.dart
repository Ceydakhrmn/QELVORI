import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';

/// The Premium screen, opened from the message shown when the day's AI uses are spent.
const premiumFromDailyLimit = '/premium?from=daily_limit';

/// Whether [error] says the account used all of today's AI requests (not the per-minute limit, not a guest).
bool isDailyAiLimit(Object? error) => error != null && ApiException.from(error).isDailyAiLimit;

/// A snackbar for a failed AI request; when the day's uses are spent it offers Premium.
SnackBar aiErrorSnackBar(BuildContext context, Object error) {
  final router = GoRouter.of(context);
  return SnackBar(
    content: Text(ApiException.from(error).message),
    action: isDailyAiLimit(error)
        ? SnackBarAction(label: 'See Premium', onPressed: () => router.push(premiumFromDailyLimit))
        : null,
  );
}

/// "See Premium" under an AI error that says the day's uses are spent.
class SeePremiumButton extends StatelessWidget {
  const SeePremiumButton({super.key});

  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: () => context.push(premiumFromDailyLimit),
    icon: const Icon(Icons.workspace_premium_outlined),
    label: const Text('See Premium'),
  );
}
