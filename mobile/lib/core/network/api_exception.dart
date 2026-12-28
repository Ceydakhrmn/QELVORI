import 'package:dio/dio.dart';

/// An error to show to the user. The backend answers with RFC 9457 Problem Details,
/// whose `detail` is already a readable sentence.
class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode, this.fieldErrors = const {}, this.limit});

  final String message;
  final int? statusCode;
  final Map<String, String> fieldErrors;

  /// For an AI limit (HTTP 429): which one was reached, "daily" or "per_minute"; null otherwise.
  final String? limit;

  /// Shown when the server is reached but its answer takes longer than the app waits.
  static const timeoutMessage = 'This is taking longer than usual. Please try again in a moment.';

  /// The account used all of today's AI requests.
  bool get isDailyAiLimit => statusCode == 429 && limit == 'daily';

  factory ApiException.from(Object error) {
    if (error is ApiException) {
      return error;
    }
    if (error is DioException) {
      final response = error.response;
      if (response == null) {
        return switch (error.type) {
          // the server was reached but its answer (often an AI one) did not come in time
          DioExceptionType.receiveTimeout => const ApiException(timeoutMessage),
          // a large upload (a CV file, a picture) on a slow connection
          DioExceptionType.sendTimeout => const ApiException(
            'Sending took too long. Check your connection or try a smaller file.',
          ),
          _ => const ApiException('Could not reach the server. Check your connection and try again.'),
        };
      }
      final data = response.data;
      var message = 'Something went wrong (${response.statusCode}).';
      var fields = <String, String>{};
      String? limit;
      if (data is Map) {
        final detail = data['detail'];
        if (detail is String && detail.isNotEmpty) {
          message = detail;
        }
        if (data['limit'] case final String value) {
          limit = value;
        }
        final errors = data['errors'];
        if (errors is Map) {
          fields = errors.map((key, value) => MapEntry('$key', '$value'));
          if (fields.isNotEmpty) {
            message = fields.values.first;
          }
        }
      }
      return ApiException(message, statusCode: response.statusCode, fieldErrors: fields, limit: limit);
    }
    return const ApiException('Something went wrong. Please try again.');
  }

  @override
  String toString() => message;
}
