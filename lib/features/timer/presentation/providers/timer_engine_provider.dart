// ─────────────────────────────────────────────────────
// Just One+ — Timer Engine Provider
// Queue-based state machine + drift-free ticker.
// TimerConfig → List<TimerStep> → tick → UI state.
// ─────────────────────────────────────────────────────

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/timer_mode.dart';
import '../../domain/models/timer_config.dart';
import '../../domain/models/timer_step.dart';

// ─── Engine State ────────────────────────────────────

enum EngineStatus { idle, running, paused, finished }

/// Motor durumu — UI bu objeyi izler.
class TimerEngineState {
  final EngineStatus status;
  final List<TimerStep> queue;
  final int currentStepIndex;
  final Duration elapsed; // Mevcut adımda geçen süre
  final Duration totalElapsed; // Tüm antrenman boyunca geçen süre
  final int forTimeRound; // FOR TIME tur sayacı
  final TimerConfig config;

  const TimerEngineState({
    this.status = EngineStatus.idle,
    this.queue = const [],
    this.currentStepIndex = 0,
    this.elapsed = Duration.zero,
    this.totalElapsed = Duration.zero,
    this.forTimeRound = 0,
    required this.config,
  });

  TimerStep? get currentStep =>
      currentStepIndex < queue.length ? queue[currentStepIndex] : null;

  bool get isLastStep => currentStepIndex >= queue.length - 1;

  /// Mevcut adımda kalan süre (count-down modunda).
  Duration get remaining {
    final step = currentStep;
    if (step == null || step.isCountUp) return Duration.zero;
    final r = step.targetDuration - elapsed;
    return r.isNegative ? Duration.zero : r;
  }

  /// Mevcut adımın ilerleme oranı [0.0 – 1.0].
  double get progress {
    final step = currentStep;
    if (step == null || step.isCountUp || step.targetDuration == Duration.zero) {
      return 0.0;
    }
    final p = elapsed.inMilliseconds / step.targetDuration.inMilliseconds;
    return p.clamp(0.0, 1.0);
  }

  TimerEngineState copyWith({
    EngineStatus? status,
    List<TimerStep>? queue,
    int? currentStepIndex,
    Duration? elapsed,
    Duration? totalElapsed,
    int? forTimeRound,
    TimerConfig? config,
  }) {
    return TimerEngineState(
      status: status ?? this.status,
      queue: queue ?? this.queue,
      currentStepIndex: currentStepIndex ?? this.currentStepIndex,
      elapsed: elapsed ?? this.elapsed,
      totalElapsed: totalElapsed ?? this.totalElapsed,
      forTimeRound: forTimeRound ?? this.forTimeRound,
      config: config ?? this.config,
    );
  }
}

// ─── Queue Builder ───────────────────────────────────

/// TimerConfig → düz List<TimerStep> dönüştürücü.
List<TimerStep> buildQueue(TimerConfig config) {
  final steps = <TimerStep>[];

  // 1. Her zaman 10s hazırlık
  steps.add(const TimerStep(
    type: StepType.prepare,
    targetDuration: Duration(seconds: 10),
    label: 'Hazırlan',
  ));

  switch (config.mode) {
    case TimerMode.amrap:
      _buildAmrapQueue(config, steps);
      break;
    case TimerMode.tabata:
      _buildTabataQueue(config, steps);
      break;
    case TimerMode.emom:
      _buildEmomQueue(config, steps);
      break;
    case TimerMode.forTime:
      _buildForTimeQueue(config, steps);
      break;
  }

  // Son adım: Bitiş
  steps.add(const TimerStep(
    type: StepType.finish,
    targetDuration: Duration.zero,
    label: 'Tamamlandı!',
  ));

  return steps;
}

void _buildAmrapQueue(TimerConfig config, List<TimerStep> steps) {
  for (int b = 0; b < config.blocks.length; b++) {
    final block = config.blocks[b];

    // İlk blok hariç: blok arası dinlenme
    if (b > 0 && block.restDuration > Duration.zero) {
      steps.add(TimerStep(
        type: StepType.rest,
        targetDuration: block.restDuration,
        label: 'Dinlenme',
        blockNumber: b + 1,
        totalBlocks: config.blocks.length,
      ));
    }

    // AMRAP work — tek uzun blok
    steps.add(TimerStep(
      type: StepType.work,
      targetDuration: block.workDuration,
      label: config.blocks.length > 1
          ? 'AMRAP ${b + 1}/${config.blocks.length}'
          : 'AMRAP',
      blockNumber: b + 1,
      totalBlocks: config.blocks.length,
    ));
  }
}

void _buildTabataQueue(TimerConfig config, List<TimerStep> steps) {
  for (int b = 0; b < config.blocks.length; b++) {
    final block = config.blocks[b];

    // Set arası dinlenme
    if (b > 0 && config.restBetweenBlocks > Duration.zero) {
      steps.add(TimerStep(
        type: StepType.rest,
        targetDuration: config.restBetweenBlocks,
        label: 'Set Arası Dinlenme',
        blockNumber: b + 1,
        totalBlocks: config.blocks.length,
      ));
    }

    for (int r = 0; r < block.rounds; r++) {
      // Work
      steps.add(TimerStep(
        type: StepType.work,
        targetDuration: block.workDuration,
        label: config.blocks.length > 1
            ? 'Set ${b + 1} - Tur ${r + 1}/${block.rounds}'
            : 'Tur ${r + 1}/${block.rounds}',
        roundNumber: r + 1,
        totalRounds: block.rounds,
        blockNumber: b + 1,
        totalBlocks: config.blocks.length,
      ));

      // Rest (son tur hariç)
      if (r < block.rounds - 1 && block.restDuration > Duration.zero) {
        steps.add(TimerStep(
          type: StepType.rest,
          targetDuration: block.restDuration,
          label: 'Dinlenme',
          roundNumber: r + 1,
          totalRounds: block.rounds,
          blockNumber: b + 1,
          totalBlocks: config.blocks.length,
        ));
      }
    }
  }
}

void _buildEmomQueue(TimerConfig config, List<TimerStep> steps) {
  if (config.isDeathBy) {
    // Death By: sonsuz count-up
    steps.add(const TimerStep(
      type: StepType.work,
      targetDuration: Duration.zero, // count-up
      label: 'Death By — Devam Et',
    ));
    return;
  }

  for (int b = 0; b < config.blocks.length; b++) {
    final block = config.blocks[b];

    // Set arası dinlenme
    if (b > 0 && config.restBetweenBlocks > Duration.zero) {
      steps.add(TimerStep(
        type: StepType.rest,
        targetDuration: config.restBetweenBlocks,
        label: 'Set Arası Dinlenme',
        blockNumber: b + 1,
        totalBlocks: config.blocks.length,
      ));
    }

    for (int r = 0; r < block.rounds; r++) {
      steps.add(TimerStep(
        type: StepType.work,
        targetDuration: block.workDuration,
        label: config.blocks.length > 1
            ? 'Set ${b + 1} - Tur ${r + 1}/${block.rounds}'
            : 'Tur ${r + 1}/${block.rounds}',
        roundNumber: r + 1,
        totalRounds: block.rounds,
        blockNumber: b + 1,
        totalBlocks: config.blocks.length,
      ));
    }
  }
}

void _buildForTimeQueue(TimerConfig config, List<TimerStep> steps) {
  final hasTimeCap = config.blocks.isNotEmpty &&
      config.blocks.first.workDuration > Duration.zero;

  for (int b = 0; b < config.blocks.length; b++) {
    final block = config.blocks[b];

    // Set arası dinlenme
    if (b > 0 && config.restBetweenBlocks > Duration.zero) {
      steps.add(TimerStep(
        type: StepType.rest,
        targetDuration: config.restBetweenBlocks,
        label: 'Set Arası Dinlenme',
        blockNumber: b + 1,
        totalBlocks: config.blocks.length,
      ));
    }

    steps.add(TimerStep(
      type: StepType.work,
      targetDuration: hasTimeCap ? block.workDuration : Duration.zero,
      label: config.blocks.length > 1
          ? 'FOR TIME - Set ${b + 1}'
          : 'FOR TIME',
      blockNumber: b + 1,
      totalBlocks: config.blocks.length,
    ));
  }
}

// ─── Engine Notifier ─────────────────────────────────

class TimerEngineNotifier extends StateNotifier<TimerEngineState> {
  Timer? _ticker;
  DateTime? _stepStartTime;
  Duration _pausedElapsed = Duration.zero;
  DateTime? _totalStartTime;
  Duration _totalPausedElapsed = Duration.zero;

  TimerEngineNotifier(TimerConfig config)
      : super(TimerEngineState(
          config: config,
          queue: buildQueue(config),
        ));

  /// Motoru başlat.
  void start() {
    if (state.status == EngineStatus.running) return;

    _stepStartTime = DateTime.now();
    _pausedElapsed = state.elapsed;

    if (_totalStartTime == null) {
      _totalStartTime = DateTime.now();
      _totalPausedElapsed = Duration.zero;
    } else {
      _totalPausedElapsed = state.totalElapsed;
      _totalStartTime = DateTime.now();
    }

    state = state.copyWith(status: EngineStatus.running);
    _startTicker();
  }

  /// Duraklat.
  void pause() {
    if (state.status != EngineStatus.running) return;

    _ticker?.cancel();
    _ticker = null;
    _pausedElapsed = state.elapsed;
    _totalPausedElapsed = state.totalElapsed;

    state = state.copyWith(status: EngineStatus.paused);
  }

  /// Mevcut adımı atla → sonraki adıma geç.
  void skipStep() {
    if (state.status == EngineStatus.finished) return;
    _advanceToNextStep();
  }

  /// FOR TIME: tur sayacını artır (süre devam eder).
  void incrementForTimeRound() {
    state = state.copyWith(forTimeRound: state.forTimeRound + 1);
  }

  /// Antrenmanı tamamen bitir.
  void finish() {
    _ticker?.cancel();
    _ticker = null;
    state = state.copyWith(
      status: EngineStatus.finished,
      currentStepIndex: state.queue.length - 1,
    );
  }

  /// 50ms aralıklarla drift-free tick.
  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(milliseconds: 50), (_) {
      _onTick();
    });
  }

  void _onTick() {
    if (state.status != EngineStatus.running) return;

    final now = DateTime.now();

    // Drift-free elapsed hesabı
    final stepElapsed =
        _pausedElapsed + now.difference(_stepStartTime ?? now);
    final totalElapsed =
        _totalPausedElapsed + now.difference(_totalStartTime ?? now);

    final step = state.currentStep;
    if (step == null) {
      finish();
      return;
    }

    // Count-up modunda (FOR TIME sınırsız, Death By) süresiz devam
    if (step.isCountUp) {
      state = state.copyWith(
        elapsed: stepElapsed,
        totalElapsed: totalElapsed,
      );
      return;
    }

    // Count-down: süre doldu mu?
    if (stepElapsed >= step.targetDuration) {
      state = state.copyWith(
        elapsed: step.targetDuration,
        totalElapsed: totalElapsed,
      );
      _advanceToNextStep();
    } else {
      state = state.copyWith(
        elapsed: stepElapsed,
        totalElapsed: totalElapsed,
      );
    }
  }

  void _advanceToNextStep() {
    final nextIndex = state.currentStepIndex + 1;

    if (nextIndex >= state.queue.length) {
      finish();
      return;
    }

    // Yeni adıma geç — elapsed sıfırla
    _pausedElapsed = Duration.zero;
    _stepStartTime = DateTime.now();

    state = state.copyWith(
      currentStepIndex: nextIndex,
      elapsed: Duration.zero,
    );

    // Finish adımına ulaştıysa motoru durdur
    if (state.currentStep?.type == StepType.finish) {
      _ticker?.cancel();
      _ticker = null;
      state = state.copyWith(status: EngineStatus.finished);
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }
}

/// Her aktif timer oturumu için provider.
/// `autoDispose` — ekrandan çıkınca otomatik temizlenir.
final timerEngineProvider = StateNotifierProvider.autoDispose
    .family<TimerEngineNotifier, TimerEngineState, TimerConfig>(
  (ref, config) => TimerEngineNotifier(config),
);
