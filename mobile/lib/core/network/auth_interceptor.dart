import 'package:dio/dio.dart';

import '../storage/token_storage.dart';

/// Adds the access token to every request. When the server answers 401, the refresh
/// token is exchanged for a new pair once and the request is retried. If that fails
/// too, the stored tokens are cleared and [onSessionExpired] is called.
///
/// Requests are queued while a refresh is running, so several requests failing at
/// the same time trigger only one refresh.
class AuthInterceptor extends QueuedInterceptor {
  AuthInterceptor({
    required this.dio,
    required this.refreshDio,
    required this.tokenStorage,
    required this.onSessionExpired,
  });

  /// The client this interceptor belongs to, used to retry requests.
  final Dio dio;

  /// A separate client without this interceptor, used for the refresh call.
  final Dio refreshDio;
  final TokenStorage tokenStorage;
  final void Function() onSessionExpired;

  static const _retriedKey = 'qelvori.retried';

  static bool _isAuthCall(RequestOptions options) =>
      options.path.startsWith('/api/v1/auth/') && !options.path.startsWith('/api/v1/auth/me');

  @override
  Future<void> onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    if (!_isAuthCall(options)) {
      final tokens = await tokenStorage.read();
      if (tokens != null) {
        options.headers['Authorization'] = 'Bearer ${tokens.accessToken}';
      }
    }
    handler.next(options);
  }

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    final request = err.requestOptions;
    if (err.response?.statusCode != 401 || _isAuthCall(request) || request.extra[_retriedKey] == true) {
      return handler.next(err);
    }
    final tokens = await tokenStorage.read();
    if (tokens == null) {
      return handler.next(err);
    }

    final sentToken = (request.headers['Authorization'] as String?)?.replaceFirst('Bearer ', '');
    var accessToken = tokens.accessToken;
    // another queued request may already have refreshed the tokens
    if (sentToken == tokens.accessToken) {
      try {
        final response = await refreshDio.post<Map<String, dynamic>>(
          '/api/v1/auth/refresh',
          data: {'refreshToken': tokens.refreshToken},
        );
        final body = response.data!;
        accessToken = body['accessToken'] as String;
        await tokenStorage.save(AuthTokens(accessToken: accessToken, refreshToken: body['refreshToken'] as String));
      } on DioException {
        await tokenStorage.clear();
        onSessionExpired();
        return handler.next(err);
      }
    }

    try {
      request.headers['Authorization'] = 'Bearer $accessToken';
      request.extra[_retriedKey] = true;
      final retried = await dio.fetch<dynamic>(request);
      handler.resolve(retried);
    } on DioException catch (e) {
      handler.next(e);
    }
  }
}
