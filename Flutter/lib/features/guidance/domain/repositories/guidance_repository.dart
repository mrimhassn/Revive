import '../entities/guidance_bundle.dart';

abstract class GuidanceRepository {
  /// GET /api/guidance. Returns null when the student has no assessment yet (404 no_assessment).
  Future<GuidanceBundle?> fetch();
}