import '../../../check_in/domain/entities/check_in_entry.dart';

abstract class ProgressRepository {
  /// GET /api/logs
  Future<List<DailyLog>> logs();
}