import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/theme/risk_palette.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../domain/entities/assessment_limits.dart';
import 'labeled_slider.dart';
import 'metric_card.dart';
import 'value_readout.dart';

String _fmt(double v) => v.toStringAsFixed(1);

/// Slider card. `isScore10` = a 0–10 scale, otherwise hours (0–24).
class SliderMetric extends StatelessWidget {
  final IconData icon;
  final Tone iconTone;
  final Tone badgeTone;
  final String title;
  final String subtitle;
  final double value;
  final bool isScore10;
  final ValueChanged<double> onChanged;

  const SliderMetric({
    super.key,
    required this.icon,
    required this.iconTone,
    required this.badgeTone,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    this.isScore10 = true,
  });

  @override
  Widget build(BuildContext context) {
    final max = isScore10 ? AssessmentLimits.score10Max : AssessmentLimits.hoursMax;
    final unit = isScore10 ? '/ 10' : 'hrs';
    return MetricCard(
      roundedSquareIcon: true,
      icon: icon,
      iconTone: iconTone,
      badgeTone: badgeTone,
      title: title,
      subtitle: subtitle,
      badge: '${_fmt(value)} $unit',
      child: Column(
        children: [
          ValueReadout(
            value: _fmt(value),
            unit: unit,
            range: isScore10 ? '0 – 10' : '0 – 24 hrs',
          ),
          const SizedBox(height: 12),
          LabeledSlider(
            value: value,
            min: 0,
            max: max,
            divisions: (max * 2).round(),
            onChanged: onChanged,
            labels: isScore10 ? const ['Low', 'High'] : const ['0', '24'],
          ),
        ],
      ),
    );
  }
}

/// Free numeric entry for depression_score / physical_activity.
/// TODO(A1/A2): no scale, unit or labels until the team documents them.
class NumericMetric extends StatefulWidget {
  final IconData icon;
  final Tone iconTone;
  final Tone badgeTone;
  final String title;
  final String subtitle;
  final double? value;
  final ValueChanged<double?> onChanged;
  final String? errorText;

  const NumericMetric({
    super.key,
    required this.icon,
    required this.iconTone,
    required this.badgeTone,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    this.errorText,
  });

  @override
  State<NumericMetric> createState() => _NumericMetricState();
}

class _NumericMetricState extends State<NumericMetric> {
  late final TextEditingController _c =
  TextEditingController(text: widget.value == null ? '' : widget.value.toString());

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MetricCard(
      roundedSquareIcon: true,
      icon: widget.icon,
      iconTone: widget.iconTone,
      badgeTone: widget.badgeTone,
      title: widget.title,
      subtitle: widget.subtitle,
      badge: widget.value == null ? '—' : _fmt(widget.value!),
      child: AppTextField(
        controller: _c,
        label: 'Value',
        hint: 'Enter a number',
        prefixIcon: Icons.edit_outlined,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
        maxLength: 7,
        errorText: widget.errorText,
        onChanged: (t) => widget.onChanged(double.tryParse(t.replaceAll(',', '.'))),
      ),
    );
  }
}

/// Technical guard only (A1/A2): finite number between 0 and 100.
/// depression_score / physical_activity: 0–10 per the backend FeatureLimits (A1/A2 still undocumented).
String? validateTechnicalGuard(double? v) {
  if (v == null) return 'Enter a value';
  if (v < 0 || v > AssessmentLimits.technicalGuardMax) return 'Must be between 0 and 10';
  return null;
}

class ErrorBanner extends StatelessWidget {
  final String message;
  final Widget? action;
  const ErrorBanner({super.key, required this.message, this.action});

  @override
  Widget build(BuildContext context) {
    final p = RiskPalette.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.riskStrip,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.error_outline, size: 16, color: p.riskStripFg),
              const SizedBox(width: 8),
              Expanded(
                child: Text(message,
                    style: AppText.body(12, p.riskStripFg, w: FontWeight.w500, ls: 0.24, h: 18 / 12)),
              ),
            ],
          ),
          if (action != null) ...[const SizedBox(height: 8), action!],
        ],
      ),
    );
  }
}