import 'package:dio/dio.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_client.dart';
import '../domain/entities/guidance_bundle.dart';
import '../domain/repositories/guidance_repository.dart';

class RemoteGuidanceRepository implements GuidanceRepository {
  final Dio _dio;
  RemoteGuidanceRepository(this._dio);

  @override
  Future<GuidanceBundle?> fetch() => guard(() async {
    try {
      final r = await _dio.get('/api/guidance');
      return GuidanceBundle.fromJson(r.data);
    } on DioException catch (e) {
      final d = e.response?.data;
      if (e.response?.statusCode == 404 && d is Map && d['code'] == 'no_assessment') return null;
      rethrow;
    } on FormatException {
      throw const ApiException('Unexpected response from the server.');
    } on TypeError {
      throw const ApiException('Unexpected response from the server.');
    }
  });
}