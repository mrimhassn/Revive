import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/network/dio_client.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/fake_check_in_repository.dart';
import '../../data/remote_check_in_repository.dart';
import '../../domain/entities/check_in_entry.dart';
import '../../domain/repositories/check_in_repository.dart';

final checkInRepositoryProvider = Provider<CheckInRepository>((ref) =>
AppConfig.useFake ? FakeCheckInRepository() : RemoteCheckInRepository(ref.watch(dioProvider)));

class CheckInFormNotifier extends Notifier<CheckInEntry> {
  @override
  CheckInEntry build() {
    ref.watch(authProvider); // reset when the account changes
    return const CheckInEntry();
  }

  void setAll(CheckInEntry e) => state = e;
  void reset() => state = const CheckInEntry();

  void setMood(int v) => state = state.copyWith(mood: v);
  void setSleep(double v) => state = state.copyWith(sleepHours: v.clamp(0, 24).toDouble());
  void setStudy(double v) => state = state.copyWith(studyHours: v.clamp(0, 24).toDouble());
  void setStress(double v) => state = state.copyWith(stressLevel: v);
  void setTasks(int v) => state = state.copyWith(tasksCount: v < 0 ? 0 : v);
  void setNotes(String v) => state = state.copyWith(notes: v);

  Future<DailyLog?> loadToday() => ref.read(checkInRepositoryProvider).today();
  Future<SaveLogResult> save() => ref.read(checkInRepositoryProvider).save(state);
}

final checkInFormProvider =
NotifierProvider<CheckInFormNotifier, CheckInEntry>(CheckInFormNotifier.new);