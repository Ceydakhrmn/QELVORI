import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../onboarding/onboarding_controller.dart';
import '../data/auth_repository.dart';
import '../data/remember_me.dart';
import '../domain/app_user.dart';

/// The signed-in user; `null` means signed out.
class AuthController extends AsyncNotifier<AppUser?> {
  @override
  Future<AppUser?> build() async {
    final repository = ref.read(authRepositoryProvider);
    // without "Remember me" the session ends when the app is closed
    if (!await RememberMe.read()) {
      await repository.forgetSession();
      return null;
    }
    return repository.currentUser();
  }

  Future<void> login(String email, String password, {bool remember = true}) async {
    final user = await ref.read(authRepositoryProvider).login(email, password);
    await RememberMe.write(remember);
    // someone who has signed in does not need the introduction after signing out
    await ref.read(onboardingProvider.notifier).complete();
    state = AsyncData(user);
  }

  Future<void> register(String name, String email, String password) async {
    final user = await ref.read(authRepositoryProvider).register(name, email, password);
    await RememberMe.write(true);
    await ref.read(onboardingProvider.notifier).complete();
    state = AsyncData(user);
  }

  /// Resets a forgotten password with the emailed code and signs in.
  Future<void> resetPassword(String email, String code, String newPassword) async {
    final user = await ref.read(authRepositoryProvider).resetPassword(email, code, newPassword);
    await RememberMe.write(true);
    await ref.read(onboardingProvider.notifier).complete();
    state = AsyncData(user);
  }

  Future<void> logout() async {
    await ref.read(authRepositoryProvider).logout();
    state = const AsyncData(null);
  }

  /// The refresh token was rejected: the user has to sign in again.
  void sessionExpired() => state = const AsyncData(null);
}

final authControllerProvider = AsyncNotifierProvider<AuthController, AppUser?>(AuthController.new);
