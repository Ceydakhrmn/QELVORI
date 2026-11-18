import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Whether this device has seen the introduction. Loads from the device's preferences.
class OnboardingController extends AsyncNotifier<bool> {
  static const _key = 'onboarding_seen';

  @override
  Future<bool> build() async {
    try {
      return (await SharedPreferences.getInstance()).getBool(_key) ?? false;
    } catch (_) {
      // without stored preferences, do not hold the user up with the introduction
      return true;
    }
  }

  Future<void> complete() async {
    state = const AsyncData(true);
    try {
      await (await SharedPreferences.getInstance()).setBool(_key, true);
    } catch (_) {
      // shown again next time, which is harmless
    }
  }
}

final onboardingProvider = AsyncNotifierProvider<OnboardingController, bool>(OnboardingController.new);
