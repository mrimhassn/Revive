import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../assessment/domain/entities/assessment_result.dart';

class GuidanceCard extends StatelessWidget {
  final GuidanceItem g;
  const GuidanceCard({super.key, required this.g});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final dark = context.isDark;
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: dark ? c.chipBg : const Color(0xFFDAE2FF),
              borderRadius: BorderRadius.circular(9999),
            ),
            child: Text(g.category.toUpperCase(),
                style: AppText.body(11, dark ? const Color(0xFFFDF1CC) : const Color(0xFF001946),
                    w: FontWeight.w500, ls: 0.55, h: 14 / 11)),
          ),
          const SizedBox(height: 8),
          Text(g.title, style: AppText.heading(16, c.textPrimary, ls: -0.09, h: 22 / 16)),
          const SizedBox(height: 4),
          Text(g.content, style: AppText.body(13, c.textSecondary, h: 19 / 13)),
        ],
      ),
    );
  }
}