// ─────────────────────────────────────────────────────
// Just One+ — Favorilerim Ekranı
// 3'lü SegmentedControl: Antrenman / Programlar / Egzersizler.
// Riverpod StateProvider ile in-memory favoriler.
// Pure Black/White/Silver premium tasarım dili.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/extensions/string_extensions.dart';
import '../../../../app/router.dart';
import '../../../../core/presentation/widgets/cached_image.dart';
import '../../data/repositories/workout_repository.dart';
import '../../domain/models/exercise_model.dart';
import '../../domain/models/muscle_mapper.dart';

class FavoritesScreen extends ConsumerStatefulWidget {
  const FavoritesScreen({super.key});

  @override
  ConsumerState<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends ConsumerState<FavoritesScreen> {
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
                    color: isSelected ? Colors.black : AppColors.primary.withValues(alpha: 0.5))),
          ),
        ),
      ),
    );
  }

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
  // ANTRENMAN SEKMESİ — Supabase entegrasyonu bekliyor
  // ═══════════════════════════════════════════════════

  Widget _buildAntrenmanTab() {
    // Favori antrenman mekanizması Supabase entegrasyonu bekliyor
    return _buildAntrenmanEmpty();
  }

  // ═══════════════════════════════════════════════════
  // EGZERSİZLER SEKMESİ — Riverpod StateProvider
  // ═══════════════════════════════════════════════════

  Widget _buildEgzersizlerTab() {
    final favIds = ref.watch(favoriteExerciseIdsProvider);

    if (favIds.isEmpty) {
      return _buildEgzersizlerEmpty();
    }

    final catalogAsync = ref.watch(exerciseCatalogProvider);

    return catalogAsync.when(
      loading: () => const Center(child: CircularProgressIndicator(color: Colors.white)),
      error: (_, __) => _buildEgzersizlerEmpty(),
      data: (catalog) {
        final favExercises = catalog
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
      },
    );
  }

  // ═══════════════════════════════════════════════════
  // EGZERSİZ KARTI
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
          Container(
            width: 52, height: 52,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: exercise.safeImageUrl != null
                  ? CachedImage(
                      imageUrl: exercise.safeImageUrl!, width: 52, height: 52, fit: BoxFit.cover,
                      errorWidget: Icon(Icons.fitness_center_rounded,
                          color: AppColors.primary.withValues(alpha: 0.5), size: 22))
                  : Icon(Icons.fitness_center_rounded,
                      color: AppColors.primary.withValues(alpha: 0.5), size: 22),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(exercise.name.toTitleCase,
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
          GestureDetector(
            onTap: () {
              ref.read(favoriteExerciseIdsProvider.notifier).update((s) => {...s}..remove(exercise.id));
              ScaffoldMessenger.of(context).hideCurrentSnackBar();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Row(children: [
                    const Icon(Icons.heart_broken_rounded, color: Colors.white, size: 18),
                    const SizedBox(width: 10),
                    Text('${exercise.name.toTitleCase} favorilerden çıkarıldı',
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
  // EMPTY STATES
  // ═══════════════════════════════════════════════════

  Widget _buildAntrenmanEmpty() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          const Spacer(),
          Icon(Icons.search_rounded, size: 60,
              color: AppColors.primary.withValues(alpha: 0.12)),
          const SizedBox(height: 20),
          Text('Favori antrenman\nbulunmamaktadır.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(fontSize: 15,
                  color: AppColors.primary.withValues(alpha: 0.4),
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
                color: AppColors.primary.withValues(alpha: 0.3)),
          ),
          const SizedBox(height: 20),
          Text('Çok Yakında',
              style: GoogleFonts.outfit(fontSize: 22, fontWeight: FontWeight.w700, color: Colors.white)),
          const SizedBox(height: 8),
          Text('Programlar modülü üzerinde çalışıyoruz.\nKısa sürede burada olacak!',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(fontSize: 14,
                  color: AppColors.primary.withValues(alpha: 0.4), height: 1.5)),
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
              color: AppColors.primary.withValues(alpha: 0.12)),
          const SizedBox(height: 20),
          Text('Favori egzersiz\nbulunmamaktadır.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(fontSize: 15,
                  color: AppColors.primary.withValues(alpha: 0.4),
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
