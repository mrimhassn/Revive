import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/utils/date_labels.dart';
import '../../../../core/widgets/app_top_bar.dart';
import '../../../../core/widgets/bell_button.dart';
import '../../../assessment/presentation/providers/assessment_provider.dart';
import '../../../profile/presentation/providers/profile_provider.dart';
import '../providers/dashboard_provider.dart';
import '../widgets/dashboard_widgets.dart';

class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  Future<void> _push(BuildContext context, WidgetRef ref, String route) async {
    await context.push(route);
    ref.invalidate(dashboardProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final async = ref.watch(dashboardProvider);
    final name = ref.watch(profileProvider).value?.fullName.trim().split(' ').first ?? '';
    // A new assessment changes today's status → refresh.
    ref.listen(assessmentResultProvider, (_, __) => ref.invalidate(dashboardProvider));

    return Scaffold(
      appBar: AppTopBar(
        title: 'Dashboard',
        showAlerts: false,
        extraActions: [
          BellButton(
            count: async.value?.unreadAlertsCount ?? 0,
            onTap: () => _push(context, ref, Routes.alerts),
          ),
        ],
      ),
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
                TextButton(
                  onPressed: () => ref.invalidate(dashboardProvider),
                  child: const Text('Try again'),
                ),
              ],
            ),
          ),
        ),
        data: (d) => RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(dashboardProvider);
            await ref.read(dashboardProvider.future);
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(todayLabel(DateTime.now()),
                    style: AppText.body(12, c.textSecondary, w: FontWeight.w500, ls: 0.24, h: 16 / 12)),
                const SizedBox(height: 2),
                Text(name.isEmpty ? greeting(DateTime.now()) : '${greeting(DateTime.now())}, $name',
                    style: AppText.heading(24, c.textPrimary, ls: -0.6, h: 32 / 24)),
                const SizedBox(height: 20),
                RiskCard(
                  level: d.latestLevel,
                  assessedAt: d.lastAssessmentAt,
                  onStart: () => _push(context, ref, Routes.assessmentStep1),
                  onViewGuidance: () => context.go(Routes.guidance),
                ),
                const SizedBox(height: 16),
                ActionCard(
                  icon: Icons.assignment_outlined,
                  title: 'Burnout Assessment',
                  subtitle: d.assessedToday
                      ? 'Completed today. Tap to view guidance.'
                      : "Take today's assessment",
                  done: d.assessedToday,
                  onTap: () => d.assessedToday
                      ? context.go(Routes.guidance)
                      : _push(context, ref, Routes.assessmentStep1),
                ),
                const SizedBox(height: 12),
                ActionCard(
                  icon: Icons.edit_note,
                  title: 'Daily Check-In',
                  subtitle: d.checkedInToday
                      ? 'Done for today. You can update it.'
                      : 'Not logged yet today',
                  done: d.checkedInToday,
                  onTap: () => _push(context, ref, Routes.checkIn),
                ),
                const SizedBox(height: 12),
                AlertsRow(
                  count: d.unreadAlertsCount,
                  onTap: () => _push(context, ref, Routes.alerts),
                ),
                const SizedBox(height: 24),
                Center(
                  child: Text('Screening tool only, not a medical diagnosis.',
                      style: AppText.body(11, c.textSecondary, w: FontWeight.w500, ls: 0.33, h: 14 / 11)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}