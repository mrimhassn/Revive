import 'package:dio/dio.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_client.dart';
import '../domain/entities/dashboard_summary.dart';
import '../domain/repositories/dashboard_repository.dart';

class RemoteDashboardRepository implements DashboardRepository {
  final Dio _dio;
  RemoteDashboardRepository(this._dio);

  @override
  Future<DashboardSummary> fetch() => guard(() async {
    final r = await _dio.get('/api/dashboard');
    try {
      return DashboardSummary.fromJson(r.data as Map<String, dynamic>);
    } on FormatException {
      throw const ApiException('Unexpected response from the server.');
    } on TypeError {
      throw const ApiException('Unexpected response from the server.');
    }
  });
}