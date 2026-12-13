import '../domain/entities/assessment_input.dart';
import '../domain/entities/assessment_result.dart';
import '../domain/repositories/assessment_repository.dart';

/// FAKE ONLY: the risk level is derived from stress_level just to exercise the UI states.
/// The real prediction comes from the ML service.
class FakeAssessmentRepository implements AssessmentRepository {
  @override
  Future<AssessmentResult> submit(AssessmentInput input) async {
    await Future.delayed(const Duration(milliseconds: 900));
    final level = input.stressLevel < 4
        ? RiskLevel.low
        : (input.stressLevel < 7 ? RiskLevel.medium : RiskLevel.high);
    final now = DateTime.now().toUtc();
    return AssessmentResult(
      id: 'fake-assessment',
      riskLevel: level,
      modelVersion: '1.0.0',
      localDate: now.toIso8601String().substring(0, 10),
      createdAt: now,
      guidance: const [
        GuidanceItem(
            id: 1,
            category: 'sleep',
            title: 'Keep a steady sleep schedule',
            content: 'Go to bed and wake up at similar times every day, including weekends.',
            displayOrder: 1),
        GuidanceItem(
            id: 2,
            category: 'study',
            title: 'Study in focused blocks',
            content: 'Work in 50-minute blocks with a 10-minute break between them.',
            displayOrder: 2),
        GuidanceItem(
            id: 3,
            category: 'activity',
            title: 'Move a little every day',
            content: 'A short walk after studying helps you reset.',
            displayOrder: 3),
      ],
    );
  }
}