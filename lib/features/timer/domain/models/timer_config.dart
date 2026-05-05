// ─────────────────────────────────────────────────────
// Just One+ — Timer Configuration Models
// TimerBlock: tek blok/set bilgisi.
// TimerConfig: modun tüm konfigürasyonu + toplam süre hesabı.
// intervalSignal, isDeathBy gibi gelişmiş özellikler.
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

  /// Aralık sinyali — örn. her 1:30'da bir bip.
  /// null = sinyal kapalı.
  final Duration? intervalSignal;

  /// Death By modu — EMOM'da sonsuz döngü.
  /// true ise rounds/tur sayısı göz ardı edilir.
  final bool isDeathBy;

  const TimerConfig({
    required this.mode,
    this.blocks = const [],
    this.restBetweenBlocks = Duration.zero,
    this.intervalSignal,
    this.isDeathBy = false,
  });

  TimerConfig copyWith({
    TimerMode? mode,
    List<TimerBlock>? blocks,
    Duration? restBetweenBlocks,
    Duration? Function()? intervalSignal,
    bool? isDeathBy,
  }) {
    return TimerConfig(
      mode: mode ?? this.mode,
      blocks: blocks ?? this.blocks,
      restBetweenBlocks: restBetweenBlocks ?? this.restBetweenBlocks,
      intervalSignal:
          intervalSignal != null ? intervalSignal() : this.intervalSignal,
      isDeathBy: isDeathBy ?? this.isDeathBy,
    );
  }

  /// Toplam süre hesabı — her mod için ayrı mantık.
  /// Death By aktifse Duration.zero döner (sonsuz).
  Duration get totalDuration {
    if (blocks.isEmpty) return Duration.zero;
    if (isDeathBy) return Duration.zero; // ∞ — sonsuz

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

  /// TABATA: (Work × Rounds + Rest × (Rounds-1)) per set + RestBetweenBlocks × (Sets-1)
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

  /// EMOM: (Every × Rounds) per set + RestBetweenBlocks × (Sets-1)
  Duration _calculateEmomTotal() {
    if (blocks.isEmpty) return Duration.zero;
    var total = Duration.zero;
    for (int i = 0; i < blocks.length; i++) {
      final b = blocks[i];
      total += b.workDuration * b.rounds;
      if (i > 0) {
        total += restBetweenBlocks;
      }
    }
    return total;
  }

  /// FOR TIME: Time cap × sets + RestBetweenBlocks × (Sets-1).
  /// Time cap yoksa Duration.zero (sınırsız).
  Duration _calculateForTimeTotal() {
    if (blocks.isEmpty) return Duration.zero;
    final timeCap = blocks.first.workDuration;
    if (timeCap == Duration.zero) return Duration.zero; // Sınırsız

    var total = Duration.zero;
    for (int i = 0; i < blocks.length; i++) {
      total += blocks[i].workDuration;
      if (i > 0) {
        total += restBetweenBlocks;
      }
    }
    return total;
  }

  @override
  String toString() =>
      'TimerConfig(mode: ${mode.label}, blocks: $blocks, restBetween: ${restBetweenBlocks.inSeconds}s, '
      'interval: ${intervalSignal?.inSeconds}s, deathBy: $isDeathBy, '
      'total: ${isDeathBy ? "∞" : "${totalDuration.inSeconds}s"})';
}
