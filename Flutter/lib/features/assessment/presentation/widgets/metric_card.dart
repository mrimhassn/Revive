import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/app_card.dart';

enum Tone { gold, blue, indigo }

class MetricCard extends StatelessWidget {
  final IconData icon;
  final Tone iconTone;
  final Tone badgeTone;
  final bool roundedSquareIcon; // step 1 = rounded square, step 2 = circle
  final String title;
  final String subtitle;
  final String badge;
  final Widget child;

  const MetricCard({
    super.key,
    required this.icon,
    required this.iconTone,
    required this.badgeTone,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.child,
    this.roundedSquareIcon = false,
  });

  static Color _bg(Tone t) => switch (t) {
    Tone.gold => const Color(0xFFEEE2BE),
    Tone.blue => const Color(0xFFDAE2FF),
    Tone.indigo => const Color(0xFFDEE0FF),
  };

  static Color _fg(Tone t) =>
      t == Tone.gold ? const Color(0xFF211B05) : const Color(0xFF001946);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final dark = context.isDark;
    const gold = Color(0xFFFDF1CC);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: dark ? c.chipBg : _bg(iconTone),
                  shape: roundedSquareIcon ? BoxShape.rectangle : BoxShape.circle,
                  borderRadius: roundedSquareIcon ? BorderRadius.circular(12) : null,
                ),
                child: Icon(icon, size: 18, color: dark ? gold : c.primary),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppText.heading(18, c.textPrimary, ls: -0.09, h: 24 / 18)),
                    Text(subtitle, style: AppText.body(12, c.textSecondary, h: 18 / 12)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: dark ? c.chipBg : _bg(badgeTone),
                  borderRadius: BorderRadius.circular(9999),
                ),
                child: Text(badge,
                    style: AppText.body(12, dark ? gold : _fg(badgeTone),
                        w: FontWeight.w500, ls: 0.24, h: 16 / 12)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}