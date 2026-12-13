import 'package:flutter_test/flutter_test.dart';
import 'package:revive/features/alerts/domain/entities/alerts_overview.dart';
import 'package:revive/features/assessment/domain/entities/assessment_input.dart';
import 'package:revive/features/assessment/domain/entities/assessment_result.dart';
import 'package:revive/features/check_in/domain/entities/check_in_entry.dart';
import 'package:revive/features/dashboard/domain/entities/dashboard_summary.dart';
import 'package:revive/features/guidance/domain/entities/guidance_bundle.dart';

void main() {
  group('AssessmentInput', () {
    test('sends exactly the 10 model features', () {
      final json = const AssessmentInput(depressionScore: 2.1, physicalActivity: 3).toJson();
      expect(json.keys.toSet(), {
        'stress_level', 'anxiety_score', 'depression_score', 'exam_pressure',
        'study_hours_per_day', 'sleep_hours', 'social_support',
        'financial_stress', 'family_expectation', 'physical_activity',
      });
      expect(json.containsKey('date'), isFalse);
    });

    test('incomplete input cannot be serialized', () {
      expect(() => const AssessmentInput().toJson(), throwsStateError);
    });
  });

  group('AssessmentResult', () {
    Map<String, dynamic> body({String level = 'Medium', Object? version = '1.0.0'}) => {
      'id': 'x',
      'risk_level': level,
      'model_version': version,
      'local_date': '2026-12-09',
      'created_at': '2026-12-09T16:40:00Z',
    };

    test('parses response without guidance and attaches guidance via withGuidance', () {
      final r = AssessmentResult.fromJson(body());
      expect(r.riskLevel, RiskLevel.medium);
      expect(r.guidance, isEmpty);
      final withG = r.withGuidance(const [
        GuidanceItem(id: 1, category: 'sleep', title: 'a', content: 'c', displayOrder: 1),
      ]);
      expect(withG.guidance.length, 1);
    });

    test('model_version may be null', () {
      expect(AssessmentResult.fromJson(body(version: null)).modelVersion, isNull);
    });

    test('unknown risk level is rejected', () {
      expect(() => AssessmentResult.fromJson(body(level: 'Severe')), throwsFormatException);
    });
  });

  group('DashboardSummary', () {
    test('new student: no level, no dates', () {
      final d = DashboardSummary.fromJson({
        'latest_level': null,
        'last_assessment_date': null,
        'last_checkin_date': null,
        'unread_alert_count': 1,
        'active_alert': {'id': 'x', 'type': 'daily_log', 'message': 'm'},
      });
      expect(d.latestLevel, isNull);
      expect(d.hasAssessment, isFalse);
      expect(d.assessedToday, isFalse);
      expect(d.unreadAlertsCount, 1);
      expect(d.activeAlertMessage, 'm');
    });

    test('level is parsed case-insensitively', () {
      final d = DashboardSummary.fromJson({'latest_level': 'High', 'unread_alert_count': 0});
      expect(d.latestLevel, RiskLevel.high);
    });
  });
  group('CheckInEntry', () {
    test('never sends a date, omits blank notes', () {
      final json = const CheckInEntry(notes: '   ').toJson();
      expect(json.containsKey('local_date'), isFalse);
      expect(json.containsKey('notes'), isFalse);
      expect(json['mood'], 3);
    });

    test('DailyLog parses ints sent as numbers', () {
      final l = DailyLog.fromJson({
        'id': 'l', 'local_date': '2026-12-09', 'mood': 4,
        'sleep_hours': 6, 'study_hours': 4.5, 'stress_level': 7,
        'tasks_count': 5, 'notes': null,
        'created_at': '2026-12-09T10:00:00Z', 'submitted_at': '2026-12-09T10:00:00Z',
      });
      expect(l.entry.sleepHours, 6.0);
      expect(l.entry.notes, '');
    });
  });

  group('AlertsOverview', () {
    AlertItem a(String id, {bool read = false}) => AlertItem(
      id: id,
      type: AlertType.dailyLog,
      message: 'm',
      isRead: read,
      readAt: read ? DateTime.utc(2026, 12, 9) : null,
      createdAt: DateTime.utc(2026, 12, 9),

    );
    test('parses a plain array and excludes resolved alerts', () {
      final o = AlertsOverview.fromJson([
        {
          'id': '1', 'type': 'daily_log', 'message': 'm', 'is_read': false,
          'read_at': null, 'resolved_at': null, 'created_at': '2026-12-12T20:30:48.6154165Z',
        },
        {
          'id': '2', 'type': 'daily_log', 'message': 'old', 'is_read': false,
          'read_at': null, 'resolved_at': '2026-12-12T21:00:00Z', 'created_at': '2026-12-12T20:30:48.6154165Z',
        },
      ]);
      expect(o.items.length, 1);
      expect(o.items.first.id, '1');
      expect(o.unreadCount, 1);
    });

    test('unread count and marking as read', () {
      final o = AlertsOverview([a('1'), a('2'), a('3', read: true)]);
      expect(o.unreadCount, 2);
      expect(o.withRead({'1'}).unreadCount, 1);
    });

    test('unknown alert type is rejected', () {
      expect(() => AlertType.fromApi('weekly'), throwsFormatException);
    });
  });

  group('GuidanceBundle', () {
    test('parses plain array and sorts by display_order', () {
      final b = GuidanceBundle.fromJson([
        {'id': 2, 'risk_level': 'Medium', 'category': 'study', 'title': 'b', 'content': 'c', 'display_order': 2},
        {'id': 1, 'risk_level': 'Medium', 'category': 'sleep', 'title': 'a', 'content': 'c', 'display_order': 1},
      ]);
      expect(b.riskLevel, RiskLevel.medium);
      expect(b.items.map((g) => g.id), [1, 2]);
    });

    test('parses empty array with null riskLevel', () {
      final b = GuidanceBundle.fromJson([]);
      expect(b.riskLevel, isNull);
      expect(b.items, isEmpty);
    });
  });
}