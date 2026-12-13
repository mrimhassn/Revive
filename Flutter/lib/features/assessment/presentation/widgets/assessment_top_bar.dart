import 'dart:ui';
import 'package:flutter/material.dart';
import '../../../../core/constants/app_assets.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';

class AssessmentTopBar extends StatelessWidget implements PreferredSizeWidget {
  final VoidCallback onBack;
  const AssessmentTopBar({super.key, required this.onBack});

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final dark = context.isDark;
    return AppBar(
      toolbarHeight: 64,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      backgroundColor: c.background.withValues(alpha: dark ? 0.85 : 0.8),
      flexibleSpace: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: const SizedBox.expand(),
        ),
      ),
      shape: dark ? Border(bottom: BorderSide(color: c.border)) : null,
      leadingWidth: 52,
      leading: IconButton(
        onPressed: onBack,
        icon: Icon(Icons.chevron_left, size: 30, color: c.textPrimary),
      ),
      titleSpacing: 0,
      title: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Image.asset(
              AppAssets.logoSmall,
              width: 32,
              height: 32,
              errorBuilder: (_, __, ___) =>
                  Icon(Icons.monitor_heart_outlined, size: 28, color: c.primary),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text('Burnout Assessment',
                overflow: TextOverflow.ellipsis,
                style: AppText.heading(18, c.textPrimary, ls: -0.09, h: 24 / 18)),
          ),
        ],
      ),
      actions: [
        Container(
          width: 32,
          height: 32,
          margin: const EdgeInsets.only(right: 20),
          decoration: BoxDecoration(
            color: dark ? c.surface : Colors.black,
            shape: BoxShape.circle,
            border: dark ? Border.all(color: c.border) : null,
          ),
          child: Icon(Icons.person_outline, size: 14, color: dark ? const Color(0xFFFDF1CC) : Colors.white),
        ),
      ],
    );
  }
}