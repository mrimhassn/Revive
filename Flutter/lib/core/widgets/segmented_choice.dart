import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';

class SegmentedChoice extends StatelessWidget {
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onChanged;
  final bool large; // true for the 1–5 rating (14 semibold)

  const SegmentedChoice({
    super.key,
    required this.labels,
    required this.selected,
    required this.onChanged,
    this.large = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final dark = context.isDark;
    final selBg = dark ? const Color(0xFFFDF1CC) : c.primary;
    final selFg = dark ? const Color(0xFF010736) : c.accent;

    return Container(
      padding: EdgeInsets.all(dark ? 5 : 4),
      decoration: BoxDecoration(
        color: dark ? c.background : c.surfaceVariant,
        borderRadius: BorderRadius.circular(9999),
        border: dark ? Border.all(color: c.border) : null,
      ),
      child: Row(
        children: List.generate(labels.length, (i) {
          final on = i == selected;
          final style = large
              ? AppText.body(14, on ? selFg : c.textSecondary, w: FontWeight.w600, ls: 0.14, h: 20 / 14)
              : AppText.body(12, on ? selFg : c.textSecondary, w: FontWeight.w500, ls: 0.24, h: 16 / 12);
          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onChanged(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(vertical: 8),
                margin: EdgeInsets.only(right: i == labels.length - 1 ? 0 : 4),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: on ? selBg : Colors.transparent,
                  borderRadius: BorderRadius.circular(9999),
                  boxShadow: on
                      ? const [BoxShadow(color: Color(0x0D000000), offset: Offset(0, 1), blurRadius: 1)]
                      : null,
                ),
                child: Text(labels[i], style: style),
              ),
            ),
          );
        }),
      ),
    );
  }
}