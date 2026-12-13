import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/utils/date_labels.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../check_in/domain/entities/check_in_entry.dart';

IconData moodIcon(int mood) => switch (mood) {
  1 => Icons.sentiment_very_dissatisfied,
  2 => Icons.sentiment_dissatisfied,
  3 => Icons.sentiment_neutral,
  4 => Icons.sentiment_satisfied,
  _ => Icons.sentiment_very_satisfied,
};

class LogHistoryCard extends StatelessWidget {
  final DailyLog log;
  const LogHistoryCard({super.key, required this.log});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final dark = context.isDark;
    final e = log.entry;

    Widget chip(String t) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: dark ? c.chipBg : c.pill,
        borderRadius: BorderRadius.circular(9999),
      ),
      child: Text(t,
          style: AppText.body(11, dark ? const Color(0xFFFDF1CC) : c.textSecondary,
              w: FontWeight.w500, ls: 0.33)),
    );

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(moodIcon(e.mood), size: 24, color: dark ? const Color(0xFFFDF1CC) : c.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(prettyDate(log.localDate),
                    style: AppText.body(15, c.textPrimary, w: FontWeight.w600, ls: 0.1)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              chip('Sleep ${e.sleepHours.toStringAsFixed(1)} h'),
              chip('Study ${e.studyHours.toStringAsFixed(1)} h'),
              chip('Stress ${e.stressLevel.toStringAsFixed(1)}'),
              chip('${e.tasksCount} tasks'),
            ],
          ),
          if (e.notes.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(e.notes, style: AppText.body(13, c.textSecondary, h: 19 / 13)),
          ],
        ],
      ),
    );
  }
}