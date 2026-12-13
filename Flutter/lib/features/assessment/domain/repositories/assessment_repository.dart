import '../entities/assessment_input.dart';
import '../entities/assessment_result.dart';

abstract class AssessmentRepository {
  /// POST /api/assessments (200). Throws ApiException: 400, 409 assessment_cooldown, 502, 503.
  Future<AssessmentResult> submit(AssessmentInput input);
}