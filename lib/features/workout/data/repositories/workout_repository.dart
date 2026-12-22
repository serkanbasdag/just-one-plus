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
import '../models/assigned_workout_model.dart';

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

  /// Deep link paylaşımı için `get_shared_workout` RPC'si ile antrenman
  /// verisini tek seferde çeker.
  ///
  /// SECURITY DEFINER RPC sayesinde user_workouts tablosunun SELECT RLS'i
  /// sıkı kalır (data scraping koruması), ancak ID bilen authenticated
  /// kullanıcılar tek bir antrenmanı okuyabilir.
  ///
  /// RPC fallback stratejisi:
  ///   1. `workouts` tablosu (template / admin)
  ///   2. `user_workouts` tablosu (kullanıcının oluşturduğu)
  ///
  /// Dönen JSON: { source, workout, exercises, creator_role, creator_name }
  Future<Map<String, dynamic>?> getSharedWorkoutViaRpc(String workoutId) async {
    try {
      final response = await _client.rpc(
        'get_shared_workout',
        params: {'p_workout_id': workoutId},
      );

      if (response == null) return null;
      return response as Map<String, dynamic>;
    } on TypeError catch (e) {
      debugPrint('[SharedWorkout] RPC TypeError: $e');
      return null;
    } catch (e) {
      debugPrint('[SharedWorkout] RPC error: $e');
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
  /// [offset] + [limit] ile sayfalama, [searchQuery] ile isim araması.
  Future<List<ExerciseModel>> getAlternativeExercises(
    String target,
    String excludeId, {
    int offset = 0,
    int limit = 15,
    String? searchQuery,
  }) async {
    try {
      var query = _client
          .from('exercises')
          .select()
          .eq('target', target)
          .neq('id', excludeId);

      if (searchQuery != null && searchQuery.isNotEmpty) {
        query = query.ilike('name', '%$searchQuery%');
      }

      final List<dynamic> response = await query
          .order('name', ascending: true)
          .range(offset, offset + limit - 1);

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

  /// Kullanıcı antrenmanını günceller (RPC — tek transaction).
  ///
  /// Supabase `update_user_workout` Postgres fonksiyonunu çağırır.
  /// Tek transaction içinde: UPDATE + DELETE eski egzersizler + INSERT yeniler.
  /// GÜVENLİK: RPC içinde user_id IDOR koruması.
  Future<bool> updateUserWorkout({
    required String workoutId,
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
        debugPrint('[UserWorkouts] updateUserWorkout: No authenticated user');
        return false;
      }

      final result = await _client.rpc('update_user_workout', params: {
        'p_workout_id': workoutId,
        'p_user_id': userId,
        'p_name': name,
        'p_description': description,
        'p_workout_type': workoutType,
        'p_level': level,
        'p_target_area': targetArea,
        'p_goal': goal,
        'p_category': category,
        'p_duration_minutes': durationMinutes,
        'p_exercises': exercises,
      });

      final success = result == true;
      debugPrint('[UserWorkouts] updateUserWorkout: $workoutId → ${success ? 'OK' : 'FAIL'}');
      return success;
    } catch (e) {
      debugPrint('[UserWorkouts] updateUserWorkout error: $e');
      return false;
    }
  }

  /// Kullanıcı antrenmanını siler (CASCADE ile egzersizler de silinir).
  /// GÜVENLİK: Defence-in-depth — user_id filtresi.
  Future<bool> deleteUserWorkout(String workoutId) async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) return false;

      await _client
          .from('user_workouts')
          .delete()
          .eq('id', workoutId)
          .eq('user_id', userId);           // ✅ IDOR koruması
      debugPrint('[UserWorkouts] Deleted workout: $workoutId');
      return true;
    } catch (e) {
      debugPrint('[UserWorkouts] deleteUserWorkout error: $e');
      return false;
    }
  }

  /// Kullanıcının oluşturduğu antrenmanın egzersizlerini getirir.
  /// `user_workout_exercises` tablosundan `exercises(*)` join ile.
  Future<List<WorkoutExerciseModel>> getUserWorkoutExercises(
      String workoutId) async {
    try {
      final List<dynamic> response = await _client
          .from('user_workout_exercises')
          .select('*, exercises(*)')
          .eq('workout_id', workoutId)
          .order('order_index', ascending: true);

      return response
          .map((json) =>
              WorkoutExerciseModel.fromMap(json as Map<String, dynamic>))
          .toList();
    } on TypeError catch (e) {
      debugPrint('[UserWorkoutExercises] DDC TypeError: $e');
      return [];
    } catch (e) {
      debugPrint('[UserWorkoutExercises] error: $e');
      return [];
    }
  }

  // ── Ekipman Listesi — Backend View'dan Çekilir ──────────────
  Future<List<EquipmentModel>> getEquipmentsWithCounts() async {
    try {
      final List<dynamic> response = await _client
          .from('equipment_with_counts')
          .select()
          .gt('exercise_count', 0)
          .order('name', ascending: true);

      return response
          .map((json) =>
              EquipmentModel.fromJson(json as Map<String, dynamic>))
          .toList();
    } on TypeError catch (e) {
      debugPrint('[EquipmentList] DDC TypeError: $e');
      return [];
    } catch (e) {
      debugPrint('[EquipmentList] error: $e');
      return [];
    }
  }

  // ═══════════════════════════════════════════════════
  // FAVORİ EGZERSİZLER — Supabase CRUD
  // ═══════════════════════════════════════════════════

  /// Kullanıcının tüm favori egzersiz ID'lerini Supabase'den çeker.
  Future<Set<String>> fetchFavoriteExerciseIds() async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) return {};

      final List<dynamic> response = await _client
          .from('user_favorite_exercises')
          .select('exercise_id')
          .eq('user_id', userId);

      return response
          .map((row) => row['exercise_id'] as String)
          .toSet();
    } catch (e) {
      debugPrint('[FavExercises] fetchFavoriteExerciseIds error: $e');
      rethrow;
    }
  }

  /// Supabase'e favori egzersiz ekler (upsert — duplicate güvenli).
  Future<void> addFavoriteExercise(String exerciseId) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw Exception('Oturum açılmamış');

    await _client.from('user_favorite_exercises').upsert({
      'user_id': userId,
      'exercise_id': exerciseId,
    }, onConflict: 'user_id,exercise_id');

    debugPrint('[FavExercises] Added favorite: $exerciseId');
  }

  /// Supabase'den favori egzersizi siler.
  Future<void> removeFavoriteExercise(String exerciseId) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw Exception('Oturum açılmamış');

    await _client
        .from('user_favorite_exercises')
        .delete()
        .eq('user_id', userId)
        .eq('exercise_id', exerciseId);

    debugPrint('[FavExercises] Removed favorite: $exerciseId');
  }

  // ═══════════════════════════════════════════════════
  // ATANMIŞ ANTRENMAN — Assigned Workouts
  // ═══════════════════════════════════════════════════

  /// Oturum açmış kullanıcının atanmış antrenmanlarını getirir.
  ///
  /// `member_id` = currentUser.id filtresi uygulanır.
  /// `cancelled` statüsündekiler gizlenir.
  /// En yeni atananlar üstte olacak şekilde sıralanır.
  Future<List<AssignedWorkoutModel>> getAssignedWorkouts() async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) {
        debugPrint('[AssignedWorkouts] Oturum açılmamış');
        return [];
      }

      final List<dynamic> response = await _client
          .from('assigned_workouts')
          .select('*, assigner:profiles!assigned_workouts_assigned_by_fkey(first_name, last_name, role), assigned_workout_exercises(*, exercises(*))')
          .eq('member_id', userId)
          .neq('status', 'cancelled')
          .order('created_at', ascending: false);

      return response
          .map((json) =>
              AssignedWorkoutModel.fromMap(json as Map<String, dynamic>))
          .toList();
    } on TypeError catch (e) {
      debugPrint('[AssignedWorkouts] DDC TypeError: $e');
      return [];
    } catch (e) {
      debugPrint('[AssignedWorkouts] getAssignedWorkouts error: $e');
      return [];
    }
  }

  /// Atanmış antrenmanın detayını egzersizleri ile birlikte getirir.
  ///
  /// Tek sorguda 4 tablo join edilir:
  /// `assigned_workouts` → `workouts(*)` (template)
  ///                      → `assigned_workout_exercises` → `exercises`
  ///
  /// Sorgu: `select('*, workouts(*), assigned_workout_exercises(*, exercises(*))')`
  Future<AssignedWorkoutModel?> getAssignedWorkoutDetail(String id) async {
    try {
      final response = await _client
          .from('assigned_workouts')
          .select('*, workouts(*), assigner:profiles!assigned_workouts_assigned_by_fkey(first_name, last_name, role), assigned_workout_exercises(*, exercises(*))')
          .eq('id', id)
          .maybeSingle();

      if (response == null) {
        debugPrint('[AssignedWorkout] Antrenman bulunamadı: $id');
        return null;
      }

      return AssignedWorkoutModel.fromMap(response);
    } on TypeError catch (e) {
      debugPrint('[AssignedWorkout] DDC TypeError getDetail: $e');
      return null;
    } catch (e) {
      debugPrint('[AssignedWorkout] getDetail error: $e');
      return null;
    }
  }

  /// Atanmış egzersizin tamamlanma durumunu günceller.
  ///
  /// Optimistic UI yaklaşımında arka plan yazımı olarak kullanılır.
  /// Başarılıysa true, hata olursa false döner.
  Future<bool> toggleExerciseCompletion(
      String exerciseId, bool isCompleted) async {
    try {
      await _client
          .from('assigned_workout_exercises')
          .update({'is_completed': isCompleted})
          .eq('id', exerciseId);

      debugPrint('[AssignedWorkout] Egzersiz güncellendi: '
          '$exerciseId → ${isCompleted ? "tamamlandı" : "geri alındı"}');
      return true;
    } catch (e) {
      debugPrint('[AssignedWorkout] toggleCompletion error: $e');
      return false;
    }
  }

  /// Atanmış antrenmanın genel durumunu günceller.
  ///
  /// Tüm egzersizler tamamlandığında 'completed',
  /// bir egzersiz geri alındığında 'in_progress' olarak ayarlanır.
  Future<bool> updateAssignedWorkoutStatus(
      String workoutId, String status) async {
    try {
      await _client
          .from('assigned_workouts')
          .update({'status': status})
          .eq('id', workoutId);

      debugPrint('[AssignedWorkout] Status güncellendi: '
          '$workoutId → $status');
      return true;
    } catch (e) {
      debugPrint('[AssignedWorkout] updateStatus error: $e');
      return false;
    }
  }

  // ═════════════════════════════════════════════════════════
  // FAVORİ ANTRENMANLAR — Supabase CRUD
  // ═════════════════════════════════════════════════════════

  /// Kullanıcının tüm favori antrenman ID'lerini Supabase'den çeker.
  Future<Set<String>> fetchFavoriteWorkoutIds() async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) return {};

      final List<dynamic> response = await _client
          .from('user_favorite_workouts')
          .select('workout_id')
          .eq('user_id', userId);

      return response
          .map((row) => row['workout_id'] as String)
          .toSet();
    } catch (e) {
      debugPrint('[FavWorkouts] fetchFavoriteWorkoutIds error: $e');
      rethrow;
    }
  }

  /// Supabase'e favori antrenman ekler (upsert — duplicate güvenli).
  /// [source]: 'template' veya 'user_workout'
  Future<void> addFavoriteWorkout(String workoutId, String source) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw Exception('Oturum açılmamış');

    await _client.from('user_favorite_workouts').upsert({
      'user_id': userId,
      'workout_id': workoutId,
      'workout_source': source,
    }, onConflict: 'user_id,workout_id');

    debugPrint('[FavWorkouts] Added favorite: $workoutId ($source)');
  }

  /// Supabase'den favori antrenmanı siler.
  Future<void> removeFavoriteWorkout(String workoutId) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw Exception('Oturum açılmamış');

    await _client
        .from('user_favorite_workouts')
        .delete()
        .eq('user_id', userId)
        .eq('workout_id', workoutId);

    debugPrint('[FavWorkouts] Removed favorite: $workoutId');
  }

  /// Favori antrenmanların detay bilgilerini Supabase'den çeker.
  /// Her favori için workout_source'a göre doğru tablodan veri alır.
  Future<List<Map<String, dynamic>>> fetchFavoriteWorkoutDetails() async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) return [];

      final List<dynamic> favRows = await _client
          .from('user_favorite_workouts')
          .select('workout_id, workout_source')
          .eq('user_id', userId)
          .order('created_at', ascending: false);

      final results = <Map<String, dynamic>>[];
      final orphanIds = <String>[]; // Silinmiş antrenman kayıtları

      for (final row in favRows) {
        final wId = row['workout_id'] as String;
        final source = row['workout_source'] as String? ?? 'template';

        try {
          Map<String, dynamic>? workoutData;

          if (source == 'template') {
            workoutData = await _client
                .from('workouts')
                .select('id, title, description, thumbnail_url, duration_minutes, level, category, goal')
                .eq('id', wId)
                .maybeSingle();
          } else {
            // user_workouts — user_id'yi de çek (routing kararı için)
            final raw = await _client
                .from('user_workouts')
                .select('id, name, description, duration_minutes, level, category, goal, user_id')
                .eq('id', wId)
                .maybeSingle();
            if (raw != null) {
              workoutData = {
                'id': raw['id'],
                'title': raw['name'] ?? 'İsimsiz',
                'description': raw['description'],
                'thumbnail_url': null,
                'duration_minutes': raw['duration_minutes'],
                'level': raw['level'],
                'category': raw['category'],
                'goal': raw['goal'],
                'owner_user_id': raw['user_id'], // Routing kararı için
              };
            }
          }

          if (workoutData != null) {
            workoutData['workout_source'] = source;
            results.add(workoutData);
          } else {
            // Antrenman silinmiş → orphan kayıt olarak işaretle
            orphanIds.add(wId);
            debugPrint('[FavWorkouts] Orphan tespit edildi: $wId ($source)');
          }
        } catch (e) {
          // Tek bir kayıt hatalıysa diğerlerini etkilemesin
          debugPrint('[FavWorkouts] Detay fetch hatası ($wId): $e');
        }
      }

      // ── Orphan kayıtları sessizce temizle (fire-and-forget) ──
      if (orphanIds.isNotEmpty) {
        Future.microtask(() async {
          try {
            for (final orphanId in orphanIds) {
              await removeFavoriteWorkout(orphanId);
            }
            debugPrint('[FavWorkouts] ${orphanIds.length} orphan kayıt temizlendi');
          } catch (e) {
            debugPrint('[FavWorkouts] Orphan temizleme hatası: $e');
          }
        });
      }

      return results;
    } catch (e) {
      debugPrint('[FavWorkouts] fetchFavoriteWorkoutDetails error: $e');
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

/// Kullanıcı antrenmanı (Kendi Rutinim) egzersizlerini getirir.
final userWorkoutExercisesProvider =
    FutureProvider.family<List<WorkoutExerciseModel>, String>(
        (ref, workoutId) {
  final repository = ref.read(workoutRepositoryProvider);
  return repository.getUserWorkoutExercises(workoutId);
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

/// ── Ekipman Listesi — Backend View'dan Dinamik Çekilir ──────
final equipmentListProvider = FutureProvider<List<EquipmentModel>>((ref) {
  final repository = ref.read(workoutRepositoryProvider);
  return repository.getEquipmentsWithCounts();
});

/// ── Kendi Rutinim — Kullanıcı Antrenmanları Provider ────────
final myWorkoutsProvider = FutureProvider<List<UserWorkoutModel>>((ref) {
  final repository = ref.read(workoutRepositoryProvider);
  return repository.getUserWorkouts();
});

// ═══════════════════════════════════════════════════════════════
// FAVORİ EGZERSİZLER — AsyncNotifierProvider (Supabase Kalıcı)
// ═══════════════════════════════════════════════════════════════

/// Favori egzersiz ID'lerini yöneten AsyncNotifier.
///
/// - `build()` → Supabase'den kullanıcının favorilerini çeker (Initial Load).
/// - `toggle()` → Optimistic UI: önce local state günceller, sonra backend'e yazar.
///   Hata olursa state geri alınır ve `AsyncError` emit edilerek UI'ın
///   `ref.listen` ile SnackBar göstermesi sağlanır.
class FavoriteExerciseNotifier extends AsyncNotifier<Set<String>> {
  @override
  Future<Set<String>> build() async {
    final repo = ref.read(workoutRepositoryProvider);
    return repo.fetchFavoriteExerciseIds();
  }

  /// Favori toggle — Optimistic UI pattern.
  Future<void> toggle(String exerciseId) async {
    final previous = state.valueOrNull ?? {};
    final isFav = previous.contains(exerciseId);

    // 1) Optimistic: local state'i anında güncelle
    final updated = Set<String>.from(previous);
    if (isFav) {
      updated.remove(exerciseId);
    } else {
      updated.add(exerciseId);
    }
    state = AsyncData(updated);

    // 2) Backend'e yaz
    try {
      final repo = ref.read(workoutRepositoryProvider);
      if (isFav) {
        await repo.removeFavoriteExercise(exerciseId);
      } else {
        await repo.addFavoriteExercise(exerciseId);
      }
    } catch (e, st) {
      debugPrint('[FavExercises] toggle error: $e');
      // 3) Hata → state'i geri al, kısa AsyncError emit et, sonra valid state'e dön
      state = AsyncData(previous);
      state = AsyncError(e, st);
      state = AsyncData(previous);
    }
  }
}

/// ── Favori Egzersiz ID'leri (Supabase Kalıcı) ────────────
final favoriteExerciseIdsProvider =
    AsyncNotifierProvider<FavoriteExerciseNotifier, Set<String>>(
        FavoriteExerciseNotifier.new);

/// ── Favori Antrenman İsimleri (In-memory geçici — Legacy) ─────────
/// Geriye dönük uyumluluk için korunur.
/// Yeni kod `favoriteWorkoutIdsProvider` kullanmalıdır.
final favoriteWorkoutNamesProvider = StateProvider<Set<String>>((ref) => {});

// ═════════════════════════════════════════════════════════════
// FAVORİ ANTRENMANLAR — AsyncNotifierProvider (Supabase Kalıcı)
// ═════════════════════════════════════════════════════════════

/// Favori antrenman ID'lerini yöneten AsyncNotifier.
///
/// - `build()` → Supabase'den kullanıcının favori antrenmanlarını çeker.
/// - `toggle()` → Optimistic UI: önce local state günceller, sonra backend'e yazar.
///   Hata olursa state geri alınır ve `AsyncError` emit edilerek UI'ın
///   `ref.listen` ile SnackBar göstermesi sağlanır.
class FavoriteWorkoutNotifier extends AsyncNotifier<Set<String>> {
  @override
  Future<Set<String>> build() async {
    final repo = ref.read(workoutRepositoryProvider);
    return repo.fetchFavoriteWorkoutIds();
  }

  /// Favori toggle — Optimistic UI pattern.
  /// [source]: 'template' veya 'user_workout'
  Future<void> toggle(String workoutId, {String source = 'user_workout'}) async {
    final previous = state.valueOrNull ?? {};
    final isFav = previous.contains(workoutId);

    // 1) Optimistic: local state'i anında güncelle
    final updated = Set<String>.from(previous);
    if (isFav) {
      updated.remove(workoutId);
    } else {
      updated.add(workoutId);
    }
    state = AsyncData(updated);

    // 2) Backend'e yaz
    try {
      final repo = ref.read(workoutRepositoryProvider);
      if (isFav) {
        await repo.removeFavoriteWorkout(workoutId);
      } else {
        await repo.addFavoriteWorkout(workoutId, source);
      }
      // 3) Backend başarılı → favoriteWorkoutDetailsProvider
      //    watch(favoriteWorkoutIdsProvider) ile otomatik yenilenir.
    } catch (e, st) {
      debugPrint('[FavWorkouts] toggle error ($workoutId): $e\n$st');
      // 4) Hata → state'i geri al
      state = AsyncData(previous);
    }
  }
}

/// ── Favori Antrenman ID'leri (Supabase Kalıcı) ────────────
final favoriteWorkoutIdsProvider =
    AsyncNotifierProvider<FavoriteWorkoutNotifier, Set<String>>(
        FavoriteWorkoutNotifier.new);

/// ── Favori Antrenman Detayları (Supabase) ────────────────
/// Favori antrenmanların ID + metadata'larını çeker.
/// Favorilerim ekranında kart render etmek için kullanılır.
final favoriteWorkoutDetailsProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  // favoriteWorkoutIdsProvider değiştiğinde otomatik yenilenir
  final favIds = ref.watch(favoriteWorkoutIdsProvider).valueOrNull;
  if (favIds == null || favIds.isEmpty) return [];

  final repo = ref.read(workoutRepositoryProvider);
  return repo.fetchFavoriteWorkoutDetails();
});

/// ── Bana Özel Atananlar — Atanmış Antrenmanlar Provider ────
final assignedWorkoutsProvider =
    FutureProvider<List<AssignedWorkoutModel>>((ref) {
  final repository = ref.read(workoutRepositoryProvider);
  return repository.getAssignedWorkouts();
});
