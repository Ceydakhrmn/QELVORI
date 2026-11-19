import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import 'mascot/fox_mascot.dart';

/// Shared layout of the login and register screens: the fox on top, the form in a card below it.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    this.title,
    this.subtitle,
    required this.pose,
    required this.child,
    this.shakeKey = 0,
  });

  /// Optional: the sign-in screen has no title.
  final String? title;

  /// Optional: the sign-in screen goes straight to its fields.
  final String? subtitle;
  final FoxPose pose;
  final int shakeKey;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    return Scaffold(
      backgroundColor: colors.primaryLight,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen, vertical: AppSpacing.lg),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'QELVORI',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: colors.primaryText,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 3,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  // the card sits over the fox's chest; its paws hold on to the card's top edge
                  FoxMascot(
                    pose: pose,
                    shakeKey: shakeKey,
                    size: 220,
                    card: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                        boxShadow: theme.brightness == Brightness.light ? AppShadows.soft : null,
                      ),
                      // a Material, so the checkbox and buttons can show their touch ripples
                      child: Material(
                        color: colors.surface,
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.lg,
                            AppSpacing.xxl, // room for the paws resting on the card
                            AppSpacing.lg,
                            AppSpacing.md,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (title != null) ...[
                                Text(title!, style: theme.textTheme.headlineSmall),
                                const SizedBox(height: AppSpacing.xxs),
                              ],
                              if (subtitle != null) ...[
                                Text(
                                  subtitle!,
                                  style: theme.textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
                                ),
                                const SizedBox(height: AppSpacing.lg),
                              ],
                              child,
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Moves the fox with the form: following the email or name being typed, hiding its eyes for the
/// password and peeking when the password is shown.
class FoxFormTracker extends ChangeNotifier {
  FoxFormTracker({required this.watched, required this.secret}) {
    // counted first, so the pose sent out right after an edit already includes it
    for (final (controller, _) in watched) {
      _lastText[controller] = controller.text;
      controller.addListener(_countEdits);
    }
    for (final field in [...watched, ...secret]) {
      field.$2.addListener(notifyListeners);
      field.$1.addListener(notifyListeners);
    }
  }

  /// Fields the fox reads along: (controller, focus).
  final List<(TextEditingController, FocusNode)> watched;

  /// Password fields, during which it covers its eyes.
  final List<(TextEditingController, FocusNode)> secret;

  bool _showingPassword = false;
  double _mood = 0;
  int _keystrokes = 0;
  final _lastText = <TextEditingController, String>{};

  /// Counts real edits only; moving the cursor or selecting text does not count.
  void _countEdits() {
    for (final (controller, _) in watched) {
      if (controller.text != _lastText[controller]) {
        _lastText[controller] = controller.text;
        _keystrokes++;
      }
    }
  }

  set showingPassword(bool value) {
    _showingPassword = value;
    notifyListeners();
  }

  /// -1 after a failed attempt, 1 after a successful one, 0 otherwise.
  set mood(double value) {
    _mood = value;
    notifyListeners();
  }

  FoxPose get pose {
    for (final (controller, focus) in secret) {
      if (focus.hasFocus) {
        if (!_showingPassword) {
          return FoxPose(cover: 1, mood: _mood.clamp(-1, 0));
        }
        // the open eye reads the shown password along the line
        return FoxPose(lookX: _lookAlong(controller.text), lookY: 0.9, cover: 1, peek: 1, mood: _mood.clamp(-1, 0));
      }
    }
    for (final (controller, focus) in watched) {
      if (focus.hasFocus) {
        return FoxPose(
          lookX: _lookAlong(controller.text),
          lookY: 0.9,
          mood: _mood,
          typing: true,
          keystrokes: _keystrokes,
        );
      }
    }
    return FoxPose(mood: _mood);
  }

  /// From the left (-1) to the right (1) as the text grows, so the eyes follow the end of the line.
  static double _lookAlong(String text) => (text.length / 28).clamp(0.0, 1.0) * 2 - 1;

  @override
  void dispose() {
    for (final (controller, _) in watched) {
      controller.removeListener(_countEdits);
    }
    for (final field in [...watched, ...secret]) {
      field.$2.removeListener(notifyListeners);
      field.$1.removeListener(notifyListeners);
    }
    super.dispose();
  }
}

class Validators {
  const Validators._();

  static String? email(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return 'Enter your email';
    }
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(text)) {
      return 'Enter a valid email';
    }
    return null;
  }

  static String? newPassword(String? value) {
    final length = value?.length ?? 0;
    if (length < 8) {
      return 'At least 8 characters';
    }
    if (length > 72) {
      return 'At most 72 characters';
    }
    return null;
  }

  static String? required(String? value, String message) => (value == null || value.trim().isEmpty) ? message : null;

  static String? Function(String?) sameAs(TextEditingController other) =>
      (value) => value == other.text ? null : "Passwords don't match";
}

class ErrorBanner extends StatelessWidget {
  const ErrorBanner(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: colors.errorContainer, borderRadius: BorderRadius.circular(AppRadius.sm)),
      child: Text(message, style: TextStyle(color: colors.onErrorContainer)),
    );
  }
}
