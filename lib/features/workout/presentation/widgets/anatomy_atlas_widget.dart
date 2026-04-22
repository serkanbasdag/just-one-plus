// ─────────────────────────────────────────────────────
// Just One+ — Elite Anatomi Atlas Widget
// Faz 9.40b: Medikal atlas + dinamik kas renklendirme
//
// Medikal PNG üzerine CustomPaint overlay ile
// birincil (kırmızı glow) ve ikincil (mavi glow) kas
// bölgelerini dinamik olarak boyar.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../domain/models/muscle_mapper.dart';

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

class _AnatomyAtlasWidgetState extends State<AnatomyAtlasWidget>
    with SingleTickerProviderStateMixin {
  bool _showFront = true;
  late AnimationController _fadeCtrl;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 500));
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeInOut);
    _fadeCtrl.forward();
  }

  @override
  void dispose() { _fadeCtrl.dispose(); super.dispose(); }

  void _toggle() {
    _fadeCtrl.reverse().then((_) {
      setState(() => _showFront = !_showFront);
      _fadeCtrl.forward();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _header(),
        const SizedBox(height: 20),
        _diagram(),
        const SizedBox(height: 16),
        _legend(),
        const SizedBox(height: 28),
        _panel('ÇALIŞAN KASLAR (BİRİNCİL)', MuscleMapper.primaryColor,
            MuscleMapper.mapPrimaries(widget.primaryMuscles)),
        const SizedBox(height: 24),
        _panel('ÇALIŞAN KASLAR (İKİNCİL)', MuscleMapper.secondaryColor,
            MuscleMapper.mapSecondaries(widget.secondaryMuscles)),
      ],
    );
  }

  // ── BAŞLIK ──
  Widget _header() => Row(children: [
    Container(width: 3, height: 18, decoration: BoxDecoration(
      color: MuscleMapper.primaryColor, borderRadius: BorderRadius.circular(2))),
    const SizedBox(width: 10),
    Text('Bölge Analizi', style: GoogleFonts.outfit(
      fontSize: 17, fontWeight: FontWeight.w700, color: Colors.white, letterSpacing: 0.3)),
  ]);

  // ── ANATOMİ DİAGRAMI + OVERLAY ──
  Widget _diagram() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF1A1A1A), width: 1),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          children: [
            // Medikal atlas PNG + renk overlay
            FadeTransition(
              opacity: _fadeAnim,
              child: SizedBox(
                width: double.infinity,
                height: 420,
                child: Stack(
                  children: [
                    // Base anatomi görseli
                    Positioned.fill(
                      child: Image.asset(
                        _showFront
                            ? 'assets/images/anatomy_front.png'
                            : 'assets/images/anatomy_back.png',
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => _fallback(),
                      ),
                    ),
                    // Dinamik kas renk overlay
                    Positioned.fill(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          return CustomPaint(
                            size: Size(constraints.maxWidth, constraints.maxHeight),
                            painter: _MuscleOverlayPainter(
                              showFront: _showFront,
                              primaryMuscles: widget.primaryMuscles,
                              secondaryMuscles: widget.secondaryMuscles,
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Üst gradient
            Positioned(top: 0, left: 0, right: 0, height: 50,
              child: Container(decoration: BoxDecoration(gradient: LinearGradient(
                begin: Alignment.topCenter, end: Alignment.bottomCenter,
                colors: [const Color(0xFF0C0C0C).withOpacity(0.7), Colors.transparent])))),
            // Alt gradient
            Positioned(bottom: 0, left: 0, right: 0, height: 70,
              child: Container(decoration: BoxDecoration(gradient: LinearGradient(
                begin: Alignment.topCenter, end: Alignment.bottomCenter,
                colors: [Colors.transparent, const Color(0xFF0C0C0C).withOpacity(0.85)])))),
            // Toggle butonu
            Positioned(top: 14, right: 14, child: GestureDetector(
              onTap: _toggle,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.6),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: Colors.white.withOpacity(0.1), width: 0.5),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 12, offset: const Offset(0, 4))],
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.rotate_right_rounded, color: Colors.white.withOpacity(0.7), size: 15),
                  const SizedBox(width: 6),
                  Text(_showFront ? 'Arka Görünüm' : 'Ön Görünüm',
                    style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w500,
                      color: Colors.white.withOpacity(0.7), letterSpacing: 0.3)),
                ]),
              ),
            )),
            // Sol üst etiket
            Positioned(top: 14, left: 14, child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(color: Colors.black.withOpacity(0.5), borderRadius: BorderRadius.circular(8)),
              child: Text(_showFront ? 'ÖN' : 'ARKA', style: GoogleFonts.outfit(
                fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white.withOpacity(0.5), letterSpacing: 1.5)),
            )),
          ],
        ),
      ),
    );
  }

  // ── LEJANT ──
  Widget _legend() => Row(mainAxisAlignment: MainAxisAlignment.center, children: [
    _dot(MuscleMapper.primaryColor, 'Birincil'),
    const SizedBox(width: 24),
    _dot(MuscleMapper.secondaryColor, 'İkincil'),
    const SizedBox(width: 24),
    _dot(const Color(0xFF555555), 'Pasif'),
  ]);

  Widget _dot(Color c, String l) => Row(mainAxisSize: MainAxisSize.min, children: [
    Container(width: 8, height: 8, decoration: BoxDecoration(
      color: c, shape: BoxShape.circle,
      boxShadow: [BoxShadow(color: c.withOpacity(0.4), blurRadius: 6, spreadRadius: 1)])),
    const SizedBox(width: 6),
    Text(l, style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w500,
      color: Colors.grey[500], letterSpacing: 0.2)),
  ]);

  // ── KAS PANELİ ──
  Widget _panel(String title, Color dot, List<MuscleMapResult> muscles) {
    if (muscles.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(
          color: dot, shape: BoxShape.circle,
          boxShadow: [BoxShadow(color: dot.withOpacity(0.4), blurRadius: 8, spreadRadius: 1)])),
        const SizedBox(width: 10),
        Text(title, style: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.w700,
          color: Colors.white.withOpacity(0.9), letterSpacing: 1.0)),
      ]),
      const SizedBox(height: 14),
      ...muscles.map(_row),
    ]);
  }

  Widget _row(MuscleMapResult m) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(children: [
      Container(width: 36, height: 36, decoration: BoxDecoration(
        color: m.color.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
        child: Icon(m.icon, color: m.color, size: 18)),
      const SizedBox(width: 14),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Expanded(child: Text(m.turkishName, style: GoogleFonts.inter(
            fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white.withOpacity(0.9)),
            overflow: TextOverflow.ellipsis)),
          const SizedBox(width: 8),
          Text('%${m.engagementPercent}', style: GoogleFonts.outfit(
            fontSize: 14, fontWeight: FontWeight.w700, color: m.color)),
        ]),
        const SizedBox(height: 6),
        _bar(m.engagementPercent / 100.0, m.color),
      ])),
    ]),
  );

  Widget _bar(double v, Color c) => Container(
    height: 4,
    decoration: BoxDecoration(color: Colors.white.withOpacity(0.06), borderRadius: BorderRadius.circular(2)),
    child: LayoutBuilder(builder: (_, box) => Stack(children: [
      AnimatedContainer(
        duration: const Duration(milliseconds: 800), curve: Curves.easeOutCubic,
        width: box.maxWidth * v.clamp(0.0, 1.0), height: 4,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(2),
          gradient: LinearGradient(colors: [c.withOpacity(0.6), c]),
          boxShadow: [BoxShadow(color: c.withOpacity(0.3), blurRadius: 6, offset: const Offset(0, 1))])),
    ])),
  );

  Widget _fallback() => Container(
    width: double.infinity, height: 420, color: const Color(0xFF0A0A0A),
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(Icons.accessibility_new_rounded, size: 80, color: Colors.grey[800]),
      const SizedBox(height: 12),
      Text('Anatomi modeli yükleniyor...', style: GoogleFonts.inter(fontSize: 12, color: Colors.grey[700])),
    ]),
  );
}

// ═══════════════════════════════════════════════════════
// MUSCLE OVERLAY PAINTER
// Medikal atlas PNG üzerine yarı-saydam renkli
// bölgeler çizerek kasları vurgular.
// ═══════════════════════════════════════════════════════

class _MuscleOverlayPainter extends CustomPainter {
  final bool showFront;
  final List<String> primaryMuscles;
  final List<String> secondaryMuscles;

  _MuscleOverlayPainter({
    required this.showFront,
    required this.primaryMuscles,
    required this.secondaryMuscles,
  });

  // Görsel içindeki vücudun yaklaşık sınırları (normalize 0..1)
  // PNG'nin contain fit ile ortalandığını hesaba katarak
  // vücut merkezi ~0.5, genişlik ~0.55, üst ~0.04, alt ~0.96
  
  // ÖN GÖRÜNÜM kas bölgeleri — oval/eliptik path'ler
  static const Map<String, List<_MuscleRegion>> _front = {
    'chest': [
      _MuscleRegion(0.36, 0.24, 0.13, 0.06),
      _MuscleRegion(0.51, 0.24, 0.13, 0.06),
    ],
    'upper_chest': [
      _MuscleRegion(0.38, 0.22, 0.10, 0.04),
      _MuscleRegion(0.52, 0.22, 0.10, 0.04),
    ],
    'lower_chest': [
      _MuscleRegion(0.39, 0.28, 0.09, 0.03),
      _MuscleRegion(0.52, 0.28, 0.09, 0.03),
    ],
    'shoulders': [
      _MuscleRegion(0.28, 0.20, 0.08, 0.05),
      _MuscleRegion(0.64, 0.20, 0.08, 0.05),
    ],
    'front_delts': [
      _MuscleRegion(0.30, 0.21, 0.06, 0.04),
      _MuscleRegion(0.64, 0.21, 0.06, 0.04),
    ],
    'side_delts': [
      _MuscleRegion(0.26, 0.20, 0.06, 0.05),
      _MuscleRegion(0.68, 0.20, 0.06, 0.05),
    ],
    'biceps': [
      _MuscleRegion(0.26, 0.29, 0.05, 0.07),
      _MuscleRegion(0.69, 0.29, 0.05, 0.07),
    ],
    'triceps': [
      _MuscleRegion(0.24, 0.30, 0.04, 0.06),
      _MuscleRegion(0.72, 0.30, 0.04, 0.06),
    ],
    'forearms': [
      _MuscleRegion(0.22, 0.38, 0.05, 0.08),
      _MuscleRegion(0.73, 0.38, 0.05, 0.08),
    ],
    'brachialis': [
      _MuscleRegion(0.25, 0.33, 0.04, 0.04),
      _MuscleRegion(0.71, 0.33, 0.04, 0.04),
    ],
    'core': [_MuscleRegion(0.44, 0.33, 0.12, 0.08)],
    'abs': [_MuscleRegion(0.44, 0.33, 0.12, 0.08)],
    'obliques': [
      _MuscleRegion(0.36, 0.34, 0.06, 0.07),
      _MuscleRegion(0.58, 0.34, 0.06, 0.07),
    ],
    'quadriceps': [
      _MuscleRegion(0.37, 0.52, 0.08, 0.12),
      _MuscleRegion(0.55, 0.52, 0.08, 0.12),
    ],
    'adductors': [
      _MuscleRegion(0.43, 0.52, 0.05, 0.08),
      _MuscleRegion(0.52, 0.52, 0.05, 0.08),
    ],
    'hip_flexors': [
      _MuscleRegion(0.38, 0.44, 0.07, 0.04),
      _MuscleRegion(0.55, 0.44, 0.07, 0.04),
    ],
    'calves': [
      _MuscleRegion(0.38, 0.73, 0.06, 0.09),
      _MuscleRegion(0.56, 0.73, 0.06, 0.09),
    ],
  };

  // ARKA GÖRÜNÜM
  static const Map<String, List<_MuscleRegion>> _back = {
    'back': [_MuscleRegion(0.40, 0.26, 0.20, 0.10)],
    'lats': [
      _MuscleRegion(0.33, 0.28, 0.10, 0.10),
      _MuscleRegion(0.57, 0.28, 0.10, 0.10),
    ],
    'upper_back': [_MuscleRegion(0.38, 0.20, 0.24, 0.06)],
    'lower_back': [_MuscleRegion(0.42, 0.38, 0.16, 0.06)],
    'traps': [_MuscleRegion(0.40, 0.15, 0.20, 0.07)],
    'rhomboids': [_MuscleRegion(0.40, 0.24, 0.20, 0.06)],
    'rear_delts': [
      _MuscleRegion(0.28, 0.20, 0.08, 0.05),
      _MuscleRegion(0.64, 0.20, 0.08, 0.05),
    ],
    'shoulders': [
      _MuscleRegion(0.28, 0.20, 0.08, 0.05),
      _MuscleRegion(0.64, 0.20, 0.08, 0.05),
    ],
    'rotator_cuff': [
      _MuscleRegion(0.32, 0.22, 0.06, 0.04),
      _MuscleRegion(0.62, 0.22, 0.06, 0.04),
    ],
    'triceps': [
      _MuscleRegion(0.24, 0.29, 0.06, 0.07),
      _MuscleRegion(0.70, 0.29, 0.06, 0.07),
    ],
    'forearms': [
      _MuscleRegion(0.22, 0.38, 0.05, 0.08),
      _MuscleRegion(0.73, 0.38, 0.05, 0.08),
    ],
    'glutes': [
      _MuscleRegion(0.37, 0.44, 0.10, 0.07),
      _MuscleRegion(0.53, 0.44, 0.10, 0.07),
    ],
    'hamstrings': [
      _MuscleRegion(0.37, 0.55, 0.08, 0.12),
      _MuscleRegion(0.55, 0.55, 0.08, 0.12),
    ],
    'calves': [
      _MuscleRegion(0.38, 0.72, 0.06, 0.10),
      _MuscleRegion(0.56, 0.72, 0.06, 0.10),
    ],
  };

  @override
  void paint(Canvas canvas, Size size) {
    final regions = showFront ? _front : _back;

    for (final key in primaryMuscles) {
      final regs = regions[key.toLowerCase()];
      if (regs != null) {
        for (final r in regs) {
          _paintRegion(canvas, size, r, MuscleMapper.primaryColor);
        }
      }
    }
    for (final key in secondaryMuscles) {
      final regs = regions[key.toLowerCase()];
      if (regs != null) {
        for (final r in regs) {
          _paintRegion(canvas, size, r, MuscleMapper.secondaryColor);
        }
      }
    }
  }

  void _paintRegion(Canvas canvas, Size size, _MuscleRegion r, Color color) {
    final cx = r.cx * size.width;
    final cy = r.cy * size.height;
    final rx = r.rx * size.width;
    final ry = r.ry * size.height;

    final rect = Rect.fromCenter(center: Offset(cx, cy), width: rx * 2, height: ry * 2);

    // İç dolgu — yarı saydam
    final fill = Paint()
      ..color = color.withOpacity(0.35)
      ..style = PaintingStyle.fill;
    canvas.drawOval(rect, fill);

    // Dış glow — büyük blur
    final glow = Paint()
      ..color = color.withOpacity(0.18)
      ..style = PaintingStyle.fill
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14);
    canvas.drawOval(rect.inflate(4), glow);

    // İç parlama — küçük, yoğun
    final innerGlow = Paint()
      ..color = color.withOpacity(0.25)
      ..style = PaintingStyle.fill
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    canvas.drawOval(rect.deflate(rx * 0.2), innerGlow);
  }

  @override
  bool shouldRepaint(covariant _MuscleOverlayPainter old) =>
      old.showFront != showFront ||
      old.primaryMuscles != primaryMuscles ||
      old.secondaryMuscles != secondaryMuscles;
}

/// Normalize edilmiş kas bölgesi (elips merkezi + yarıçaplar, 0..1 aralığında)
class _MuscleRegion {
  final double cx, cy, rx, ry;
  const _MuscleRegion(this.cx, this.cy, this.rx, this.ry);
}
