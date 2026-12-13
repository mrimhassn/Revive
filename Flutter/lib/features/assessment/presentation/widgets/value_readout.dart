import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';

class ValueReadout extends StatelessWidget {
  final String value;
  final String unit;
  final String? range;
  const ValueReadout({super.key, required this.value, required this.unit, this.range});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final big = context.isDark ? Colors.white : c.primary;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(value,
            style: AppText.heading(28, big, ls: -0.56, h: 36 / 28).copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(width: 4),
        Text(unit, style: AppText.body(14, c.textSecondary, w: FontWeight.w600, ls: 0.14, h: 20 / 14)),
        const Spacer(),
        if (range != null)
          Text(range!, style: AppText.body(11, c.textSecondary, w: FontWeight.w500, ls: 0.33, h: 14 / 11)),
      ],
    );
  }
}