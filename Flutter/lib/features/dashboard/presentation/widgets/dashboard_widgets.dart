import 'package:flutter/material.dart';
import '../../../../core/models/risk_level.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/theme/risk_style.dart';
import '../../../../core/utils/date_labels.dart';
import '../../../../core/widgets/app_card.dart';

class RiskCard extends StatelessWidget {
  final RiskLevel? level;
  final DateTime? assessedAt;
  final VoidCallback onStart;
  final VoidCallback onViewGuidance;

  const RiskCard({
    super.key,
    required this.level,
    required this.assessedAt,
    required this.onStart,
    required this.onViewGuidance,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final dark = context.isDark;

    if (level == null) {
      return AppCard(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.insights_outlined, size: 20, color: c.textPrimary),
                const SizedBox(width: 8),
                Text('No assessment yet',
                    style: AppText.heading(18, c.textPrimary, ls: -0.09, h: 24 / 18)),
              ],
            ),
            const SizedBox(height: 8),
            Text('Take your first assessment to see your burnout risk level and get guidance.',
                style: AppText.body(14, c.textSecondary, h: 21 / 14)),
            const SizedBox(height: 16),
            _Button(label: 'Start Assessment', onTap: onStart, filled: true),
          ],
        ),
      );
    }

    final st = RiskStyle.of(context, level!);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: st.bg,
        borderRadius: BorderRadius.circular(12),
        border: dark ? Border.all(color: st.fg.withValues(alpha: 0.3)) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('YOUR LATEST RESULT',
              style: AppText.body(11, st.fg.withValues(alpha: 0.8), w: FontWeight.w500, ls: 0.55)),
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(st.icon, size: 24, color: st.fg),
              const SizedBox(width: 8),
              Expanded(
                child: Text('${level!.label} burnout risk',
                    style: AppText.heading(22, st.fg, ls: -0.2, h: 28 / 22)),
              ),
            ],
          ),
          if (assessedAt != null) ...[
            const SizedBox(height: 4),
            Text('Assessed ${dayAgoLabel(assessedAt!)}',
                style: AppText.body(12, st.fg.withValues(alpha: 0.8), w: FontWeight.w500, ls: 0.24)),
          ],
          const SizedBox(height: 16),
          _Button(label: 'View guidance', onTap: onViewGuidance, filled: true, onColored: st.fg),
        ],
      ),
    );
  }
}
class _Button extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final bool filled;
  final Color? onColored;
  const _Button({required this.label, required this.onTap, this.filled = true, this.onColored});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final dark = context.isDark;
    final bg = onColored ?? (dark ? const Color(0xFFFDF1CC) : c.primary);
    final fg = onColored != null
        ? (dark ? const Color(0xFF010736) : Colors.white)
        : (dark ? const Color(0xFF010736) : Colors.white);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 44,
        width: double.infinity,
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(9999)),
        alignment: Alignment.center,
        child: Text(label, style: AppText.body(14, fg, w: FontWeight.w600, ls: 0.14)),
      ),
    );
  }
}

class ActionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool done;
  final VoidCallback onTap;

  const ActionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.done,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final dark = context.isDark;
    return GestureDetector(
      onTap: onTap,
      child: AppCard(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: dark ? c.chipBg : (done ? const Color(0xFFDAE2FF) : const Color(0xFFEEE2BE)),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 20, color: dark ? const Color(0xFFFDF1CC) : c.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppText.body(15, c.textPrimary, w: FontWeight.w600, ls: 0.1)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: AppText.body(12, c.textSecondary, h: 18 / 12)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(done ? Icons.check_circle : Icons.chevron_right,
                size: 22, color: done ? c.link : c.hint),
          ],
        ),
      ),
    );
  }
}

class AlertsRow extends StatelessWidget {
  final int count;
  final VoidCallback onTap;
  const AlertsRow({super.key, required this.count, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final dark = context.isDark;
    final active = count > 0;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: active
              ? (dark ? const Color(0x26FDF1CC) : const Color(0xFFEEE2BE))
              : (dark ? c.surface : c.surfaceVariant),
          borderRadius: BorderRadius.circular(12),
          border: dark ? Border.all(color: c.border) : null,
        ),
        child: Row(
          children: [
            Icon(Icons.notifications_none, size: 20, color: c.textPrimary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                active ? '$count unread ${count == 1 ? 'alert' : 'alerts'}' : 'No new alerts',
                style: AppText.body(14, c.textPrimary, w: FontWeight.w500, ls: 0.14),
              ),
            ),
            Icon(Icons.chevron_right, size: 20, color: c.hint),
          ],
        ),
      ),
    );
  }
}