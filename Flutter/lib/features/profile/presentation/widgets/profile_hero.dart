import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/utils/date_labels.dart';
import '../../domain/entities/user_profile.dart';
import 'settings_kit.dart';

class ProfileHero extends StatelessWidget {
  final UserProfile p;
  const ProfileHero({super.key, required this.p});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final dark = context.isDark;
    return SettingsCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: c.background,
              shape: BoxShape.circle,
              border: Border.all(
                  color: dark ? const Color(0x4DFDF1CC) : const Color(0x26010736), width: 2),
            ),
            alignment: Alignment.center,
            child: Text(p.initial,
                style: AppText.heading(32, context.ink, ls: -0.6, h: 40 / 32)
                    .copyWith(fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.fullName,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.heading(22, context.ink, ls: -0.3, h: 28 / 22)
                        .copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(p.email,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body(13, c.textSecondary, h: 18 / 13)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    StatusChip('Year ${p.academicYear}'),
                    StatusChip('Age ${p.age}'),
                    StatusChip('Since ${monthYear(p.createdAt.toLocal())}'),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}