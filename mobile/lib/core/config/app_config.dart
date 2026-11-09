import 'package:flutter/foundation.dart';

/// Where the QELVORI backend runs.
///
/// Override with `--dart-define=API_BASE_URL=https://api.example.com`.
/// Without it, the local development server is used: the Android emulator
/// reaches the host machine as 10.0.2.2, everything else uses localhost.
class AppConfig {
  const AppConfig._();

  static const String _fromEnvironment = String.fromEnvironment('API_BASE_URL');

  static String get apiBaseUrl {
    if (_fromEnvironment.isNotEmpty) {
      return _fromEnvironment;
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8080';
    }
    return 'http://localhost:8080';
  }
}
