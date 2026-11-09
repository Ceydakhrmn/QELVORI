import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qelvori/core/network/auth_interceptor.dart';
import 'package:qelvori/core/storage/token_storage.dart';

import '../support/fake_http.dart';

void main() {
  late InMemoryTokenStorage storage;
  late Dio dio;
  late Dio refreshDio;
  late int sessionExpiredCalls;

  Dio newDio(ResponseBody Function(RequestOptions) handler) =>
      Dio(BaseOptions(baseUrl: 'http://api.test'))..httpClientAdapter = FakeHttpAdapter(handler);

  void setUpClient({
    required ResponseBody Function(RequestOptions) api,
    required ResponseBody Function(RequestOptions) refresh,
  }) {
    dio = newDio(api);
    refreshDio = newDio(refresh);
    sessionExpiredCalls = 0;
    dio.interceptors.add(
      AuthInterceptor(
        dio: dio,
        refreshDio: refreshDio,
        tokenStorage: storage,
        onSessionExpired: () => sessionExpiredCalls++,
      ),
    );
  }

  setUp(() => storage = InMemoryTokenStorage(const AuthTokens(accessToken: 'old', refreshToken: 'r1')));

  test('sends the access token', () async {
    setUpClient(api: (_) => jsonBody({'ok': true}), refresh: (_) => throw StateError('no refresh expected'));

    await dio.get<dynamic>('/api/v1/notes');

    final adapter = dio.httpClientAdapter as FakeHttpAdapter;
    expect(adapter.requests.single.headers['Authorization'], 'Bearer old');
  });

  test('refreshes an expired token once and retries the request', () async {
    setUpClient(
      api: (options) => options.headers['Authorization'] == 'Bearer new'
          ? jsonBody({'content': []})
          : jsonBody({'status': 401}, status: 401),
      refresh: (_) => jsonBody({'accessToken': 'new', 'refreshToken': 'r2'}),
    );

    final response = await dio.get<Map<String, dynamic>>('/api/v1/notes');

    expect(response.data, {'content': []});
    final saved = await storage.read();
    expect(saved!.accessToken, 'new');
    expect(saved.refreshToken, 'r2');
    expect(sessionExpiredCalls, 0);
  });

  test('signs out when the refresh token is rejected', () async {
    setUpClient(
      api: (_) => jsonBody({'status': 401}, status: 401),
      refresh: (_) => jsonBody({'status': 401}, status: 401),
    );

    await expectLater(dio.get<dynamic>('/api/v1/notes'), throwsA(isA<DioException>()));

    expect(await storage.read(), isNull);
    expect(sessionExpiredCalls, 1);
  });

  test('does not attach tokens to or refresh login requests', () async {
    setUpClient(
      api: (_) => jsonBody({'detail': 'Invalid email or password.'}, status: 401),
      refresh: (_) => throw StateError('no refresh expected'),
    );

    await expectLater(dio.post<dynamic>('/api/v1/auth/login', data: {}), throwsA(isA<DioException>()));

    final adapter = dio.httpClientAdapter as FakeHttpAdapter;
    expect(adapter.requests.single.headers.containsKey('Authorization'), isFalse);
    expect(await storage.read(), isNotNull);
  });
}
