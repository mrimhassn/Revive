import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/network/dio_client.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/fake_assessment_repository.dart';
import '../../data/remote_assessment_repository.dart';
import '../../domain/entities/assessment_input.dart';
import '../../domain/entities/assessment_result.dart';
import '../../domain/repositories/assessment_repository.dart';

final assessmentRepositoryProvider = Provider<AssessmentRepository>((ref) =>
AppConfig.useFake ? FakeAssessmentRepository() : RemoteAssessmentRepository(ref.watch(dioProvider)));

/// The last result shown on the result screen.
class AssessmentResultNotifier extends Notifier<AssessmentResult?> {
  @override
  AssessmentResult? build() {
    ref.watch(authProvider); // reset when the account changes
    return null;
  }

  void set(AssessmentResult? r) => state = r;
}

final assessmentResultProvider =
NotifierProvider<AssessmentResultNotifier, AssessmentResult?>(AssessmentResultNotifier.new);

class AssessmentFormNotifier extends Notifier<AssessmentInput> {
  @override
  AssessmentInput build() {
    ref.watch(authProvider); // reset when the account changes
    return const AssessmentInput();
  }

  void setStudy(double v) => state = state.copyWith(studyHoursPerDay: v);
  void setSleep(double v) => state = state.copyWith(sleepHours: v);
  void setStress(double v) => state = state.copyWith(stressLevel: v);
  void setAnxiety(double v) => state = state.copyWith(anxietyScore: v);
  void setExam(double v) => state = state.copyWith(examPressure: v);
  void setSupport(double v) => state = state.copyWith(socialSupport: v);
  void setFinancial(double v) => state = state.copyWith(financialStress: v);
  void setFamily(double v) => state = state.copyWith(familyExpectation: v);

  void setDepression(double? v) =>
      state = v == null ? state.copyWith(clearDepression: true) : state.copyWith(depressionScore: v);
  void setPhysicalActivity(double? v) => state =
  v == null ? state.copyWith(clearPhysicalActivity: true) : state.copyWith(physicalActivity: v);

  void reset() => state = const AssessmentInput();

  Future<AssessmentResult> submit() async {
    final r = await ref.read(assessmentRepositoryProvider).submit(state);
    ref.read(assessmentResultProvider.notifier).set(r);
    state = const AssessmentInput(); // the next assessment starts fresh
    return r;
  }
}

final assessmentFormProvider =
NotifierProvider<AssessmentFormNotifier, AssessmentInput>(AssessmentFormNotifier.new);