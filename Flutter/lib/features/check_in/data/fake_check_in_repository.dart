import '../domain/entities/check_in_entry.dart';
import '../domain/repositories/check_in_repository.dart';

class FakeCheckInRepository implements CheckInRepository {
  DailyLog? _today;

  @override
  Future<DailyLog?> today() async {
    await Future.delayed(const Duration(milliseconds: 300));
    return _today;
  }

  @override
  Future<SaveLogResult> save(CheckInEntry entry) async {
    await Future.delayed(const Duration(milliseconds: 600));
    final now = DateTime.now().toUtc();
    final created = _today == null;
    _today = DailyLog(
      id: 'fake-log',
      localDate: now.toIso8601String().substring(0, 10),
      entry: entry,
      createdAt: _today?.createdAt ?? now,
      submittedAt: now,
    );
    return SaveLogResult(_today!, created);
  }
}