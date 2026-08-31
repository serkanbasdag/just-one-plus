// ─────────────────────────────────────────────────────
// Just One+ — BMI Gauge Widget
// CustomPainter ile yarım daire BMI göstergesi.
// Renk bölgeleri + kategori etiketi.
// ─────────────────────────────────────────────────────

import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// BMI gösterge widget'ı (yarım daire gauge).
class BmiGaugeWidget extends StatelessWidget {
  final double bmi;
  final VoidCallback? onInfoTap;

  const BmiGaugeWidget({super.key, required this.bmi, this.onInfoTap});

  /// NaN / Infinity koruması — render crash önlenir.
  double get _safeBmi => bmi.isFinite ? bmi : 0.0;

  String get _category {
    if (_safeBmi < 18.5) return 'Zayıf';
    if (_safeBmi < 25) return 'Normal';
    if (_safeBmi < 30) return 'Kilolu';
    return 'Obez';
  }

  Color get _categoryColor {
    if (_safeBmi < 18.5) return const Color(0xFF007AFF);
    if (_safeBmi < 25) return const Color(0xFF00E5BF);
    if (_safeBmi < 30) return const Color(0xFFFF9500);
    return const Color(0xFFFF2D55);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF141414),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.06),
          width: 0.5,
        ),
      ),
      child: Stack(
        children: [
          // ── Info İkonu (sağ üst köşe) ──
          if (onInfoTap != null)
            Positioned(
              top: 0,
              right: 0,
              child: GestureDetector(
                onTap: onInfoTap,
                child: Icon(
                  Icons.info_outline_rounded,
                  size: 16,
                  color: Colors.white.withValues(alpha: 0.2),
                ),
              ),
            ),
          SizedBox(
            width: double.infinity,
            child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'BMI',
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Colors.white.withValues(alpha: 0.4),
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: 120,
            height: 70,
            child: CustomPaint(
              painter: _BmiGaugePainter(bmi: _safeBmi),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _safeBmi.toStringAsFixed(1),
            style: GoogleFonts.outfit(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: _categoryColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              _category,
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: _categoryColor,
              ),
            ),
          ),
        ],
      ),
          ),
      ],
      ),
    );
  }
}

class _BmiGaugePainter extends CustomPainter {
  final double bmi;

  _BmiGaugePainter({required this.bmi});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height);
    final radius = size.width / 2 - 4;
    const startAngle = pi;
    const sweepAngle = pi;

    // BMI bölgeleri (15-40 arası)
    final segments = [
      (const Color(0xFF007AFF), 0.0, 18.5 / 40), // Zayıf
      (const Color(0xFF00E5BF), 18.5 / 40, 25.0 / 40), // Normal
      (const Color(0xFFFF9500), 25.0 / 40, 30.0 / 40), // Kilolu
      (const Color(0xFFFF2D55), 30.0 / 40, 1.0), // Obez
    ];

    final bgPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round;

    // Arka plan segmentleri
    for (final (color, start, end) in segments) {
      bgPaint.color = color.withValues(alpha: 0.2);
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle + sweepAngle * start,
        sweepAngle * (end - start),
        false,
        bgPaint,
      );
    }

    // İbre noktası
    final normalizedBmi = ((bmi - 15) / 25).clamp(0.0, 1.0);
    final needleAngle = startAngle + sweepAngle * normalizedBmi;
    final needleEnd = Offset(
      center.dx + (radius - 5) * cos(needleAngle),
      center.dy + (radius - 5) * sin(needleAngle),
    );

    // İbre çizgisi
    canvas.drawLine(
      center,
      needleEnd,
      Paint()
        ..color = Colors.white
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );

    // Merkez noktası
    canvas.drawCircle(
      center,
      4,
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(covariant _BmiGaugePainter oldDelegate) =>
      oldDelegate.bmi != bmi;
}
