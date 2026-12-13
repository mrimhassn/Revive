import 'dart:ui';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';

class AppBottomNav extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;
  const AppBottomNav({super.key, required this.index, required this.onTap});

  static const _items = [
    (Icons.space_dashboard_outlined, 'Dashboard'),
    (Icons.tips_and_updates_outlined, 'Guidance'),
    (Icons.show_chart, 'Progress'),
    (Icons.person_outline, 'Profile'),
  ];
  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final dark = context.isDark;
    final activeColor = dark ? const Color(0xFFFDF1CC) : c.primary;
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: Container(
          decoration: BoxDecoration(
            color: c.background.withValues(alpha: 0.9),
            border: dark ? Border(top: BorderSide(color: c.border)) : null,
            boxShadow: [
              BoxShadow(
                color: dark ? const Color(0x66000000) : const Color(0x0A010736),
                offset: const Offset(0, -2),
                blurRadius: 12,
              ),
            ],
          ),
          child: SafeArea(
            top: false,
            child: SizedBox(
              height: 64,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: List.generate(_items.length, (i) {
                  final active = i == index;
                  final color = active ? activeColor : c.navInactive;
                  return InkWell(
                    onTap: () => onTap(i),
                    borderRadius: BorderRadius.circular(12),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minWidth: 56, minHeight: 48),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(_items[i].$1, size: 22, color: color),
                          const SizedBox(height: 2),
                          Text(_items[i].$2,
                              style: AppText.body(11, color, w: FontWeight.w500, ls: 0.33, h: 14 / 11)),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        ),
      ),
    );
  }
}