import 'package:dio/dio.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_client.dart';
import '../../guidance/domain/entities/guidance_bundle.dart';
import '../domain/entities/assessment_input.dart';
import '../domain/entities/assessment_result.dart';
import '../domain/repositories/assessment_repository.dart';

class RemoteAssessmentRepository implements AssessmentRepository {
  final Dio _dio;
  RemoteAssessmentRepository(this._dio);

  AssessmentResult _parse(dynamic data) {
    try {
      return AssessmentResult.fromJson(data as Map<String, dynamic>);
    } on FormatException {
      throw const ApiException('Unexpected response from the server.');
    } on TypeError {
      throw const ApiException('Unexpected response from the server.');
    }
  }

  @override
  Future<AssessmentResult> submit(AssessmentInput input) => guard(() async {
    final r = await _dio.post('/api/assessments', data: input.toJson());
    final result = _parse(r.data);
    try {
      final g = await _dio.get('/api/guidance');
      final bundle = GuidanceBundle.fromJson(g.data);
      return result.withGuidance(bundle.items);
    } on DioException {
      return result;
    } on FormatException {
      return result;
    } on TypeError {
      return result;
    }
  });
}