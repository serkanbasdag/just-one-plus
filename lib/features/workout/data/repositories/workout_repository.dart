// ─────────────────────────────────────────────────────
// Just One+ — Workout Repository (Supabase)
// Faz 15.1: Top 10 ve genel antrenman sorgulama katmanı.
// Riverpod pattern — FeaturedContentRepository ile tutarlı.
// ─────────────────────────────────────────────────────

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/workout_model.dart';
import '../models/workout_exercise_model.dart';

/// Workout servis sınıfı — Supabase sorguları.
class WorkoutRepository {
  final SupabaseClient _client;

  WorkoutRepository(this._client);

  /// Top 10 vitrindeki antrenmanları sıralı getirir.
  Future<List<WorkoutModel>> getTop10Workouts() async {
    try {
      final response = await _client
          .from('workouts')
          .select()
          .eq('is_top_10', true)
          .eq('is_published', true)
          .order('top_10_order', ascending: true)
          .limit(10);

      if (response.isEmpty) return [];
      return response
          .map((json) => WorkoutModel.fromMap(json))
          .toList();
    } catch (e) {
      // ignore: avoid_print
      print('[Top10] getTop10Workouts error: $e');
      return [];
    }
  }

  /// Tüm yayınlanmış antrenmanları getirir.
  Future<List<WorkoutModel>> getAllPublishedWorkouts() async {
    try {
      final response = await _client
          .from('workouts')
          .select()
          .eq('is_published', true)
          .order('created_at', ascending: false);

      if (response.isEmpty) return [];
      return response
          .map((json) => WorkoutModel.fromMap(json))
          .toList();
    } catch (e) {
      // ignore: avoid_print
      print('[Workouts] getAllPublishedWorkouts error: $e');
      return [];
    }
  }

  /// Tek bir antrenmanı ID ile getirir.
  Future<WorkoutModel?> getWorkoutById(String id) async {
    try {
      final response = await _client
          .from('workouts')
          .select()
          .eq('id', id)
          .maybeSingle();

      if (response == null) return null;
      return WorkoutModel.fromMap(response);
    } catch (e) {
      // ignore: avoid_print
      print('[Workouts] getWorkoutById error: $e');
      return null;
    }
  }

  /// Günün antrenmanını (Workout of the Day) getirir.
  /// Kokpit'ten `is_workout_of_the_day = true` olarak işaretlenen tek kaydı döner.
  Future<WorkoutModel?> getWorkoutOfTheDay() async {
    try {
      // ignore: avoid_print
      print('--- WOTD FETCH BAŞLIYOR ---');
      final response = await _client
          .from('workouts')
          .select()
          .eq('is_workout_of_the_day', true)
          .limit(1);

      // ignore: avoid_print
      print('Supabase Ham Cevap (Raw Response): $response');

      if (response.isNotEmpty) {
        // ignore: avoid_print
        print('Parsed WOTD Başlık: ${response.first['title']}');
        return WorkoutModel.fromMap(response.first as Map<String, dynamic>);
      } else {
        // ignore: avoid_print
        print('Uyarı: WOTD veritabanında bulunamadı (0 satır).');
        return null;
      }
    } catch (e, stacktrace) {
      // ignore: avoid_print
      print('WOTD ÇEKILIRKEN KRITIK HATA: $e');
      // ignore: avoid_print
      print('Stacktrace: $stacktrace');
      return null;
    }
  }

  /// Bir antrenmanın egzersiz dizilimini getirir (exercises join'li).
  /// Supabase foreign key ile `exercises(*)` tablosunu otomatik joinler.
  Future<List<WorkoutExerciseModel>> getWorkoutExercises(String workoutId) async {
    try {
      final response = await _client
          .from('workout_exercises')
          .select('*, exercises(*)')
          .eq('workout_id', workoutId)
          .order('order_index', ascending: true);

      return (response as List)
          .map((json) => WorkoutExerciseModel.fromMap(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      return [];
    }
  }
}

// ─── Riverpod Providers ─────────────────────────────────────────────────

/// Repository singleton.
final workoutRepositoryProvider = Provider<WorkoutRepository>((ref) {
  return WorkoutRepository(Supabase.instance.client);
});

/// Top 10 antrenmanlar — FutureProvider.
final top10WorkoutsProvider = FutureProvider<List<WorkoutModel>>((ref) {
  final repository = ref.read(workoutRepositoryProvider);
  return repository.getTop10Workouts();
});

/// Tüm yayınlanmış antrenmanlar.
final allWorkoutsProvider = FutureProvider<List<WorkoutModel>>((ref) {
  final repository = ref.read(workoutRepositoryProvider);
  return repository.getAllPublishedWorkouts();
});

/// ── Günün Antrenmanı Provider ──────────────────────────────────
/// Kokpit'ten seçilen tek WotD kaydını getirir.
final workoutOfTheDayProvider = FutureProvider<WorkoutModel?>((ref) {
  final repository = ref.read(workoutRepositoryProvider);
  return repository.getWorkoutOfTheDay();
});

/// ── Antrenman Egzersiz Dizilimi Provider ────────────────────────
/// Belirli bir workoutId için egzersiz listesini getirir.
final workoutExercisesProvider =
    FutureProvider.family<List<WorkoutExerciseModel>, String>((ref, workoutId) {
  final repository = ref.read(workoutRepositoryProvider);
  return repository.getWorkoutExercises(workoutId);
});
