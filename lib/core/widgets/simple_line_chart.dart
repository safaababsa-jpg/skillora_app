import 'package:flutter/material.dart';
import 'course_widgets.dart';

/// منحنى بسيط وخفيف (بدون مكتبات خارجية)
class SimpleLineChart extends StatelessWidget {
  final List<num> values;
  final Color color;
  final double height;

  const SimpleLineChart({
    super.key,
    required this.values,
    required this.color,
    this.height = 150,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _ChartPainter(values, color, context.borderColor),
      ),
    );
  }
}

class _ChartPainter extends CustomPainter {
  final List<num> values;
  final Color color;
  final Color grid;

  _ChartPainter(this.values, this.color, this.grid);

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;

    var maxV = 0.0;
    for (final v in values) {
      if (v > maxV) maxV = v.toDouble();
    }
    final top = maxV == 0 ? 1.0 : maxV * 1.1;

    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final y = size.height * i / 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    double x(int i) => size.width * i / (values.length - 1);
    double y(num v) => size.height - size.height * (v / top);

    final line = Path()..moveTo(x(0), y(values[0]));
    for (var i = 1; i < values.length; i++) {
      line.lineTo(x(i), y(values[i]));
    }

    final area = Path.from(line)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withValues(alpha: 0.25), color.withValues(alpha: 0.0)],
        ).createShader(Offset.zero & size),
    );

    canvas.drawPath(
      line,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    final last = Offset(x(values.length - 1), y(values.last));
    canvas.drawCircle(last, 5, Paint()..color = color);
    canvas.drawCircle(last, 2.5, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_ChartPainter old) =>
      old.values != values || old.color != color || old.grid != grid;
}