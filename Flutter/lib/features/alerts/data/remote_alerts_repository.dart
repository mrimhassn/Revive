import 'package:dio/dio.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_client.dart';
import '../domain/entities/alerts_overview.dart';
import '../domain/repositories/alerts_repository.dart';

class RemoteAlertsRepository implements AlertsRepository {
  final Dio _dio;
  RemoteAlertsRepository(this._dio);

  @override
  Future<AlertsOverview> fetch() => guard(() async {
    final r = await _dio.get('/api/alerts');
    try {
      return AlertsOverview.fromJson(r.data);
    } on FormatException {
      throw const ApiException('Unexpected response from the server.');
    } on TypeError {
      throw const ApiException('Unexpected response from the server.');
    }
  });

  @override
  Future<void> markRead(String id) => guard(() async {
    await _dio.put('/api/alerts/$id/read');
  });
}