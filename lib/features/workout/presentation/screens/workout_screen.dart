// ─────────────────────────────────────────────────────
// Just One+ — Premium Antrenman Ekranı
// SegmentedControl ile Antrenman/Programlar sekmeleri.
// 4'lü Aksiyon Grid, Hemen Başla Banner, Top 10 Carousel.
// Egzersiz Kütüphanesi + 3-2-1 Geri Sayım Animasyonu.
// Pure Black/White/Silver premium tasarım dili.
// ─────────────────────────────────────────────────────

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/router.dart';
import '../../data/mock_workout_data.dart';
import '../../domain/models/workout_session_model.dart';

/// Premium Antrenman Ana Ekranı.
class WorkoutScreen extends StatefulWidget {
  const WorkoutScreen({super.key});

  @override
  State<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends State<WorkoutScreen> {
  // ── Sekme durumu ──
  int _selectedTab = 0; // 0 = Antrenman, 1 = Programlar

  // ── Kullanıcının oluşturduğu antrenmanlar (ileride Supabase'den gelecek) ──
  final List<Map<String, dynamic>> _myWorkouts = [];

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
      child: Column(
        children: [
          // ── Header + Segmented Control ──
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(),
                const SizedBox(height: 16),
                _buildSegmentedControl(),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ── Sekme İçeriği ──
          Expanded(
            child: _selectedTab == 0
                ? _buildAntrenmanTab()
                : _buildProgramlarTab(),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // GERİ SAYIM ANİMASYONU — 3.. 2.. 1.. GO!
  // ═══════════════════════════════════════════════════

  void _startCountdownAndNavigate() {
    showGeneralDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withOpacity(0.95),
      transitionDuration: const Duration(milliseconds: 200),
      pageBuilder: (ctx, anim1, anim2) {
        return const _CountdownOverlay();
      },
    ).then((_) {
      if (mounted) {
        context.push(AppRoutes.activeWorkout);
      }
    });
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
  // SEGMENTED CONTROL — Antrenman / Programlar
  // ═══════════════════════════════════════════════════

  Widget _buildSegmentedControl() {
    return Container(
      height: 44,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.surfaceHigh,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          _buildSegmentTab('Antrenman', 0),
          _buildSegmentTab('Programlar', 1),
        ],
      ),
    );
  }

  Widget _buildSegmentTab(String label, int index) {
    final isSelected = _selectedTab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedTab = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
          decoration: BoxDecoration(
            color: isSelected ? AppColors.surfaceHighest : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Center(
            child: Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                color: isSelected
                    ? Colors.white
                    : AppColors.primary.withOpacity(0.5),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // ANTRENMAN SEKMESİ
  // ═══════════════════════════════════════════════════

  Widget _buildAntrenmanTab() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSearchBar(),
                const SizedBox(height: 20),
                // Oluşturulan antrenman yoksa → Empty State + Buton
                if (_myWorkouts.isEmpty) _buildEmptyStateAndCreateButton(),
                if (_myWorkouts.isEmpty) const SizedBox(height: 24),
                _buildStartNowBanner(),
                const SizedBox(height: 24),
                _buildActionGrid(),
              ],
            ),
          ),
          const SizedBox(height: 28),
          _buildTop10Section(),
          const SizedBox(height: 28),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
            child: _buildExerciseLibraryCard(),
          ),
          const SizedBox(height: 100),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // PROGRAMLAR SEKMESİ — Placeholder
  // ═══════════════════════════════════════════════════

  Widget _buildProgramlarTab() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: AppColors.surfaceHigh,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Icon(
              Icons.schedule_rounded,
              size: 40,
              color: AppColors.primary.withOpacity(0.3),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Çok Yakında',
            style: GoogleFonts.outfit(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Programlar modülü üzerinde çalışıyoruz.\nKısa sürede burada olacak!',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 14,
              color: AppColors.primary.withOpacity(0.4),
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // BOŞ DURUM + ANTRENMAN OLUŞTUR BUTONU
  // ═══════════════════════════════════════════════════

  Widget _buildEmptyStateAndCreateButton() {
    return Column(
      children: [
        const SizedBox(height: 8),
        Text(
          'Oluşturduğun antrenman bulunmamaktadır.',
          style: GoogleFonts.inter(
            fontSize: 14,
            color: AppColors.primary.withOpacity(0.4),
            fontWeight: FontWeight.w400,
          ),
        ),
        const SizedBox(height: 16),
        GestureDetector(
          onTap: () => context.push(AppRoutes.createWorkout),
          child: Container(
            width: double.infinity,
            height: 52,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(
              child: Text(
                'ANTRENMAN OLUŞTUR',
                style: GoogleFonts.outfit(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Colors.black,
                  letterSpacing: 1.2,
                ),
              ),
            ),
          ),
        ),
      ],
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
    final screenWidth = MediaQuery.of(context).size.width;
    final cardWidth = (screenWidth - 40 - 12) / 2;

    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: _actionGridItems.asMap().entries.map((entry) {
        final index = entry.key;
        final item = entry.value;
        return SizedBox(
          width: cardWidth,
          height: 130,
          child: GestureDetector(
            onTap: () {
              if (index == 0) {
                // BENİM OLUŞTURDUKLARIM → Create Workout
                context.push(AppRoutes.createWorkout);
              }
              // Diğer kartlar ileride eklenecek
            },
            child: _buildActionCard(
              title: item['title'] as String,
              imagePath: item['image'] as String,
            ),
          ),
        );
      }).toList(),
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
    return GestureDetector(
      onTap: _startCountdownAndNavigate,
      child: Container(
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
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // TOP 10 ANTRENMAN — Yatay Carousel + filigran rakam
  // ═══════════════════════════════════════════════════

  Widget _buildTop10Section() {
    const workouts = MockWorkoutData.top10Workouts;

    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(20, 28, 0, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Başlık ──
          Text(
            'TOP 10 ANTRENMAN',
            style: GoogleFonts.outfit(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Colors.black,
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
              padding: const EdgeInsets.only(right: 20),
              itemCount: workouts.length,
              separatorBuilder: (_, __) => const SizedBox(width: 14),
              itemBuilder: (context, index) {
                final workout = workouts[index];
                return _buildTop10Card(
                  rank: index + 1,
                  workout: workout,
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTop10Card({
    required int rank,
    required WorkoutSessionModel workout,
  }) {
    return Container(
      width: 170,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        image: DecorationImage(
          image: AssetImage(workout.imageAsset ?? 'assets/images/bg1.jpg'),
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
                    workout.title,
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
                    workout.subtitle ?? '${workout.estimatedMinutes} dk',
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

  // ═══════════════════════════════════════════════════
  // EGZERSİZ KÜTÜPHANESİ — Full-width premium kart
  // ═══════════════════════════════════════════════════

  Widget _buildExerciseLibraryCard() {
    return GestureDetector(
      onTap: () => context.push(AppRoutes.exerciseLibrary),
      child: Container(
        width: double.infinity,
        height: 180,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          image: const DecorationImage(
            image: AssetImage('assets/images/bg2.jpg'),
            fit: BoxFit.cover,
            colorFilter: ColorFilter.mode(
              Colors.black38,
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
              Row(
                children: [
                  Icon(
                    Icons.menu_book_rounded,
                    color: AppColors.primary.withOpacity(0.7),
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'EGZERSİZ KÜTÜPHANESİ',
                    style: GoogleFonts.outfit(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: 1.2,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Tüm hareketleri keşfet',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                  color: Colors.white.withOpacity(0.6),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════
// GERİ SAYIM OVERLAY — 3.. 2.. 1.. Pulsing animasyon
// ═══════════════════════════════════════════════════

class _CountdownOverlay extends StatefulWidget {
  const _CountdownOverlay();

  @override
  State<_CountdownOverlay> createState() => _CountdownOverlayState();
}

class _CountdownOverlayState extends State<_CountdownOverlay>
    with SingleTickerProviderStateMixin {
  int _currentNumber = 3;
  late AnimationController _pulseController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _opacityAnimation;

  @override
  void initState() {
    super.initState();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _scaleAnimation = Tween<double>(begin: 0.5, end: 1.8).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeOut),
    );

    _opacityAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeIn),
    );

    _startCountdown();
  }

  void _startCountdown() {
    _pulseController.forward();

    Timer.periodic(const Duration(milliseconds: 1000), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      if (_currentNumber > 1) {
        setState(() {
          _currentNumber--;
        });
        _pulseController.reset();
        _pulseController.forward();
      } else {
        timer.cancel();
        // Kısa gecikme sonra overlay'i kapat
        Future.delayed(const Duration(milliseconds: 600), () {
          if (mounted) {
            Navigator.of(context).pop();
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: AnimatedBuilder(
          animation: _pulseController,
          builder: (context, child) {
            return Opacity(
              opacity: _opacityAnimation.value,
              child: Transform.scale(
                scale: _scaleAnimation.value,
                child: Text(
                  '$_currentNumber',
                  style: GoogleFonts.outfit(
                    fontSize: 120,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: -2,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
