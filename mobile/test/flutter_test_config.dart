import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';

/// Runs before every test file: device preferences live in memory, with the introduction already seen.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  SharedPreferences.setMockInitialValues({'onboarding_seen': true});
  await testMain();
}
