import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';

class MiniLineChart extends StatelessWidget {
  final List<double> values; // oldest → newest
  final double minY;
  final double maxY;
  final Map<double, String> ticks;
  final double height;

  const MiniLineChart({
    super.key,
    required this.values,
    required this.minY,
    required this.maxY,
    required this.ticks,
    this.height = 150,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final dark = context.isDark;
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _ChartPainter(
          values: values,
          minY: minY,
          maxY: maxY,
          ticks: ticks,
          line: dark ? const Color(0xFFFDF1CC) : c.secondary,
          grid: dark ? c.border : const Color(0xFFE3E2DF),
          label: c.hint,
          dotFill: c.surface,
        ),
      ),
    );
  }
}

class _ChartPainter extends CustomPainter {
  final List<double> values;
  final double minY, maxY;
  final Map<double, String> ticks;
  final Color line, grid, label, dotFill;

  _ChartPainter({
    required this.values,
    required this.minY,
    required this.maxY,
    required this.ticks,
    required this.line,
    required this.grid,
    required this.label,
    required this.dotFill,
  });

  @override
  void paint(Canvas canvas, Size s) {
    const left = 58.0, top = 8.0, bottom = 8.0, right = 10.0;
    final plot = Rect.fromLTRB(left, top, s.width - right, s.height - bottom);

    double y(double v) =>
        plot.bottom - ((v - minY) / (maxY - minY)).clamp(0.0, 1.0) * plot.height;

    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    ticks.forEach((v, text) {
      final yy = y(v);
      canvas.drawLine(Offset(plot.left, yy), Offset(plot.right, yy), gridPaint);
      final tp = TextPainter(
        text: TextSpan(text: text, style: AppText.body(11, label)),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: left - 8);
      tp.paint(canvas, Offset(0, yy - tp.height / 2));
    });

    if (values.isEmpty) return;

    Offset pt(int i) => Offset(
      values.length == 1 ? plot.center.dx : plot.left + i * plot.width / (values.length - 1),
      y(values[i]),
    );

    if (values.length > 1) {
      final path = Path()..moveTo(pt(0).dx, pt(0).dy);
      for (var i = 1; i < values.length; i++) {
        final a = pt(i - 1), b = pt(i);
        final dx = (b.dx - a.dx) / 2;
        path.cubicTo(a.dx + dx, a.dy, b.dx - dx, b.dy, b.dx, b.dy);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = line
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round,
      );
    }

    for (var i = 0; i < values.length; i++) {
      final p = pt(i);
      canvas.drawCircle(p, 4.5, Paint()..color = line);
      canvas.drawCircle(p, 2.2, Paint()..color = dotFill);
    }
  }

  @override
  bool shouldRepaint(covariant _ChartPainter old) =>
      old.values != values || old.line != line || old.grid != grid;
}