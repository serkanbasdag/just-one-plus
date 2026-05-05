// ─────────────────────────────────────────────────────
// Just One+ — Timer Configuration Models
// TimerBlock: tek blok/set bilgisi.
// TimerConfig: modun tüm konfigürasyonu + toplam süre hesabı.
// ─────────────────────────────────────────────────────

import 'timer_mode.dart';

/// Tek bir zamanlayıcı bloğu.
///
/// AMRAP: [workDuration] = set süresi, [restDuration] = sonraki setten önceki dinlenme.
/// TABATA: [rounds] = tur, [workDuration] = çalışma, [restDuration] = dinlenme.
/// EMOM: [workDuration] = "Every" aralığı, [rounds] = toplam tur.
/// FOR TIME: [workDuration] = time cap (sınırsızsa Duration.zero).
class TimerBlock {
  final Duration workDuration;
  final Duration restDuration;
  final int rounds;

  const TimerBlock({
    this.workDuration = const Duration(minutes: 20),
    this.restDuration = Duration.zero,
    this.rounds = 1,
  });

  TimerBlock copyWith({
    Duration? workDuration,
    Duration? restDuration,
    int? rounds,
  }) {
    return TimerBlock(
      workDuration: workDuration ?? this.workDuration,
      restDuration: restDuration ?? this.restDuration,
      rounds: rounds ?? this.rounds,
    );
  }

  @override
  String toString() =>
      'TimerBlock(work: ${workDuration.inSeconds}s, rest: ${restDuration.inSeconds}s, rounds: $rounds)';
}

/// Tüm zamanlayıcı konfigürasyonu.
class TimerConfig {
  final TimerMode mode;
  final List<TimerBlock> blocks;
  final Duration restBetweenBlocks;

  const TimerConfig({
    required this.mode,
    this.blocks = const [],
    this.restBetweenBlocks = Duration.zero,
  });

  TimerConfig copyWith({
    TimerMode? mode,
    List<TimerBlock>? blocks,
    Duration? restBetweenBlocks,
  }) {
    return TimerConfig(
      mode: mode ?? this.mode,
      blocks: blocks ?? this.blocks,
      restBetweenBlocks: restBetweenBlocks ?? this.restBetweenBlocks,
    );
  }

  /// Toplam süre hesabı — her mod için ayrı mantık.
  Duration get totalDuration {
    if (blocks.isEmpty) return Duration.zero;

    switch (mode) {
      case TimerMode.amrap:
        return _calculateAmrapTotal();
      case TimerMode.tabata:
        return _calculateTabataTotal();
      case TimerMode.emom:
        return _calculateEmomTotal();
      case TimerMode.forTime:
        return _calculateForTimeTotal();
    }
  }

  /// AMRAP: Tüm blokların work süreleri + aralarındaki rest
  Duration _calculateAmrapTotal() {
    var total = Duration.zero;
    for (int i = 0; i < blocks.length; i++) {
      if (i > 0) {
        total += blocks[i].restDuration; // Bloklar arası rest
      }
      total += blocks[i].workDuration;
    }
    return total;
  }

  /// TABATA: (Work × Rounds + Rest × (Rounds-1)) × Sets + RestBetweenSets × (Sets-1)
  Duration _calculateTabataTotal() {
    var total = Duration.zero;
    for (int i = 0; i < blocks.length; i++) {
      final b = blocks[i];
      final workTotal = b.workDuration * b.rounds;
      final restTotal = b.restDuration * (b.rounds > 0 ? b.rounds - 1 : 0);
      total += workTotal + restTotal;
      if (i > 0) {
        total += restBetweenBlocks;
      }
    }
    return total;
  }

  /// EMOM: Every × Rounds (sadece ilk blok).
  Duration _calculateEmomTotal() {
    if (blocks.isEmpty) return Duration.zero;
    final b = blocks.first;
    return b.workDuration * b.rounds;
  }

  /// FOR TIME: Time cap varsa onu döndür, yoksa Duration.zero (sınırsız).
  Duration _calculateForTimeTotal() {
    if (blocks.isEmpty) return Duration.zero;
    return blocks.first.workDuration;
  }

  @override
  String toString() =>
      'TimerConfig(mode: ${mode.label}, blocks: $blocks, restBetween: ${restBetweenBlocks.inSeconds}s, total: ${totalDuration.inSeconds}s)';
}
