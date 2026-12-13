import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/revive_logo.dart';

class AuthHeader extends StatelessWidget {
  const AuthHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      children: [
        const SizedBox(height: 16),
        const ReViveLogo(),
        const SizedBox(height: 8),
        Text('ReVive', style: AppText.heading(24, c.textPrimary, ls: -0.6, h: 32 / 24)),
        const SizedBox(height: 4),
        Text('STUDENT BURNOUT RECOVERY',
            style: AppText.body(11, c.textMuted, w: FontWeight.w500, ls: 1.1, h: 14 / 11)),
      ],
    );
  }
}