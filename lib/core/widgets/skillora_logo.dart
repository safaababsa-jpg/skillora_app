import 'package:flutter/material.dart';

/// شعار Skillora: كتاب مفتوح + سهمان برتقاليان على خلفية زرقاء متدرجة.
/// مرسوم برمجياً فيظهر بجودة عالية في أي حجم.
class SkilloraLogo extends StatelessWidget {
  final double size;
  final bool showText;

  const SkilloraLogo({super.key, this.size = 110, this.showText = true});

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(size * 0.22),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0B2F6B).withValues(alpha: 0.30),
                blurRadius: size * 0.25,
                offset: Offset(0, size * 0.08),
              ),
            ],
          ),
          child: CustomPaint(painter: _LogoPainter()),
        ),
        if (showText) ...[
          SizedBox(height: size * 0.16),
          Text(
            'Skillora',
            style: TextStyle(
              fontSize: size * 0.30,
              fontWeight: FontWeight.w800,
              color: primary,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ],
    );
  }
}

class _LogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // الرسم على شبكة 1024 ثم نقيس للحجم المطلوب
    canvas.scale(size.width / 1024);
    const full = Rect.fromLTWH(0, 0, 1024, 1024);

    // الخلفية
    canvas.drawRRect(
      RRect.fromRectAndRadius(full, const Radius.circular(226)),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF133F8C), Color(0xFF0A1A44)],
        ).createShader(full),
    );

    // الصفحة اليسرى (بيضاء)
    final left = Path()
      ..moveTo(196, 488)
      ..cubicTo(330, 462, 440, 490, 500, 548)
      ..lineTo(500, 792)
      ..cubicTo(440, 740, 330, 715, 196, 732)
      ..close();
    canvas.drawPath(left, Paint()..color = Colors.white);

    // الصفحة اليمنى (أزرق فاتح)
    final right = Path()
      ..moveTo(828, 488)
      ..cubicTo(694, 462, 584, 490, 524, 548)
      ..lineTo(524, 792)
      ..cubicTo(584, 740, 694, 715, 828, 732)
      ..close();
    canvas.drawPath(right, Paint()..color = const Color(0xFFC0DAFF));

    // غلاف الكتاب البرتقالي
    final cover = Path()
      ..moveTo(194, 782)
      ..cubicTo(340, 752, 450, 780, 512, 846)
      ..cubicTo(574, 780, 684, 752, 830, 782);
    canvas.drawPath(
      cover,
      Paint()
        ..color = const Color(0xFFFF8A1F)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 30
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // السهمان
    final chevronPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFFB04F), Color(0xFFFF7A00)],
      ).createShader(const Rect.fromLTWH(380, 200, 270, 280))
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(
      Path()
        ..moveTo(390, 352)
        ..lineTo(512, 230)
        ..lineTo(634, 352),
      chevronPaint..strokeWidth = 44,
    );
    canvas.drawPath(
      Path()
        ..moveTo(438, 454)
        ..lineTo(512, 380)
        ..lineTo(586, 454),
      chevronPaint..strokeWidth = 42,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}