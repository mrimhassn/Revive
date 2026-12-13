import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/network/dio_client.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/fake_dashboard_repository.dart';
import '../../data/remote_dashboard_repository.dart';
import '../../domain/entities/dashboard_summary.dart';
import '../../domain/repositories/dashboard_repository.dart';

final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) =>
AppConfig.useFake ? FakeDashboardRepository() : RemoteDashboardRepository(ref.watch(dioProvider)));

final dashboardProvider = FutureProvider<DashboardSummary>((ref) {
  ref.watch(authProvider); // reset when the account changes
  return ref.watch(dashboardRepositoryProvider).fetch();
});