// ─────────────────────────────────────────────────────
// Just One+ — Workout Repository (Supabase)
// Faz 16.7: Agentic Null-Safe Refactoring
// Flutter Web DDC uyumlu — Supabase null response korumalı.
// ─────────────────────────────────────────────────────

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/workout_model.dart';
import '../models/workout_exercise_model.dart';

/// Supabase response'u güvenli List'e çevirir.
/// Flutter Web DDC'de `select()` bazen `null` döner — bu helper crash'i önler.
List<Map<String, dynamic>> _safeList(dynamic response) {
  if (response == null) return [];
  if (response is List) {
    return response
        .whereType<Map<String, dynamic>>()
        .toList();
  }
  return [];
}

/// Workout servis sınıfı — Supabase sorguları.
class WorkoutRepository {
  final SupabaseClient _client;

  WorkoutRepository(this._client);

  /// Top 10 vitrindeki antrenmanları sıralı getirir.
  Future<List<WorkoutModel>> getTop10Workouts() async {
    try {
      final dynamic response = await _client
          .from('workouts')
          .select()
          .eq('is_top_10', true)
          .eq('is_published', true)
          .order('top_10_order', ascending: true)
          .limit(10);

      final rows = _safeList(response);
      // ignore: avoid_print
      print('[Top10] ${rows.length} antrenman çekildi.');
      return rows.map((json) => WorkoutModel.fromMap(json)).toList();
    } catch (e) {
      // ignore: avoid_print
      print('[Top10] getTop10Workouts error: $e');
      return [];
    }
  }

  /// Tüm yayınlanmış antrenmanları getirir.
  Future<List<WorkoutModel>> getAllPublishedWorkouts() async {
    try {
      final dynamic response = await _client
          .from('workouts')
          .select()
          .eq('is_published', true)
          .order('created_at', ascending: false);

      final rows = _safeList(response);
      return rows.map((json) => WorkoutModel.fromMap(json)).toList();
    } catch (e) {
      // ignore: avoid_print
      print('[Workouts] getAllPublishedWorkouts error: $e');
      return [];
    }
  }

  /// Tek bir antrenmanı ID ile getirir.
  Future<WorkoutModel?> getWorkoutById(String id) async {
    try {
      final dynamic response = await _client
          .from('workouts')
          .select()
          .eq('id', id)
          .maybeSingle();

      if (response == null) return null;
      if (response is Map<String, dynamic>) {
        return WorkoutModel.fromMap(response);
      }
      return null;
    } catch (e) {
      // ignore: avoid_print
      print('[Workouts] getWorkoutById error: $e');
      return null;
    }
  }

  /// Günün antrenmanını (Workout of the Day) getirir.
  Future<WorkoutModel?> getWorkoutOfTheDay() async {
    try {
      // ignore: avoid_print
      print('--- WOTD FETCH BAŞLIYOR ---');
      final dynamic response = await _client
          .from('workouts')
          .select()
          .eq('is_workout_of_the_day', true)
          .limit(1);

      // ignore: avoid_print
      print('Supabase Ham Cevap tipi: ${response.runtimeType}');

      final rows = _safeList(response);

      if (rows.isNotEmpty) {
        // ignore: avoid_print
        print('Parsed WOTD Başlık: ${rows.first['title']}');
        return WorkoutModel.fromMap(rows.first);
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
  Future<List<WorkoutExerciseModel>> getWorkoutExercises(String workoutId) async {
    try {
      final dynamic response = await _client
          .from('workout_exercises')
          .select('*, exercises(*)')
          .eq('workout_id', workoutId)
          .order('order_index', ascending: true);

      final rows = _safeList(response);
      return rows
          .map((json) => WorkoutExerciseModel.fromMap(json))
          .toList();
    } catch (e) {
      // ignore: avoid_print
      print('[Exercises] getWorkoutExercises error: $e');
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
