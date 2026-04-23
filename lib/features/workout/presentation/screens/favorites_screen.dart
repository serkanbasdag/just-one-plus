// ─────────────────────────────────────────────────────
// Just One+ — Favorilerim Ekranı
// 3'lü SegmentedControl: Antrenman / Programlar / Egzersizler.
// Global favori state'ten okuyarak listeleme yapar.
// Pure Black/White/Silver premium tasarım dili.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/router.dart';
import '../../../../core/presentation/widgets/cached_image.dart';
import '../../data/mock_workout_data.dart';
import '../../domain/models/exercise_model.dart';
import '../../domain/models/muscle_mapper.dart';
import 'workout_detail_screen.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  int _selectedTab = 0; // 0 = Antrenman, 1 = Programlar, 2 = Egzersizler

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _buildSegmentedControl(),
            ),
            const SizedBox(height: 24),
            Expanded(child: _buildTabContent()),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // HEADER — Geri + Başlık
  // ═══════════════════════════════════════════════════

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: Container(
              width: 38, height: 38,
              decoration: BoxDecoration(
                color: AppColors.surfaceHigh, borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 16),
            ),
          ),
          const SizedBox(width: 14),
          Text('Favorilerim',
              style: GoogleFonts.outfit(fontSize: 22, fontWeight: FontWeight.w700, color: Colors.white)),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // SEGMENTED CONTROL — Antrenman / Programlar / Egzersizler
  // ═══════════════════════════════════════════════════

  Widget _buildSegmentedControl() {
    return Container(
      height: 44,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.surfaceHigh, borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          _buildSegmentTab('Antrenman', 0),
          _buildSegmentTab('Programlar', 1),
          _buildSegmentTab('Egzersizler', 2),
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
            color: isSelected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(9)),
          child: Center(
            child: Text(label,
                style: GoogleFonts.inter(fontSize: 13,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                    color: isSelected ? Colors.black : AppColors.primary.withOpacity(0.5))),
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // SEKME İÇERİĞİ
  // ═══════════════════════════════════════════════════

  Widget _buildTabContent() {
    switch (_selectedTab) {
      case 0:
        return _buildAntrenmanTab();
      case 1:
        return _buildProgramlarEmpty();
      case 2:
        return _buildEgzersizlerTab();
      default:
        return const SizedBox.shrink();
    }
  }

  // ═══════════════════════════════════════════════════
  // ANTRENMAN SEKMESİ — Favori Antrenmanlar
  // ═══════════════════════════════════════════════════

  Widget _buildAntrenmanTab() {
    final favNames = MockWorkoutData.favoriteWorkoutNames;

    if (favNames.isEmpty) {
      return _buildAntrenmanEmpty();
    }

    // Mock antrenman listesinden favorilenenleri filtrele
    final favWorkouts = MockWorkoutData.myWorkouts
        .where((w) => favNames.contains(w['name'] as String? ?? ''))
        .toList()
        .reversed
        .toList();

    if (favWorkouts.isEmpty) {
      return _buildAntrenmanEmpty();
    }

    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      itemCount: favWorkouts.length,
      itemBuilder: (context, index) {
        return _buildPremiumWorkoutCard(favWorkouts[index], index);
      },
    );
  }

  // ═══════════════════════════════════════════════════
  // EGZERSİZLER SEKMESİ — Favori Egzersizler
  // ═══════════════════════════════════════════════════

  Widget _buildEgzersizlerTab() {
    final favIds = MockWorkoutData.favoriteExerciseIds;

    if (favIds.isEmpty) {
      return _buildEgzersizlerEmpty();
    }

    final favExercises = MockWorkoutData.exercises
        .where((e) => favIds.contains(e.id))
        .toList();

    if (favExercises.isEmpty) {
      return _buildEgzersizlerEmpty();
    }

    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      itemCount: favExercises.length,
      itemBuilder: (context, index) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _buildExerciseCard(favExercises[index]),
        );
      },
    );
  }

  // ═══════════════════════════════════════════════════
  // PREMİUM ANTRENMAN KARTI (Görsel + Gradient)
  // ═══════════════════════════════════════════════════

  Widget _buildPremiumWorkoutCard(Map<String, dynamic> workout, int index) {
    final name = workout['name'] as String? ?? 'İsimsiz Antrenman';
    final sure = workout['sure'] as int?;
    final seviye = workout['seviye'] as String?;
    final workoutType = workout['workoutType'];
    final exercises = workout['exercises'] as List<dynamic>?;
    final exerciseCount = exercises?.where((e) => e['type'] == 'exercise').length ?? 0;

    final bgImages = ['assets/images/bg1.jpg', 'assets/images/bg2.jpg', 'assets/images/bg3.jpg'];
    final bgImage = bgImages[index % bgImages.length];

    String typeLabel;
    IconData typeIcon;
    if (workoutType == 1 || workoutType == 'Sıralı (Klasik)') {
      typeLabel = 'SIRALI';
      typeIcon = Icons.format_list_numbered;
    } else {
      typeLabel = 'LİSTE';
      typeIcon = Icons.format_list_bulleted;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: GestureDetector(
        onTap: () {
          workout['coverImage'] = bgImage;
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => WorkoutDetailScreen(workout: workout),
            ),
          );
        },
        child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
          height: 200,
          width: double.infinity,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Arka Plan
              Image.asset(bgImage, fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(
                  color: AppColors.surfaceHigh,
                  child: const Center(child: Icon(Icons.fitness_center_rounded, color: Colors.white24, size: 48)),
                ),
              ),
              // Gradient
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [
                      Colors.black.withOpacity(0.92),
                      Colors.black.withOpacity(0.4),
                      Colors.transparent,
                    ],
                    stops: const [0.0, 0.55, 1.0],
                  ),
                ),
              ),
              // Favori Kalp
              Positioned(
                top: 8, right: 8,
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      MockWorkoutData.favoriteWorkoutNames.remove(name);
                    });
                    ScaffoldMessenger.of(context).hideCurrentSnackBar();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Row(children: [
                          const Icon(Icons.heart_broken_rounded, color: Colors.white, size: 18),
                          const SizedBox(width: 10),
                          Text('Favorilerden çıkarıldı',
                              style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500)),
                        ]),
                        backgroundColor: AppColors.surfaceHighest,
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  },
                  child: Container(
                    width: 36, height: 36,
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.35),
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: Icon(Icons.favorite_rounded, color: Colors.red, size: 20),
                    ),
                  ),
                ),
              ),
              // Veri
              Positioned(
                bottom: 16, left: 16, right: 16,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(name,
                      style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.w700,
                          color: Colors.white, height: 1.2),
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 16, runSpacing: 6,
                      children: [
                        _buildInfoChip(typeIcon, typeLabel),
                        if (sure != null) _buildInfoChip(Icons.access_time_rounded, '$sure Dakika'),
                        if (seviye != null) _buildInfoChip(Icons.signal_cellular_alt_rounded, seviye),
                        if (exerciseCount > 0) _buildInfoChip(Icons.fitness_center_rounded, '$exerciseCount Egzersiz'),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // EGZERSİZ KARTI (Beyaz kart — Kütüphane stili)
  // ═══════════════════════════════════════════════════

  Widget _buildExerciseCard(ExerciseModel exercise) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          // Sol: Görsel
          Container(
            width: 52, height: 52,
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: exercise.thumbnailUrl != null && exercise.thumbnailUrl!.isNotEmpty
                  ? CachedImage(
                      imageUrl: exercise.thumbnailUrl!, width: 52, height: 52, fit: BoxFit.cover,
                      errorWidget: Icon(Icons.fitness_center_rounded,
                          color: AppColors.primary.withOpacity(0.5), size: 22))
                  : Icon(Icons.fitness_center_rounded,
                      color: AppColors.primary.withOpacity(0.5), size: 22),
            ),
          ),
          const SizedBox(width: 14),
          // Orta: Ad + Hedef Kas
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(exercise.name,
                    style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.black)),
                const SizedBox(height: 3),
                Row(children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100, borderRadius: BorderRadius.circular(6)),
                    child: Text(MuscleMapper.getLocalizedName(exercise.target),
                        style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w500,
                            color: Colors.grey.shade600)),
                  ),
                  const SizedBox(width: 6),
                  Text(exercise.equipment,
                      style: GoogleFonts.inter(fontSize: 11, color: Colors.grey.shade500)),
                ]),
              ],
            ),
          ),
          // Sağ: Favori çıkarma
          GestureDetector(
            onTap: () {
              setState(() {
                MockWorkoutData.favoriteExerciseIds.remove(exercise.id);
              });
              ScaffoldMessenger.of(context).hideCurrentSnackBar();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Row(children: [
                    const Icon(Icons.heart_broken_rounded, color: Colors.white, size: 18),
                    const SizedBox(width: 10),
                    Text('${exercise.name} favorilerden çıkarıldı',
                        style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500)),
                  ]),
                  backgroundColor: AppColors.surfaceHighest,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  duration: const Duration(seconds: 2),
                ),
              );
            },
            child: const Icon(Icons.favorite_rounded, color: Colors.red, size: 22),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // BİLGİ ÇİPİ — İkon + Metin
  // ═══════════════════════════════════════════════════

  Widget _buildInfoChip(IconData icon, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: Colors.white.withOpacity(0.7)),
        const SizedBox(width: 4),
        Text(label,
          style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w500,
              color: Colors.white.withOpacity(0.75), letterSpacing: 0.3)),
      ],
    );
  }

  // ═══════════════════════════════════════════════════
  // EMPTY STATES
  // ═══════════════════════════════════════════════════

  Widget _buildAntrenmanEmpty() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          const Spacer(),
          Icon(Icons.search_rounded, size: 60,
              color: AppColors.primary.withOpacity(0.12)),
          const SizedBox(height: 20),
          Text('Favori antrenman\nbulunmamaktadır.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(fontSize: 15,
                  color: AppColors.primary.withOpacity(0.4),
                  fontWeight: FontWeight.w400, height: 1.5)),
          const SizedBox(height: 28),
          GestureDetector(
            onTap: () => context.push(AppRoutes.myWorkouts),
            child: Container(
              width: double.infinity, height: 54,
              decoration: BoxDecoration(
                color: Colors.white, borderRadius: BorderRadius.circular(14)),
              child: Center(
                child: Text('ANTRENMANLAR',
                    style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.w700,
                        color: Colors.black, letterSpacing: 1.2)),
              ),
            ),
          ),
          const Spacer(flex: 2),
        ],
      ),
    );
  }

  Widget _buildProgramlarEmpty() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 80, height: 80,
            decoration: BoxDecoration(
              color: AppColors.surfaceHigh, borderRadius: BorderRadius.circular(20)),
            child: Icon(Icons.schedule_rounded, size: 40,
                color: AppColors.primary.withOpacity(0.3)),
          ),
          const SizedBox(height: 20),
          Text('Çok Yakında',
              style: GoogleFonts.outfit(fontSize: 22, fontWeight: FontWeight.w700, color: Colors.white)),
          const SizedBox(height: 8),
          Text('Programlar modülü üzerinde çalışıyoruz.\nKısa sürede burada olacak!',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(fontSize: 14,
                  color: AppColors.primary.withOpacity(0.4), height: 1.5)),
        ],
      ),
    );
  }

  Widget _buildEgzersizlerEmpty() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          const Spacer(),
          Icon(Icons.search_rounded, size: 60,
              color: AppColors.primary.withOpacity(0.12)),
          const SizedBox(height: 20),
          Text('Favori egzersiz\nbulunmamaktadır.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(fontSize: 15,
                  color: AppColors.primary.withOpacity(0.4),
                  fontWeight: FontWeight.w400, height: 1.5)),
          const SizedBox(height: 28),
          GestureDetector(
            onTap: () => context.push(AppRoutes.exerciseLibrary),
            child: Container(
              width: double.infinity, height: 54,
              decoration: BoxDecoration(
                color: Colors.white, borderRadius: BorderRadius.circular(14)),
              child: Center(
                child: Text('KÜTÜPHANEYE GİT',
                    style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.w700,
                        color: Colors.black, letterSpacing: 1.2)),
              ),
            ),
          ),
          const Spacer(flex: 2),
        ],
      ),
    );
  }
}
