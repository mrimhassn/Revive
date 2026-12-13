import 'package:dio/dio.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_client.dart';
import '../../check_in/domain/entities/check_in_entry.dart';
import '../domain/repositories/progress_repository.dart';

class RemoteProgressRepository implements ProgressRepository {
  final Dio _dio;
  RemoteProgressRepository(this._dio);

  T _parse<T>(T Function() f) {
    try {
      return f();
    } on FormatException {
      throw const ApiException('Unexpected response from the server.');
    } on TypeError {
      throw const ApiException('Unexpected response from the server.');
    }
  }

  @override
  Future<List<DailyLog>> logs() => guard(() async {
    final r = await _dio.get('/api/logs');
    return _parse(() => (r.data as List)
        .map((e) => DailyLog.fromJson(e as Map<String, dynamic>))
        .toList());
  });
}