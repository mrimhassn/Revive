import '../../check_in/domain/entities/check_in_entry.dart';
import '../domain/repositories/progress_repository.dart';

class FakeProgressRepository implements ProgressRepository {
  static String _date(int daysAgo) =>
      DateTime.now().toUtc().subtract(Duration(days: daysAgo)).toIso8601String().substring(0, 10);

  late final List<DailyLog> _logs = List.generate(14, (i) {
    final now = DateTime.now().toUtc().subtract(Duration(days: i));
    return DailyLog(
      id: 'l$i',
      localDate: _date(i),
      entry: CheckInEntry(
        mood: 1 + (i % 5),
        sleepHours: 5 + (i % 4) * 0.5,
        studyHours: 3 + (i % 5),
        stressLevel: (3 + (i * 7) % 6).toDouble(),
        tasksCount: 2 + i % 5,
        notes: i % 4 == 0 ? 'Busy day' : '',
      ),
      createdAt: now,
      submittedAt: now,
    );
  });

  @override
  Future<List<DailyLog>> logs() async {
    await Future.delayed(const Duration(milliseconds: 400));
    return _logs;
  }
}