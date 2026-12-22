// ─────────────────────────────────────────────────────
// Just One+ — BMI Badge Widget
// Onboarding Adım 3: Dinamik BMI göstergesi.
// Boy & Kilo picker değişimlerinde anlık güncellenir.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Onboarding sırasında boy & kilo seçimine göre
/// anlık BMI hesaplayan ve Türkçe motivasyon mesajı gösteren badge.
///
/// Tamamen stateless — üst widget'tan [heightCm] ve [weightKg]
/// aldığında rebuild olur, kendi state'i yoktur.
class BmiBadgeWidget extends StatelessWidget {
  final double heightCm;
  final double weightKg;

  const BmiBadgeWidget({
    super.key,
    required this.heightCm,
    required this.weightKg,
  });

  /// BMI = kg / m²
  /// NaN / Infinity koruması dahil.
  double get _bmi {
    final heightM = heightCm / 100;
    if (heightM <= 0) return 0;
    final value = weightKg / (heightM * heightM);
    return value.isFinite ? value : 0;
  }

  /// Türkçe formatlama — nokta yerine virgül (ör: 25,3).
  String get _bmiFormatted =>
      _bmi.toStringAsFixed(1).replaceAll('.', ',');

  /// BMI aralığına göre Türkçe motivasyon mesajı.
  String get _message {
    if (_bmi < 18.5) {
      return 'Düşük kilodesin. Hedefine ulaşmak için güçlü kal!';
    }
    if (_bmi < 25.0) {
      return 'Harika bir başlangıç! Her tekrar seni hedefine yaklaştırır.';
    }
    if (_bmi < 30.0) {
      return 'İyi bir yoldasın. İstikrarı koruyalım!';
    }
    return 'Harika bir tempo! Çalışmaya devam edelim.';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.08),
          width: 0.5,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Yıldırım İkonu ──
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFFFFC107),
                  Color(0xFFFF9800),
                ],
              ),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.bolt_rounded,
              color: Colors.white,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),

          // ── BMI Metin ──
          Expanded(
            child: RichText(
              text: TextSpan(
                style: GoogleFonts.inter(
                  fontSize: 13,
                  color: Colors.white.withValues(alpha: 0.7),
                  height: 1.5,
                ),
                children: [
                  const TextSpan(text: 'Vücut kitle indeksin '),
                  TextSpan(
                    text: _bmiFormatted,
                    style: GoogleFonts.outfit(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const TextSpan(text: '. '),
                  TextSpan(text: _message),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
