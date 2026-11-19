import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/password_field.dart';
import '../data/auth_repository.dart';
import 'auth_controller.dart';
import 'auth_form.dart';

enum _Step { email, code, password }

/// "Forgot password" in three steps: the email, the 6-digit code sent to it, then a new password.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key, this.initialEmail});

  /// What was typed on the sign-in screen, so it does not have to be typed again.
  final String? initialEmail;

  @override
  ConsumerState<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  static const _resendAfter = 60;

  final _formKey = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.initialEmail);
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _emailFocus = FocusNode();
  final _codeFocus = FocusNode();
  final _passwordFocus = FocusNode();
  final _confirmFocus = FocusNode();
  late final _fox = FoxFormTracker(
    watched: [(_email, _emailFocus), (_code, _codeFocus)],
    secret: [(_password, _passwordFocus), (_confirm, _confirmFocus)],
  );

  _Step _step = _Step.email;
  bool _busy = false;
  String? _error;
  int _shakes = 0;
  int _resendIn = 0;
  Timer? _resendTimer;
  Timer? _calmDown;

  @override
  void dispose() {
    _resendTimer?.cancel();
    _calmDown?.cancel();
    _fox.dispose();
    for (final controller in [_email, _code, _password, _confirm]) {
      controller.dispose();
    }
    for (final focus in [_emailFocus, _codeFocus, _passwordFocus, _confirmFocus]) {
      focus.dispose();
    }
    super.dispose();
  }

  String get _emailText => _email.text.trim();

  void _disappoint() {
    _fox.mood = -1;
    _calmDown?.cancel();
    _calmDown = Timer(const Duration(milliseconds: 2500), () => _fox.mood = 0);
    setState(() => _shakes++);
  }

  void _startResendTimer() {
    _resendTimer?.cancel();
    setState(() => _resendIn = _resendAfter);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() => _resendIn--);
      if (_resendIn <= 0) {
        timer.cancel();
      }
    });
  }

  /// Runs [action] with the spinner and the error banner; returns whether it worked.
  Future<bool> _run(Future<void> Function() action) async {
    if (!_formKey.currentState!.validate()) {
      _disappoint();
      return false;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
      return true;
    } catch (e) {
      if (mounted) {
        _disappoint();
        setState(() => _error = ApiException.from(e).message);
      }
      return false;
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _sendCode() async {
    final sent = await _run(() => ref.read(authRepositoryProvider).forgotPassword(_emailText));
    if (sent && mounted) {
      _code.clear();
      setState(() => _step = _Step.code);
      _startResendTimer();
      _codeFocus.requestFocus();
    }
  }

  Future<void> _resend() async {
    setState(() => _error = null);
    try {
      await ref.read(authRepositoryProvider).forgotPassword(_emailText);
      if (!mounted) {
        return;
      }
      _startResendTimer();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('A new code is on its way.')));
    } catch (e) {
      if (mounted) {
        setState(() => _error = ApiException.from(e).message);
      }
    }
  }

  Future<void> _verifyCode() async {
    final ok = await _run(() => ref.read(authRepositoryProvider).verifyResetCode(_emailText, _code.text));
    if (ok && mounted) {
      setState(() => _step = _Step.password);
      _fox.mood = 1;
      _passwordFocus.requestFocus();
    }
  }

  Future<void> _resetPassword() async {
    final ok = await _run(
      () => ref.read(authControllerProvider.notifier).resetPassword(_emailText, _code.text, _password.text),
    );
    if (ok && mounted) {
      // signed in: the router moves on to Home
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Password reset. Welcome back!')));
    }
  }

  void _back() {
    setState(() {
      _error = null;
      _step = switch (_step) {
        _Step.password => _Step.code,
        _ => _Step.email,
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    final (title, subtitle) = switch (_step) {
      _Step.email => ('Forgot your password?', 'Enter your email and we will send you a 6-digit code.'),
      _Step.code => ('Check your email', 'Enter the 6-digit code we sent to $_emailText. It works for 10 minutes.'),
      _Step.password => ('Choose a new password', 'Other devices will be signed out.'),
    };
    return ListenableBuilder(
      listenable: _fox,
      builder: (context, form) =>
          AuthScaffold(title: title, subtitle: subtitle, pose: _fox.pose, shakeKey: _shakes, child: form!),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_error != null) ...[ErrorBanner(_error!), const SizedBox(height: AppSpacing.md)],
            ...switch (_step) {
              _Step.email => _emailStep(),
              _Step.code => _codeStep(),
              _Step.password => _passwordStep(),
            },
          ],
        ),
      ),
    );
  }

  Widget _primary(String label, VoidCallback onPressed) => FilledButton(
    onPressed: _busy ? null : onPressed,
    child: _busy
        ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
        : Text(label),
  );

  List<Widget> _emailStep() => [
    TextFormField(
      controller: _email,
      focusNode: _emailFocus,
      decoration: const InputDecoration(labelText: 'Email'),
      keyboardType: TextInputType.emailAddress,
      autofillHints: const [AutofillHints.email],
      textInputAction: TextInputAction.done,
      onFieldSubmitted: (_) => _sendCode(),
      validator: Validators.email,
    ),
    const SizedBox(height: AppSpacing.xl),
    _primary('Send code', _sendCode),
    const SizedBox(height: AppSpacing.xs),
    TextButton(onPressed: _busy ? null : () => context.go('/login'), child: const Text('Back to sign in')),
  ];

  List<Widget> _codeStep() => [
    TextFormField(
      key: const ValueKey('reset-code'),
      controller: _code,
      focusNode: _codeFocus,
      decoration: const InputDecoration(labelText: '6-digit code', counterText: ''),
      keyboardType: TextInputType.number,
      autofillHints: const [AutofillHints.oneTimeCode],
      inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
      maxLength: 6,
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.headlineSmall?.copyWith(letterSpacing: 10),
      textInputAction: TextInputAction.done,
      onChanged: (value) {
        // move on as soon as the whole code is typed
        if (value.length == 6 && !_busy) {
          _verifyCode();
        }
      },
      onFieldSubmitted: (_) => _verifyCode(),
      validator: (value) => (value?.length ?? 0) == 6 ? null : 'Enter the 6-digit code',
    ),
    const SizedBox(height: AppSpacing.xl),
    _primary('Verify code', _verifyCode),
    const SizedBox(height: AppSpacing.xs),
    TextButton(
      onPressed: _busy || _resendIn > 0 ? null : _resend,
      child: Text(_resendIn > 0 ? 'Resend code in ${_resendIn}s' : 'Resend code'),
    ),
    TextButton(onPressed: _busy ? null : _back, child: const Text('Change email')),
  ];

  List<Widget> _passwordStep() => [
    PasswordField(
      controller: _password,
      focusNode: _passwordFocus,
      label: 'New password',
      textInputAction: TextInputAction.next,
      onVisibilityChanged: (shown) => _fox.showingPassword = shown,
      validator: Validators.newPassword,
    ),
    const SizedBox(height: AppSpacing.md),
    PasswordField(
      controller: _confirm,
      focusNode: _confirmFocus,
      label: 'Confirm new password',
      textInputAction: TextInputAction.done,
      onSubmitted: (_) => _resetPassword(),
      onVisibilityChanged: (shown) => _fox.showingPassword = shown,
      validator: Validators.sameAs(_password),
    ),
    const SizedBox(height: AppSpacing.xl),
    _primary('Reset password', _resetPassword),
    const SizedBox(height: AppSpacing.xs),
    TextButton(onPressed: _busy ? null : _back, child: const Text('Back')),
  ];
}
