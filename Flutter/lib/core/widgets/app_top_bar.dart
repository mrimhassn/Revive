import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../constants/app_assets.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';

class AppTopBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final VoidCallback? onProfile;
  final bool showBack;
  final bool showAlerts;
  final List<Widget> extraActions;

  const AppTopBar({
    super.key,
    required this.title,
    this.onProfile,
    this.showBack = false,
    this.showAlerts = true,
    this.extraActions = const [],
  });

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
      automaticallyImplyLeading: false,
      surfaceTintColor: Colors.transparent,
      backgroundColor: c.background.withValues(alpha: 0.85),
      flexibleSpace: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: const SizedBox.expand(),
        ),
      ),
      shape: dark ? Border(bottom: BorderSide(color: c.border.withValues(alpha: 0.6))) : null,
      leadingWidth: showBack ? 52 : null,
      leading: showBack
          ? IconButton(
        onPressed: () => context.canPop() ? context.pop() : context.go('/dashboard'),
        icon: Icon(Icons.chevron_left, size: 30, color: c.textPrimary),
      )
          : null,
      titleSpacing: showBack ? 0 : 20,
      title: Row(
        children: [
          Image.asset(
            AppAssets.logoSmall,
            width: 28,
            height: 28,
            errorBuilder: (_, __, ___) => Icon(Icons.monitor_heart_outlined, size: 24, color: c.primary),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(title,
                overflow: TextOverflow.ellipsis,
                style: AppText.heading(18, c.primary, ls: -0.09, h: 24 / 18)),
          ),
        ],
      ),
      actions: [
        ...extraActions,
        if (showAlerts)
          IconButton(
            onPressed: () => context.push('/alerts'),
            icon: Icon(Icons.notifications_none, size: 22, color: c.textPrimary),
          ),
        IconButton(
          onPressed: onProfile ?? () => context.go('/profile'),          icon: Icon(Icons.account_circle_outlined, size: 22, color: c.textPrimary),
        ),
        const SizedBox(width: 12),
      ],
    );
  }
}