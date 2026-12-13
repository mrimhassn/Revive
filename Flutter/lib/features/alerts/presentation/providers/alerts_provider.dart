import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/network/dio_client.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/fake_alerts_repository.dart';
import '../../data/remote_alerts_repository.dart';
import '../../domain/entities/alerts_overview.dart';
import '../../domain/repositories/alerts_repository.dart';

final alertsRepositoryProvider = Provider<AlertsRepository>((ref) =>
AppConfig.useFake ? FakeAlertsRepository() : RemoteAlertsRepository(ref.watch(dioProvider)));

class AlertsNotifier extends AsyncNotifier<AlertsOverview> {
  @override
  Future<AlertsOverview> build() {
    ref.watch(authProvider); // reset when the account changes
    return ref.read(alertsRepositoryProvider).fetch();
  }

  /// Optimistic: update the UI first, then call the API for each unread alert.
  Future<void> markRead(Iterable<String> ids) async {
    final cur = state.value;
    if (cur == null) return;
    final toMark = cur.items.where((a) => ids.contains(a.id) && !a.isRead).map((a) => a.id).toList();
    if (toMark.isEmpty) return;
    state = AsyncData(cur.withRead(toMark.toSet()));
    try {
      final repo = ref.read(alertsRepositoryProvider);
      for (final id in toMark) {
        await repo.markRead(id);
      }
    } catch (_) {
      ref.invalidateSelf(); // reload the real state from the server
    }
  }
}

final alertsProvider = AsyncNotifierProvider<AlertsNotifier, AlertsOverview>(AlertsNotifier.new);