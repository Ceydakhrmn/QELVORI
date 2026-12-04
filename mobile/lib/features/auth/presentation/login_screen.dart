import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../shared/widgets/password_field.dart';
import 'auth_controller.dart';
import 'auth_form.dart';
import '../../guest/presentation/guest_button.dart';
import '../../guest/presentation/guest_notes_moved.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();
  late final _fox = FoxFormTracker(watched: [(_email, _emailFocus)], secret: [(_password, _passwordFocus)]);
  bool _remember = true;
  bool _busy = false;
  String? _error;
  int _shakes = 0;
  Timer? _calmDown;

  @override
  void dispose() {
    _calmDown?.cancel();
    _fox.dispose();
    _email.dispose();
    _password.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  /// Vori is sad for a moment and shakes its head.
  void _disappoint() {
    _fox.mood = -1;
    _calmDown?.cancel();
    _calmDown = Timer(const Duration(milliseconds: 2500), () => _fox.mood = 0);
    setState(() => _shakes++);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      _disappoint();
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      _fox.mood = 1;
      final messenger = ScaffoldMessenger.of(context);
      final moved = await ref
          .read(authControllerProvider.notifier)
          .login(_email.text.trim(), _password.text, remember: _remember);
      showGuestNotesMoved(messenger, moved);
    } catch (e) {
      if (!mounted) {
        return;
      }
      _disappoint();
      setState(() => _error = ApiException.from(e).message);
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _fox,
      builder: (context, form) => AuthScaffold(pose: _fox.pose, shakeKey: _shakes, child: form!),
      child: Form(
        key: _formKey,
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const GuestTrialEndedNotice(),
              if (_error != null) ...[ErrorBanner(_error!), const SizedBox(height: 16)],
              TextFormField(
                controller: _email,
                focusNode: _emailFocus,
                decoration: const InputDecoration(labelText: 'Email'),
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                textInputAction: TextInputAction.next,
                validator: Validators.email,
              ),
              const SizedBox(height: 16),
              PasswordField(
                controller: _password,
                focusNode: _passwordFocus,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
                onVisibilityChanged: (shown) => _fox.showingPassword = shown,
                validator: (value) => Validators.required(value, 'Enter your password'),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _busy
                      ? null
                      : () => context.go(
                          Uri(
                            path: '/forgot-password',
                            queryParameters: _email.text.trim().isEmpty ? null : {'email': _email.text.trim()},
                          ).toString(),
                        ),
                  child: const Text('Forgot password?'),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: CheckboxListTile(
                      value: _remember,
                      onChanged: (value) => setState(() => _remember = value ?? true),
                      title: const Text('Remember me'),
                      controlAffinity: ListTileControlAffinity.leading,
                      contentPadding: EdgeInsets.zero,
                      visualDensity: VisualDensity.compact,
                      dense: true,
                    ),
                  ),
                  FilledButton(
                    onPressed: _busy ? null : _submit,
                    child: _busy
                        ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Text('Sign in'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _busy ? null : () => context.go('/register'),
                child: const Text('No account yet? Create one'),
              ),
              const SizedBox(height: 4),
              GuestButton(onError: (message) => setState(() => _error = message)),
            ],
          ),
        ),
      ),
    );
  }
}
