// ─────────────────────────────────────────────────────
// Just One+ — Premium Antrenman Ekranı
// 4'lü Aksiyon Grid, Hemen Başla Banner, Top 10 Carousel.
// Pure Black/White/Silver premium tasarım dili.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/theme/app_colors.dart';

/// Premium Antrenman Ana Ekranı.
class WorkoutScreen extends StatelessWidget {
  const WorkoutScreen({super.key});

  // ── Mock Top 10 Antrenman Verisi ──
  static const List<Map<String, String>> _top10Items = [
    {
      'title': 'Full Body Burner',
      'subtitle': '45 dk • Yüksek Yoğunluk',
      'image': 'assets/images/bg1.jpg',
    },
    {
      'title': 'Üst Vücut Gücü',
      'subtitle': '35 dk • Orta Seviye',
      'image': 'assets/images/bg2.jpg',
    },
    {
      'title': 'HIIT Kardiyo',
      'subtitle': '25 dk • İleri Seviye',
      'image': 'assets/images/bg3.jpg',
    },
    {
      'title': 'Core & Stability',
      'subtitle': '30 dk • Başlangıç',
      'image': 'assets/images/bg1.jpg',
    },
    {
      'title': 'Alt Vücut Fokus',
      'subtitle': '40 dk • Orta Seviye',
      'image': 'assets/images/bg2.jpg',
    },
    {
      'title': 'Tabata Inferno',
      'subtitle': '20 dk • Yüksek Yoğunluk',
      'image': 'assets/images/bg3.jpg',
    },
    {
      'title': 'Fonksiyonel Güç',
      'subtitle': '50 dk • İleri Seviye',
      'image': 'assets/images/bg1.jpg',
    },
    {
      'title': 'Esneklik & Mobilite',
      'subtitle': '30 dk • Her Seviye',
      'image': 'assets/images/bg2.jpg',
    },
    {
      'title': 'Push-Pull Split',
      'subtitle': '45 dk • Orta Seviye',
      'image': 'assets/images/bg3.jpg',
    },
    {
      'title': 'Sabah Enerjisi',
      'subtitle': '20 dk • Başlangıç',
      'image': 'assets/images/bg1.jpg',
    },
  ];

  // ── 4'lü Aksiyon Grid Verisi ──
  static const List<Map<String, dynamic>> _actionGridItems = [
    {
      'title': 'BENİM\nOLUŞTURDUKLARIM',
      'icon': Icons.add_circle_outline_rounded,
      'image': 'assets/images/bg1.jpg',
    },
    {
      'title': 'EĞİTMENDEN\nGELENLER',
      'icon': Icons.school_rounded,
      'image': 'assets/images/bg2.jpg',
    },
    {
      'title': 'FAVORİLERİM',
      'icon': Icons.favorite_border_rounded,
      'image': 'assets/images/bg3.jpg',
    },
    {
      'title': 'EN SON\nYAPTIKLARIM',
      'icon': Icons.history_rounded,
      'image': 'assets/images/bg1.jpg',
    },
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            const SizedBox(height: 20),
            _buildSearchBar(),
            const SizedBox(height: 24),
            _buildActionGrid(),
            const SizedBox(height: 24),
            _buildStartNowBanner(),
            const SizedBox(height: 28),
            _buildTop10Section(),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // HEADER — "Antrenman" büyük başlık
  // ═══════════════════════════════════════════════════

  Widget _buildHeader() {
    return Text(
      'Antrenman',
      style: GoogleFonts.outfit(
        fontSize: 32,
        fontWeight: FontWeight.w800,
        color: Colors.white,
        letterSpacing: -0.5,
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // ARAMA ÇUBUĞU — Premium dark search field
  // ═══════════════════════════════════════════════════

  Widget _buildSearchBar() {
    return Container(
      height: 52,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: TextField(
        style: GoogleFonts.inter(
          color: Colors.white,
          fontSize: 15,
        ),
        cursorColor: AppColors.primary,
        decoration: InputDecoration(
          hintText: 'Ara',
          hintStyle: GoogleFonts.inter(
            color: AppColors.primary.withOpacity(0.4),
            fontSize: 15,
            fontWeight: FontWeight.w400,
          ),
          prefixIcon: Icon(
            Icons.search_rounded,
            color: AppColors.primary.withOpacity(0.5),
            size: 22,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(
              color: AppColors.primary.withOpacity(0.3),
              width: 1,
            ),
          ),
          contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // 4'LÜ AKSİYON GRİD — 2x2 premium kartlar
  // ═══════════════════════════════════════════════════

  Widget _buildActionGrid() {
    return Builder(
      builder: (context) {
        final screenWidth = MediaQuery.of(context).size.width;
        final cardWidth = (screenWidth - 40 - 12) / 2;

        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: _actionGridItems.map((item) {
            return SizedBox(
              width: cardWidth,
              height: 130,
              child: _buildActionCard(
                title: item['title'] as String,
                imagePath: item['image'] as String,
              ),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildActionCard({
    required String title,
    required String imagePath,
  }) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        image: DecorationImage(
          image: AssetImage(imagePath),
          fit: BoxFit.cover,
          colorFilter: ColorFilter.mode(
            Colors.black.withOpacity(0.3),
            BlendMode.darken,
          ),
        ),
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.transparent,
              Colors.black.withOpacity(0.4),
              Colors.black.withOpacity(0.85),
            ],
            stops: const [0.2, 0.5, 1.0],
          ),
        ),
        padding: const EdgeInsets.all(14),
        child: Align(
          alignment: Alignment.bottomLeft,
          child: Text(
            title,
            style: GoogleFonts.outfit(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              letterSpacing: 0.8,
              height: 1.3,
            ),
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // HEMEN BAŞLA BANNER — Full-width premium CTA
  // ═══════════════════════════════════════════════════

  Widget _buildStartNowBanner() {
    return Container(
      width: double.infinity,
      height: 180,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        image: const DecorationImage(
          image: AssetImage('assets/images/bg3.jpg'),
          fit: BoxFit.cover,
          colorFilter: ColorFilter.mode(
            Colors.black26,
            BlendMode.darken,
          ),
        ),
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.transparent,
              Colors.black.withOpacity(0.5),
              Colors.black.withOpacity(0.9),
            ],
            stops: const [0.2, 0.55, 1.0],
          ),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'HEMEN BAŞLA',
              style: GoogleFonts.outfit(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                letterSpacing: 1.5,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Hızlı antrenman başlat',
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w400,
                color: Colors.white.withOpacity(0.6),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // TOP 10 ANTRENMAN — Yatay Carousel + filigran rakam
  // ═══════════════════════════════════════════════════

  Widget _buildTop10Section() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Başlık ──
        Text(
          'TOP 10 ANTRENMAN',
          style: GoogleFonts.outfit(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Colors.white,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 16),

        // ── Yatay kaydırmalı kart listesi ──
        SizedBox(
          height: 220,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: _top10Items.length,
            separatorBuilder: (_, __) => const SizedBox(width: 14),
            itemBuilder: (context, index) {
              final item = _top10Items[index];
              return _buildTop10Card(
                rank: index + 1,
                title: item['title']!,
                subtitle: item['subtitle']!,
                imagePath: item['image']!,
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildTop10Card({
    required int rank,
    required String title,
    required String subtitle,
    required String imagePath,
  }) {
    return Container(
      width: 170,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        image: DecorationImage(
          image: AssetImage(imagePath),
          fit: BoxFit.cover,
          colorFilter: ColorFilter.mode(
            Colors.black.withOpacity(0.25),
            BlendMode.darken,
          ),
        ),
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.transparent,
              Colors.black.withOpacity(0.4),
              Colors.black.withOpacity(0.88),
            ],
            stops: const [0.25, 0.55, 1.0],
          ),
        ),
        child: Stack(
          children: [
            // ── Filigran Rakam — Devasa, transparan gümüş ──
            Positioned(
              top: 8,
              right: 10,
              child: Text(
                '$rank',
                style: GoogleFonts.outfit(
                  fontSize: 72,
                  fontWeight: FontWeight.w900,
                  color: AppColors.primary.withOpacity(0.12),
                  height: 1.0,
                ),
              ),
            ),

            // ── Alt bilgiler ──
            Positioned(
              left: 14,
              right: 14,
              bottom: 14,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.outfit(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w400,
                      color: AppColors.primary.withOpacity(0.7),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
