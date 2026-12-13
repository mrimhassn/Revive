import 'package:flutter/material.dart' hide Ink;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../alerts/presentation/providers/alerts_provider.dart';
import '../../../assessment/presentation/widgets/assessment_inputs.dart' show ErrorBanner;
import '../../../assessment/presentation/widgets/labeled_slider.dart';
import '../../../assessment/presentation/widgets/value_readout.dart';
import '../../../dashboard/presentation/providers/dashboard_provider.dart';
import '../../../progress/presentation/providers/progress_provider.dart';
import '../providers/check_in_provider.dart';
import '../widgets/check_in_top_bar.dart';
import '../widgets/log_widgets.dart';

class CheckInPage extends ConsumerStatefulWidget {
  const CheckInPage({super.key});

  @override
  ConsumerState<CheckInPage> createState() => _CheckInPageState();
}

class _CheckInPageState extends ConsumerState<CheckInPage> {
  final _notes = TextEditingController();
  bool _loading = true; // prefill
  bool _saving = false;
  bool _existing = false;
  ApiException? _error;

  static const _moodLabels = ['Very low', 'Low', 'Okay', 'Good', 'Great'];
  static const _moodIcons = [
    Icons.sentiment_very_dissatisfied,
    Icons.sentiment_dissatisfied,
    Icons.sentiment_neutral,
    Icons.sentiment_satisfied,
    Icons.sentiment_very_satisfied,
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _prefill());
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  void _close() => context.canPop() ? context.pop() : context.go('/dashboard');

  Future<void> _prefill() async {
    final n = ref.read(checkInFormProvider.notifier);
    n.reset();
    try {
      final today = await n.loadToday();
      if (!mounted) return;
      if (today != null) {
        n.setAll(today.entry);
        _notes.text = today.entry.notes;
        _existing = true;
      }
    } on ApiException catch (e) {
      if (mounted) _error = e;
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final r = await ref.read(checkInFormProvider.notifier).save();
      ref.invalidate(dashboardProvider);
      ref.invalidate(alertsProvider);
      ref.invalidate(logHistoryProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(r.created ? 'Check-in saved' : 'Check-in updated')),
      );
      _close();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e);
    } catch (_) {
      if (mounted) setState(() => _error = const ApiException('Unexpected error. Please try again.'));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final dark = context.isDark;
    final ink = Ink.of(context);
    final s = ref.watch(checkInFormProvider);
    final n = ref.read(checkInFormProvider.notifier);

    return Scaffold(
      appBar: CheckInTopBar(onBack: _close, onClose: _close),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('DAILY CHECK-IN',
                style: AppText.body(11, c.link, w: FontWeight.w500, ls: 1.1, h: 14 / 11)),
            const SizedBox(height: 4),
            Text('How was your day?',
                style: AppText.heading(28, dark ? Colors.white : Colors.black, ls: -0.7, h: 36 / 28)
                    .copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(
              _existing
                  ? "You've already checked in today. Saving will update it."
                  : 'One quick check-in per day helps ReVive keep track of how you are doing.',
              style: AppText.body(14, c.textSecondary, h: 20 / 14),
            ),
            const SizedBox(height: 24),

            // Mood
            LogCard(
              icon: Icons.mood,
              iconBg: const Color(0xFFEEE2BE),
              title: 'Mood',
              trailing: Text(_moodLabels[s.mood - 1],
                  style: AppText.body(12, c.link, w: FontWeight.w600, ls: 0.24, h: 16 / 12)),
              children: [
                Row(
                  children: [
                    for (var i = 1; i <= 5; i++) ...[
                      Expanded(
                        child: GestureDetector(
                          onTap: () => n.setMood(i),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              color: i == s.mood ? ink.filled : ink.soft,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(_moodIcons[i - 1],
                                size: 22, color: i == s.mood ? ink.onFilled : ink.onSoft),
                          ),
                        ),
                      ),
                      if (i != 5) const SizedBox(width: 4),
                    ],
                  ],
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Sleep
            LogCard(
              icon: Icons.bedtime_outlined,
              iconBg: const Color(0xFFDAE2FF),
              title: 'Sleep',
              trailing: Text('0 – 24 hrs',
                  style: AppText.body(11, c.textSecondary, w: FontWeight.w500, ls: 0.33, h: 14 / 11)),
              children: [
                NumberStepper(
                  value: s.sleepHours.toStringAsFixed(1),
                  unit: 'hrs',
                  onMinus: () => n.setSleep(s.sleepHours - 0.5),
                  onPlus: () => n.setSleep(s.sleepHours + 0.5),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Study
            LogCard(
              icon: Icons.menu_book_outlined,
              iconBg: const Color(0xFFEEE2BE),
              title: 'Study Hours',
              trailing: Text('0 – 24 hrs',
                  style: AppText.body(11, c.textSecondary, w: FontWeight.w500, ls: 0.33, h: 14 / 11)),
              children: [
                NumberStepper(
                  value: s.studyHours.toStringAsFixed(1),
                  unit: 'hrs',
                  onMinus: () => n.setStudy(s.studyHours - 0.5),
                  onPlus: () => n.setStudy(s.studyHours + 0.5),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Stress
            LogCard(
              icon: Icons.spa_outlined,
              iconBg: const Color(0xFFB1C5FF),
              title: 'Stress Level',
              trailing: Text('0 – 10',
                  style: AppText.body(11, c.textSecondary, w: FontWeight.w500, ls: 0.33, h: 14 / 11)),
              children: [
                ValueReadout(value: s.stressLevel.toStringAsFixed(1), unit: '/ 10'),
                LabeledSlider(
                  value: s.stressLevel,
                  min: 0,
                  max: 10,
                  divisions: 20,
                  onChanged: n.setStress,
                  labels: const ['Calm', 'Very stressed'],
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Tasks
            LogCard(
              icon: Icons.task_alt,
              iconBg: c.pill,
              title: 'Tasks Today',
              trailing: const SizedBox.shrink(),
              children: [
                NumberStepper(
                  value: '${s.tasksCount}',
                  unit: 'tasks',
                  onMinus: () => n.setTasks(s.tasksCount - 1),
                  onPlus: () => n.setTasks(s.tasksCount + 1),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Notes
            AppTextField(
              controller: _notes,
              label: 'Notes (optional)',
              hint: 'Anything you want to remember about today',
              prefixIcon: Icons.notes,
              maxLength: 500,
              maxLines: 4,
              keyboardType: TextInputType.multiline,
              onChanged: n.setNotes,
            ),
            const SizedBox(height: 24),

            if (_error != null) ...[
              ErrorBanner(message: _error!.fullMessage),
              const SizedBox(height: 16),
            ],

            GestureDetector(
              onTap: _saving ? null : _save,
              child: Container(
                height: 56,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: ink.filled,
                  borderRadius: BorderRadius.circular(9999),
                  boxShadow: const [
                    BoxShadow(color: Color(0x1A000000), offset: Offset(0, 4), blurRadius: 6, spreadRadius: -1),
                  ],
                ),
                child: Center(
                  child: _saving
                      ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: ink.onFilled))
                      : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_existing ? 'Update Check-In' : 'Save Check-In',
                          style: AppText.body(14, ink.onFilled, w: FontWeight.w600, ls: 0.14)),
                      const SizedBox(width: 8),
                      Icon(Icons.check_circle_outline, size: 16, color: ink.onFilled),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}