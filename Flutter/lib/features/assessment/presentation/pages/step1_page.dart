import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../providers/assessment_provider.dart';
import '../widgets/assessment_cta.dart';
import '../widgets/assessment_inputs.dart';
import '../widgets/assessment_top_bar.dart';
import '../widgets/metric_card.dart';
import '../widgets/progress_header.dart';

class Step1Page extends ConsumerStatefulWidget {
  const Step1Page({super.key});

  @override
  ConsumerState<Step1Page> createState() => _Step1PageState();
}

class _Step1PageState extends ConsumerState<Step1Page> {
  String? _paError;

  void _next() {
    final err = validateTechnicalGuard(ref.read(assessmentFormProvider).physicalActivity);
    setState(() => _paError = err);
    if (err == null) context.push(Routes.assessmentStep2);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = ref.watch(assessmentFormProvider);
    final n = ref.read(assessmentFormProvider.notifier);

    return Scaffold(
      appBar: AssessmentTopBar(
        onBack: () => context.canPop() ? context.pop() : context.go(Routes.dashboard),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        child: Column(
          children: [
            const ProgressHeader(step: 1, stepTitle: 'Daily Rhythm'),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: Text('Share your typical day so we can tailor your burnout check-in.',
                  style: AppText.body(14, c.textSecondary, h: 20 / 14)),
            ),
            const SizedBox(height: 24),
            SliderMetric(
              icon: Icons.menu_book_outlined,
              iconTone: Tone.blue,
              badgeTone: Tone.gold,
              title: 'Daily Study Hours',
              subtitle: 'Classes, reading & self-study',
              isScore10: false,
              value: s.studyHoursPerDay,
              onChanged: n.setStudy,
            ),
            const SizedBox(height: 24),
            SliderMetric(
              icon: Icons.bedtime_outlined,
              iconTone: Tone.indigo,
              badgeTone: Tone.blue,
              title: 'Daily Sleep Hours',
              subtitle: 'Average rest per night',
              isScore10: false,
              value: s.sleepHours,
              onChanged: n.setSleep,
            ),
            const SizedBox(height: 24),
            NumericMetric(
              icon: Icons.directions_run,
              iconTone: Tone.gold,
              badgeTone: Tone.gold,
              title: 'Physical Activity',
              subtitle: 'Enter your value',
              value: s.physicalActivity,
              errorText: _paError,
              onChanged: n.setPhysicalActivity, // TODO(A2): add the unit once documented
            ),
            const SizedBox(height: 32),
            AssessmentCta(label: 'Continue', onPressed: _next),
          ],
        ),
      ),
    );
  }
}