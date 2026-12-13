import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class ReViveLogo extends StatelessWidget {
  const ReViveLogo({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        color: isDark ? c.surface : c.primary,
        borderRadius: BorderRadius.circular(12),
        border: isDark ? Border.all(color: c.border) : null,
        boxShadow: const [BoxShadow(color: Color(0x1A000000), offset: Offset(0, 4), blurRadius: 6, spreadRadius: -1)],
      ),
      child: const CustomPaint(painter: _PulsePainter()),
    );
  }
}

class _PulsePainter extends CustomPainter {
  const _PulsePainter();

  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..color = const Color(0xFFFDF1CC)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final k = s.width / 40;
    final o = Offset((s.width - 40 * k) / 2, (s.height - 40 * k) / 2);
    Offset pt(double x, double y) => Offset(o.dx + x * k + 12 * k * 0, o.dy + y * k);
    final path = Path()
      ..moveTo(pt(8, 20).dx + 12, pt(8, 20).dy)
      ..lineTo(pt(14, 20).dx + 12, pt(14, 20).dy)
      ..lineTo(pt(17, 14).dx + 12, pt(17, 14).dy)
      ..lineTo(pt(21, 27).dx + 12, pt(21, 27).dy)
      ..lineTo(pt(25, 17).dx + 12, pt(25, 17).dy)
      ..lineTo(pt(27, 20).dx + 12, pt(27, 20).dy)
      ..lineTo(pt(32, 20).dx + 12, pt(32, 20).dy);
    canvas.drawPath(path, p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}