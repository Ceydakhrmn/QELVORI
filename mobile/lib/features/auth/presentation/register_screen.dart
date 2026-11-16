import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../shared/widgets/password_field.dart';
import 'auth_controller.dart';
import 'auth_form.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _nameFocus = FocusNode();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();
  final _confirmFocus = FocusNode();
  late final _fox = FoxFormTracker(
    watched: [(_name, _nameFocus), (_email, _emailFocus)],
    secret: [(_password, _passwordFocus), (_confirm, _confirmFocus)],
  );
  bool _busy = false;
  String? _error;
  int _shakes = 0;
  Timer? _calmDown;

  @override
  void dispose() {
    _calmDown?.cancel();
    _fox.dispose();
    for (final controller in [_name, _email, _password, _confirm]) {
      controller.dispose();
    }
    for (final focus in [_nameFocus, _emailFocus, _passwordFocus, _confirmFocus]) {
      focus.dispose();
    }
    super.dispose();
  }

  /// The fox is sad for a moment and shakes its head.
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
      await ref.read(authControllerProvider.notifier).register(_name.text.trim(), _email.text.trim(), _password.text);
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
      builder: (context, form) => AuthScaffold(
        title: 'Create your account',
        subtitle: 'Your notes, organized and amplified by AI.',
        pose: _fox.pose,
        shakeKey: _shakes,
        child: form!,
      ),
      child: Form(
        key: _formKey,
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_error != null) ...[ErrorBanner(_error!), const SizedBox(height: 16)],
              TextFormField(
                controller: _name,
                focusNode: _nameFocus,
                decoration: const InputDecoration(labelText: 'Name'),
                autofillHints: const [AutofillHints.name],
                textInputAction: TextInputAction.next,
                validator: (value) => Validators.required(value, 'Enter your name'),
              ),
              const SizedBox(height: 16),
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
                textInputAction: TextInputAction.next,
                onVisibilityChanged: (shown) => _fox.showingPassword = shown,
                validator: Validators.newPassword,
              ),
              const SizedBox(height: 16),
              PasswordField(
                controller: _confirm,
                focusNode: _confirmFocus,
                label: 'Confirm password',
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
                onVisibilityChanged: (shown) => _fox.showingPassword = shown,
                validator: Validators.sameAs(_password),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _busy ? null : _submit,
                child: _busy
                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('Create account'),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _busy ? null : () => context.go('/login'),
                child: const Text('Already have an account? Sign in'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
