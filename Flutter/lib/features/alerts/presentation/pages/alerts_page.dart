import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/app_top_bar.dart';
import '../../../dashboard/presentation/providers/dashboard_provider.dart';
import '../../domain/entities/alerts_overview.dart';
import '../providers/alerts_provider.dart';
import '../widgets/alert_group_card.dart';

class AlertsPage extends ConsumerWidget {
  const AlertsPage({super.key});

  Future<void> _doAction(BuildContext context, WidgetRef ref, List<AlertItem> group) async {
    await ref.read(alertsProvider.notifier).markRead(group.map((e) => e.id));
    final route = group.first.type == AlertType.dailyLog ? Routes.checkIn : Routes.assessmentStep1;
    if (!context.mounted) return;
    await context.push(route);
    // Doing the action resolves the alert on the server → reload.
    ref.invalidate(alertsProvider);
    ref.invalidate(dashboardProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final async = ref.watch(alertsProvider);

    return Scaffold(
      appBar: const AppTopBar(title: 'Alerts', showBack: true, showAlerts: false),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(e is ApiException ? e.message : 'Something went wrong.',
                    textAlign: TextAlign.center,
                    style: AppText.body(14, c.textSecondary, h: 21 / 14)),
                const SizedBox(height: 12),
                TextButton(onPressed: () => ref.invalidate(alertsProvider), child: const Text('Try again')),
              ],
            ),
          ),
        ),
        data: (o) {
          // Group by type (server order = newest first).
          final groups = <AlertType, List<AlertItem>>{};
          for (final a in o.items) {
            groups.putIfAbsent(a.type, () => []).add(a);
          }

          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(alertsProvider);
              await ref.read(alertsProvider.future);
              ref.invalidate(dashboardProvider);
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
              children: [
                Text('REMINDERS',
                    style: AppText.body(11, c.link, w: FontWeight.w500, ls: 0.55, h: 14 / 11)),
                const SizedBox(height: 4),
                Text(
                  o.unreadCount > 0
                      ? '${o.unreadCount} unread ${o.unreadCount == 1 ? 'alert' : 'alerts'}'
                      : 'Your alerts',
                  style: AppText.heading(22, c.textPrimary, ls: -0.3, h: 28 / 22),
                ),
                const SizedBox(height: 16),
                if (groups.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(24),
                    alignment: Alignment.center,
                    child: Column(
                      children: [
                        Icon(Icons.check_circle_outline, size: 40, color: c.link),
                        const SizedBox(height: 12),
                        Text("You're all caught up",
                            style: AppText.heading(18, c.textPrimary, ls: -0.09, h: 24 / 18)),
                        const SizedBox(height: 4),
                        Text('No reminders right now.',
                            style: AppText.body(14, c.textSecondary, h: 20 / 14)),
                      ],
                    ),
                  )
                else
                  for (final g in groups.values) ...[
                    AlertGroupCard(
                      group: g,
                      onTap: () => ref.read(alertsProvider.notifier).markRead(g.map((e) => e.id)),
                      onAction: () => _doAction(context, ref, g),
                    ),
                    const SizedBox(height: 12),
                  ],
                const SizedBox(height: 12),
                Center(
                  child: Text('Screening tool only, not a medical diagnosis.',
                      style: AppText.body(11, c.textSecondary, w: FontWeight.w500, ls: 0.33, h: 14 / 11)),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}