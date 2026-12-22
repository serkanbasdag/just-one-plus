// ─────────────────────────────────────────────────────
// Just One+ — Body Fat Gauge Widget
// Navy Method ile hesaplanan yağ oranını görselleştirir.
// ─────────────────────────────────────────────────────

import 'dart:math' show pi;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Yağ oranı gauge widget'ı.
class BodyFatGaugeWidget extends StatelessWidget {
  final double bodyFatPercent;
  final String gender; // 'male' veya 'female'

  const BodyFatGaugeWidget({
    super.key,
    required this.bodyFatPercent,
    this.gender = 'male',
  });

  /// NaN / Infinity koruması — render crash önlenir.
  double get _safePercent => bodyFatPercent.isFinite ? bodyFatPercent : 0.0;

  @override
  Widget build(BuildContext context) {
    final category = _getCategory();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF141414),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.06),
          width: 0.5,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(
                Icons.water_drop_rounded,
                size: 14,
                color: category.color.withValues(alpha: 0.7),
              ),
              const SizedBox(width: 6),
              Text(
                'VÜCUT YAĞ ORANI',
                style: GoogleFonts.inter(
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                  color: Colors.white.withValues(alpha: 0.35),
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
          // Gauge — sabit boyut (IntrinsicHeight uyumluluğu için
          // LayoutBuilder KULLANILAMAZ — intrinsic dimension assertion crash)
          SizedBox(
            height: 100,
            width: 100,
            child: CustomPaint(
              size: const Size(100, 100),
              painter: _BodyFatArcPainter(
                percent: _safePercent,
                color: category.color,
              ),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '%${_safePercent.toStringAsFixed(1)}',
                      style: GoogleFonts.outfit(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: category.color,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      'Navy Method',
                      style: GoogleFonts.inter(
                        fontSize: 7,
                        color: Colors.white.withValues(alpha: 0.2),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: category.color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              category.label,
              style: GoogleFonts.inter(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: category.color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  _BfCategory _getCategory() {
    if (gender == 'female') {
      if (bodyFatPercent < 14) return const _BfCategory('Atletik', Color(0xFF42A5F5));
      if (bodyFatPercent < 21) return const _BfCategory('Fit', Color(0xFF66BB6A));
      if (bodyFatPercent < 25) return const _BfCategory('Normal', Color(0xFFFFCA28));
      if (bodyFatPercent < 32) return const _BfCategory('Yüksek', Color(0xFFFF9500));
      return const _BfCategory('Obez', Color(0xFFE53935));
    } else {
      if (bodyFatPercent < 6) return const _BfCategory('Esansiyel', Color(0xFF42A5F5));
      if (bodyFatPercent < 14) return const _BfCategory('Atletik', Color(0xFF66BB6A));
      if (bodyFatPercent < 18) return const _BfCategory('Fit', Color(0xFFFFCA28));
      if (bodyFatPercent < 25) return const _BfCategory('Normal', Color(0xFFFF9500));
      return const _BfCategory('Obez', Color(0xFFE53935));
    }
  }
}

class _BfCategory {
  final String label;
  final Color color;
  const _BfCategory(this.label, this.color);
}

class _BodyFatArcPainter extends CustomPainter {
  final double percent;
  final Color color;

  _BodyFatArcPainter({required this.percent, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 8;

    // Background arc
    final bgPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.06)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -pi * 0.75,
      pi * 1.5,
      false,
      bgPaint,
    );

    // Progress arc
    final progressPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;

    // Normalize: 3-50% aralığı → 0-1
    final normalized = ((percent - 3) / 47).clamp(0.0, 1.0);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -pi * 0.75,
      pi * 1.5 * normalized,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _BodyFatArcPainter old) =>
      old.percent != percent || old.color != color;
}
