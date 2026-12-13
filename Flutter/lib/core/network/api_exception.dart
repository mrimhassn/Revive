import 'package:dio/dio.dart';

enum ApiErrorType { network, timeout, unauthorized, validation, conflict, notFound, server, unknown }

class ApiException implements Exception {
  final String message;
  final String? code;
  final int? statusCode;
  final ApiErrorType type;
  final Map<String, List<String>> fieldErrors;

  const ApiException(
      this.message, {
        this.code,
        this.statusCode,
        this.type = ApiErrorType.unknown,
        this.fieldErrors = const {},
      });

  /// Message + first error of each field (for validation_error).
  String get fullMessage {
    if (fieldErrors.isEmpty) return message;
    final lines = fieldErrors.entries
        .where((e) => e.value.isNotEmpty)
        .map((e) => '${e.key}: ${e.value.first}');
    return '$message\n${lines.join('\n')}';
  }

  static const _friendly = <String, String>{
    'invalid_credentials': 'Wrong email or password.',
    'unauthorized': 'Session expired. Please sign in again.',
    'email_exists': 'This email is already registered.',
    'assessment_cooldown': 'You can submit a new assessment once every 7 days.',
    'no_assessment': 'No assessment yet.',
    'not_found': 'Not found.',
    'ml_service_unavailable': 'Prediction service is unavailable. Please try again shortly.',
    'ml_service_timeout': 'Prediction service timed out. Please try again shortly.',
    'ml_service_error': 'Prediction service returned an error. Please try again.',
    'invalid_ml_response': 'Could not get a valid prediction. Please try again.',
    'server_error': 'Server error. Please try again later.',
  };

  factory ApiException.from(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const ApiException('Request timed out. Please try again.', type: ApiErrorType.timeout);
      case DioExceptionType.connectionError:
        return const ApiException('No connection to the server.', type: ApiErrorType.network);
      case DioExceptionType.badResponse:
        final status = e.response?.statusCode;
        final data = e.response?.data;
        String? code;
        String? detail;
        var fields = <String, List<String>>{};
        if (data is Map) {
          code = data['code'] as String?;
          detail = data['detail'] as String?;
          final errs = data['errors'];
          if (errs is Map) {
            fields = errs.map((k, v) =>
                MapEntry(k.toString(), (v as List).map((x) => x.toString()).toList()));
            if (fields.length > 1) {
              fields.remove('request');
            }
          }
        }
        var type = ApiErrorType.unknown;
        if (status == 401) {
          type = ApiErrorType.unauthorized;
        } else if (status == 400) {
          type = ApiErrorType.validation;
        } else if (status == 404) {
          type = ApiErrorType.notFound;
        } else if (status == 409) {
          type = ApiErrorType.conflict;
        } else if (status != null && status >= 500) {
          type = ApiErrorType.server;
        }
        return ApiException(
          _friendly[code] ?? detail ?? 'Something went wrong.',
          code: code,
          statusCode: status,
          type: type,
          fieldErrors: fields,
        );
      default:
        return const ApiException('Unexpected error.');
    }
  }

  @override
  String toString() => message;
}