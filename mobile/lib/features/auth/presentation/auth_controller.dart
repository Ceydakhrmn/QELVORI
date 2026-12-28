import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../guest/data/guest_api.dart';
import '../../guest/data/guest_import.dart';
import '../../guest/data/guest_store.dart';
import '../../onboarding/onboarding_controller.dart';
import '../data/auth_repository.dart';
import '../data/remember_me.dart';
import '../domain/app_user.dart';

/// The signed-in user or guest; `null` means signed out.
class AuthController extends AsyncNotifier<AppUser?> {
  @override
  Future<AppUser?> build() async {
    final repository = ref.read(authRepositoryProvider);
    // without "Remember me" the session ends when the app is closed
    if (!await RememberMe.read()) {
      await repository.forgetSession();
    } else if (await repository.currentUser() case final user?) {
      return user;
    }
    return _rememberedGuest();
  }

  /// A guest goes straight back into the app. Once the trial has ended, the first start shows the sign-in
  /// screen instead (where "View my notes" still lets them in, read only); later starts open the app again.
  Future<AppUser?> _rememberedGuest() async {
    final store = ref.read(guestStoreProvider);
    if (!await store.isActive()) {
      return null;
    }
    final status = GuestStatus(startedAt: await store.startedAt(), now: DateTime.now());
    if (status.expired && !await store.endShown()) {
      await store.markEndShown();
      return null;
    }
    return const AppUser.guest();
  }

  /// Signs in and moves anything made as a guest on this device into the account. Returns how many
  /// guest notes were moved.
  Future<int> login(String email, String password, {bool remember = true}) async {
    final user = await ref.read(authRepositoryProvider).login(email, password);
    await RememberMe.write(remember);
    // someone who has signed in does not need the introduction after signing out
    await ref.read(onboardingProvider.notifier).complete();
    final moved = await _importGuestNotes();
    state = AsyncData(user);
    return moved;
  }

  /// Creates the account and moves the guest's notes into it. Returns how many were moved.
  Future<int> register(String name, String email, String password) async {
    final user = await ref.read(authRepositoryProvider).register(name, email, password);
    await RememberMe.write(true);
    await ref.read(onboardingProvider.notifier).complete();
    final moved = await _importGuestNotes();
    state = AsyncData(user);
    return moved;
  }

  /// Enters the app as a guest. The first time on this device it starts the 7-day trial on the server;
  /// after that the same trial (and its start date) is used again. After the trial the guest still gets
  /// in, but read only (see [guestReadOnlyProvider]).
  Future<void> continueAsGuest() async {
    final store = ref.read(guestStoreProvider);
    final status = GuestStatus(startedAt: await store.startedAt(), now: DateTime.now());
    if (!status.expired && await store.token() == null) {
      final guest = await ref.read(guestApiProvider).start();
      await store.saveStart(guest.createdAt, guest.token);
    }
    await store.setActive(true);
    await ref.read(onboardingProvider.notifier).complete();
    ref.invalidate(guestStatusProvider);
    state = const AsyncData(AppUser.guest());
  }

  Future<int> _importGuestNotes() async {
    try {
      return await ref.read(guestImportProvider).run();
    } catch (_) {
      // the notes stay on the device and are moved at the next sign-in
      return 0;
    }
  }

  /// Resets a forgotten password with the emailed code and signs in.
  Future<void> resetPassword(String email, String code, String newPassword) async {
    final user = await ref.read(authRepositoryProvider).resetPassword(email, code, newPassword);
    await RememberMe.write(true);
    await ref.read(onboardingProvider.notifier).complete();
    await _importGuestNotes();
    state = AsyncData(user);
  }

  Future<void> logout() async {
    // a guest has nothing to sign out of on the server; the notes stay on the device
    if (state.value?.isGuest == true) {
      await ref.read(guestStoreProvider).setActive(false);
    } else {
      await ref.read(authRepositoryProvider).logout();
    }
    state = const AsyncData(null);
  }

  /// The refresh token was rejected: the user has to sign in again.
  void sessionExpired() => state = const AsyncData(null);
}

final authControllerProvider = AsyncNotifierProvider<AuthController, AppUser?>(
  AuthController.new,
  // When the saved session cannot be checked (no connection, server down or too slow), the splash screen
  // says so and offers "Try again". Retrying on its own would keep the state loading, so the app would
  // wait on the splash screen forever with nothing to tap.
  retry: (_, _) => null,
);
