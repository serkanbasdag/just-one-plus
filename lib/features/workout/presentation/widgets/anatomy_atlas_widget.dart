// ─────────────────────────────────────────────────────
// Just One+ — Anatomi Atlas Widget
// Faz 9.39: Custom SVG-free anatomy visualization
//
// flutter_body_atlas SDK uyumsuzluğu nedeniyle,
// CustomPaint ile premium anatomi silüeti çizimi.
// İleride SDK güncellendiğinde flutter_body_atlas ile
// değiştirilebilir — MuscleMapper köprüsü hazır.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../domain/models/muscle_mapper.dart';

/// Ön ve arka vücut görünümü arasında geçiş yapan
/// premium anatomi widget'ı.
///
/// [primaryMuscles] kırmızı, [secondaryMuscles] mavi ile
/// vurgulanır. Çalışmayan kaslar koyu gri silüet olarak kalır.
class AnatomyAtlasWidget extends StatefulWidget {
  final List<String> primaryMuscles;
  final List<String> secondaryMuscles;

  const AnatomyAtlasWidget({
    super.key,
    required this.primaryMuscles,
    required this.secondaryMuscles,
  });

  @override
  State<AnatomyAtlasWidget> createState() => _AnatomyAtlasWidgetState();
}

class _AnatomyAtlasWidgetState extends State<AnatomyAtlasWidget> {
  bool _showFront = true;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // ── Anatomi Görseli ──
        Container(
          height: 320,
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Stack(
            children: [
              // Silüet
              Center(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 400),
                  child: CustomPaint(
                    key: ValueKey(_showFront),
                    size: const Size(180, 300),
                    painter: _BodySilhouettePainter(
                      showFront: _showFront,
                      primaryMuscles: widget.primaryMuscles,
                      secondaryMuscles: widget.secondaryMuscles,
                    ),
                  ),
                ),
              ),
              // Ön/Arka Toggle
              Positioned(
                top: 8,
                right: 8,
                child: GestureDetector(
                  onTap: () => setState(() => _showFront = !_showFront),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.grey[900],
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.grey[700]!,
                        width: 0.5,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _showFront
                              ? Icons.rotate_right_rounded
                              : Icons.rotate_left_rounded,
                          color: Colors.grey[400],
                          size: 14,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _showFront ? 'Arka' : 'Ön',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: Colors.grey[400],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // ── LEJANT ──
        _buildLegend(),
      ],
    );
  }

  // ═══════════════════════════════════════════════════
  // LEJANT — Birincil (Kırmızı) + İkincil (Mavi) kas listesi
  // ═══════════════════════════════════════════════════

  Widget _buildLegend() {
    final primaries = MuscleMapper.mapPrimaries(widget.primaryMuscles);
    final secondaries = MuscleMapper.mapSecondaries(widget.secondaryMuscles);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Birincil Kaslar ──
        if (primaries.isNotEmpty) ...[
          _buildLegendHeader(
            'Birincil Kaslar',
            MuscleMapper.primaryColor,
          ),
          const SizedBox(height: 8),
          ...primaries.map(
            (m) => _buildMuscleRow(m.anatomicalName, m.turkishName),
          ),
        ],

        if (primaries.isNotEmpty && secondaries.isNotEmpty)
          const SizedBox(height: 16),

        // ── İkincil Kaslar ──
        if (secondaries.isNotEmpty) ...[
          _buildLegendHeader(
            'İkincil Kaslar',
            MuscleMapper.secondaryColor,
          ),
          const SizedBox(height: 8),
          ...secondaries.map(
            (m) => _buildMuscleRow(m.anatomicalName, m.turkishName),
          ),
        ],
      ],
    );
  }

  Widget _buildLegendHeader(String title, Color dotColor) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: dotColor,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 10),
        Text(
          title,
          style: GoogleFonts.outfit(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
      ],
    );
  }

  Widget _buildMuscleRow(String anatomicalName, String turkishName) {
    return Padding(
      padding: const EdgeInsets.only(left: 20, bottom: 4),
      child: Text(
        '$anatomicalName  ·  $turkishName',
        style: GoogleFonts.inter(
          fontSize: 13,
          fontWeight: FontWeight.w400,
          color: Colors.grey[400],
          height: 1.5,
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════
// CUSTOM PAINTER — Premium vücut silüeti
// ═══════════════════════════════════════════════════

class _BodySilhouettePainter extends CustomPainter {
  final bool showFront;
  final List<String> primaryMuscles;
  final List<String> secondaryMuscles;

  _BodySilhouettePainter({
    required this.showFront,
    required this.primaryMuscles,
    required this.secondaryMuscles,
  });

  // Kas bölgesi -> silüetteki yaklaşık dikdörtgen alanları (normalize 0..1)
  // Ön görünüm
  static const Map<String, List<Rect>> _frontRegions = {
    'chest': [Rect.fromLTWH(0.30, 0.22, 0.40, 0.10)],
    'upper_chest': [Rect.fromLTWH(0.30, 0.20, 0.40, 0.06)],
    'lower_chest': [Rect.fromLTWH(0.32, 0.27, 0.36, 0.05)],
    'shoulders': [
      Rect.fromLTWH(0.18, 0.19, 0.12, 0.07),
      Rect.fromLTWH(0.70, 0.19, 0.12, 0.07),
    ],
    'front_delts': [
      Rect.fromLTWH(0.20, 0.20, 0.10, 0.06),
      Rect.fromLTWH(0.70, 0.20, 0.10, 0.06),
    ],
    'side_delts': [
      Rect.fromLTWH(0.16, 0.19, 0.10, 0.07),
      Rect.fromLTWH(0.74, 0.19, 0.10, 0.07),
    ],
    'biceps': [
      Rect.fromLTWH(0.14, 0.28, 0.10, 0.10),
      Rect.fromLTWH(0.76, 0.28, 0.10, 0.10),
    ],
    'forearms': [
      Rect.fromLTWH(0.10, 0.38, 0.10, 0.12),
      Rect.fromLTWH(0.80, 0.38, 0.10, 0.12),
    ],
    'brachialis': [
      Rect.fromLTWH(0.15, 0.30, 0.08, 0.07),
      Rect.fromLTWH(0.77, 0.30, 0.08, 0.07),
    ],
    'core': [Rect.fromLTWH(0.36, 0.32, 0.28, 0.12)],
    'abs': [Rect.fromLTWH(0.36, 0.32, 0.28, 0.12)],
    'obliques': [
      Rect.fromLTWH(0.28, 0.32, 0.10, 0.12),
      Rect.fromLTWH(0.62, 0.32, 0.10, 0.12),
    ],
    'quadriceps': [
      Rect.fromLTWH(0.28, 0.50, 0.18, 0.18),
      Rect.fromLTWH(0.54, 0.50, 0.18, 0.18),
    ],
    'adductors': [
      Rect.fromLTWH(0.40, 0.52, 0.08, 0.12),
      Rect.fromLTWH(0.52, 0.52, 0.08, 0.12),
    ],
    'hip_flexors': [
      Rect.fromLTWH(0.32, 0.44, 0.14, 0.06),
      Rect.fromLTWH(0.54, 0.44, 0.14, 0.06),
    ],
    'calves': [
      Rect.fromLTWH(0.30, 0.72, 0.14, 0.14),
      Rect.fromLTWH(0.56, 0.72, 0.14, 0.14),
    ],
  };

  // Arka görünüm
  static const Map<String, List<Rect>> _backRegions = {
    'back': [Rect.fromLTWH(0.30, 0.22, 0.40, 0.14)],
    'lats': [
      Rect.fromLTWH(0.24, 0.26, 0.16, 0.12),
      Rect.fromLTWH(0.60, 0.26, 0.16, 0.12),
    ],
    'upper_back': [Rect.fromLTWH(0.30, 0.18, 0.40, 0.08)],
    'lower_back': [Rect.fromLTWH(0.36, 0.36, 0.28, 0.08)],
    'traps': [Rect.fromLTWH(0.32, 0.14, 0.36, 0.08)],
    'rhomboids': [Rect.fromLTWH(0.34, 0.22, 0.32, 0.08)],
    'rear_delts': [
      Rect.fromLTWH(0.18, 0.19, 0.12, 0.07),
      Rect.fromLTWH(0.70, 0.19, 0.12, 0.07),
    ],
    'shoulders': [
      Rect.fromLTWH(0.18, 0.19, 0.12, 0.07),
      Rect.fromLTWH(0.70, 0.19, 0.12, 0.07),
    ],
    'rotator_cuff': [
      Rect.fromLTWH(0.22, 0.21, 0.08, 0.06),
      Rect.fromLTWH(0.70, 0.21, 0.08, 0.06),
    ],
    'triceps': [
      Rect.fromLTWH(0.12, 0.28, 0.12, 0.10),
      Rect.fromLTWH(0.76, 0.28, 0.12, 0.10),
    ],
    'glutes': [
      Rect.fromLTWH(0.30, 0.44, 0.18, 0.10),
      Rect.fromLTWH(0.52, 0.44, 0.18, 0.10),
    ],
    'hamstrings': [
      Rect.fromLTWH(0.28, 0.55, 0.18, 0.16),
      Rect.fromLTWH(0.54, 0.55, 0.18, 0.16),
    ],
    'calves': [
      Rect.fromLTWH(0.30, 0.72, 0.14, 0.14),
      Rect.fromLTWH(0.56, 0.72, 0.14, 0.14),
    ],
  };

  @override
  void paint(Canvas canvas, Size size) {
    final regions = showFront ? _frontRegions : _backRegions;

    // 1) Silüet arka planı (koyu gri vücut şekli)
    _drawBodySilhouette(canvas, size);

    // 2) Birincil kasları çiz (kırmızı)
    for (final muscle in primaryMuscles) {
      final rects = regions[muscle.toLowerCase()];
      if (rects != null) {
        for (final rect in rects) {
          _drawMuscleRegion(
            canvas,
            size,
            rect,
            MuscleMapper.primaryColor,
          );
        }
      }
    }

    // 3) İkincil kasları çiz (mavi)
    for (final muscle in secondaryMuscles) {
      final rects = regions[muscle.toLowerCase()];
      if (rects != null) {
        for (final rect in rects) {
          _drawMuscleRegion(
            canvas,
            size,
            rect,
            MuscleMapper.secondaryColor,
          );
        }
      }
    }
  }

  void _drawBodySilhouette(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF424242)
      ..style = PaintingStyle.fill;

    final w = size.width;
    final h = size.height;

    final path = Path();

    // Baş
    path.addOval(Rect.fromCenter(
      center: Offset(w * 0.5, h * 0.08),
      width: w * 0.18,
      height: h * 0.09,
    ));

    // Boyun
    path.addRect(Rect.fromLTWH(w * 0.44, h * 0.12, w * 0.12, h * 0.04));

    // Gövde
    path.addRRect(RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.26, h * 0.16, w * 0.48, h * 0.30),
      const Radius.circular(12),
    ));

    // Kollar (sol)
    path.addRRect(RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.10, h * 0.19, w * 0.18, h * 0.08),
      const Radius.circular(6),
    ));
    path.addRRect(RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.08, h * 0.26, w * 0.16, h * 0.14),
      const Radius.circular(6),
    ));
    path.addRRect(RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.06, h * 0.38, w * 0.14, h * 0.14),
      const Radius.circular(4),
    ));

    // Kollar (sağ)
    path.addRRect(RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.72, h * 0.19, w * 0.18, h * 0.08),
      const Radius.circular(6),
    ));
    path.addRRect(RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.76, h * 0.26, w * 0.16, h * 0.14),
      const Radius.circular(6),
    ));
    path.addRRect(RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.80, h * 0.38, w * 0.14, h * 0.14),
      const Radius.circular(4),
    ));

    // Kalça / Pelvis
    path.addRRect(RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.28, h * 0.44, w * 0.44, h * 0.08),
      const Radius.circular(8),
    ));

    // Bacaklar (sol)
    path.addRRect(RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.26, h * 0.50, w * 0.20, h * 0.22),
      const Radius.circular(8),
    ));
    path.addRRect(RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.28, h * 0.70, w * 0.16, h * 0.18),
      const Radius.circular(6),
    ));

    // Bacaklar (sağ)
    path.addRRect(RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.54, h * 0.50, w * 0.20, h * 0.22),
      const Radius.circular(8),
    ));
    path.addRRect(RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.56, h * 0.70, w * 0.16, h * 0.18),
      const Radius.circular(6),
    ));

    canvas.drawPath(path, paint);
  }

  void _drawMuscleRegion(
    Canvas canvas,
    Size size,
    Rect normalizedRect,
    Color color,
  ) {
    final paint = Paint()
      ..color = color.withOpacity(0.75)
      ..style = PaintingStyle.fill;

    final rect = Rect.fromLTWH(
      normalizedRect.left * size.width,
      normalizedRect.top * size.height,
      normalizedRect.width * size.width,
      normalizedRect.height * size.height,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(6)),
      paint,
    );

    // Hafif glow efekti
    final glowPaint = Paint()
      ..color = color.withOpacity(0.15)
      ..style = PaintingStyle.fill
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);

    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.inflate(2), const Radius.circular(8)),
      glowPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _BodySilhouettePainter oldDelegate) {
    return oldDelegate.showFront != showFront ||
        oldDelegate.primaryMuscles != primaryMuscles ||
        oldDelegate.secondaryMuscles != secondaryMuscles;
  }
}
