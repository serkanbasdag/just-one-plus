// ─────────────────────────────────────────────────────
// Just One+ — Activity Rings (Apple Fitness+ Style)
// İç içe 3 dairesel ilerleme halkası.
// ─────────────────────────────────────────────────────

import 'dart:math';
import 'package:flutter/material.dart';

/// Üç iç içe aktivite halkası çizen CustomPainter.
class ActivityRingsPainter extends CustomPainter {
  final double workout;
  final double calories;
  final double water;

  ActivityRingsPainter({
    required this.workout,
    required this.calories,
    required this.water,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    const strokeWidth = 10.0;
    const startAngle = -pi / 2;

    const outerColor = Color(0xFFFF2D55);
    const midColor = Color(0xFF00E5BF);
    const innerColor = Color(0xFF007AFF);

    final rings = [
      _RingData(size.width / 2 - 8, workout, outerColor),
      _RingData(size.width / 2 - 24, calories, midColor),
      _RingData(size.width / 2 - 40, water, innerColor),
    ];

    for (final ring in rings) {
      final bgPaint = Paint()
        ..color = ring.color.withValues(alpha: 0.15)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;
      canvas.drawCircle(center, ring.radius, bgPaint);

      final progressPaint = Paint()
        ..color = ring.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: ring.radius),
        startAngle,
        2 * pi * ring.progress.clamp(0.0, 1.0),
        false,
        progressPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant ActivityRingsPainter oldDelegate) =>
      oldDelegate.workout != workout ||
      oldDelegate.calories != calories ||
      oldDelegate.water != water;
}

class _RingData {
  final double radius;
  final double progress;
  final Color color;
  _RingData(this.radius, this.progress, this.color);
}
