import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';

class PillTabs extends StatelessWidget {
  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;
  const PillTabs({super.key, required this.labels, required this.index, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final dark = context.isDark;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: dark ? c.surface : c.surfaceVariant,
        borderRadius: BorderRadius.circular(9999),
        border: dark ? Border.all(color: c.border) : null,
        boxShadow: const [BoxShadow(color: Color(0x0D000000), offset: Offset(0, 1), blurRadius: 1)],
      ),
      child: Row(
        children: List.generate(labels.length, (i) {
          final on = i == index;
          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onChanged(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(vertical: 6),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: on ? (dark ? const Color(0xFFFDF1CC) : Colors.white) : Colors.transparent,
                  borderRadius: BorderRadius.circular(9999),
                  boxShadow: on
                      ? const [BoxShadow(color: Color(0x0D000000), offset: Offset(0, 1), blurRadius: 1)]
                      : null,
                ),
                child: Text(
                  labels[i],
                  style: AppText.body(
                    12,
                    on ? (dark ? const Color(0xFF010736) : c.textPrimary) : c.textSecondary,
                    w: FontWeight.w500,
                    ls: 0.24,
                    h: 16 / 12,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}