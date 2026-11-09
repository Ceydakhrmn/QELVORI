import 'package:dio/dio.dart';

/// An error to show to the user. The backend answers with RFC 9457 Problem Details,
/// whose `detail` is already a readable sentence.
class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode, this.fieldErrors = const {}});

  final String message;
  final int? statusCode;
  final Map<String, String> fieldErrors;

  factory ApiException.from(Object error) {
    if (error is ApiException) {
      return error;
    }
    if (error is DioException) {
      final response = error.response;
      if (response == null) {
        return const ApiException('Could not reach the server. Check your connection and try again.');
      }
      final data = response.data;
      var message = 'Something went wrong (${response.statusCode}).';
      var fields = <String, String>{};
      if (data is Map) {
        final detail = data['detail'];
        if (detail is String && detail.isNotEmpty) {
          message = detail;
        }
        final errors = data['errors'];
        if (errors is Map) {
          fields = errors.map((key, value) => MapEntry('$key', '$value'));
          if (fields.isNotEmpty) {
            message = fields.values.first;
          }
        }
      }
      return ApiException(message, statusCode: response.statusCode, fieldErrors: fields);
    }
    return const ApiException('Something went wrong. Please try again.');
  }

  @override
  String toString() => message;
}
