import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/theme/risk_style.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_top_bar.dart';
import '../../../assessment/presentation/providers/assessment_provider.dart';
import '../providers/guidance_provider.dart';
import '../widgets/guidance_card.dart';

class GuidancePage extends ConsumerStatefulWidget {
  const GuidancePage({super.key});

  @override
  ConsumerState<GuidancePage> createState() => _GuidancePageState();
}

class _GuidancePageState extends ConsumerState<GuidancePage> {
  String? _category; // null = All

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final dark = context.isDark;
    final async = ref.watch(guidanceProvider);

    // A new assessment changes the risk level → reload guidance.
    ref.listen(assessmentResultProvider, (_, __) => ref.invalidate(guidanceProvider));

    return Scaffold(
      appBar: AppTopBar(title: 'Guidance'),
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
                    onPressed: () => ref.invalidate(guidanceProvider), child: const Text('Try again')),
              ],
            ),
          ),
        ),
        data: (bundle) {
          if (bundle == null) {
            return Padding(
              padding: const EdgeInsets.all(20),
              child: AppCard(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('No guidance yet',
                        style: AppText.heading(18, c.textPrimary, ls: -0.09, h: 24 / 18)),
                    const SizedBox(height: 8),
                    Text('Take an assessment and your guidance will appear here.',
                        style: AppText.body(14, c.textSecondary, h: 21 / 14)),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () => context.push(Routes.assessmentStep1),
                      child: const Text('Start Assessment'),
                    ),
                  ],
                ),
              ),
            );
          }

          final st = bundle.riskLevel == null ? null : RiskStyle.of(context, bundle.riskLevel!);
          final categories = bundle.items.map((e) => e.category).toSet().toList();
          final shown = _category == null
              ? bundle.items
              : bundle.items.where((e) => e.category == _category).toList();

          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(guidanceProvider);
              await ref.read(guidanceProvider.future);
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (st != null && bundle.riskLevel != null) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: st.bg, borderRadius: BorderRadius.circular(9999)),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(st.icon, size: 13, color: st.fg),
                          const SizedBox(width: 6),
                          Text('${bundle.riskLevel!.label} burnout risk',
                              style: AppText.body(11, st.fg, w: FontWeight.w600, ls: 0.33, h: 14 / 11)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  Text('Guidance for you',
                      style: AppText.heading(22, c.textPrimary, ls: -0.3, h: 28 / 22)),
                  const SizedBox(height: 4),
                  Text('Based on your latest assessment.',
                      style: AppText.body(14, c.textSecondary, h: 20 / 14)),
                  const SizedBox(height: 16),
                  if (categories.length > 1)
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _Chip(label: 'All', on: _category == null, onTap: () => setState(() => _category = null)),
                          for (final cat in categories) ...[
                            const SizedBox(width: 8),
                            _Chip(
                              label: '${cat[0].toUpperCase()}${cat.substring(1)}',
                              on: _category == cat,
                              onTap: () => setState(() => _category = cat),
                            ),
                          ],
                        ],
                      ),
                    ),
                  const SizedBox(height: 16),
                  if (shown.isEmpty)
                    AppCard(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('No guidance items available',
                              style: AppText.heading(16, c.textPrimary, ls: -0.09, h: 22 / 16)),
                          const SizedBox(height: 6),
                          Text('There are no guidance items for this selection right now.',
                              style: AppText.body(14, c.textSecondary, h: 21 / 14)),
                        ],
                      ),
                    )
                  else
                    for (final g in shown) ...[
                      GuidanceCard(g: g),
                      const SizedBox(height: 12),
                    ],
                  const SizedBox(height: 8),
                  Center(
                    child: Text('Screening tool only, not a medical diagnosis.',
                        style: AppText.body(11, c.textSecondary, w: FontWeight.w500, ls: 0.33, h: 14 / 11)),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final bool on;
  final VoidCallback onTap;
  const _Chip({required this.label, required this.on, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final dark = context.isDark;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: on ? (dark ? const Color(0xFFFDF1CC) : c.primary) : (dark ? c.surface : c.surfaceVariant),
          borderRadius: BorderRadius.circular(9999),
          border: dark && !on ? Border.all(color: c.border) : null,
        ),
        child: Text(label,
            style: AppText.body(12, on ? (dark ? const Color(0xFF010736) : Colors.white) : c.textSecondary,
                w: FontWeight.w500, ls: 0.24)),
      ),
    );
  }
}