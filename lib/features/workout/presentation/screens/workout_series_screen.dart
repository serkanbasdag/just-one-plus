// ─────────────────────────────────────────────────────
// Just One+ — Antrenman Serisi Ekranı (Dark Theme)
// Supabase workout_exercises verisi Riverpod ile çekilir.
// Fallback olarak eski mock map formatını da destekler.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/presentation/widgets/cached_image.dart';
import '../../data/mock_workout_data.dart';
import '../../data/models/workout_exercise_model.dart';
import '../../data/repositories/workout_repository.dart';
import '../../domain/models/exercise_model.dart';
import '../../domain/models/muscle_mapper.dart';
import 'exercise_detail_screen.dart';

class WorkoutSeriesScreen extends ConsumerWidget {
  final Map<String, dynamic> workout;

  const WorkoutSeriesScreen({super.key, required this.workout});

  String get _name =>
      workout['title'] as String? ??
      workout['name'] as String? ??
      'İsimsiz Antrenman';
  String? get _workoutId => workout['id']?.toString();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Supabase ID varsa Riverpod'dan çek, yoksa eski mock data
    if (_workoutId != null && _workoutId!.isNotEmpty) {
      return _buildWithSupabase(context, ref);
    }
    return _buildWithMockData(context);
  }

  // ═══════════════════════════════════════════════════
  // SUPABASE — Riverpod workoutExercisesProvider
  // ═══════════════════════════════════════════════════

  Widget _buildWithSupabase(BuildContext context, WidgetRef ref) {
    final exercisesAsync = ref.watch(workoutExercisesProvider(_workoutId!));

    return exercisesAsync.when(
      loading: () => _buildScaffold(
        context,
        exerciseCount: 0,
        body: const Center(
          child: SizedBox(
            width: 24, height: 24,
            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white38),
          ),
        ),
      ),
      error: (_, __) => _buildScaffold(
        context,
        exerciseCount: 0,
        body: _buildEmptyState(),
      ),
      data: (exercises) {
        final exerciseOnly = exercises.where((e) => e.isExercise).toList();
        if (exercises.isEmpty) {
          return _buildScaffold(
            context,
            exerciseCount: 0,
            body: _buildEmptyState(),
          );
        }
        return _buildScaffold(
          context,
          exerciseCount: exerciseOnly.length,
          body: ListView.builder(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
            itemCount: exercises.length,
            itemBuilder: (context, index) {
              final item = exercises[index];
              if (item.isRest) {
                return _buildRestSeparatorSupabase(item);
              }
              return _buildExerciseCardSupabase(context, item, index);
            },
          ),
        );
      },
    );
  }

  Widget _buildExerciseCardSupabase(
      BuildContext context, WorkoutExerciseModel item, int index) {
    final exercise = item.exercise;
    final exerciseName = exercise?.name ?? 'Egzersiz';
    // Robust image URL resolution — tüm olası alanları kontrol et
    final imageUrl = exercise?.thumbnailUrl ?? exercise?.gifUrl ?? '';
    final targetKey = exercise?.target ?? '';

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF1C1C1E),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFF2C2C2E)),
        ),
        child: Row(
          children: [
            // Sıra numarası
            Container(
              width: 28, height: 28,
              decoration: BoxDecoration(
                color: const Color(0xFF2C2C2E),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Center(
                child: Text('${index + 1}',
                    style: GoogleFonts.outfit(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Colors.white)),
              ),
            ),
            const SizedBox(width: 12),

            // Egzersiz görseli
            Container(
              width: 52, height: 52,
              decoration: BoxDecoration(
                color: const Color(0xFF2C2C2E),
                borderRadius: BorderRadius.circular(12),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: imageUrl.isNotEmpty
                    ? CachedImage(
                        imageUrl: imageUrl,
                        width: 52, height: 52,
                        fit: BoxFit.cover,
                        errorWidget: Icon(Icons.fitness_center_rounded,
                            color: Colors.grey.shade500, size: 22))
                    : Icon(Icons.fitness_center_rounded,
                        color: Colors.grey.shade500, size: 22),
              ),
            ),
            const SizedBox(width: 14),

            // Ad + set bilgisi
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(exerciseName,
                      style: GoogleFonts.outfit(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Colors.white),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 3),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      if (targetKey.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFF2C2C2E),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                              MuscleMapper.getLocalizedName(targetKey),
                              style: GoogleFonts.inter(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.grey.shade400)),
                        ),
                    ],
                  ),
                ],
              ),
            ),

            // Set/Tekrar badge
            Flexible(
              flex: 0,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF2C2C2E),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(item.subtitle,
                    style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey.shade300)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRestSeparatorSupabase(WorkoutExerciseModel item) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(child: Divider(color: Colors.grey.shade800, thickness: 0.5)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.timer_outlined, size: 14, color: Colors.grey.shade500),
                const SizedBox(width: 6),
                Text('${item.restSeconds} sn dinlen',
                    style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: Colors.grey.shade500)),
              ],
            ),
          ),
          Expanded(child: Divider(color: Colors.grey.shade800, thickness: 0.5)),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // MOCK DATA FALLBACK — Eski map formatı
  // ═══════════════════════════════════════════════════

  Widget _buildWithMockData(BuildContext context) {
    final exercises = workout['exercises'] as List<dynamic>? ?? [];
    final exerciseCount =
        exercises.where((e) => e['type'] == 'exercise').length;

    return _buildScaffold(
      context,
      exerciseCount: exerciseCount,
      body: exercises.isEmpty
          ? _buildEmptyState()
          : ListView.builder(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
              itemCount: exercises.length,
              itemBuilder: (context, index) {
                final item = exercises[index];
                final type = item['type'] as String? ?? '';
                if (type == 'rest') return _buildRestSeparatorMock(item);
                return _buildExerciseCardMock(context, item, index);
              },
            ),
    );
  }

  Widget _buildExerciseCardMock(
      BuildContext context, Map<String, dynamic> item, int index) {
    final exerciseName = item['exerciseName'] as String? ?? 'Egzersiz';
    final targetKey = item['target'] as String? ?? '';
    final equipment = item['equipment'] as String? ?? '';
    final summary = item['summary'] as String? ?? '';

    final matchingExercise = MockWorkoutData.exercises
        .where((e) => e.name == exerciseName)
        .toList();

    // Robust image URL resolution — map'teki tüm olası anahtarları kontrol et,
    // sonra mock kataloğundaki egzersizin görsellerine fallback yap.
    final imageUrl = _resolveImageUrl(item, matchingExercise.isNotEmpty ? matchingExercise.first : null);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GestureDetector(
        onTap: () {
          if (matchingExercise.isNotEmpty) {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) =>
                    ExerciseDetailScreen(exercise: matchingExercise.first),
              ),
            );
          }
        },
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF1C1C1E),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFF2C2C2E)),
          ),
          child: Row(
            children: [
              Container(
                width: 28, height: 28,
                decoration: BoxDecoration(
                  color: const Color(0xFF2C2C2E),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Center(
                  child: Text('${index + 1}',
                      style: GoogleFonts.outfit(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Colors.white)),
                ),
              ),
              const SizedBox(width: 12),
              Container(
                width: 52, height: 52,
                decoration: BoxDecoration(
                  color: const Color(0xFF2C2C2E),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: imageUrl.isNotEmpty
                      ? CachedImage(
                          imageUrl: imageUrl, width: 52, height: 52,
                          fit: BoxFit.cover,
                          errorWidget: Icon(Icons.fitness_center_rounded,
                              color: Colors.grey.shade500, size: 22))
                      : Icon(Icons.fitness_center_rounded,
                          color: Colors.grey.shade500, size: 22),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(exerciseName,
                        style: GoogleFonts.outfit(
                            fontSize: 15, fontWeight: FontWeight.w700,
                            color: Colors.white),
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 3),
                    Wrap(
                      spacing: 6, runSpacing: 4,
                      children: [
                        if (targetKey.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFF2C2C2E),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                                MuscleMapper.getLocalizedName(targetKey),
                                style: GoogleFonts.inter(
                                    fontSize: 10, fontWeight: FontWeight.w500,
                                    color: Colors.grey.shade400)),
                          ),
                        if (equipment.isNotEmpty)
                          Text(equipment,
                              style: GoogleFonts.inter(
                                  fontSize: 10, color: Colors.grey.shade500)),
                      ],
                    ),
                  ],
                ),
              ),
              if (summary.isNotEmpty)
                Flexible(
                  flex: 0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2C2C2E),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(summary,
                        style: GoogleFonts.inter(
                            fontSize: 11, fontWeight: FontWeight.w600,
                            color: Colors.grey.shade300)),
                  ),
                ),
              const SizedBox(width: 8),
              Icon(Icons.chevron_right_rounded,
                  size: 20, color: Colors.grey.shade500),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRestSeparatorMock(Map<String, dynamic> item) {
    final duration = item['duration'] as int? ?? 30;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(child: Divider(color: Colors.grey.shade800, thickness: 0.5)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.timer_outlined, size: 14, color: Colors.grey.shade500),
                const SizedBox(width: 6),
                Text('$duration sn dinlen',
                    style: GoogleFonts.inter(
                        fontSize: 12, fontWeight: FontWeight.w500,
                        color: Colors.grey.shade500)),
              ],
            ),
          ),
          Expanded(child: Divider(color: Colors.grey.shade800, thickness: 0.5)),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // ROBUST IMAGE URL RESOLUTION
  // ═══════════════════════════════════════════════════

  /// Map verisindeki tüm olası görsel anahtarlarını kontrol eder.
  /// Hiçbiri yoksa mock kataloğundaki egzersiz görselini dener.
  /// Tümü boş/null ise boş string döner (fallback ikonu tetikler).
  String _resolveImageUrl(Map<String, dynamic> item, [ExerciseModel? catalogExercise]) {
    // 1) Map'teki olası anahtarlar
    final candidates = [
      item['gifUrl'] as String?,
      item['image_url'] as String?,
      item['imageUrl'] as String?,
      item['thumbnailUrl'] as String?,
      item['thumbnail_url'] as String?,
      item['cover_image'] as String?,
      item['image'] as String?,
    ];

    for (final url in candidates) {
      if (url != null && url.isNotEmpty) return url;
    }

    // 2) Mock kataloğundaki egzersizin görseli
    if (catalogExercise != null) {
      final catalogUrl = catalogExercise.thumbnailUrl ?? catalogExercise.gifUrl;
      if (catalogUrl != null && catalogUrl.isNotEmpty) return catalogUrl;
    }

    return '';
  }

  // ═══════════════════════════════════════════════════
  // ORTAK SCAFFOLD
  // ═══════════════════════════════════════════════════

  Widget _buildScaffold(BuildContext context,
      {required int exerciseCount, required Widget body}) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: GestureDetector(
          onTap: () => Navigator.of(context).pop(),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF1C1C1E),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.arrow_back_ios_new_rounded,
                  color: Colors.white, size: 16),
            ),
          ),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_name,
                style: GoogleFonts.outfit(
                    fontSize: 18, fontWeight: FontWeight.w700,
                    color: Colors.white),
                maxLines: 1, overflow: TextOverflow.ellipsis),
            Text('$exerciseCount egzersiz',
                style: GoogleFonts.inter(
                    fontSize: 12, color: Colors.grey.shade500)),
          ],
        ),
      ),
      body: Stack(
        children: [
          body,
          Positioned(
            left: 0, right: 0, bottom: 0,
            child: _buildFooterCTA(context),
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
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.playlist_remove_rounded,
              size: 64, color: Colors.grey.shade700),
          const SizedBox(height: 16),
          Text('Bu antrenman için\nhareketler henüz eklenmedi.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                  fontSize: 15,
                  color: Colors.grey.shade500,
                  fontWeight: FontWeight.w400,
                  height: 1.5)),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // FOOTER CTA
  // ═══════════════════════════════════════════════════

  Widget _buildFooterCTA(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      decoration: const BoxDecoration(
        color: Colors.black,
        border: Border(
          top: BorderSide(color: Color(0xFF2C2C2E), width: 0.5),
        ),
      ),
      child: SafeArea(
        top: false,
        child: GestureDetector(
          onTap: () {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Antrenman başlatılıyor...',
                    style: GoogleFonts.inter(fontWeight: FontWeight.w500)),
                backgroundColor: const Color(0xFF1C1C1E),
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            );
          },
          child: Container(
            height: 56,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(
              child: Text('ANTRENMANA BAŞLA',
                  style: GoogleFonts.outfit(
                      fontSize: 16, fontWeight: FontWeight.w700,
                      color: Colors.black, letterSpacing: 1.5)),
            ),
          ),
        ),
      ),
    );
  }
}
