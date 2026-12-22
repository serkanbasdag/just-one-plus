// ─────────────────────────────────────────────────────
// Just One+ — Timer Config State Management
// Riverpod StateNotifier — blok ekleme, silme, güncelleme.
// intervalSignal, isDeathBy, multi-set desteği.
// .family ile her mod kendi state'ini taşır.
// ─────────────────────────────────────────────────────

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/timer_mode.dart';
import '../../domain/models/timer_config.dart';

/// Her mod için varsayılan başlangıç konfigürasyonu üretir.
TimerConfig _defaultConfig(TimerMode mode) {
  switch (mode) {
    case TimerMode.amrap:
      return TimerConfig(
        mode: mode,
        blocks: [
          const TimerBlock(workDuration: Duration(minutes: 20)),
        ],
      );
    case TimerMode.tabata:
      return TimerConfig(
        mode: mode,
        blocks: [
          const TimerBlock(
            workDuration: Duration(seconds: 20),
            restDuration: Duration(seconds: 10),
            rounds: 8,
          ),
        ],
      );
    case TimerMode.emom:
      return TimerConfig(
        mode: mode,
        blocks: [
          const TimerBlock(
            workDuration: Duration(minutes: 1),
            rounds: 10,
          ),
        ],
      );
    case TimerMode.forTime:
      return TimerConfig(
        mode: mode,
        blocks: [
          const TimerBlock(
            workDuration: Duration.zero, // Sınırsız (time cap yok)
            rounds: 1,
          ),
        ],
      );
  }
}

/// Timer konfigürasyon state yöneticisi.
class TimerConfigNotifier extends StateNotifier<TimerConfig> {
  TimerConfigNotifier(TimerMode mode) : super(_defaultConfig(mode));

  /// Yeni blok ekle (AMRAP: yeni set, TABATA: yeni set, EMOM: yeni set, FOR TIME: yeni set).
  void addBlock() {
    final newBlock = switch (state.mode) {
      TimerMode.amrap => const TimerBlock(
          workDuration: Duration(minutes: 20),
          restDuration: Duration(minutes: 2),
        ),
      TimerMode.tabata => const TimerBlock(
          workDuration: Duration(seconds: 20),
          restDuration: Duration(seconds: 10),
          rounds: 8,
        ),
      TimerMode.emom => TimerBlock(
          workDuration: state.blocks.isNotEmpty
              ? state.blocks.first.workDuration
              : const Duration(minutes: 1),
          rounds: state.blocks.isNotEmpty ? state.blocks.first.rounds : 10,
        ),
      TimerMode.forTime => TimerBlock(
          workDuration: state.blocks.isNotEmpty
              ? state.blocks.first.workDuration
              : Duration.zero,
          rounds: state.blocks.isNotEmpty ? state.blocks.first.rounds : 1,
        ),
    };

    state = state.copyWith(
      blocks: [...state.blocks, newBlock],
    );
  }

  /// Blok sil (index bazlı) — silince otomatik reindex.
  void removeBlock(int index) {
    if (index < 0 || index >= state.blocks.length) return;
    if (state.blocks.length <= 1) return; // En az 1 blok kalmalı

    final updated = List<TimerBlock>.from(state.blocks)..removeAt(index);
    state = state.copyWith(blocks: updated);
  }

  /// Belirli bir bloğu güncelle.
  void updateBlock(int index, TimerBlock block) {
    if (index < 0 || index >= state.blocks.length) return;

    final updated = List<TimerBlock>.from(state.blocks);
    updated[index] = block;
    state = state.copyWith(blocks: updated);
  }

  /// Bloklar arası dinlenme süresini güncelle.
  void updateRestBetweenBlocks(Duration duration) {
    state = state.copyWith(restBetweenBlocks: duration);
  }

  /// Aralık sinyali (interval signal) güncelle.
  /// null geçilirse sinyal kapatılır.
  void updateIntervalSignal(Duration? duration) {
    state = state.copyWith(intervalSignal: () => duration);
  }

  /// Death By modunu aç/kapat (EMOM).
  void toggleDeathBy(bool value) {
    state = state.copyWith(isDeathBy: value);
  }

  /// Tüm konfigürasyonu varsayılana sıfırla.
  void reset() {
    state = _defaultConfig(state.mode);
  }
}

/// Her TimerMode için ayrı StateNotifier — `.family` pattern.
final timerConfigProvider =
    StateNotifierProvider.family<TimerConfigNotifier, TimerConfig, TimerMode>(
  (ref, mode) => TimerConfigNotifier(mode),
);
