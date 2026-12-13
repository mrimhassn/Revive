import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../providers/assessment_provider.dart';
import '../widgets/assessment_cta.dart';
import '../widgets/assessment_inputs.dart';
import '../widgets/assessment_top_bar.dart';
import '../widgets/metric_card.dart';
import '../widgets/progress_header.dart';

class Step3Page extends ConsumerStatefulWidget {
  const Step3Page({super.key});

  @override
  ConsumerState<Step3Page> createState() => _Step3PageState();
}

class _Step3PageState extends ConsumerState<Step3Page> {
  bool _loading = false;
  ApiException? _error;

  Future<void> _submit() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref.read(assessmentFormProvider.notifier).submit();
      if (!mounted) return;
      context.go(Routes.assessmentResult);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e);
    } catch (_) {
      if (mounted) setState(() => _error = const ApiException('Unexpected error. Please try again.'));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _errorText(ApiException e) {
    // 502/503: the ML call failed and nothing was stored, so the attempt is not used up.
    if (e.code == 'ml_service_unavailable' ||
        e.code == 'ml_service_timeout' ||
        e.code == 'ml_service_error' ||
        e.code == 'invalid_ml_response') {
      return '${e.message}\nThis attempt was not counted, you can try again.';
    }
    return e.fullMessage;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = ref.watch(assessmentFormProvider);
    final n = ref.read(assessmentFormProvider.notifier);
    final limitReached = _error?.code == 'assessment_cooldown';

    return Scaffold(
      appBar: AssessmentTopBar(onBack: () => context.pop()),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const ProgressHeader(step: 3, stepTitle: 'Support & Pressure'),
            const SizedBox(height: 24),
            Text('Almost done',
                style: AppText.heading(24, c.textPrimary, ls: -0.36, h: 32 / 24)),
            const SizedBox(height: 4),
            Text('A few last questions about your support and the pressure around you.',
                style: AppText.body(14, c.textSecondary, h: 20 / 14)),
            const SizedBox(height: 24),
            SliderMetric(
              icon: Icons.groups_outlined,
              iconTone: Tone.indigo,
              badgeTone: Tone.gold,
              title: 'Social Support',
              subtitle: 'Friends, family & campus network',
              value: s.socialSupport,
              onChanged: n.setSupport,
            ),
            const SizedBox(height: 24),
            SliderMetric(
              icon: Icons.account_balance_wallet_outlined,
              iconTone: Tone.gold,
              badgeTone: Tone.blue,
              title: 'Financial Stress',
              subtitle: 'Money-related worries',
              value: s.financialStress,
              onChanged: n.setFinancial,
            ),
            const SizedBox(height: 24),
            SliderMetric(
              icon: Icons.family_restroom,
              iconTone: Tone.blue,
              badgeTone: Tone.blue,
              title: 'Family Expectations',
              subtitle: 'Pressure to meet family expectations',
              value: s.familyExpectation,
              onChanged: n.setFamily,
            ),
            const SizedBox(height: 24),
            if (_error != null) ...[
              ErrorBanner(message: _errorText(_error!)),
              const SizedBox(height: 16),
            ],
            AssessmentCta(
              label: _error != null && !limitReached ? 'Try Again' : 'Predict My Burnout Level',
              loading: _loading,
              onPressed: limitReached ? null : _submit,
            ),
            const SizedBox(height: 12),
            Center(
              child: Text('Screening tool only, not a medical diagnosis.',
                  style: AppText.body(11, c.textSecondary, w: FontWeight.w500, ls: 0.33, h: 14 / 11)),
            ),
          ],
        ),
      ),
    );
  }
}