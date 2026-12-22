// ─────────────────────────────────────────────────────
// Just One+ — Bana Özel Atananlar Ekranı
// Eğitmen tarafından atanmış antrenmanlar listesi.
// Riverpod entegrasyonu — Pull-to-Refresh.
// Premium geniş kart tasarımı (WorkoutRoutineCard).
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/router.dart';
import '../../../../shared/widgets/workout_routine_card.dart';
import '../../data/models/assigned_workout_model.dart';
import '../../data/repositories/workout_repository.dart';
import '../providers/showcase_images_provider.dart';

/// Kullanıcıya atanmış antrenmanları listeleyen ekran.
///
/// Supabase `assigned_workouts` tablosundan `member_id = currentUser.id`
/// filtresiyle veri çeker. 'cancelled' statüsündekiler gizlenir.
///
/// Özellikler:
/// - Pull-to-Refresh (RefreshIndicator)
/// - Premium geniş kart tasarımı (WorkoutRoutineCard reuse)
/// - Tamamlanmış antrenmanlar: yeşil badge
/// - Boş durum ekranı
class AssignedWorkoutsScreen extends ConsumerWidget {
  const AssignedWorkoutsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncWorkouts = ref.watch(assignedWorkoutsProvider);

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(context),
            const SizedBox(height: 8),
            Expanded(
              child: asyncWorkouts.when(
                data: (workouts) {
                  if (workouts.isEmpty) return _buildEmptyState();
                  return _buildWorkoutList(context, ref, workouts);
                },
                loading: () => const Center(
                  child: CircularProgressIndicator(
                    color: Color(0xFF00E5FF),
                    strokeWidth: 2,
                  ),
                ),
                error: (error, _) => _buildErrorState(ref),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // HEADER — Geri + Başlık
  // ═══════════════════════════════════════════════════

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 20, 0),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back_ios_new_rounded,
                color: Colors.white, size: 20),
          ),
          const SizedBox(width: 4),
          Text(
            'Bana Özel Atananlar',
            style: GoogleFonts.outfit(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // ANTRENMAN LİSTESİ — Pull-to-Refresh + Premium Kartlar
  // ═══════════════════════════════════════════════════

  Widget _buildWorkoutList(
    BuildContext context,
    WidgetRef ref,
    List<AssignedWorkoutModel> workouts,
  ) {
    // Showcase varsayılan antrenman kartı görseli
    final showcase = ref.watch(showcaseImagesProvider).valueOrNull;

    return RefreshIndicator(
      color: const Color(0xFF00E5FF),
      backgroundColor: AppColors.surfaceHigh,
      strokeWidth: 2,
      onRefresh: () async {
        // Provider'ı invalidate et → veriler baştan fetch edilir
        ref.invalidate(assignedWorkoutsProvider);
        // Provider'ın yeni veriyi çekmesini bekle
        await ref.read(assignedWorkoutsProvider.future);
      },
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        itemCount: workouts.length,
        itemBuilder: (context, index) {
          final workout = workouts[index];
          final cardImageUrl = workout.thumbnailUrl ?? showcase?.defaultWorkoutCardUrl;
          final isCompleted = workout.status == 'completed';

          // Tarih subtitle — "23 Mayıs 2026"
          final dateStr = workout.startDate != null
              ? DateFormat('d MMMM yyyy', 'tr_TR').format(workout.startDate!)
              : null;

          return Stack(
            children: [
              WorkoutRoutineCard(
                title: workout.title,
                imageUrl: cardImageUrl,
                durationMinutes: workout.estimatedDuration > 0
                    ? workout.estimatedDuration
                    : null,
                difficulty: workout.level,
                exerciseCount: workout.totalCount > 0
                    ? workout.totalCount
                    : null,
                typeLabel: workout.assignerName ?? 'EĞİTMEN',
                typeIcon: Icons.school_rounded,
                isFavorited: false,
                showFavoriteButton: false,
                subtitle: dateStr,
                onTap: () {
                  // Detay ekranına yönlendir
                  context.push(
                      '${AppRoutes.assignedWorkoutDetail}/${workout.id}');
                },
              ),

              // ── Tamamlandı Badge'i ──
              if (isCompleted)
                Positioned(
                  top: 10,
                  right: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF2ECC71), Color(0xFF27AE60)],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF2ECC71).withValues(alpha: 0.4),
                          blurRadius: 8,
                          spreadRadius: 0,
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.check_circle_rounded,
                            color: Colors.white, size: 13),
                        const SizedBox(width: 4),
                        Text(
                          'Tamamlandı',
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // HATA DURUMU — Yeniden Dene
  // ═══════════════════════════════════════════════════

  Widget _buildErrorState(WidgetRef ref) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.error_outline_rounded,
              size: 56, color: AppColors.primary.withValues(alpha: 0.2)),
          const SizedBox(height: 16),
          Text(
            'Antrenmanlar yüklenemedi',
            style: GoogleFonts.outfit(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.white54,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Bağlantınızı kontrol edip tekrar deneyin.',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 13,
              color: Colors.white30,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 24),
          GestureDetector(
            onTap: () => ref.invalidate(assignedWorkoutsProvider),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.surfaceHigh,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'TEKRAR DENE',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                  letterSpacing: 1,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // BOŞ DURUM
  // ═══════════════════════════════════════════════════

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: AppColors.surfaceHigh,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Icon(Icons.assignment_outlined,
                color: Colors.white.withValues(alpha: 0.15), size: 40),
          ),
          const SizedBox(height: 20),
          Text(
            'Henüz atanmış antrenman yok',
            style: GoogleFonts.outfit(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.white54,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Eğitmeniniz size antrenman atadığında\nburada görünecek.',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 13,
              color: Colors.white30,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
