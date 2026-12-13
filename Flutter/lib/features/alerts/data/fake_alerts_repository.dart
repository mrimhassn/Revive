import '../domain/entities/alerts_overview.dart';
import '../domain/repositories/alerts_repository.dart';

class FakeAlertsRepository implements AlertsRepository {
  AlertsOverview _data = AlertsOverview([
    AlertItem(
      id: 'a1',
      type: AlertType.dailyLog,
      message: 'Time for your daily check-in.',
      isRead: false,
      readAt: null,
      createdAt: DateTime.now().toUtc().subtract(const Duration(hours: 2)),
    ),
    AlertItem(
      id: 'a2',
      type: AlertType.reAssessment,
      message: 'Time to take a new burnout assessment.',
      isRead: true,
      readAt: DateTime.now().toUtc().subtract(const Duration(hours: 20)),
      createdAt: DateTime.now().toUtc().subtract(const Duration(days: 1)),
    ),
  ]);

  @override
  Future<AlertsOverview> fetch() async {
    await Future.delayed(const Duration(milliseconds: 400));
    return _data;
  }

  @override
  Future<void> markRead(String id) async {
    await Future.delayed(const Duration(milliseconds: 200));
    _data = _data.withRead({id});
  }
}