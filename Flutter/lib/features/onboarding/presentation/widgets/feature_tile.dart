import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/app_card.dart';

class FeatureTile extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final String title;
  final String subtitle;

  const FeatureTile({
    super.key,
    required this.icon,
    required this.iconBg,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: iconBg,
              shape: BoxShape.circle,
              border: isDark ? Border.all(color: c.border) : null,
            ),
            child: Icon(icon, size: 18, color: isDark ? const Color(0xFFFDF1CC) : c.primary),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: AppText.body(14, c.textPrimary, w: FontWeight.w600, ls: 0.14, h: 20 / 14)),
                Text(subtitle, style: AppText.body(12, c.textSecondary, h: 18 / 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}