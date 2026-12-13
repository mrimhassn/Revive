import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/network/dio_client.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../check_in/domain/entities/check_in_entry.dart';
import '../../data/fake_progress_repository.dart';
import '../../data/remote_progress_repository.dart';
import '../../domain/repositories/progress_repository.dart';

final progressRepositoryProvider = Provider<ProgressRepository>((ref) =>
AppConfig.useFake ? FakeProgressRepository() : RemoteProgressRepository(ref.watch(dioProvider)));

final logHistoryProvider = FutureProvider<List<DailyLog>>((ref) {
  ref.watch(authProvider); // reset when the account changes
  return ref.watch(progressRepositoryProvider).logs();
});