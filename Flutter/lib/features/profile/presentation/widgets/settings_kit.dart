import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';

extension InkX on BuildContext {
  Color get ink => isDark ? Colors.white : const Color(0xFF010736);
  Color get inkFill =>
      isDark ? const Color(0xFFFDF1CC) : const Color(0xFF010736);
  Color get onInkFill => isDark ? const Color(0xFF010736) : Colors.white;
  Color get hairline => isDark ? colors.border : const Color(0xFFE3E2DF);
}

class SettingsCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  const SettingsCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(17),
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.hairline),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D010736),
            offset: Offset(0, 4),
            blurRadius: 16,
            spreadRadius: -4,
          ),
        ],
      ),
      child: child,
    );
  }
}

class InsetBox extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  const InsetBox({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(13),
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: c.surfaceVariant,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: context.isDark ? c.border : const Color(0xCCE3E2DF),
        ),
      ),
      child: child,
    );
  }
}

class SectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final Widget? trailing;
  const SectionHeader({
    super.key,
    required this.icon,
    required this.title,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: [
          Icon(icon, size: 17, color: context.ink),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              style: AppText.heading(18, context.ink, ls: -0.09, h: 24 / 18),
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

class StatusChip extends StatelessWidget {
  final String label;
  const StatusChip(this.label, {super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 3),
      decoration: BoxDecoration(
        color: context.isDark ? c.chipBg : const Color(0xFFEFEEEA),
        borderRadius: BorderRadius.circular(9999),
        border: Border.all(color: context.hairline),
      ),
      child: Text(
        label,
        style: AppText.body(
          11,
          context.isDark ? const Color(0xFFFDF1CC) : const Color(0xFF010736),
          w: FontWeight.w500,
          ls: 0.33,
          h: 14 / 11,
        ),
      ),
    );
  }
}

class AppSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;
  const AppSwitch({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 48,
        height: 28,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: value
              ? context.inkFill
              : (context.isDark ? c.chipBg : const Color(0xFFEFEEEA)),
          borderRadius: BorderRadius.circular(9999),
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 180),
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              color: value && context.isDark
                  ? const Color(0xFF010736)
                  : Colors.white,
              shape: BoxShape.circle,
              boxShadow: const [
                BoxShadow(
                  color: Color(0x0D000000),
                  offset: Offset(0, 1),
                  blurRadius: 2,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ToggleRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final bool small;
  const ToggleRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    this.small = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: small
                      ? AppText.body(
                          12,
                          context.ink,
                          w: FontWeight.w500,
                          ls: 0.24,
                          h: 16 / 12,
                        )
                      : AppText.body(
                          14,
                          context.ink,
                          w: FontWeight.w500,
                          ls: 0.14,
                          h: 20 / 14,
                        ),
                ),
                Text(
                  subtitle,
                  style: AppText.body(12, c.textSecondary, h: 18 / 12),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          AppSwitch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}

class OptionButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;
  const OptionButton({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fg = selected ? context.onInkFill : c.textSecondary;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        width: double.infinity,
        padding: EdgeInsets.symmetric(
          horizontal: 12,
          vertical: selected ? 10 : 11,
        ),
        decoration: BoxDecoration(
          color: selected ? context.inkFill : c.surfaceVariant,
          borderRadius: BorderRadius.circular(8),
          border: selected
              ? null
              : Border.all(
                  color: context.isDark ? c.border : const Color(0xCCE3E2DF),
                ),
          boxShadow: selected
              ? const [
                  BoxShadow(
                    color: Color(0x0D000000),
                    offset: Offset(0, 1),
                    blurRadius: 1,
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 15, color: fg),
              const SizedBox(width: 6),
            ],
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: AppText.body(
                  12,
                  fg,
                  w: selected ? FontWeight.w600 : FontWeight.w500,
                  ls: 0.24,
                  h: 16 / 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
