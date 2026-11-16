import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';

/// Runs before every test file: device preferences start empty and live in memory.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  SharedPreferences.setMockInitialValues({});
  await testMain();
}
