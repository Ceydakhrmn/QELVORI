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
