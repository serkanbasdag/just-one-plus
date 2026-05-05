// ─────────────────────────────────────────────────────
// Just One+ — Workout Repository (Supabase)
// Strict Supabase — TEK veri kaynağı.
// ─────────────────────────────────────────────────────

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/models/exercise_model.dart';
import '../../domain/models/equipment_model.dart';
import '../models/workout_model.dart';
import '../models/workout_exercise_model.dart';
import '../models/user_workout_model.dart';
import '../models/user_workout_exercise_model.dart';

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
      debugPrint('[Top10] DDC TypeError: $e');
      return [];
    } catch (e) {
      debugPrint('[Top10] error: $e');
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
      debugPrint('[Workouts] DDC TypeError: $e');
      return [];
    } catch (e) {
      debugPrint('[Workouts] error: $e');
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
      debugPrint('[Workouts] DDC TypeError getWorkoutById: $e');
      return null;
    } catch (e) {
      debugPrint('[Workouts] getWorkoutById error: $e');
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
      debugPrint('[WOTD] DDC TypeError: $e');
      return null;
    } catch (e) {
      debugPrint('[WOTD] error: $e');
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
      debugPrint('[Exercises] DDC TypeError: $e');
      return [];
    } catch (e) {
      debugPrint('[Exercises] error: $e');
      return [];
    }
  }

  /// Tüm egzersiz kataloğunu Supabase'den çeker.
  Future<List<ExerciseModel>> getAllExercises() async {
    try {
      final List<dynamic> response = await _client
          .from('exercises')
          .select()
          .order('name', ascending: true);

      return response
          .map((json) => ExerciseModel.fromJson(json as Map<String, dynamic>))
          .toList();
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

  /// Aynı hedef kasa sahip alternatif egzersizleri Supabase'den çeker.
  Future<List<ExerciseModel>> getAlternativeExercises(
      String target, String excludeId) async {
    try {
      final List<dynamic> response = await _client
          .from('exercises')
          .select()
          .eq('target', target)
          .neq('id', excludeId)
          .limit(6);

      return response
          .map((json) => ExerciseModel.fromJson(json as Map<String, dynamic>))
          .toList();
    } on TypeError catch (e) {
      debugPrint('[Alternatives] DDC TypeError: $e');
      return [];
    } catch (e) {
      debugPrint('[Alternatives] error: $e');
      return [];
    }
  }

  // ═══════════════════════════════════════════════════
  // KENDİ RUTİNİM — User Custom Workouts (CRUD)
  // ═══════════════════════════════════════════════════

  /// Kullanıcının kendi antrenmanlarını getirir (en yeniler üstte).
  Future<List<UserWorkoutModel>> getUserWorkouts() async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) return [];

      final List<dynamic> response = await _client
          .from('user_workouts')
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: false);

      return response
          .map((json) =>
              UserWorkoutModel.fromMap(json as Map<String, dynamic>))
          .toList();
    } on TypeError catch (e) {
      debugPrint('[UserWorkouts] DDC TypeError: $e');
      return [];
    } catch (e) {
      debugPrint('[UserWorkouts] error: $e');
      return [];
    }
  }

  /// Yeni kullanıcı antrenmanı oluşturur.
  /// Antrenman + egzersiz dizilimini tek seferde INSERT eder.
  /// Başarılı olursa oluşturulan antrenmanın ID'sini döner.
  Future<String?> createUserWorkout({
    required String name,
    String? description,
    int workoutType = 0,
    String level = 'Başlangıç',
    List<String> targetArea = const [],
    String goal = 'Kilo Vermek',
    String category = 'Kuvvet',
    int durationMinutes = 10,
    required List<Map<String, dynamic>> exercises,
  }) async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) {
        debugPrint('[UserWorkouts] createUserWorkout: No authenticated user');
        return null;
      }

      // 1) Ana antrenman kaydını oluştur
      final workoutInsert = {
        'user_id': userId,
        'name': name,
        'description': description,
        'workout_type': workoutType,
        'level': level,
        'target_area': targetArea,
        'goal': goal,
        'category': category,
        'duration_minutes': durationMinutes,
      };

      final workoutResponse = await _client
          .from('user_workouts')
          .insert(workoutInsert)
          .select('id')
          .single();

      final workoutId = workoutResponse['id'] as String;

      // 2) Egzersiz dizilimini batch INSERT et
      if (exercises.isNotEmpty) {
        final exerciseRows = exercises.asMap().entries.map((entry) {
          final idx = entry.key;
          final item = entry.value;
          return {
            'workout_id': workoutId,
            'exercise_id': item['exerciseId'],
            'item_type': item['itemType'] ?? 'exercise',
            'sets': item['sets'] ?? 3,
            'reps': item['reps'] ?? 12,
            'weight_kg': item['weightKg'] ?? 0.0,
            'rest_seconds': item['restSeconds'] ?? 30,
            'order_index': idx,
            'entry_type': item['entryType'] ?? 0,
            'primary_value': item['primaryValue'] ?? 12,
          };
        }).toList();

        await _client.from('user_workout_exercises').insert(exerciseRows);
      }

      debugPrint('[UserWorkouts] Created workout: $workoutId ($name)');
      return workoutId;
    } catch (e) {
      debugPrint('[UserWorkouts] createUserWorkout error: $e');
      return null;
    }
  }

  /// Kullanıcı antrenmanını siler (CASCADE ile egzersizler de silinir).
  Future<bool> deleteUserWorkout(String workoutId) async {
    try {
      await _client.from('user_workouts').delete().eq('id', workoutId);
      debugPrint('[UserWorkouts] Deleted workout: $workoutId');
      return true;
    } catch (e) {
      debugPrint('[UserWorkouts] deleteUserWorkout error: $e');
      return false;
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

/// ── Tek Egzersiz Detayı (ID bazlı) — SADECE Supabase ────────
final exerciseByIdProvider =
    FutureProvider.family<ExerciseModel?, String>((ref, exerciseId) async {
  // 1) Catalog cache'ten bul (zaten yüklüyse ağ isteği atma)
  final catalogAsync = ref.read(exerciseCatalogProvider);
  final catalog = catalogAsync.valueOrNull;
  if (catalog != null) {
    final match = catalog.where((e) => e.id == exerciseId).toList();
    if (match.isNotEmpty) return match.first;
  }

  // 2) Supabase'den tekil çek
  final repository = ref.read(workoutRepositoryProvider);
  return repository.getExerciseById(exerciseId);
});

/// ── Alternatif Egzersizler (Supabase) ────────────────────────
final alternativeExercisesProvider = FutureProvider.family<
    List<ExerciseModel>, ({String target, String excludeId})>(
    (ref, params) async {
  final repository = ref.read(workoutRepositoryProvider);
  return repository.getAlternativeExercises(params.target, params.excludeId);
});

/// ── Ekipman Listesi — Catalog'dan DISTINCT türetilir ────────
final equipmentListProvider = Provider<List<EquipmentModel>>((ref) {
  final catalog = ref.watch(exerciseCatalogProvider).valueOrNull ?? [];
  final uniqueEquipments = <String>{};
  final result = <EquipmentModel>[];
  for (final ex in catalog) {
    if (ex.equipment.isNotEmpty && uniqueEquipments.add(ex.equipment)) {
      result.add(EquipmentModel(
        id: 'eq-${uniqueEquipments.length}',
        name: ex.equipment,
        filterKey: ex.equipment,
      ));
    }
  }
  result.sort((a, b) => a.name.compareTo(b.name));
  return result;
});

/// ── Kendi Rutinim — Kullanıcı Antrenmanları Provider ────────
final myWorkoutsProvider = FutureProvider<List<UserWorkoutModel>>((ref) {
  final repository = ref.read(workoutRepositoryProvider);
  return repository.getUserWorkouts();
});

/// ── Favori Egzersiz ID'leri (In-memory geçici) ────────────
final favoriteExerciseIdsProvider = StateProvider<Set<String>>((ref) => {});

/// ── Favori Antrenman İsimleri (In-memory geçici) ──────────
final favoriteWorkoutNamesProvider = StateProvider<Set<String>>((ref) => {});
