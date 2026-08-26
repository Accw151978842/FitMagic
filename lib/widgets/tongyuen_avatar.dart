import 'dart:math' as math;
import 'package:flutter/material.dart';

/// 湯圓吉祥物頭像：毛絨圓球 + 瞇眼笑臉，純 Flutter 繪製（唔靠外部圖片）。
/// 對應 web demo 個 emoji 風格湯圓（暖橙色毛球，瞇眼＋微笑）。
class TongYuenAvatar extends StatelessWidget {
  final double size;
  const TongYuenAvatar({super.key, this.size = 44});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _TongYuenPainter()),
    );
  }
}

class _TongYuenPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2;

    // 毛絨球身體：漸層暖橙
    final bodyPaint = Paint()
      ..shader = RadialGradient(
        colors: const [Color(0xFFFFD3B0), Color(0xFFEF8B62)],
        center: const Alignment(-0.3, -0.4),
      ).createShader(Rect.fromCircle(center: center, radius: r));
    canvas.drawCircle(center, r, bodyPaint);

    // 毛絨質感：細小凸點紋理
    final fuzzPaint = Paint()..color = Colors.white.withValues(alpha: 0.10);
    for (var i = 0; i < 10; i++) {
      final angle = (i / 10) * 2 * math.pi;
      final fr = r * 0.86;
      final p = Offset(
        center.dx + fr * 0.9 * (i.isEven ? 1 : 0.7) * math.cos(angle),
        center.dy + fr * 0.9 * math.sin(angle),
      );
      canvas.drawCircle(p, r * 0.10, fuzzPaint);
    }

    // 腮紅
    final blushPaint = Paint()..color = const Color(0xFFF4A98A).withValues(alpha: 0.55);
    canvas.drawCircle(Offset(center.dx - r * 0.5, center.dy + r * 0.08), r * 0.14, blushPaint);
    canvas.drawCircle(Offset(center.dx + r * 0.5, center.dy + r * 0.08), r * 0.14, blushPaint);

    // 瞇眼（弧線）
    final eyePaint = Paint()
      ..color = const Color(0xFF3A2418)
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.045
      ..strokeCap = StrokeCap.round;
    final eyeY = center.dy - r * 0.05;
    _drawSmileArc(canvas, Offset(center.dx - r * 0.32, eyeY), r * 0.16, eyePaint);
    _drawSmileArc(canvas, Offset(center.dx + r * 0.32, eyeY), r * 0.16, eyePaint);

    // 笑口
    final mouthPaint = Paint()
      ..color = const Color(0xFF3A2418)
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.05
      ..strokeCap = StrokeCap.round;
    final mouthRect = Rect.fromCenter(
      center: Offset(center.dx, center.dy + r * 0.28),
      width: r * 0.5,
      height: r * 0.4,
    );
    canvas.drawArc(mouthRect, 0.15, 2.85, false, mouthPaint);
  }

  void _drawSmileArc(Canvas canvas, Offset center, double radius, Paint paint) {
    final rect = Rect.fromCircle(center: center, radius: radius);
    canvas.drawArc(rect, 3.4, 2.5, false, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
