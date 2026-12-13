import 'dart:ui';
import 'package:flutter/material.dart';
import '../../../../core/constants/app_assets.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';

class CheckInTopBar extends StatelessWidget implements PreferredSizeWidget {
  final VoidCallback onBack;
  final VoidCallback onClose;
  const CheckInTopBar({super.key, required this.onBack, required this.onClose});

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AppBar(
      toolbarHeight: 64,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      backgroundColor: c.background.withValues(alpha: 0.8),
      flexibleSpace: ClipRect(
        child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24), child: const SizedBox.expand()),
      ),
      shape: context.isDark ? Border(bottom: BorderSide(color: c.border)) : null,
      leadingWidth: 52,
      leading: IconButton(
        onPressed: onBack,
        icon: Icon(Icons.chevron_left, size: 30, color: c.textPrimary),
      ),
      titleSpacing: 0,
      title: Row(
        children: [
          Image.asset(
            AppAssets.logoSmall,
            width: 28,
            height: 28,
            errorBuilder: (_, __, ___) => Icon(Icons.monitor_heart_outlined, size: 24, color: c.primary),
          ),
          const SizedBox(width: 8),
          Text('Daily Logging', style: AppText.heading(18, c.textPrimary, ls: -0.09, h: 24 / 18)),
        ],
      ),
      actions: [
        IconButton(onPressed: onClose, icon: Icon(Icons.close, size: 20, color: c.textPrimary)),
        const SizedBox(width: 12),
      ],
    );
  }
}