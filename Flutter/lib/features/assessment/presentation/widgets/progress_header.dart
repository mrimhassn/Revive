import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';

class ProgressHeader extends StatelessWidget {
  final int step;
  final int total;
  final String stepTitle;
  const ProgressHeader({super.key, required this.step, this.total = 3, required this.stepTitle});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final dark = context.isDark;
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('STEP $step OF $total',
                style: AppText.body(12, c.link, w: FontWeight.w500, ls: 0.6, h: 16 / 12)),
            Flexible(
              child: Text(stepTitle,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body(12, dark ? const Color(0xFFFDF1CC) : c.primary,
                      w: FontWeight.w500, ls: 0.24, h: 16 / 12)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          height: 8,
          width: double.infinity,
          decoration: BoxDecoration(
            color: dark ? c.surface : c.pill,
            borderRadius: BorderRadius.circular(9999),
            border: dark ? Border.all(color: c.border) : null,
          ),
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: step / total,
            child: Container(
              decoration: BoxDecoration(
                color: dark ? const Color(0xFFFDF1CC) : c.primary,
                borderRadius: BorderRadius.circular(9999),
              ),
            ),
          ),
        ),
      ],
    );
  }
}