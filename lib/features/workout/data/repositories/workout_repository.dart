// ─────────────────────────────────────────────────────
// Just One+ — Workout Repository (Supabase)
// SDK korumalı — DDC TypeError graceful catch.
// ─────────────────────────────────────────────────────

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/models/exercise_model.dart';
import '../mock_workout_data.dart';
import '../models/workout_model.dart';
import '../models/workout_exercise_model.dart';

/// Workout servis sınıfı — Supabase SDK sorguları.
class WorkoutRepository {
  final SupabaseClient _client;

  WorkoutRepository(this._client);

  /// Top 10 vitrindeki antrenmanları sıralı getirir.
  Future<List<WorkoutModel>> getTop10Workouts() async {
    try {
      final List<dynamic> response = await _client
          .from('workouts')
          .select()
          .eq('is_top_10', true)
          .eq('is_published', true)
          .order('top_10_order', ascending: true)
          .limit(10);

      return response
          .map((json) => WorkoutModel.fromMap(json as Map<String, dynamic>))
          .toList();
    } on TypeError catch (e) {
      // ignore: avoid_print
      print('[Top10] DDC TypeError: $e');
      return [];
    } catch (e) {
      // ignore: avoid_print
      print('[Top10] error: $e');
      return [];
    }
  }

  /// Tüm yayınlanmış antrenmanları getirir.
  Future<List<WorkoutModel>> getAllPublishedWorkouts() async {
    try {
      final List<dynamic> response = await _client
          .from('workouts')
          .select()
          .eq('is_published', true)
          .order('created_at', ascending: false);

      return response
          .map((json) => WorkoutModel.fromMap(json as Map<String, dynamic>))
          .toList();
    } on TypeError catch (e) {
      // ignore: avoid_print
      print('[Workouts] DDC TypeError: $e');
      return [];
    } catch (e) {
      // ignore: avoid_print
      print('[Workouts] error: $e');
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
    } on TypeError catch (e) {
      // ignore: avoid_print
      print('[Workouts] DDC TypeError getWorkoutById: $e');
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
      final List<dynamic> response = await _client
          .from('workouts')
          .select()
          .eq('is_workout_of_the_day', true)
          .limit(1);

      if (response.isNotEmpty) {
        return WorkoutModel.fromMap(
            response.first as Map<String, dynamic>);
      }
      return null;
    } on TypeError catch (e) {
      // ignore: avoid_print
      print('[WOTD] DDC TypeError: $e');
      return null;
    } catch (e) {
      // ignore: avoid_print
      print('[WOTD] error: $e');
      return null;
    }
  }

  /// Bir antrenmanın egzersiz dizilimini getirir (exercises join'li).
  Future<List<WorkoutExerciseModel>> getWorkoutExercises(
      String workoutId) async {
    try {
      final List<dynamic> response = await _client
          .from('workout_exercises')
          .select('*, exercises(*)')
          .eq('workout_id', workoutId)
          .order('order_index', ascending: true);

      return response
          .map((json) =>
              WorkoutExerciseModel.fromMap(json as Map<String, dynamic>))
          .toList();
    } on TypeError catch (e) {
      // ignore: avoid_print
      print('[Exercises] DDC TypeError: $e');
      return [];
    } catch (e) {
      // ignore: avoid_print
      print('[Exercises] error: $e');
      return [];
    }
  }

  /// Tüm egzersiz kataloğunu Supabase'den çeker.
  /// Kütüphane ekranı bu metodu kullanır.
  Future<List<ExerciseModel>> getAllExercises() async {
    try {
      final List<dynamic> response = await _client
          .from('exercises')
          .select()
          .order('name', ascending: true);

      final exercises = response
          .map((json) => ExerciseModel.fromJson(json as Map<String, dynamic>))
          .toList();

      // Debug: İlk 3 egzersizin görsel URL'lerini logla
      for (final ex in exercises.take(3)) {
        debugPrint(
          '[ExerciseCatalog] ${ex.name} | thumbnail: ${ex.thumbnailUrl} | gif: ${ex.gifUrl} | safe: ${ex.safeImageUrl}',
        );
      }

      return exercises;
    } on TypeError catch (e) {
      debugPrint('[ExerciseCatalog] DDC TypeError: $e');
      return [];
    } catch (e) {
      debugPrint('[ExerciseCatalog] error: $e');
      return [];
    }
  }

  /// Tek bir egzersizi ID ile Supabase'den çeker.
  Future<ExerciseModel?> getExerciseById(String exerciseId) async {
    try {
      final response = await _client
          .from('exercises')
          .select()
          .eq('id', exerciseId)
          .maybeSingle();

      if (response == null) return null;
      return ExerciseModel.fromJson(response);
    } on TypeError catch (e) {
      debugPrint('[ExerciseCatalog] getExerciseById TypeError: $e');
      return null;
    } catch (e) {
      debugPrint('[ExerciseCatalog] getExerciseById error: $e');
      return null;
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
final workoutOfTheDayProvider = FutureProvider<WorkoutModel?>((ref) {
  final repository = ref.read(workoutRepositoryProvider);
  return repository.getWorkoutOfTheDay();
});

/// ── Antrenman Egzersiz Dizilimi Provider ────────────────────────
final workoutExercisesProvider =
    FutureProvider.family<List<WorkoutExerciseModel>, String>(
        (ref, workoutId) {
  final repository = ref.read(workoutRepositoryProvider);
  return repository.getWorkoutExercises(workoutId);
});

/// ── Egzersiz Kataloğu (Supabase) ────────────────────────────
final exerciseCatalogProvider = FutureProvider<List<ExerciseModel>>((ref) {
  final repository = ref.read(workoutRepositoryProvider);
  return repository.getAllExercises();
});

/// ── Tek Egzersiz Detayı (ID bazlı) ─────────────────────────
/// ExerciseDetailScreen bu provider'ı kullanır.
/// Supabase → Mock fallback zinciri ile TAM model döner.
final exerciseByIdProvider =
    FutureProvider.family<ExerciseModel?, String>((ref, exerciseId) async {
  // 1) Supabase catalog cache'ten bul (önce cache'e bak)
  final catalogAsync = ref.read(exerciseCatalogProvider);
  final catalog = catalogAsync.valueOrNull;
  if (catalog != null) {
    final match = catalog.where((e) => e.id == exerciseId).toList();
    if (match.isNotEmpty) return match.first;
  }

  // 2) Supabase'den tekil çek
  final repository = ref.read(workoutRepositoryProvider);
  final fromSupabase = await repository.getExerciseById(exerciseId);
  if (fromSupabase != null) return fromSupabase;

  // 3) Mock fallback
  final mockMatch = MockWorkoutData.exercises
      .where((e) => e.id == exerciseId)
      .toList();
  if (mockMatch.isNotEmpty) return mockMatch.first;

  return null;
});
