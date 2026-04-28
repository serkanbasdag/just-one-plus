// ─────────────────────────────────────────────────────
// Just One+ — Workout Repository (Supabase)
// Faz 16.9: SDK korumalı — DDC TypeError graceful catch
// PostgREST builder korunur, Flutter Web DDC null parse
// hatası try-catch ile sessizce yakalanır.
// ─────────────────────────────────────────────────────

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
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

      // ignore: avoid_print
      print('[Top10] ${response.length} antrenman çekildi.');
      return response
          .map((json) => WorkoutModel.fromMap(json as Map<String, dynamic>))
          .toList();
    } on TypeError catch (e) {
      // Flutter Web DDC: PostgREST null response → TypeError
      // ignore: avoid_print
      print('[Top10] DDC TypeError (boş veri): $e');
      return [];
    } catch (e) {
      // ignore: avoid_print
      print('[Top10] getTop10Workouts error: $e');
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
      print('[Workouts] DDC TypeError (boş veri): $e');
      return [];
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
      // ignore: avoid_print
      print('--- WOTD FETCH BAŞLIYOR ---');
      final List<dynamic> response = await _client
          .from('workouts')
          .select()
          .eq('is_workout_of_the_day', true)
          .limit(1);

      // ignore: avoid_print
      print('WOTD response: ${response.length} satır');

      if (response.isNotEmpty) {
        final row = response.first as Map<String, dynamic>;
        // ignore: avoid_print
        print('WOTD Başlık: ${row['title']}');
        return WorkoutModel.fromMap(row);
      } else {
        // ignore: avoid_print
        print('WOTD veritabanında bulunamadı (0 satır).');
        return null;
      }
    } on TypeError catch (e) {
      // Flutter Web DDC: PostgREST null body → TypeError
      // Bu, Supabase'in boş veri döndüğü anlamına gelir.
      // ignore: avoid_print
      print('[WOTD] DDC TypeError (boş/null veri): $e');
      return null;
    } catch (e) {
      // ignore: avoid_print
      print('WOTD ÇEKILIRKEN HATA: $e');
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
