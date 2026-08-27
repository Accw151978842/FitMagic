import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../models/models.dart';

/// 可揀嘅膚色（虛擬人用）
const List<Color> kSkinTones = [
  Color(0xFFF6E3D3),
  Color(0xFFEFCBA8),
  Color(0xFFD9A87C),
  Color(0xFFB07B4F),
  Color(0xFF7C543A),
];

/// 髮型名（index 對應 AppState.hairStyle）
const List<String> kHairStyles = ['短髮', '長髮', '丸子頭'];

const Color _kHairColor = Color(0xFF4A3A32);

/// 共用人形剪影 painter：肩／胸／腰／臀闊度按真實量度比例畫。
/// 「我」頁同試裝頁都用，確保身形一致。
/// [skinTone]/[hairStyle] 由 AppState 帶入，令虛擬人似返自己啲。
class BodySilhouettePainter extends CustomPainter {
  final BodyProfile body;
  final Color color;
  final bool heatOn;
  final int? skinTone; // null = 用純色剪影模式
  final int hairStyle;
  BodySilhouettePainter({
    required this.body,
    required this.color,
    this.heatOn = false,
    this.skinTone,
    this.hairStyle = 0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final bodyColor = skinTone != null ? kSkinTones[skinTone!.clamp(0, kSkinTones.length - 1)] : color;
    final paint = Paint()..color = bodyColor;
    final w = size.width;
    final h = size.height;
    final cx = w / 2;

    double norm(double cm) => (cm / 90.0) * 0.42 * w / 2;
    final chestR = norm(body.chestCm).clamp(w * 0.12, w * 0.36);
    final waistR = norm(body.waistCm).clamp(w * 0.08, w * 0.34);
    final hipR = norm(body.hipCm).clamp(w * 0.12, w * 0.38);
    final headR = h * 0.062;
    final headC = Offset(cx, headR + 2);

    canvas.drawCircle(headC, headR, paint);
    canvas.drawRect(Rect.fromCenter(center: Offset(cx, headR * 2.35), width: headR * 0.7, height: headR * 0.9), paint);

    final torsoTop = headR * 2.8;
    final chestY = torsoTop + h * 0.10;
    final waistY = torsoTop + h * 0.24;
    final hipY = torsoTop + h * 0.35;
    final legEnd = h * 0.98;

    final shoulderR = chestR * 1.12;
    final torso = Path()
      ..moveTo(cx - shoulderR, torsoTop)
      ..quadraticBezierTo(cx - chestR * 1.05, chestY, cx - waistR, waistY)
      ..quadraticBezierTo(cx - (waistR + hipR) / 2, (waistY + hipY) / 2, cx - hipR, hipY)
      ..lineTo(cx + hipR, hipY)
      ..quadraticBezierTo(cx + (waistR + hipR) / 2, (waistY + hipY) / 2, cx + waistR, waistY)
      ..quadraticBezierTo(cx + chestR * 1.05, chestY, cx + shoulderR, torsoTop)
      ..close();
    canvas.drawPath(torso, paint);

    final armW = headR * 0.55;
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(cx - shoulderR - armW - 2, torsoTop + 2, armW, h * 0.32), Radius.circular(armW / 2)),
      paint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(cx + shoulderR + 2, torsoTop + 2, armW, h * 0.32), Radius.circular(armW / 2)),
      paint,
    );

    final legW = hipR * 0.72;
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(cx - hipR * 0.92, hipY - 4, legW, legEnd - hipY), Radius.circular(legW / 2)),
      paint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(cx + hipR * 0.92 - legW, hipY - 4, legW, legEnd - hipY), Radius.circular(legW / 2)),
      paint,
    );

    // ---------- 髮型（膚色模式先畫） ----------
    if (skinTone != null) {
      final hair = Paint()..color = _kHairColor;
      switch (hairStyle) {
        case 1: // 長髮：頭頂帽 + 兩邊垂到胸口
          canvas.drawPath(
            Path()
              ..addArc(Rect.fromCircle(center: headC, radius: headR * 1.08), 3.14159, 3.14159),
            hair..style = PaintingStyle.fill,
          );
          canvas.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromLTWH(cx - headR * 1.15, headC.dy - headR * 0.2, headR * 0.5, chestY - headC.dy + headR),
                Radius.circular(headR * 0.25)),
            hair,
          );
          canvas.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromLTWH(cx + headR * 0.65, headC.dy - headR * 0.2, headR * 0.5, chestY - headC.dy + headR),
                Radius.circular(headR * 0.25)),
            hair,
          );
          break;
        case 2: // 丸子頭：帽 + 頭頂髻
          canvas.drawPath(
            Path()..addArc(Rect.fromCircle(center: headC, radius: headR * 1.08), 3.14159, 3.14159),
            hair,
          );
          canvas.drawCircle(Offset(cx, headC.dy - headR * 1.25), headR * 0.45, hair);
          break;
        default: // 短髮：淨係頭頂帽
          canvas.drawPath(
            Path()..addArc(Rect.fromCircle(center: headC, radius: headR * 1.08), 3.14159 * 0.92, 3.14159 * 1.16),
            hair,
          );
      }
    }

    if (heatOn) {
      final bands = [
        (chestY, const Color(0xFF7BC47F)),
        (waistY, const Color(0xFFE8B94B)),
        (hipY, const Color(0xFF7BC47F)),
      ];
      for (final (y, col) in bands) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(cx, y), width: w * 0.78, height: 10), const Radius.circular(5)),
          Paint()..color = col.withValues(alpha: 0.75),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant BodySilhouettePainter old) =>
      old.body != body || old.color != color || old.heatOn != heatOn || old.skinTone != skinTone || old.hairStyle != hairStyle;
}

/// 試裝用：喺剪影上面畫「著咗件衫」嘅效果。
/// [garmentColor] = 衫嘅主色；[garmentType] 決定遮邊個部位。
/// [texture] 有值時，會用件衫嘅真實相片做紋理填充（clip落衫形入面）。
class GarmentOverlayPainter extends CustomPainter {
  final BodyProfile body;
  final Color garmentColor;
  final String garmentType;
  final ui.Image? texture;
  GarmentOverlayPainter({
    required this.body,
    required this.garmentColor,
    required this.garmentType,
    this.texture,
  });

  void _fill(Canvas canvas, Path path, Paint colorPaint) {
    if (texture == null) {
      canvas.drawPath(path, colorPaint);
      return;
    }
    canvas.save();
    canvas.clipPath(path);
    paintImage(canvas: canvas, rect: path.getBounds(), image: texture!, fit: BoxFit.cover);
    // 加一浸薄薄嘅陰影令相片融入啲
    canvas.drawPath(path, Paint()..color = Colors.black.withValues(alpha: 0.05));
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;

    double norm(double cm) => (cm / 90.0) * 0.42 * w / 2;
    final chestR = norm(body.chestCm).clamp(w * 0.12, w * 0.36);
    final waistR = norm(body.waistCm).clamp(w * 0.08, w * 0.34);
    final hipR = norm(body.hipCm).clamp(w * 0.12, w * 0.38);
    final headR = h * 0.062;
    final torsoTop = headR * 2.8;
    final chestY = torsoTop + h * 0.10;
    final waistY = torsoTop + h * 0.24;
    final hipY = torsoTop + h * 0.35;
    final legEnd = h * 0.98;
    final shoulderR = chestR * 1.12;

    final paint = Paint()..color = garmentColor;
    final shade = Paint()..color = Colors.black.withValues(alpha: 0.08);

    // 衫要有少少鬆位，畫大一圈
    const ease = 1.14;

    Path topPath({required double hem}) {
      return Path()
        ..moveTo(cx - shoulderR * ease, torsoTop - 2)
        ..quadraticBezierTo(cx - chestR * 1.05 * ease, chestY, cx - waistR * ease * 1.06, waistY)
        ..lineTo(cx - waistR * ease * 1.08, hem)
        ..lineTo(cx + waistR * ease * 1.08, hem)
        ..lineTo(cx + waistR * ease * 1.06, waistY)
        ..quadraticBezierTo(cx + chestR * 1.05 * ease, chestY, cx + shoulderR * ease, torsoTop - 2)
        ..quadraticBezierTo(cx, torsoTop + headR * 0.8, cx - shoulderR * ease, torsoTop - 2)
        ..close();
    }

    switch (garmentType) {
      case '褲':
        final legW = hipR * 0.78;
        final waistband = Path()
          ..moveTo(cx - hipR * 1.05, waistY + (hipY - waistY) * 0.4)
          ..lineTo(cx + hipR * 1.05, waistY + (hipY - waistY) * 0.4)
          ..lineTo(cx + hipR * 1.02, hipY + 6)
          ..lineTo(cx - hipR * 1.02, hipY + 6)
          ..close();
        final legL = Path()
          ..addRRect(RRect.fromRectAndRadius(
              Rect.fromLTWH(cx - hipR * 0.98, hipY, legW, legEnd - hipY - 8), Radius.circular(legW / 2.2)));
        final legR = Path()
          ..addRRect(RRect.fromRectAndRadius(
              Rect.fromLTWH(cx + hipR * 0.98 - legW, hipY, legW, legEnd - hipY - 8), Radius.circular(legW / 2.2)));
        final pants = Path()
          ..addPath(waistband, Offset.zero)
          ..addPath(legL, Offset.zero)
          ..addPath(legR, Offset.zero);
        _fill(canvas, pants, paint);
        break;
      case '連身裙':
        final dress = Path()
          ..addPath(topPath(hem: waistY), Offset.zero)
          ..addPath(
            Path()
              ..moveTo(cx - waistR * ease, waistY - 4)
              ..lineTo(cx + waistR * ease, waistY - 4)
              ..lineTo(cx + hipR * 1.5, h * 0.78)
              ..quadraticBezierTo(cx, h * 0.82, cx - hipR * 1.5, h * 0.78)
              ..close(),
            Offset.zero,
          );
        _fill(canvas, dress, paint);
        break;
      case '外套':
        _fill(canvas, topPath(hem: hipY + 8), paint);
        // 開胸線
        canvas.drawRect(Rect.fromCenter(center: Offset(cx, (torsoTop + hipY) / 2), width: 3, height: hipY - torsoTop), shade);
        break;
      default: // 上衣
        _fill(canvas, topPath(hem: waistY + (hipY - waistY) * 0.55), paint);
    }

    // 少少領口陰影令佢似衫啲（褲唔使）
    if (garmentType != '褲') {
      canvas.drawCircle(Offset(cx, torsoTop + 2), headR * 0.55, shade);
    }
  }

  @override
  bool shouldRepaint(covariant GarmentOverlayPainter old) =>
      old.body != body || old.garmentColor != garmentColor || old.garmentType != garmentType || old.texture != texture;
}
