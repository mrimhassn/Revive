import '../../../../core/models/risk_level.dart';
import '../../../../core/utils/date_labels.dart';

/// Mirrors GET /api/dashboard:
/// { latest_level, last_assessment_date, last_checkin_date, unread_alert_count, active_alert }
class DashboardSummary {
  final RiskLevel? latestLevel; // null for a new student (not an error)
  final DateTime? lastAssessmentAt;
  final DateTime? lastCheckInAt;
  final int unreadAlertsCount;
  final String? activeAlertMessage;

  const DashboardSummary({
    required this.latestLevel,
    required this.lastAssessmentAt,
    required this.lastCheckInAt,
    required this.unreadAlertsCount,
    required this.activeAlertMessage,
  });

  bool get hasAssessment => latestLevel != null;
  bool get assessedToday => isToday(lastAssessmentAt);
  bool get checkedInToday => isToday(lastCheckInAt);

  factory DashboardSummary.fromJson(Map<String, dynamic> j) {
    final alert = j['active_alert'];
    return DashboardSummary(
      latestLevel: RiskLevel.tryParse(j['latest_level']?.toString()),
      lastAssessmentAt: parseApiDate(j['last_assessment_date']),
      lastCheckInAt: parseApiDate(j['last_checkin_date']),
      unreadAlertsCount: (j['unread_alert_count'] as num?)?.toInt() ?? 0,
      activeAlertMessage: alert is Map ? alert['message'] as String? : null,
    );
  }
}