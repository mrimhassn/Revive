import '../entities/alerts_overview.dart';

abstract class AlertsRepository {
  /// GET /api/alerts (the server evaluates alerts first, then returns unresolved ones).
  Future<AlertsOverview> fetch();

  /// PUT /api/alerts/{id}/read. Idempotent.
  Future<void> markRead(String id);
}