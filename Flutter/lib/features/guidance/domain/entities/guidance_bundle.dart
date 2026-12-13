import '../../../assessment/domain/entities/assessment_result.dart';

class GuidanceBundle {
  final RiskLevel? riskLevel;
  final List<GuidanceItem> items;
  const GuidanceBundle({required this.riskLevel, required this.items});

  /// The API returns a plain array of guidance items (each carrying `risk_level`).
  factory GuidanceBundle.fromJson(dynamic j) {
    if (j is List) {
      final items = j
          .map((e) => GuidanceItem.fromJson(e as Map<String, dynamic>))
          .toList()
        ..sort((a, b) => a.displayOrder.compareTo(b.displayOrder));
      final riskLevel = j.isEmpty
          ? null
          : RiskLevel.fromApi((j.first as Map<String, dynamic>)['risk_level'] as String);
      return GuidanceBundle(riskLevel: riskLevel, items: items);
    }
    final map = j as Map<String, dynamic>;
    return GuidanceBundle(
      riskLevel: RiskLevel.fromApi(map['risk_level'] as String),
      items: (map['items'] as List)
          .map((e) => GuidanceItem.fromJson(e as Map<String, dynamic>))
          .toList()
        ..sort((a, b) => a.displayOrder.compareTo(b.displayOrder)),
    );
  }
}