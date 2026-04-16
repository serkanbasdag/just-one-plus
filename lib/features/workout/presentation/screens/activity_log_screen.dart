// ─────────────────────────────────────────────────────
// Just One+ — Aktivite Günlüğüm (Activity Log)
// Geçmiş antrenmanları listeleyen premium dark ekran.
// WorkoutRoutineCard shared widget'ını kullanır.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/router.dart';
import '../../../../shared/widgets/workout_routine_card.dart';
import '../../data/mock_workout_data.dart';
import '../../domain/models/workout_session_model.dart';
import '../screens/workout_summary_screen.dart';

class ActivityLogScreen extends StatelessWidget {
  const ActivityLogScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final history = MockWorkoutData.activityHistory;

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            // ── AppBar ──
            _buildHeader(context),
            const SizedBox(height: 8),
            // ── Liste ──
            Expanded(
              child: history.isEmpty
                  ? _buildEmptyState()
                  : ListView.builder(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                      itemCount: history.length,
                      itemBuilder: (context, index) {
                        return _buildHistoryCard(context, history[index], index);
                      },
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
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.surfaceHigh,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.arrow_back_ios_new_rounded,
                  color: Colors.white, size: 16),
            ),
          ),
          const SizedBox(width: 14),
          Text(
            'Aktivite Günlüğüm',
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
  // EMPTY STATE
  // ═══════════════════════════════════════════════════

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.history_rounded,
              size: 64, color: AppColors.primary.withOpacity(0.12)),
          const SizedBox(height: 20),
          Text(
            'Henüz bir antrenman kaydın yok.',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 15,
              color: AppColors.primary.withOpacity(0.4),
              fontWeight: FontWeight.w400,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // GEÇMİŞ ANTRENMAN KARTI
  // ═══════════════════════════════════════════════════

  Widget _buildHistoryCard(
      BuildContext context, Map<String, dynamic> entry, int index) {
    final workout = entry['workout'] as WorkoutSessionModel;
    final date = entry['date'] as DateTime;
    final elapsed = entry['elapsed'] as Duration;
    final source = entry['source'] as String? ?? '';

    // Arka plan görseli — sıralı döngü
    final bgImages = [
      'assets/images/bg1.jpg',
      'assets/images/bg2.jpg',
      'assets/images/bg3.jpg'
    ];
    final bgImage = (workout.imageAsset != null && workout.imageAsset!.isNotEmpty)
        ? workout.imageAsset!
        : bgImages[index % bgImages.length];

    // Tarih formatı: "15 Nisan Salı • 42 Dk"
    final subtitle = _formatHistorySubtitle(date, elapsed, source);

    // Egzersiz sayısı
    final exerciseCount = workout.exercises.length;

    return WorkoutRoutineCard(
      title: workout.title,
      backgroundImage: bgImage,
      durationMinutes: workout.estimatedMinutes,
      difficulty: workout.difficulty,
      exerciseCount: exerciseCount > 0 ? exerciseCount : null,
      typeLabel: source.isNotEmpty ? source.toUpperCase() : 'ANTRENMAN',
      typeIcon: _sourceIcon(source),
      isFavorited: false,
      showFavoriteButton: false,
      subtitle: subtitle,
      onTap: () {
        // Tüm egzersiz ID'lerini "tamamlanmış" olarak işaretle
        final completedIds = workout.exercises
            .map((ews) => ews.exercise.id)
            .toSet();

        final summaryData = WorkoutSummaryData(
          workout: workout,
          elapsed: elapsed,
          completedExerciseIds: completedIds,
          exerciseData: const {},
          isFromHistory: true,
        );
        context.push(AppRoutes.workoutSummary, extra: summaryData);
      },
    );
  }

  // ═══════════════════════════════════════════════════
  // YARDIMCI FONKSIYONLAR
  // ═══════════════════════════════════════════════════

  /// Tarih + süre formatı: "15 Nisan Salı • 42 Dk"
  String _formatHistorySubtitle(
      DateTime date, Duration elapsed, String source) {
    // Türkçe gün ve ay adları
    const dayNames = [
      'Pazartesi', 'Salı', 'Çarşamba', 'Perşembe',
      'Cuma', 'Cumartesi', 'Pazar'
    ];
    const monthNames = [
      'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran',
      'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık'
    ];

    final dayName = dayNames[date.weekday - 1];
    final monthName = monthNames[date.month - 1];
    final elapsedMin = elapsed.inMinutes;

    return '${date.day} $monthName $dayName • $elapsedMin Dk';
  }

  /// Antrenman kaynağına göre ikon
  IconData _sourceIcon(String source) {
    switch (source) {
      case 'Kendi Rutinim':
        return Icons.person_rounded;
      case 'Serbest Antrenman':
        return Icons.flash_on_rounded;
      case 'Eğitmen Programı':
        return Icons.school_rounded;
      default:
        return Icons.fitness_center_rounded;
    }
  }
}
