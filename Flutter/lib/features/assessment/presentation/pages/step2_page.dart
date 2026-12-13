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

class Step2Page extends ConsumerStatefulWidget {
  const Step2Page({super.key});

  @override
  ConsumerState<Step2Page> createState() => _Step2PageState();
}

class _Step2PageState extends ConsumerState<Step2Page> {
  String? _depError;

  void _next() {
    final err = validateTechnicalGuard(ref.read(assessmentFormProvider).depressionScore);
    setState(() => _depError = err);
    if (err == null) context.push(Routes.assessmentStep3);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = ref.watch(assessmentFormProvider);
    final n = ref.read(assessmentFormProvider.notifier);

    return Scaffold(
      appBar: AssessmentTopBar(onBack: () => context.pop()),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const ProgressHeader(step: 2, stepTitle: 'Stress & Mood'),
            const SizedBox(height: 24),
            Text('How are things feeling right now?',
                style: AppText.heading(24, c.textPrimary, ls: -0.36, h: 32 / 24)),
            const SizedBox(height: 4),
            Text('Your honest answers help ReVive give you a more useful result.',
                style: AppText.body(14, c.textSecondary, h: 20 / 14)),
            const SizedBox(height: 24),
            SliderMetric(
              icon: Icons.spa_outlined,
              iconTone: Tone.gold,
              badgeTone: Tone.blue,
              title: 'Stress Level',
              subtitle: 'Current mental & physical tension',
              value: s.stressLevel,
              onChanged: n.setStress,
            ),
            const SizedBox(height: 24),
            SliderMetric(
              icon: Icons.psychology_outlined,
              iconTone: Tone.blue,
              badgeTone: Tone.blue,
              title: 'Anxiety Score',
              subtitle: 'How anxious you have been feeling',
              value: s.anxietyScore,
              onChanged: n.setAnxiety,
            ),
            const SizedBox(height: 24),
            NumericMetric(
              icon: Icons.mood_bad_outlined,
              iconTone: Tone.indigo,
              badgeTone: Tone.gold,
              title: 'Depression Score',
              subtitle: 'Enter your value',
              value: s.depressionScore,
              errorText: _depError,
              onChanged: n.setDepression, // TODO(A1): add scale/label once documented
            ),
            const SizedBox(height: 24),
            SliderMetric(
              icon: Icons.event_note_outlined,
              iconTone: Tone.gold,
              badgeTone: Tone.gold,
              title: 'Exam Pressure',
              subtitle: 'Pressure from exams & deadlines',
              value: s.examPressure,
              onChanged: n.setExam,
            ),
            const SizedBox(height: 32),
            AssessmentCta(label: 'Continue', onPressed: _next),
          ],
        ),
      ),
    );
  }
}