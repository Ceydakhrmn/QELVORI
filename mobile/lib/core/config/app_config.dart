import 'package:flutter/foundation.dart';

/// Where the QELVORI backend runs.
///
/// Override with `--dart-define=API_BASE_URL=https://api.example.com`.
/// A web build made with `--dart-define=SAME_ORIGIN_API=true` calls the server it was loaded from;
/// that is how the published version works, where one server hosts both the page and the API.
/// Without either, the local development server is used: the Android emulator
/// reaches the host machine as 10.0.2.2, everything else uses localhost.
class AppConfig {
  const AppConfig._();

  static const String _fromEnvironment = String.fromEnvironment('API_BASE_URL');
  static const bool _sameOrigin = bool.fromEnvironment('SAME_ORIGIN_API');

  static String get apiBaseUrl {
    if (_fromEnvironment.isNotEmpty) {
      return _fromEnvironment;
    }
    if (kIsWeb && _sameOrigin) {
      return Uri.base.origin;
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8080';
    }
    return 'http://localhost:8080';
  }
}
