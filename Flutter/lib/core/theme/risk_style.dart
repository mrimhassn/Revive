import 'package:flutter/material.dart';
import '../models/risk_level.dart';
import 'app_colors.dart';

class RiskStyle {
  final Color bg;
  final Color fg;
  final IconData icon;
  final String text;
  const RiskStyle(this.bg, this.fg, this.icon, this.text);

  static RiskStyle of(BuildContext context, RiskLevel l) {
    final dark = context.isDark;
    switch (l) {
      case RiskLevel.low:
        return RiskStyle(
          dark ? context.colors.chipBg : const Color(0xFFDAE2FF),
          dark ? const Color(0xFFFDF1CC) : const Color(0xFF001946),
          Icons.check_circle_outline,
          'Your answers suggest a lower level of burnout risk right now. Keep up the habits that are working for you.',
        );
      case RiskLevel.medium:
        return RiskStyle(
          dark ? const Color(0x26FDF1CC) : const Color(0xFFEEE2BE),
          dark ? const Color(0xFFFDF1CC) : const Color(0xFF211B05),
          Icons.info_outline,
          'Your answers suggest a moderate level of burnout risk. Small changes to sleep, study pacing and rest can help.',
        );
      case RiskLevel.high:
        return RiskStyle(
          dark ? const Color(0x26FF8A8A) : const Color(0xFFFFDAD6),
          dark ? const Color(0xFFFF8A8A) : const Color(0xFF93000A),
          Icons.warning_amber_rounded,
          'Your answers suggest a higher level of burnout risk. Consider talking to someone you trust or your campus counseling or advising service.',
        );
    }
  }
}