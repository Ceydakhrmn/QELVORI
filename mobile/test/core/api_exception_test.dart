import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qelvori/core/network/api_exception.dart';

DioException _error(int status, Object data) {
  final options = RequestOptions(path: '/x');
  return DioException(
    requestOptions: options,
    response: Response(requestOptions: options, statusCode: status, data: data),
  );
}

void main() {
  test('uses the detail of a problem response', () {
    final e = ApiException.from(_error(409, {'detail': 'A folder with this name already exists.'}));

    expect(e.message, 'A folder with this name already exists.');
    expect(e.statusCode, 409);
  });

  test('prefers the first field error of a validation response', () {
    final e = ApiException.from(
      _error(400, {
        'detail': 'One or more fields are invalid.',
        'errors': {'title': 'Title must not be blank'},
      }),
    );

    expect(e.message, 'Title must not be blank');
    expect(e.fieldErrors, {'title': 'Title must not be blank'});
  });

  test('explains a missing connection', () {
    final e = ApiException.from(DioException(requestOptions: RequestOptions(path: '/x')));

    expect(e.message, contains('Could not reach the server'));
  });

  test('a slow answer is not called a missing connection', () {
    DioException timedOut(DioExceptionType type) => DioException(
      requestOptions: RequestOptions(path: '/x'),
      type: type,
    );

    final slow = ApiException.from(timedOut(DioExceptionType.receiveTimeout));
    expect(slow.message, 'This is taking longer than usual. Please try again in a moment.');
    expect(slow.message, isNot(contains('Could not reach')));

    final upload = ApiException.from(timedOut(DioExceptionType.sendTimeout));
    expect(upload.message, 'Sending took too long. Check your connection or try a smaller file.');

    // the server cannot be reached at all: the old message stays
    for (final type in [DioExceptionType.connectionTimeout, DioExceptionType.connectionError]) {
      expect(ApiException.from(timedOut(type)).message, contains('Could not reach the server'));
    }
  });

  test('on the phone, a server that answers too slowly gets the timeout message', () async {
    // a real local server that waits longer than the app does, as a slow AI answer would
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((request) async {
      await Future<void>.delayed(const Duration(seconds: 2));
      request.response.write('{}');
      await request.response.close();
    });
    final dio = Dio(
      BaseOptions(
        baseUrl: 'http://127.0.0.1:${server.port}',
        connectTimeout: const Duration(seconds: 5),
        receiveTimeout: const Duration(milliseconds: 300),
      ),
    );

    final error = await dio.post<Object>('/ai/cv/tailor').then<Object?>((_) => null, onError: (Object e) => e);
    expect(ApiException.from(error!).message, ApiException.timeoutMessage);
  });

  test('a server that is not running is still called unreachable', () async {
    final socket = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final port = socket.port;
    await socket.close();
    final dio = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:$port', connectTimeout: const Duration(seconds: 2)));

    final error = await dio.get<Object>('/x').then<Object?>((_) => null, onError: (Object e) => e);
    expect(ApiException.from(error!).message, contains('Could not reach the server'));
  });

  test('tells the daily AI limit from the per-minute one', () {
    final daily = ApiException.from(
      _error(429, {'detail': 'Daily AI limit of 50 requests reached.', 'limit': 'daily'}),
    );
    final minute = ApiException.from(_error(429, {'detail': 'Too many AI requests.', 'limit': 'per_minute'}));
    // an older server sends no limit
    final older = ApiException.from(_error(429, {'detail': 'Daily AI limit of 50 requests reached.'}));

    expect(daily.limit, 'daily');
    expect(daily.isDailyAiLimit, isTrue);
    expect(minute.isDailyAiLimit, isFalse);
    expect(older.isDailyAiLimit, isFalse);
  });
}
