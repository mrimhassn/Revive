import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';

class DisclaimerFooter extends StatelessWidget {
  const DisclaimerFooter({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.spa_outlined, size: 13, color: c.textMuted),
        const SizedBox(width: 4),
        Flexible(
          child: Text('Screening tool only, not a medical diagnosis',
              style: AppText.body(12, c.textMuted, h: 18 / 12)),
        ),
      ],
    );
  }
}