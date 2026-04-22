// ─────────────────────────────────────────────────────
// Just One+ — Elite Anatomi Atlas Widget
// Faz 9.40: Photo-realistic anatomy + data dashboard
//
// Medikal atlas kalitesinde anatomi görseli üzerinde
// birincil (kırmızı) ve ikincil (mavi) kas vurgulaması.
// Premium progress bar'lı veri panelleri.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../domain/models/muscle_mapper.dart';

/// Elite anatomi dashboard widget'ı.
///
/// Photo-realistic kas modeli + Ön/Arka geçiş +
/// Birincil/İkincil veri panelleri (ilerleme çubukları ile).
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
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeInOut,
    );
    _fadeController.forward();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  void _toggleView() {
    _fadeController.reverse().then((_) {
      setState(() => _showFront = !_showFront);
      _fadeController.forward();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── BAŞLIK ──
        _buildSectionHeader(),
        const SizedBox(height: 20),

        // ── ANATOMİ GÖRSELİ ──
        _buildAnatomyDiagram(),
        const SizedBox(height: 16),

        // ── MİNİMALİST LEJANT ──
        _buildMinimalLegend(),
        const SizedBox(height: 28),

        // ── BİRİNCİL KASLAR PANELİ ──
        _buildMusclePanelSection(
          title: 'ÇALIŞAN KASLAR (BİRİNCİL)',
          dotColor: MuscleMapper.primaryColor,
          muscles: MuscleMapper.mapPrimaries(widget.primaryMuscles),
        ),
        const SizedBox(height: 24),

        // ── İKİNCİL KASLAR PANELİ ──
        _buildMusclePanelSection(
          title: 'ÇALIŞAN KASLAR (İKİNCİL)',
          dotColor: MuscleMapper.secondaryColor,
          muscles: MuscleMapper.mapSecondaries(widget.secondaryMuscles),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════
  // BAŞLIK
  // ═══════════════════════════════════════════════════

  Widget _buildSectionHeader() {
    return Row(
      children: [
        Container(
          width: 3,
          height: 18,
          decoration: BoxDecoration(
            color: MuscleMapper.primaryColor,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          'Bölge Analizi',
          style: GoogleFonts.outfit(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: Colors.white,
            letterSpacing: 0.3,
          ),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════
  // ANATOMİ DİAGRAMI — Photo-realistic
  // ═══════════════════════════════════════════════════

  Widget _buildAnatomyDiagram() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF1A1A1A), width: 1),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          children: [
            // ── Anatomi Görseli ──
            FadeTransition(
              opacity: _fadeAnimation,
              child: SizedBox(
                width: double.infinity,
                height: 420,
                child: Image.asset(
                  _showFront
                      ? 'assets/images/anatomy_front.png'
                      : 'assets/images/anatomy_back.png',
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => _buildFallbackSilhouette(),
                ),
              ),
            ),

            // ── Üst Gradient (subtle) ──
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 60,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      const Color(0xFF0C0C0C).withOpacity(0.8),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),

            // ── Alt Gradient ──
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              height: 80,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      const Color(0xFF0C0C0C).withOpacity(0.9),
                    ],
                  ),
                ),
              ),
            ),

            // ── Ön/Arka Toggle Butonu ──
            Positioned(
              top: 14,
              right: 14,
              child: GestureDetector(
                onTap: _toggleView,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.6),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.1),
                      width: 0.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.3),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.rotate_right_rounded,
                        color: Colors.white.withOpacity(0.7),
                        size: 15,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _showFront ? 'Arka Görünüm' : 'Ön Görünüm',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: Colors.white.withOpacity(0.7),
                          letterSpacing: 0.3,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // ── Sol üst etiket ──
            Positioned(
              top: 14,
              left: 14,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.5),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _showFront ? 'ÖN' : 'ARKA',
                  style: GoogleFonts.outfit(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Colors.white.withOpacity(0.5),
                    letterSpacing: 1.5,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // MİNİMALİST LEJANT
  // ═══════════════════════════════════════════════════

  Widget _buildMinimalLegend() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _legendDot(MuscleMapper.primaryColor, 'Birincil'),
        const SizedBox(width: 24),
        _legendDot(MuscleMapper.secondaryColor, 'İkincil'),
        const SizedBox(width: 24),
        _legendDot(const Color(0xFF555555), 'Pasif'),
      ],
    );
  }

  Widget _legendDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.4),
                blurRadius: 6,
                spreadRadius: 1,
              ),
            ],
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: Colors.grey[500],
            letterSpacing: 0.2,
          ),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════
  // KAS PANEL SEKSİYONU (Progress Bar'lı)
  // ═══════════════════════════════════════════════════

  Widget _buildMusclePanelSection({
    required String title,
    required Color dotColor,
    required List<MuscleMapResult> muscles,
  }) {
    if (muscles.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Panel Başlığı ──
        Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: dotColor.withOpacity(0.4),
                    blurRadius: 8,
                    spreadRadius: 1,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Text(
              title,
              style: GoogleFonts.outfit(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Colors.white.withOpacity(0.9),
                letterSpacing: 1.0,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // ── Kas Satırları ──
        ...muscles.map((m) => _buildMuscleRow(m)),
      ],
    );
  }

  Widget _buildMuscleRow(MuscleMapResult muscle) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          // ── İkon ──
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: muscle.color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              muscle.icon,
              color: muscle.color,
              size: 18,
            ),
          ),
          const SizedBox(width: 14),

          // ── İsim + Progress ──
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        muscle.turkishName,
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Colors.white.withOpacity(0.9),
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '%${muscle.engagementPercent}',
                      style: GoogleFonts.outfit(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: muscle.color,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),

                // ── Progress Bar ──
                _buildProgressBar(
                  muscle.engagementPercent / 100.0,
                  muscle.color,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // PREMIUM PROGRESS BAR
  // ═══════════════════════════════════════════════════

  Widget _buildProgressBar(double value, Color color) {
    return Container(
      height: 4,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.06),
        borderRadius: BorderRadius.circular(2),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          return Stack(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 800),
                curve: Curves.easeOutCubic,
                width: constraints.maxWidth * value.clamp(0.0, 1.0),
                height: 4,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(2),
                  gradient: LinearGradient(
                    colors: [
                      color.withOpacity(0.6),
                      color,
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: color.withOpacity(0.3),
                      blurRadius: 6,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // FALLBACK — Görsel yüklenemezse
  // ═══════════════════════════════════════════════════

  Widget _buildFallbackSilhouette() {
    return Container(
      width: double.infinity,
      height: 420,
      color: const Color(0xFF0A0A0A),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.accessibility_new_rounded,
            size: 80,
            color: Colors.grey[800],
          ),
          const SizedBox(height: 12),
          Text(
            'Anatomi modeli yükleniyor...',
            style: GoogleFonts.inter(
              fontSize: 12,
              color: Colors.grey[700],
            ),
          ),
        ],
      ),
    );
  }
}
