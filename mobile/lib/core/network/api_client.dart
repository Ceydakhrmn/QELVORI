import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_config.dart';
import '../storage/token_storage.dart';
import 'auth_interceptor.dart';

final tokenStorageProvider = Provider<TokenStorage>((ref) => SecureTokenStorage());

/// Called when the session can no longer be refreshed. The auth feature replaces
/// this to send the user back to the login screen.
final sessionExpiredCallbackProvider = Provider<void Function()>((ref) => () {});

BaseOptions _options(String baseUrl) => BaseOptions(
  baseUrl: baseUrl,
  connectTimeout: const Duration(seconds: 10),
  // AI requests can take a while
  receiveTimeout: const Duration(seconds: 60),
  contentType: Headers.jsonContentType,
);

final dioProvider = Provider<Dio>((ref) {
  final baseUrl = AppConfig.apiBaseUrl;
  final dio = Dio(_options(baseUrl));
  dio.interceptors.add(
    AuthInterceptor(
      dio: dio,
      refreshDio: Dio(_options(baseUrl)),
      tokenStorage: ref.watch(tokenStorageProvider),
      onSessionExpired: () => ref.read(sessionExpiredCallbackProvider)(),
    ),
  );
  return dio;
});
