import 'package:flutter/material.dart';

class MiraBackground extends CustomPainter {
  final double bottomWaveScale;

  const MiraBackground({this.bottomWaveScale = 1.0});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFFAF7FF),
    );

    final backPaint = Paint()..color = const Color(0xFFE9DCF8);

    final topBack = Path()
      ..moveTo(w * 0.43, 0)
      ..cubicTo(w * 0.47, 29, w * 0.57, 48, w * 0.71, 51)
      ..cubicTo(w * 0.86, 55, w * 0.82, 126, w, 140)
      ..lineTo(w, 0)
      ..close();

    final topFront = Path()
      ..moveTo(w * 0.53, 0)
      ..cubicTo(w * 0.58, 25, w * 0.63, 32, w * 0.75, 37)
      ..cubicTo(w * 0.89, 42, w * 0.88, 105, w, 118)
      ..lineTo(w, 0)
      ..close();

    final topPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [Color(0xFFD5BCEF), Color(0xFFE4D3F7)],
      ).createShader(Rect.fromLTWH(0, 0, w, 140));

    canvas.drawPath(topBack, backPaint);
    canvas.drawPath(topFront, topPaint);

    canvas.save();
    canvas.translate(0, h * (1 - bottomWaveScale));
    canvas.scale(1.0, bottomWaveScale);

    final bottomBack = Path()
      ..moveTo(0, h - 60)
      ..cubicTo(w * 0.14, h - 58, w * 0.18, h - 12, w * 0.34, h - 23)
      ..cubicTo(w * 0.48, h - 34, w * 0.50, h - 51, w * 0.66, h - 31)
      ..cubicTo(w * 0.85, h - 7, w * 0.88, h - 44, w, h - 63)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();

    final bottomFront = Path()
      ..moveTo(0, h - 43)
      ..cubicTo(w * 0.12, h - 46, w * 0.20, h - 5, w * 0.35, h - 17)
      ..cubicTo(w * 0.51, h - 29, w * 0.55, h - 46, w * 0.70, h - 25)
      ..cubicTo(w * 0.84, h - 8, w * 0.93, h - 49, w, h - 52)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();

    final bottomPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFE4D3F7), Color(0xFFD5BCEF)],
      ).createShader(Rect.fromLTWH(0, h - 64, w, 64));

    canvas.drawPath(bottomBack, backPaint);
    canvas.drawPath(bottomFront, bottomPaint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(MiraBackground oldDelegate) =>
      oldDelegate.bottomWaveScale != bottomWaveScale;
}