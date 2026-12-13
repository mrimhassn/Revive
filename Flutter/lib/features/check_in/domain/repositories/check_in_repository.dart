import '../entities/check_in_entry.dart';

abstract class CheckInRepository {
  /// GET /api/logs/today. Null when nothing was logged today (404 not_found).
  Future<DailyLog?> today();

  /// POST /api/logs. 201 created / 200 updated.
  Future<SaveLogResult> save(CheckInEntry entry);
}