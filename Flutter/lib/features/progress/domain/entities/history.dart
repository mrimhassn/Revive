import '../../../../core/models/risk_level.dart';

class Paged<T> {
  final int page;
  final int pageSize;
  final int totalCount;
  final List<T> items;
  const Paged({required this.page, required this.pageSize, required this.totalCount, required this.items});

  factory Paged.fromJson(Map<String, dynamic> j, T Function(Map<String, dynamic>) parse) => Paged(
    page: j['page'] as int,
    pageSize: j['page_size'] as int,
    totalCount: j['total_count'] as int,
    items: (j['items'] as List).map((e) => parse(e as Map<String, dynamic>)).toList(),
  );
}

class AssessmentDetail {
  final String id;
  final RiskLevel riskLevel;
  final String? modelVersion;
  final String localDate;
  final DateTime createdAt;
  final Map<String, double> features;

  const AssessmentDetail({
    required this.id,
    required this.riskLevel,
    required this.modelVersion,
    required this.localDate,
    required this.createdAt,
    required this.features,
  });

  static const featureKeys = [
    'stress_level',
    'anxiety_score',
    'depression_score',
    'exam_pressure',
    'study_hours_per_day',
    'sleep_hours',
    'social_support',
    'financial_stress',
    'family_expectation',
    'physical_activity',
  ];

  factory AssessmentDetail.fromJson(Map<String, dynamic> j) => AssessmentDetail(
    id: j['id'] as String,
    riskLevel: RiskLevel.fromApi(j['risk_level'] as String),
    modelVersion: j['model_version'] as String?,
    localDate: j['local_date'] as String,
    createdAt: DateTime.parse(j['created_at'] as String),
    features: {for (final k in featureKeys) k: (j[k] as num).toDouble()},
  );
}