import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:revive/core/network/api_exception.dart';

DioException bad(int status, Map<String, dynamic> data) {
  final req = RequestOptions(path: '/x');
  return DioException(
    requestOptions: req,
    type: DioExceptionType.badResponse,
    response: Response(requestOptions: req, statusCode: status, data: data),
  );
}

void main() {
  test('401 invalid_credentials', () {
    final e = ApiException.from(bad(401, {'code': 'invalid_credentials'}));
    expect(e.type, ApiErrorType.unauthorized);
    expect(e.message, 'Wrong email or password.');
  });

  test('409 assessment_cooldown', () {
    final e = ApiException.from(bad(409, {'code': 'assessment_cooldown'}));
    expect(e.type, ApiErrorType.conflict);
    expect(e.code, 'assessment_cooldown');
    expect(e.message, contains('7 days'));
  });

  test('502/503 ML service errors have friendly messages', () {
    for (final entry in {
      'ml_service_unavailable': 503,
      'ml_service_timeout': 503,
      'ml_service_error': 502,
      'invalid_ml_response': 502,
    }.entries) {
      final e = ApiException.from(bad(entry.value, {'code': entry.key}));
      expect(e.type, ApiErrorType.server);
      expect(e.code, entry.key);
      expect(e.message, isNot('Something went wrong.'));
    }
  });

  test('400 validation ignores request key when other fields exist, keeps it when alone', () {
    final withOther = ApiException.from(bad(400, {
      'code': 'validation_error',
      'detail': 'One or more fields are invalid.',
      'errors': {
        'request': ['The request field is required.'],
        'extra_field': ['Not allowed.'],
      },
    }));
    expect(withOther.fieldErrors.containsKey('request'), isFalse);
    expect(withOther.fieldErrors['extra_field'], ['Not allowed.']);

    final alone = ApiException.from(bad(400, {
      'code': 'validation_error',
      'detail': 'One or more fields are invalid.',
      'errors': {
        'request': ['The request field is required.'],
      },
    }));
    expect(alone.fieldErrors['request'], ['The request field is required.']);
  });

  test('400 validation maps field errors', () {
    final e = ApiException.from(bad(400, {
      'code': 'validation_error',
      'detail': 'One or more fields are invalid.',
      'errors': {'stress_level': ['Must be between 0 and 10.']},
    }));
    expect(e.type, ApiErrorType.validation);
    expect(e.fieldErrors['stress_level'], ['Must be between 0 and 10.']);
    expect(e.fullMessage, contains('stress_level'));
  });

  test('timeout and connection errors', () {
    final req = RequestOptions(path: '/x');
    expect(
      ApiException.from(DioException(requestOptions: req, type: DioExceptionType.receiveTimeout)).type,
      ApiErrorType.timeout,
    );
    expect(
      ApiException.from(DioException(requestOptions: req, type: DioExceptionType.connectionError)).type,
      ApiErrorType.network,
    );
  });
}