import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_top_bar.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/mini_line_chart.dart';
import '../providers/progress_provider.dart';
import '../widgets/history_cards.dart';

class ProgressPage extends ConsumerWidget {
  const ProgressPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final async = ref.watch(logHistoryProvider);

    return Scaffold(
      appBar: const AppTopBar(title: 'Progress'),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorView(error: e, onRetry: () => ref.invalidate(logHistoryProvider)),
        data: (items) {
          if (items.isEmpty) {
            return EmptyState(
              icon: Icons.edit_note,
              title: 'No check-ins yet',
              message: 'Your daily check-ins will appear here.',
              actionLabel: 'Do a check-in',
              onAction: () => context.push(Routes.checkIn),
            );
          }
          final recent = items.take(14).toList().reversed.toList();

          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(logHistoryProvider);
              await ref.read(logHistoryProvider.future);
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
              children: [
                AppCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('STRESS LEVEL',
                          style: AppText.body(11, c.textSecondary, w: FontWeight.w500, ls: 0.55)),
                      const SizedBox(height: 12),
                      MiniLineChart(
                        values: recent.map((l) => l.entry.stressLevel).toList(),
                        minY: 0,
                        maxY: 10,
                        ticks: <double, String>{0: '0', 5: '5', 10: '10'},
                      ),
                      const SizedBox(height: 4),
                      Text('Last ${recent.length} check-ins, oldest to newest',
                          style: AppText.body(11, c.hint, w: FontWeight.w500, ls: 0.33)),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                for (final l in items) ...[
                  LogHistoryCard(log: l),
                  const SizedBox(height: 12),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}