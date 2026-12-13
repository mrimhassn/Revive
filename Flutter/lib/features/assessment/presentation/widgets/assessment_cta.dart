import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';

class AssessmentCta extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final double height;
  const AssessmentCta({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.height = 56,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final dark = context.isDark;
    final bg = dark ? const Color(0xFFFDF1CC) : c.primary;
    final fg = dark ? const Color(0xFF010736) : c.accent;
    return GestureDetector(
      onTap: loading ? null : onPressed,
      child: Container(
        height: height,
        width: double.infinity,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(9999),
          boxShadow: const [
            BoxShadow(color: Color(0x1A000000), offset: Offset(0, 4), blurRadius: 6, spreadRadius: -1),
          ],
        ),
        child: Center(
          child: loading
              ? SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: fg))
              : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(label, style: AppText.body(14, fg, w: FontWeight.w600, ls: 0.14, h: 20 / 14)),
              const SizedBox(width: 8),
              Icon(Icons.arrow_forward, size: 14, color: fg),
            ],
          ),
        ),
      ),
    );
  }
}