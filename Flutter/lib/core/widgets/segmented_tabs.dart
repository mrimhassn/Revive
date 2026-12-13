import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';

class SegmentedTabs extends StatelessWidget {
  final List<String> tabs;
  final int index;
  final ValueChanged<int> onChanged;
  const SegmentedTabs({super.key, required this.tabs, required this.index, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: isDark ? c.surface : c.surfaceVariant,
        borderRadius: BorderRadius.circular(9999),
        border: isDark ? Border.all(color: c.border) : null,
      ),
      child: Row(
        children: List.generate(tabs.length, (i) {
          final active = i == index;
          return Expanded(
            child: GestureDetector(
              onTap: () => onChanged(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 10),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: active ? c.tabActive : Colors.transparent,
                  borderRadius: BorderRadius.circular(9999),
                  boxShadow: active
                      ? const [BoxShadow(color: Color(0x0D000000), offset: Offset(0, 1), blurRadius: 1)]
                      : null,
                ),
                child: Text(
                  tabs[i],
                  style: AppText.body(14, active ? c.onTabActive : c.textSecondary,
                      w: FontWeight.w600, ls: 0.14),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}