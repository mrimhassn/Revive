import 'package:dio/dio.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_client.dart';
import '../domain/entities/check_in_entry.dart';
import '../domain/repositories/check_in_repository.dart';

class RemoteCheckInRepository implements CheckInRepository {
  final Dio _dio;
  RemoteCheckInRepository(this._dio);

  DailyLog _parse(dynamic data) {
    try {
      return DailyLog.fromJson(data as Map<String, dynamic>);
    } on FormatException {
      throw const ApiException('Unexpected response from the server.');
    } on TypeError {
      throw const ApiException('Unexpected response from the server.');
    }
  }

  @override
  Future<DailyLog?> today() => guard(() async {
    try {
      final r = await _dio.get('/api/logs/today');
      return _parse(r.data);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null; // nothing logged today
      rethrow;
    }
  });

  @override
  Future<SaveLogResult> save(CheckInEntry entry) => guard(() async {
    final r = await _dio.post('/api/logs', data: entry.toJson());
    return SaveLogResult(_parse(r.data), r.statusCode == 201);
  });
}