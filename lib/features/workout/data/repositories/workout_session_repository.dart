// ─────────────────────────────────────────────────────
// Just One+ — Workout Session Repository
// Tamamlanan regular workout'ları Supabase'e persist eder.
// RPE-tabanlı akıllı kalori hesaplaması dahil.
// WorkoutSummaryScreen'den çağrılır.
// ─────────────────────────────────────────────────────

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/models/workout_session_model.dart';
import '../../../workout/presentation/widgets/data_entry_drawer.dart';

// ═══════════════════════════════════════════════════
// RPE SABİTLERİ
// ═══════════════════════════════════════════════════

/// RPE (Rate of Perceived Exertion) zorluk seviyeleri.
/// Kalori formülü: Süre(dk) × Kilo(kg) × Katsayı
enum RpeLevel {
  easy('easy', 'Çok Kolay', 0.05, '😊'),
  moderate('moderate', 'Orta', 0.07, '💪'),
  hard('hard', 'Zor', 0.10, '🔥'),
  exhausted('exhausted', 'Tükendim', 0.15, '💀');

  final String key;
  final String label;
  final double coefficient;
  final String emoji;

  const RpeLevel(this.key, this.label, this.coefficient, this.emoji);

  /// key → RpeLevel dönüşümü.
  static RpeLevel? fromKey(String? key) {
    if (key == null) return null;
    return RpeLevel.values.cast<RpeLevel?>().firstWhere(
      (e) => e?.key == key,
      orElse: () => null,
    );
  }
}

// ═══════════════════════════════════════════════════
// KALORİ HESAPLAMA (PURE FONKSİYON)
// ═══════════════════════════════════════════════════

/// Akıllı kalori hesaplaması.
///
/// Öncelik sırası:
/// 1. Kullanıcı kalori girdiyse → o değer.
/// 2. MET tabanlı tahmin + nabız varsa ±%15 ölçekleme.
///
/// MET Referansları (ACSM Compendium of Physical Activities):
///   - Kuvvet/Hipertrofi antrenmanları: MET ≈ 4.5
///   - Kardiyo/HIIT: MET ≈ 7.0
///
/// Formül: Kalori = MET × Kilo(kg) × Süre(saat) × HR_Çarpanı
///
/// HR Çarpanı (nabız bazlı ölçekleme):
///   - Nabız yoksa: 1.0 (nötr)
///   - HR < 100 bpm (düşük yoğunluk): 0.85 (-%15)
///   - HR 100-130 bpm (orta yoğunluk): 1.0 (nötr)
///   - HR 130-160 bpm (yüksek yoğunluk): 1.10 (+%10)
///   - HR > 160 bpm (çok yüksek): 1.15 (+%15 cap)
///
/// NOT: RPE (zorluk hissi) artık kalori hesabını ETKİLEMEZ.
/// Sadece subjektif değerlendirme olarak kaydedilir.
int calculateSmartCalories({
  required int durationMinutes,
  required double weightKg,
  int? heartRateAvg,
  int? userInputCalories,
  int? userAge,
  bool? isMale,
}) {
  // 1. Kullanıcı girdisi varsa direkt kullan
  if (userInputCalories != null && userInputCalories > 0) {
    return userInputCalories;
  }

  // 2. MET tabanlı hesaplama (Kuvvet antrenmanları için MET ≈ 4.5)
  //    Kalori = MET × Kilo(kg) × Süre(saat)
  const met = 4.5;
  final hours = durationMinutes / 60.0;
  final baseCal = met * weightKg * hours;

  // 3. Nabız varsa ±%15 bandında ölçekle
  double hrMultiplier = 1.0;
  if (heartRateAvg != null && heartRateAvg > 0) {
    if (heartRateAvg < 100) {
      hrMultiplier = 0.85;       // Düşük yoğunluk
    } else if (heartRateAvg <= 130) {
      hrMultiplier = 1.0;        // Orta yoğunluk (baz)
    } else if (heartRateAvg <= 160) {
      // 130-160 arası lineer interpolasyon: 1.0 → 1.15
      hrMultiplier = 1.0 + 0.15 * ((heartRateAvg - 130) / 30.0);
    } else {
      hrMultiplier = 1.15;       // Cap: max +%15
    }
  }

  return (baseCal * hrMultiplier).round().clamp(0, 9999);
}

// ═══════════════════════════════════════════════════
// REPOSITORY
// ═══════════════════════════════════════════════════

class WorkoutSessionRepository {
  final SupabaseClient _client;
  static const _table = 'workout_sessions';

  const WorkoutSessionRepository(this._client);

  /// Tamamlanan bir regular workout'u Supabase'e kaydet.
  ///
  /// [workout] — Antrenman modeli
  /// [elapsed] — Geçen süre
  /// [completedExerciseIds] — Tamamlanan egzersiz ID'leri
  /// [exerciseData] — Egzersiz giriş verileri (set/tekrar/ağırlık)
  /// [sourceType] — 'free', 'custom', 'wotd', 'assigned'
  /// [weightKg] — Kullanıcı kilosu (provider'dan)
  /// [rpeLevel] — Zorluk derecesi (opsiyonel)
  /// [userCalories] — Kullanıcının girdiği kalori (opsiyonel)
  /// [heartRateAvg] — Ortalama nabız (opsiyonel)
  Future<void> saveSession({
    required WorkoutSessionModel workout,
    required Duration elapsed,
    required Set<String> completedExerciseIds,
    required Map<String, ExerciseEntryResult> exerciseData,
    required String sourceType,
    required double weightKg,
    RpeLevel? rpeLevel,
    int? userCalories,
    int? heartRateAvg,
    String? location,
    Set<String> skippedExerciseIds = const {},
  }) async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) return; // Misafir kullanıcı → kayıt yok

      final durationSeconds = elapsed.inSeconds;
      final durationMinutes = elapsed.inMinutes;

      // Akıllı kalori hesaplaması
      final estimatedCalories = calculateSmartCalories(
        durationMinutes: durationMinutes,
        weightKg: weightKg,
        heartRateAvg: heartRateAvg,
        userInputCalories: userCalories,
      );

      // Flutter cihaz yerel tarihi → metric_date (timezone-agnostic)
      final now = DateTime.now();
      final metricDate =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

      // Tüm egzersizleri serialize et (tamamlanan + atlanan)
      // Spread operatörü ile güvenli Map kopyası (unmodifiable Map korunması)
      final allExercises = workout.exercises.map((ews) {
        final exerciseId = ews.exercise.id;
        final isSkipped = skippedExerciseIds.contains(exerciseId);
        return {
          ...ews.toJson(),
          if (isSkipped) 'is_skipped': true,
        };
      }).toList();

      // exercise_results serialize
      // İzolasyon: duration/distance tipleri için weight → 0 (stale state sızıntısı önlemi)
      final resultsJson = <String, dynamic>{};
      for (final entry in exerciseData.entries) {
        final isReps = entry.value.type == ExerciseInputType.reps;
        resultsJson[entry.key] = {
          'type': entry.value.type.index,
          'sets': entry.value.sets,
          'primary_value': entry.value.primaryValue,
          'weight': isReps ? entry.value.weight : 0,
        };
      }

      // Toplam volüm hesapla
      double totalVolume = 0;
      for (final entry in exerciseData.values) {
        if (entry.type == ExerciseInputType.reps) {
          totalVolume += entry.sets * entry.primaryValue * entry.weight;
        }
      }

      // Anti-Cheat: Streak'e sayılması için min. 10 dk + 1 tamamlanan egzersiz
      final isValidForStreak =
          durationSeconds >= 600 && completedExerciseIds.isNotEmpty;

      // ── Denormalize kas hedefleri (raporlar için) ──
      final targetMusclesSet = <String>{};
      for (final ews in workout.exercises) {
        if (completedExerciseIds.contains(ews.exercise.id)) {
          if (ews.exercise.target.isNotEmpty) {
            targetMusclesSet.add(ews.exercise.target.toLowerCase());
          }
          for (final s in ews.exercise.synergists) {
            if (s.isNotEmpty) targetMusclesSet.add(s.toLowerCase());
          }
        }
      }

      final payload = {
        'user_id': user.id,
        'workout_name': workout.title,
        'workout_notes': workout.subtitle,
        'source_type': sourceType,
        'source_workout_id': null,
        'total_duration_seconds': durationSeconds,
        'total_volume_kg': totalVolume,
        'exercise_count': workout.exercises.length,
        'completed_exercise_count': completedExerciseIds.length,
        'difficulty': workout.difficulty,
        'estimated_calories': estimatedCalories,
        'exercises_data': allExercises,
        'exercise_results': resultsJson,
        'completed_at': now.toUtc().toIso8601String(),
        'metric_date': metricDate,
        'rpe_level': rpeLevel?.key,
        'heart_rate_avg': heartRateAvg,
        'is_valid_for_streak': isValidForStreak,
        'target_muscles': targetMusclesSet.toList(),
        'location': location ?? 'gym',
      };

      await _client.from(_table).insert(payload);
      debugPrint('✅ Workout session saved: ${workout.title} | '
          'RPE: ${rpeLevel?.label ?? 'Yok'} | '
          'Cal: $estimatedCalories | '
          'HR: ${heartRateAvg ?? '-'} | '
          'Muscles: ${targetMusclesSet.length}');
    } catch (e) {
      debugPrint('❌ Workout session save error: $e');
      rethrow; // UI katmanına ilet — silent failure önlemi
    }
  }
}

/// Repository provider.
final workoutSessionRepositoryProvider =
    Provider<WorkoutSessionRepository>((ref) {
  return WorkoutSessionRepository(Supabase.instance.client);
});
