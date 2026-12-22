// ─────────────────────────────────────────────────────
// Just One+ — Shared Workout Detail Provider
// Deep link paylaşımı ile gelen antrenman ID'si için
// `get_shared_workout` RPC'si ile tek seferde veri çeker.
//
// RPC fallback stratejisi (sunucu tarafında):
//   1. `workouts` tablosu (template / admin antrenmanları)
//   2. `user_workouts` tablosu (kullanıcı oluşturmuş)
//   + Egzersiz dizilimi (exercises join)
//   + Oluşturanın profil bilgisi (profiles tablosu)
//
// autoDispose — Ekrandan çıkıldığında state temizlenir.
// family — Her workoutId için izole instance.
// ─────────────────────────────────────────────────────

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/workout_model.dart';
import '../../data/models/workout_exercise_model.dart';
import '../../data/repositories/workout_repository.dart';

/// Deep link ile paylaşılan antrenmanın tam teşekküllü verisi.
/// Workout metadata + egzersiz dizilimini birlikte taşır.
class SharedWorkoutData {
  final WorkoutModel workout;
  final List<WorkoutExerciseModel> exercises;

  /// Paylaşan kişinin rolü ('trainer', 'member', vb.).
  /// Template antrenmanlar → 'trainer', user_workouts → profiles tablosundan çekilir.
  final String? creatorRole;

  /// Paylaşan kişinin görünen adı (first_name + last_name).
  /// Template antrenmanlar → null (varsayılan isim kullanılır),
  /// user_workouts → profiles tablosundan çekilir.
  final String? creatorName;

  const SharedWorkoutData({
    required this.workout,
    required this.exercises,
    this.creatorRole,
    this.creatorName,
  });
}

/// Deep link ile gelen antrenman ID'si için provider.
///
/// **Tek bir `get_shared_workout` RPC çağrısı** ile tüm veriyi çeker:
///  - Workout metadata (workouts veya user_workouts tablosundan — RPC karar verir)
///  - Egzersiz dizilimi (exercises join dahil)
///  - Oluşturanın profil bilgisi (rol + isim)
///
/// RPC, SECURITY DEFINER olduğu için user_workouts ve profiles tablolarının
/// SELECT RLS politikalarını bypass eder. Bu sayede data scraping koruması
/// (tablo seviyesi RLS) korunurken, ID bilen authenticated kullanıcılar
/// tek bir antrenmanı görüntüleyebilir.
final sharedWorkoutDetailProvider = FutureProvider.autoDispose
    .family<SharedWorkoutData?, String>((ref, workoutId) async {
  debugPrint('[SharedWorkout] Fetching workout via RPC: $workoutId');

  final repository = ref.read(workoutRepositoryProvider);

  // ── Tek RPC çağrısı — sunucu tarafı fallback + join ──
  final rpcResult = await repository.getSharedWorkoutViaRpc(workoutId);

  if (rpcResult == null) {
    debugPrint('[SharedWorkout] ⚠️ Workout bulunamadı: $workoutId');
    return null;
  }

  final source = rpcResult['source'] as String? ?? 'unknown';
  final workoutJson = rpcResult['workout'] as Map<String, dynamic>? ?? {};
  final exercisesJson = rpcResult['exercises'] as List<dynamic>? ?? [];
  final creatorRole = rpcResult['creator_role'] as String?;
  final creatorName = rpcResult['creator_name'] as String?;

  // ── Workout JSON → WorkoutModel ──
  final workout = WorkoutModel(
    id: workoutJson['id']?.toString() ?? workoutId,
    title: workoutJson['title'] as String? ?? 'İsimsiz Antrenman',
    description: workoutJson['description'] as String?,
    thumbnailUrl: workoutJson['thumbnail_url'] as String?,
    durationMinutes: (workoutJson['duration_minutes'] as num?)?.toInt() ?? 0,
    level: workoutJson['level'] as String? ?? 'Başlangıç',
    category: workoutJson['category'] as String? ?? 'Kuvvet',
    goal: workoutJson['goal'] as String? ?? 'Genel Fitness',
    targetMuscleGroup: workoutJson['target_muscle_group'] as String?,
  );

  // ── Exercises JSON → List<WorkoutExerciseModel> ──
  final exercises = exercisesJson
      .map((json) {
        try {
          return WorkoutExerciseModel.fromMap(json as Map<String, dynamic>);
        } catch (e) {
          debugPrint('[SharedWorkout] Exercise parse hatası: $e');
          return null;
        }
      })
      .whereType<WorkoutExerciseModel>()
      .toList();

  debugPrint(
      '[SharedWorkout] ✅ $source yüklendi: ${workout.title} — '
      '${exercises.length} egzersiz (creatorRole: $creatorRole)');

  return SharedWorkoutData(
    workout: workout,
    exercises: exercises,
    creatorRole: creatorRole,
    creatorName: creatorName,
  );
});
