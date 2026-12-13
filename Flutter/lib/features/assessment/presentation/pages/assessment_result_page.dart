import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/app_top_bar.dart';
import '../providers/assessment_provider.dart';
import '../../../../core/theme/risk_style.dart';
import '../../../guidance/presentation/widgets/guidance_card.dart';

class AssessmentResultPage extends ConsumerWidget {
  const AssessmentResultPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final r = ref.watch(assessmentResultProvider);

    if (r == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) context.go(Routes.dashboard);
      });
      return const Scaffold(body: SizedBox.shrink());
    }

    final st = RiskStyle.of(context, r.riskLevel);
    return Scaffold(
      appBar: AppTopBar(
        title: 'Your Result',
        showBack: true,
        showAlerts: false,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Assessment complete • ${r.localDate}',
              style: AppText.body(
                12,
                c.textSecondary,
                w: FontWeight.w500,
                ls: 0.24,
                h: 16 / 12,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: st.bg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(st.icon, size: 22, color: st.fg),
                      const SizedBox(width: 8),
                      Text(
                        '${r.riskLevel.label} burnout risk',
                        style: AppText.heading(22, st.fg, ls: -0.2, h: 28 / 22),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(st.text, style: AppText.body(14, st.fg, h: 21 / 14)),
                  if (r.modelVersion != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      'Model v${r.modelVersion}',
                      style: AppText.body(
                        11,
                        st.fg.withValues(alpha: 0.7),
                        w: FontWeight.w500,
                        ls: 0.33,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Guidance for you',
              style: AppText.heading(18, c.textPrimary, ls: -0.09, h: 24 / 18),
            ),
            const SizedBox(height: 12),
            if (r.guidance.isEmpty)
              Text(
                'No guidance available yet.',
                style: AppText.body(14, c.textSecondary),
              )
            else
              for (final g in r.guidance) ...[
                GuidanceCard(g: g),
                const SizedBox(height: 12),
              ],
            const SizedBox(height: 12),
            GestureDetector(
              onTap: () => context.go(Routes.dashboard),
              child: Container(
                height: 52,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: context.isDark ? const Color(0xFFFDF1CC) : c.primary,
                  borderRadius: BorderRadius.circular(9999),
                ),
                alignment: Alignment.center,
                child: Text(
                  'Back to Dashboard',
                  style: AppText.body(
                    14,
                    context.isDark ? const Color(0xFF010736) : Colors.white,
                    w: FontWeight.w600,
                    ls: 0.14,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: Text(
                'Screening tool only, not a medical diagnosis.',
                style: AppText.body(
                  11,
                  c.textSecondary,
                  w: FontWeight.w500,
                  ls: 0.33,
                  h: 14 / 11,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
