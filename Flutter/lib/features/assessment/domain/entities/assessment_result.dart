import '../../../../core/models/risk_level.dart';
export '../../../../core/models/risk_level.dart';
class GuidanceItem {
  final int id;
  final String category;
  final String title;
  final String content;
  final int displayOrder;

  const GuidanceItem({
    required this.id,
    required this.category,
    required this.title,
    required this.content,
    required this.displayOrder,
  });

  factory GuidanceItem.fromJson(Map<String, dynamic> j) => GuidanceItem(
    id: j['id'] as int,
    category: j['category'] as String,
    title: j['title'] as String,
    content: j['content'] as String,
    displayOrder: j['display_order'] as int,
  );
}

class AssessmentResult {
  final String id;
  final RiskLevel riskLevel;
  final String? modelVersion;
  final String localDate; // yyyy-MM-dd
  final DateTime createdAt;
  final List<GuidanceItem> guidance;

  const AssessmentResult({
    required this.id,
    required this.riskLevel,
    required this.modelVersion,
    required this.localDate,
    required this.createdAt,
    this.guidance = const [],
  });

  AssessmentResult withGuidance(List<GuidanceItem> items) => AssessmentResult(
    id: id,
    riskLevel: riskLevel,
    modelVersion: modelVersion,
    localDate: localDate,
    createdAt: createdAt,
    guidance: items,
  );

  /// POST /api/Assessments does not return guidance; guidance is fetched separately.
  factory AssessmentResult.fromJson(Map<String, dynamic> j) => AssessmentResult(
    id: j['id'] as String,
    riskLevel: RiskLevel.fromApi(j['risk_level'] as String),
    modelVersion: j['model_version'] as String?,
    localDate: j['local_date'] as String,
    createdAt: DateTime.parse(j['created_at'] as String),
  );
}