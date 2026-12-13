import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/utils/date_labels.dart';
import '../../domain/entities/alerts_overview.dart';

/// One card per alert type: shows the newest alert and how many earlier ones exist.
class AlertGroupCard extends StatelessWidget {
  final List<AlertItem> group; // newest first
  final VoidCallback onTap; // mark the whole group as read
  final VoidCallback onAction;

  const AlertGroupCard({super.key, required this.group, required this.onTap, required this.onAction});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final dark = context.isDark;
    final a = group.first;
    final unread = group.any((e) => !e.isRead);
    final isLog = a.type == AlertType.dailyLog;
    final earlier = group.length - 1;

    final iconBg = dark ? c.chipBg : (isLog ? const Color(0xFFEEE2BE) : const Color(0xFFDAE2FF));
    final icon = isLog ? Icons.edit_note : Icons.assignment_outlined;
    final title = isLog ? 'Daily check-in' : 'Burnout assessment';
    final actionLabel = isLog ? 'Do check-in' : 'Take assessment';

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: unread
                ? (dark ? const Color(0x66FDF1CC) : c.secondary.withValues(alpha: 0.5))
                : (dark ? c.border : const Color(0xFFE3E2DF)),
          ),
          boxShadow: const [BoxShadow(color: Color(0x0D000000), offset: Offset(0, 1), blurRadius: 2)],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(10)),
                  child: Icon(icon, size: 20, color: dark ? const Color(0xFFFDF1CC) : c.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(title, style: AppText.body(14, c.textPrimary, w: FontWeight.w600, ls: 0.14)),
                          if (unread) ...[
                            const SizedBox(width: 6),
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                  color: dark ? const Color(0xFFFDF1CC) : c.secondary, shape: BoxShape.circle),
                            ),
                          ],
                        ],
                      ),
                      Text(relativeTime(a.createdAt),
                          style: AppText.body(11, c.hint, w: FontWeight.w500, ls: 0.33)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(a.message, style: AppText.body(14, c.textSecondary, h: 21 / 14)),
            if (earlier > 0) ...[
              const SizedBox(height: 6),
              Text('+$earlier earlier ${earlier == 1 ? 'reminder' : 'reminders'}',
                  style: AppText.body(11, c.textSecondary, w: FontWeight.w500, ls: 0.33)),
            ],
            const SizedBox(height: 12),
            GestureDetector(
              onTap: onAction,
              child: Container(
                height: 40,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: dark ? const Color(0xFFFDF1CC) : c.primary,
                  borderRadius: BorderRadius.circular(9999),
                ),
                alignment: Alignment.center,
                child: Text(actionLabel,
                    style: AppText.body(13, dark ? const Color(0xFF010736) : Colors.white,
                        w: FontWeight.w600, ls: 0.14)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}