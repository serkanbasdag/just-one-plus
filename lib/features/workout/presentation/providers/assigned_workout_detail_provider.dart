// ─────────────────────────────────────────────────────
// Just One+ — Assigned Workout Detail Provider
// autoDispose + family — Bellek sızıntısı korumalı.
// Optimistic UI: Checkbox anında güncellenir, Supabase arka planda yazılır.
// ─────────────────────────────────────────────────────

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/assigned_workout_model.dart';
import '../../data/models/assigned_workout_exercise_model.dart';
import '../../data/repositories/workout_repository.dart';

/// Atanmış antrenman detay state yöneticisi.
///
/// [autoDispose] — Ekrandan çıkıldığında state ve dinleme otomatik temizlenir.
/// [family] — Her `assignedWorkoutId` için ayrı state instance'ı oluşturur.
///
/// Optimistic UI akışı:
/// 1. Checkbox tıklanır → state anında güncellenir (UI anında yansır)
/// 2. Supabase'e arka planda yazılır
/// 3. Hata olursa state geri alınır
/// 4. Tüm egzersizler tamamlandıysa → status = 'completed' güncellenir
class AssignedWorkoutDetailNotifier
    extends StateNotifier<AsyncValue<AssignedWorkoutModel?>> {
  final WorkoutRepository _repository;
  final String _assignedWorkoutId;

  AssignedWorkoutDetailNotifier(this._repository, this._assignedWorkoutId)
      : super(const AsyncValue.loading());

  /// Supabase'den antrenman detayını çeker.
  /// Nested join: assigned_workouts → assigned_workout_exercises → exercises
  Future<void> fetchDetail() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      return _repository.getAssignedWorkoutDetail(_assignedWorkoutId);
    });
  }

  /// Egzersiz tamamlama durumunu toggle eder (Optimistic UI).
  ///
  /// Akış:
  /// 1. Mevcut state'te isCompleted'ı anında tersine çevir
  /// 2. Supabase'e arka planda yaz
  /// 3. Başarısızsa → eski state'e geri dön, false döndür
  /// 4. Tüm egzersizler tamamlandıysa → assigned_workouts.status = 'completed'
  /// 5. Tamamlanmış bir egzersiz geri alındıysa → status = 'active'
  ///
  /// UI'da hata bildirimi için bool döner:
  /// true = başarılı, false = hata (snackbar göster).
  Future<bool> toggleCompletion(String exerciseId) async {
    final currentWorkout = state.valueOrNull;
    if (currentWorkout == null) return false;

    // Egzersizi bul
    final exerciseIndex = currentWorkout.exercises
        .indexWhere((e) => e.id == exerciseId);
    if (exerciseIndex == -1) return false;

    final currentExercise = currentWorkout.exercises[exerciseIndex];
    final newIsCompleted = !currentExercise.isCompleted;

    // ── 1) Optimistic UI — State'i hemen güncelle ──
    final updatedExercises = List<AssignedWorkoutExerciseModel>.from(
        currentWorkout.exercises);
    updatedExercises[exerciseIndex] = currentExercise.copyWith(
        isCompleted: newIsCompleted);

    final updatedWorkout = currentWorkout.copyWith(
        exercises: updatedExercises);
    state = AsyncValue.data(updatedWorkout);

    // ── 2) Supabase'e arka planda yaz ──
    final success = await _repository.toggleExerciseCompletion(
        exerciseId, newIsCompleted);

    if (!success) {
      // Hata → eski state'e geri dön
      debugPrint('[AssignedWorkout] Optimistic rollback: $exerciseId');
      state = AsyncValue.data(currentWorkout);
      return false;
    }

    // ── 3) Tüm egzersizler tamamlandıysa → status güncelle ──
    if (updatedWorkout.isAllCompleted) {
      await _repository.updateAssignedWorkoutStatus(
          _assignedWorkoutId, 'completed');
      state = AsyncValue.data(
          updatedWorkout.copyWith(status: 'completed'));
      debugPrint('[AssignedWorkout] 🎉 Tüm egzersizler tamamlandı!');
    } else if (currentWorkout.status == 'completed' &&
        !updatedWorkout.isAllCompleted) {
      // Tamamlanmış bir egzersiz geri alındı → active'e döndür
      await _repository.updateAssignedWorkoutStatus(
          _assignedWorkoutId, 'active');
      state = AsyncValue.data(
          updatedWorkout.copyWith(status: 'active'));
    }

    return true;
  }
}

// ─── Riverpod Provider ──────────────────────────────────────────────────

/// Atanmış antrenman detay provider'ı.
///
/// ✅ autoDispose — Ekrandan çıkılınca state ve Supabase listener'lar temizlenir.
/// ✅ family — Her assigned_workout_id için izole bir state oluşturur.
///
/// Kullanım:
/// ```dart
/// final asyncWorkout = ref.watch(assignedWorkoutDetailProvider(id));
/// asyncWorkout.when(
///   data: (workout) => ...,
///   loading: () => ...,
///   error: (e, s) => ...,
/// );
/// ```
final assignedWorkoutDetailProvider = StateNotifierProvider.autoDispose
    .family<AssignedWorkoutDetailNotifier, AsyncValue<AssignedWorkoutModel?>,
        String>(
  (ref, assignedWorkoutId) {
    final repository = ref.read(workoutRepositoryProvider);
    final notifier = AssignedWorkoutDetailNotifier(
        repository, assignedWorkoutId);

    // İlk yüklemede veriyi otomatik çek
    notifier.fetchDetail();

    return notifier;
  },
);
