import '../../assessment/domain/entities/assessment_result.dart';
import '../domain/entities/guidance_bundle.dart';
import '../domain/repositories/guidance_repository.dart';

class FakeGuidanceRepository implements GuidanceRepository {
  @override
  Future<GuidanceBundle?> fetch() async {
    await Future.delayed(const Duration(milliseconds: 400));
    return const GuidanceBundle(
      riskLevel: RiskLevel.medium,
      items: [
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