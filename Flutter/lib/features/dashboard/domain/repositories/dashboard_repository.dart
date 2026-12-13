import '../entities/dashboard_summary.dart';

abstract class DashboardRepository {
  /// GET /api/dashboard (also triggers alert evaluation on the server).
  Future<DashboardSummary> fetch();
}