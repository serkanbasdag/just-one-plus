// ─────────────────────────────────────────────────────
// Just One+ — Workout Player Controller
// Faz 16.2: Aktif antrenman oturumu state yönetimi
// Riverpod StateNotifier — set/egzersiz/dinlenme döngüsü
// ─────────────────────────────────────────────────────

import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/workout_exercise_model.dart';

// ═══════════════════════════════════════════════════
// STATE
// ═══════════════════════════════════════════════════

enum PlayerPhase { exercise, rest, completed }

class WorkoutPlayerState {
  /// Sıralı egzersiz dizilimi
  final List<WorkoutExerciseModel> items;

  /// Şu anki item indeksi
  final int currentIndex;

  /// Egzersiz adımındaki mevcut set (1-based)
  final int currentSet;

  /// Aktif faz (egzersiz, dinlenme, tamamlandı)
  final PlayerPhase phase;

  /// Dinlenme kronometresi için kalan saniye
  final int timeRemaining;

  /// Toplam geçen süre (sn)
  final int elapsedSeconds;

  const WorkoutPlayerState({
    this.items = const [],
    this.currentIndex = 0,
    this.currentSet = 1,
    this.phase = PlayerPhase.exercise,
    this.timeRemaining = 0,
    this.elapsedSeconds = 0,
  });

  /// Mevcut item
  WorkoutExerciseModel? get currentItem =>
      currentIndex < items.length ? items[currentIndex] : null;

  /// Sadece egzersiz olan item sayısı
  int get exerciseItemCount =>
      items.where((i) => i.isExercise).length;

  /// Tamamlanan egzersiz sayısı (mevcut index öncesindeki egzersizler)
  int get completedExerciseCount {
    int count = 0;
    for (int i = 0; i < currentIndex && i < items.length; i++) {
      if (items[i].isExercise) count++;
    }
    return count;
  }

  /// İlerleme (0.0 - 1.0)
  double get progress =>
      items.isEmpty ? 0.0 : currentIndex / items.length;

  /// Geçen süreyi formatla
  String get formattedElapsed {
    final m = (elapsedSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (elapsedSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  WorkoutPlayerState copyWith({
    List<WorkoutExerciseModel>? items,
    int? currentIndex,
    int? currentSet,
    PlayerPhase? phase,
    int? timeRemaining,
    int? elapsedSeconds,
  }) {
    return WorkoutPlayerState(
      items: items ?? this.items,
      currentIndex: currentIndex ?? this.currentIndex,
      currentSet: currentSet ?? this.currentSet,
      phase: phase ?? this.phase,
      timeRemaining: timeRemaining ?? this.timeRemaining,
      elapsedSeconds: elapsedSeconds ?? this.elapsedSeconds,
    );
  }
}

// ═══════════════════════════════════════════════════
// CONTROLLER
// ═══════════════════════════════════════════════════

class WorkoutPlayerController extends StateNotifier<WorkoutPlayerState> {
  Timer? _restTimer;
  Timer? _elapsedTimer;

  WorkoutPlayerController(List<WorkoutExerciseModel> exercises)
      : super(WorkoutPlayerState(items: exercises)) {
    _determinePhase();
    _startElapsedTimer();
  }

  /// Toplam geçen süre sayacını başlat
  void _startElapsedTimer() {
    _elapsedTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (state.phase != PlayerPhase.completed) {
        state = state.copyWith(elapsedSeconds: state.elapsedSeconds + 1);
      }
    });
  }

  /// Mevcut indeksteki item'a göre faz belirle
  void _determinePhase() {
    if (state.currentIndex >= state.items.length) {
      state = state.copyWith(phase: PlayerPhase.completed);
      _stopRestTimer();
      return;
    }

    final item = state.items[state.currentIndex];
    if (item.isRest) {
      // Dinlenme bloğu — otomatik kronometre başlat
      _startRestTimer(item.restSeconds);
    } else {
      // Egzersiz adımı
      state = state.copyWith(
        phase: PlayerPhase.exercise,
        currentSet: 1,
        timeRemaining: 0,
      );
    }
  }

  /// Dinlenme kronometresini başlat
  void _startRestTimer(int seconds) {
    _stopRestTimer();
    state = state.copyWith(
      phase: PlayerPhase.rest,
      timeRemaining: seconds,
    );
    _restTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (state.timeRemaining <= 1) {
        _stopRestTimer();
        _moveToNext();
      } else {
        state = state.copyWith(timeRemaining: state.timeRemaining - 1);
      }
    });
  }

  void _stopRestTimer() {
    _restTimer?.cancel();
    _restTimer = null;
  }

  /// "Seti Bitir" butonuna basıldı
  void completeSet() {
    final item = state.currentItem;
    if (item == null || state.phase == PlayerPhase.completed) return;

    if (item.isExercise) {
      if (state.currentSet < item.sets) {
        // Henüz setler bitmedi → setler arası dinlenme
        state = state.copyWith(currentSet: state.currentSet + 1);
        _startRestTimer(item.restSeconds);
      } else {
        // Tüm setler bitti → sonraki item'a geç
        _moveToNext();
      }
    }
  }

  /// Dinlenmeyi atla
  void skipRest() {
    if (state.phase == PlayerPhase.rest) {
      _stopRestTimer();
      // Eğer setler arası dinlenmedeyse, egzersize geri dön
      final item = state.currentItem;
      if (item != null && item.isExercise) {
        state = state.copyWith(
          phase: PlayerPhase.exercise,
          timeRemaining: 0,
        );
      } else {
        _moveToNext();
      }
    }
  }

  /// Bir sonraki item'a geç
  void _moveToNext() {
    _stopRestTimer();
    final nextIndex = state.currentIndex + 1;
    if (nextIndex >= state.items.length) {
      state = state.copyWith(
        currentIndex: nextIndex,
        phase: PlayerPhase.completed,
      );
    } else {
      state = state.copyWith(
        currentIndex: nextIndex,
        currentSet: 1,
      );
      _determinePhase();
    }
  }

  @override
  void dispose() {
    _stopRestTimer();
    _elapsedTimer?.cancel();
    super.dispose();
  }
}

// ═══════════════════════════════════════════════════
// PROVIDER
// ═══════════════════════════════════════════════════

/// Workout Player provider — egzersiz listesi ile oluşturulur
final workoutPlayerProvider = StateNotifierProvider.autoDispose
    .family<WorkoutPlayerController, WorkoutPlayerState, List<WorkoutExerciseModel>>(
  (ref, exercises) => WorkoutPlayerController(exercises),
);
