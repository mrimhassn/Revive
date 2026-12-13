import '../../../core/models/risk_level.dart';
import '../domain/entities/dashboard_summary.dart';
import '../domain/repositories/dashboard_repository.dart';

class FakeDashboardRepository implements DashboardRepository {
  @override
  Future<DashboardSummary> fetch() async {
    await Future.delayed(const Duration(milliseconds: 400));
    return DashboardSummary(
      latestLevel: RiskLevel.medium,
      lastAssessmentAt: DateTime.now().subtract(const Duration(days: 1)),
      lastCheckInAt: null,
      unreadAlertsCount: 1,
      activeAlertMessage: "You haven't logged today's check-in yet.",
    );
  }
}