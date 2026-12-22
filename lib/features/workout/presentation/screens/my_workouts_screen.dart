// ─────────────────────────────────────────────────────
// Just One+ — Benim Oluşturduklarım (My Workouts)
// SegmentedControl ile Antrenman/Programlar sekmeleri.
// Supabase user_workouts entegrasyonu — Riverpod AsyncValue.
// Pure Black/White/Silver premium tasarım dili.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/router.dart';
import '../../../../core/presentation/widgets/custom_confirm_dialog.dart';
import '../../../../shared/widgets/workout_routine_card.dart';
import '../../../../features/profile/presentation/providers/reports_provider.dart';
import '../../../../features/home/presentation/providers/daily_metrics_provider.dart';
import '../../data/models/user_workout_model.dart';
import '../../data/repositories/workout_repository.dart';
import '../providers/showcase_images_provider.dart';
import 'workout_detail_screen.dart';

class MyWorkoutsScreen extends ConsumerStatefulWidget {
  const MyWorkoutsScreen({super.key});

  @override
  ConsumerState<MyWorkoutsScreen> createState() => _MyWorkoutsScreenState();
}

class _MyWorkoutsScreenState extends ConsumerState<MyWorkoutsScreen> {
  int _selectedTab = 0; // 0 = Antrenman, 1 = Programlar

  // ── Arama (Live Search) ──
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() => _searchQuery = _searchController.text);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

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
            const SizedBox(height: 16),
            Expanded(
              child: _selectedTab == 0
                  ? _buildAntrenmanTab()
                  : _buildProgramlarTab(),
            ),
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
          Text('Kendi Rutinim',
              style: GoogleFonts.outfit(fontSize: 22, fontWeight: FontWeight.w700, color: Colors.white)),
        ],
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
        color: AppColors.surfaceHigh, borderRadius: BorderRadius.circular(12)),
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
            borderRadius: BorderRadius.circular(9)),
          child: Center(
            child: Text(label,
                style: GoogleFonts.inter(fontSize: 14,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                    color: isSelected ? Colors.white : AppColors.primary.withValues(alpha: 0.5))),
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // ANTRENMAN SEKMESİ — AsyncValue (Loading/Error/Data)
  // ═══════════════════════════════════════════════════

  Widget _buildAntrenmanTab() {
    final workoutsAsync = ref.watch(myWorkoutsProvider);

    return workoutsAsync.when(
      loading: () => const Center(
        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
      ),
      error: (error, _) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline_rounded, size: 56,
                color: AppColors.primary.withValues(alpha: 0.2)),
            const SizedBox(height: 16),
            Text('Antrenmanlar yüklenemedi.',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(fontSize: 15,
                    color: AppColors.primary.withValues(alpha: 0.4),
                    fontWeight: FontWeight.w400)),
            const SizedBox(height: 16),
            GestureDetector(
              onTap: () => ref.invalidate(myWorkoutsProvider),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.surfaceHigh,
                  borderRadius: BorderRadius.circular(10)),
                child: Text('TEKRAR DENE',
                    style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600,
                        color: Colors.white, letterSpacing: 1)),
              ),
            ),
          ],
        ),
      ),
      data: (workouts) {
        if (workouts.isEmpty) {
          return _buildEmptyState();
        }
        return _buildWorkoutList(workouts);
      },
    );
  }

  // ═══════════════════════════════════════════════════
  // ANTRENMAN LİSTESİ — Veri varken
  // ═══════════════════════════════════════════════════

  Widget _buildWorkoutList(List<UserWorkoutModel> workouts) {
    // ── Filtreleme (case-insensitive) ──
    final query = _searchQuery.toLowerCase();
    final filteredList = query.isEmpty
        ? workouts
        : workouts
            .where((w) => w.name.toLowerCase().contains(query))
            .toList();

    return Column(
      children: [
        // ── Arama Çubuğu (göster: 3+ antrenman varsa) ──
        if (workouts.length >= 3)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: _buildSearchBar(),
          ),
        // Üst kısımda yeni oluştur butonu
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: GestureDetector(
            onTap: () async {
              await context.push(AppRoutes.createWorkout);
              // Provider invalidate CreateWorkoutScreen'de yapılıyor
            },
            child: Container(
              width: double.infinity, height: 48,
              decoration: BoxDecoration(
                color: Colors.white, borderRadius: BorderRadius.circular(12)),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.add_rounded, color: Colors.black, size: 20),
                  const SizedBox(width: 8),
                  Text('YENİ ANTRENMAN',
                      style: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.w700,
                          color: Colors.black, letterSpacing: 1)),
                ],
              ),
            ),
          ),
        ),
        // Antrenman listesi veya boş sonuç
        Expanded(
          child: filteredList.isEmpty
              ? _buildEmptySearchState()
              : ListView.builder(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  itemCount: filteredList.length,
                  itemBuilder: (context, index) {
                    final workout = filteredList[index];

                    // Showcase varsayılan antrenman kartı görseli
                    final showcase = ref.watch(showcaseImagesProvider).valueOrNull;
                    final cardImageUrl = showcase?.defaultWorkoutCardUrl;

                    return Slidable(
                      endActionPane: ActionPane(
                        motion: const BehindMotion(),
                        extentRatio: 0.25,
                        children: [
                          SlidableAction(
                            onPressed: (_) => _confirmDelete(workout),
                            backgroundColor: Colors.red[800]!,
                            foregroundColor: Colors.white,
                            icon: Icons.delete_outline_rounded,
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ],
                      ),
                      child: WorkoutRoutineCard(
                        title: workout.name,
                        imageUrl: cardImageUrl,
                        durationMinutes: workout.durationMinutes,
                        difficulty: workout.level,
                        typeLabel: workout.category.toUpperCase(),
                        typeIcon: _categoryIcon(workout.category),
                        isFavorited: ref.watch(favoriteWorkoutIdsProvider.select(
                          (asyncIds) => asyncIds.valueOrNull?.contains(workout.id) ?? false,
                        )),
                        showFavoriteButton: true,
                        onFavoriteTap: () {
                          ref.read(favoriteWorkoutIdsProvider.notifier).toggle(
                            workout.id,
                            source: 'user_workout',
                          );
                        },
                        onTap: () {
                          // Detay ekranına git — UserWorkoutModel → Map dönüşümü
                          final workoutMap = <String, dynamic>{
                            'id': workout.id,
                            'name': workout.name,
                            'description': workout.description,
                            'workoutType': workout.workoutType,
                            'seviye': workout.level,
                            'odakBolge': workout.targetArea,
                            'hedef': workout.goal,
                            'kategori': workout.category,
                            'sure': workout.durationMinutes,
                            'isUserWorkout': true,
                          };
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => WorkoutDetailScreen(workout: workoutMap),
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════
  // ARAMA ÇUBUĞU — Premium Dark Search Bar
  // ═══════════════════════════════════════════════════

  Widget _buildSearchBar() {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: AppColors.surfaceHigh,
        borderRadius: BorderRadius.circular(12),
      ),
      child: TextField(
        controller: _searchController,
        style: GoogleFonts.inter(fontSize: 14, color: Colors.white, fontWeight: FontWeight.w400),
        cursorColor: AppColors.primary,
        decoration: InputDecoration(
          hintText: 'Antrenman Ara...',
          hintStyle: GoogleFonts.inter(fontSize: 14, color: AppColors.primary.withValues(alpha: 0.35)),
          prefixIcon: Icon(Icons.search_rounded, color: AppColors.primary.withValues(alpha: 0.4), size: 22),
          suffixIcon: _searchQuery.isNotEmpty
              ? GestureDetector(
                  onTap: () => _searchController.clear(),
                  child: Icon(Icons.close_rounded, color: AppColors.primary.withValues(alpha: 0.5), size: 20),
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // EMPTY STATE
  // ═══════════════════════════════════════════════════

  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          const Spacer(),
          Icon(Icons.fitness_center_rounded, size: 64,
              color: AppColors.primary.withValues(alpha: 0.12)),
          const SizedBox(height: 20),
          Text('Henüz kendi rutinini\noluşturmadın.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(fontSize: 15,
                  color: AppColors.primary.withValues(alpha: 0.4),
                  fontWeight: FontWeight.w400, height: 1.5)),
          const SizedBox(height: 28),
          GestureDetector(
            onTap: () async {
              await context.push(AppRoutes.createWorkout);
              // Provider invalidate CreateWorkoutScreen'de yapılıyor
            },
            child: Container(
              width: double.infinity, height: 54,
              decoration: BoxDecoration(
                color: Colors.white, borderRadius: BorderRadius.circular(14)),
              child: Center(
                child: Text('ANTRENMAN OLUŞTUR',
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

  // ═══════════════════════════════════════════════════
  // ARAMA SONUCU BOŞ DURUMU
  // ═══════════════════════════════════════════════════

  Widget _buildEmptySearchState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.search_off_rounded, size: 56,
              color: AppColors.primary.withValues(alpha: 0.15)),
          const SizedBox(height: 16),
          Text('Aranan antrenman bulunamadı.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(fontSize: 15,
                  color: AppColors.primary.withValues(alpha: 0.4),
                  fontWeight: FontWeight.w400)),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // SİL — Onay Modalı
  // ═══════════════════════════════════════════════════

  Future<void> _confirmDelete(UserWorkoutModel workout) async {
    await showCustomConfirmDialog(
      context: context,
      title: 'Antrenmanı Sil',
      subtitle: '"${workout.name}" antrenmanını silmek\nistediğine emin misin?',
      primaryButtonText: 'SİL',
      onPrimaryPressed: () async {
        final repository = ref.read(workoutRepositoryProvider);
        final success = await repository.deleteUserWorkout(workout.id);

        if (success) {
          ref.invalidate(myWorkoutsProvider);
          ref.invalidate(activityReportProvider);
          ref.invalidate(muscleDistributionProvider);
          ref.invalidate(volumeTrendProvider);
          ref.invalidate(personalRecordsProvider);
          ref.invalidate(insightsProvider);
          ref.invalidate(weeklyMetricsProvider);
          if (mounted) {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Row(
                  children: [
                    const Icon(Icons.delete_outline_rounded, color: Colors.white, size: 18),
                    const SizedBox(width: 10),
                    Text('${workout.name} silindi',
                        style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500)),
                  ],
                ),
                backgroundColor: AppColors.surfaceHighest,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                duration: const Duration(seconds: 2),
              ),
            );
          }
        }
      },
    );
  }

  // ═══════════════════════════════════════════════════
  // PROGRAMLAR SEKMESİ — Placeholder
  // ═══════════════════════════════════════════════════

  /// Kategori → İkon eşleştirmesi.
  static IconData _categoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'kuvvet':
        return Icons.fitness_center_rounded;
      case 'kardiyo':
        return Icons.directions_run_rounded;
      case 'esneklik':
        return Icons.self_improvement_rounded;
      case 'hiit':
        return Icons.flash_on_rounded;
      case 'fonksiyonel':
        return Icons.sports_gymnastics_rounded;
      default:
        return Icons.format_list_bulleted;
    }
  }

  Widget _buildProgramlarTab() {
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
}
