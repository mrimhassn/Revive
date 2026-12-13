import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/app_card.dart';

/// Ink colors for this screen (design uses pure black in light mode).
class Ink {
  final Color filled, onFilled, soft, onSoft;
  const Ink(this.filled, this.onFilled, this.soft, this.onSoft);

  static Ink of(BuildContext context) {
    final c = context.colors;
    if (context.isDark) {
      return Ink(const Color(0xFFFDF1CC), const Color(0xFF010736), c.chipBg, const Color(0xFFFDF1CC));
    }
    return const Ink(Colors.black, Colors.white, Color(0xFFEFEEEA), Color(0xFF1B1C1A));
  }
}

class LogCard extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final String title;
  final Widget trailing;
  final List<Widget> children;

  const LogCard({
    super.key,
    required this.icon,
    required this.iconBg,
    required this.title,
    required this.trailing,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final dark = context.isDark;
    return AppCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(color: dark ? c.chipBg : iconBg, shape: BoxShape.circle),
                child: Icon(icon, size: 15, color: dark ? const Color(0xFFFDF1CC) : c.primary),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(title,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.heading(18, c.textPrimary, ls: -0.09, h: 24 / 18)),
              ),
              const SizedBox(width: 8),
              trailing,
            ],
          ),
          for (final w in children) ...[const SizedBox(height: 16), w],
        ],
      ),
    );
  }
}

class NumberStepper extends StatelessWidget {
  final String value;
  final String unit;
  final VoidCallback onMinus;
  final VoidCallback onPlus;
  const NumberStepper({
    super.key,
    required this.value,
    required this.unit,
    required this.onMinus,
    required this.onPlus,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final ink = Ink.of(context);
    final big = context.isDark ? Colors.white : Colors.black;

    Widget btn(IconData i, VoidCallback f, bool filled) => GestureDetector(
      onTap: f,
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: filled ? ink.filled : ink.soft,
          shape: BoxShape.circle,
        ),
        child: Icon(i, size: 16, color: filled ? ink.onFilled : ink.onSoft),
      ),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          btn(Icons.remove, onMinus, false),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(value,
                  style: AppText.heading(36, big, ls: -0.9, h: 44 / 36).copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(width: 4),
              Text(unit, style: AppText.heading(18, c.textSecondary, ls: -0.09, h: 24 / 18)),
            ],
          ),
          btn(Icons.add, onPlus, true),
        ],
      ),
    );
  }
}

