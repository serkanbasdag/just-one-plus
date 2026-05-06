// ─────────────────────────────────────────────────────
// Just One+ — Timer Engine Provider
// Queue-based state machine + drift-free ticker.
// Round counter (AMRAP & FOR TIME), round logging,
// audio/haptic + vocal coaching entegreli.
// ─────────────────────────────────────────────────────

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/timer_mode.dart';
import '../../domain/models/timer_config.dart';
import '../../domain/models/timer_step.dart';
import '../../domain/models/round_log.dart';
import '../services/timer_audio_service.dart';

// ─── Engine State ────────────────────────────────────

enum EngineStatus { idle, running, paused, finished }

/// Motor durumu — UI bu objeyi izler.
class TimerEngineState {
  final EngineStatus status;
  final List<TimerStep> queue;
  final int currentStepIndex;
  final Duration elapsed;
  final Duration totalElapsed;
  final int roundCounter; // Genel tur sayacı (AMRAP & FOR TIME)
  final Duration? lastRoundSplit; // Son tamamlanan turun süresi
  final TimerConfig config;
  final List<RoundLog> roundLogs;

  const TimerEngineState({
    this.status = EngineStatus.idle,
    this.queue = const [],
    this.currentStepIndex = 0,
    this.elapsed = Duration.zero,
    this.totalElapsed = Duration.zero,
    this.roundCounter = 0,
    this.lastRoundSplit,
    required this.config,
    this.roundLogs = const [],
  });

  TimerStep? get currentStep =>
      currentStepIndex < queue.length ? queue[currentStepIndex] : null;

  bool get isLastStep => currentStepIndex >= queue.length - 1;

  Duration get remaining {
    final step = currentStep;
    if (step == null || step.isCountUp) return Duration.zero;
    final r = step.targetDuration - elapsed;
    return r.isNegative ? Duration.zero : r;
  }

  double get progress {
    final step = currentStep;
    if (step == null || step.isCountUp || step.targetDuration == Duration.zero) {
      return 0.0;
    }
    final p = elapsed.inMilliseconds / step.targetDuration.inMilliseconds;
    return p.clamp(0.0, 1.0);
  }

  /// Ortalama tur süresi (saniye).
  double get averageRoundSeconds {
    if (roundLogs.isEmpty) return 0;
    final total = roundLogs.fold<int>(
        0, (sum, log) => sum + log.splitTime.inSeconds);
    return total / roundLogs.length;
  }

  TimerEngineState copyWith({
    EngineStatus? status,
    List<TimerStep>? queue,
    int? currentStepIndex,
    Duration? elapsed,
    Duration? totalElapsed,
    int? roundCounter,
    Duration? Function()? lastRoundSplit,
    TimerConfig? config,
    List<RoundLog>? roundLogs,
  }) {
    return TimerEngineState(
      status: status ?? this.status,
      queue: queue ?? this.queue,
      currentStepIndex: currentStepIndex ?? this.currentStepIndex,
      elapsed: elapsed ?? this.elapsed,
      totalElapsed: totalElapsed ?? this.totalElapsed,
      roundCounter: roundCounter ?? this.roundCounter,
      lastRoundSplit: lastRoundSplit != null
          ? lastRoundSplit()
          : this.lastRoundSplit,
      config: config ?? this.config,
      roundLogs: roundLogs ?? this.roundLogs,
    );
  }
}

// ─── Queue Builder ───────────────────────────────────

List<TimerStep> buildQueue(TimerConfig config) {
  final steps = <TimerStep>[];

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
    if (b > 0 && block.restDuration > Duration.zero) {
      steps.add(TimerStep(
        type: StepType.rest,
        targetDuration: block.restDuration,
        label: 'Dinlenme',
        blockNumber: b + 1,
        totalBlocks: config.blocks.length,
      ));
    }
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
    steps.add(const TimerStep(
      type: StepType.work,
      targetDuration: Duration.zero,
      label: 'Death By — Devam Et',
    ));
    return;
  }
  for (int b = 0; b < config.blocks.length; b++) {
    final block = config.blocks[b];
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

  final TimerAudioService _audio = TimerAudioService.instance;
  int _lastCountdownSecond = -1;
  DateTime? _lastRoundEndTime;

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
      _lastRoundEndTime = DateTime.now();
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
    final step = state.currentStep;
    if (step != null && step.type == StepType.work) {
      _logRound(step.label, wasSkipped: true);
    }
    _audio.hapticSkip();
    _advanceToNextStep();
  }

  /// Tur sayacını artır (AMRAP & FOR TIME) — süre devam eder.
  void incrementRoundCounter() {
    final newRound = state.roundCounter + 1;

    final now = DateTime.now();
    final splitTime = _lastRoundEndTime != null
        ? now.difference(_lastRoundEndTime!)
        : state.totalElapsed;
    _lastRoundEndTime = now;

    // Mevcut adımın blok etiketini al
    final step = state.currentStep;
    final blockLabel = step?.label;

    final log = RoundLog(
      roundIndex: state.roundLogs.length + 1,
      label: 'Tur $newRound',
      blockLabel: blockLabel,
      timestamp: state.totalElapsed,
      splitTime: splitTime,
      wasSkipped: false,
    );

    _audio.hapticRoundTap();

    state = state.copyWith(
      roundCounter: newRound,
      lastRoundSplit: () => splitTime,
      roundLogs: [...state.roundLogs, log],
    );
  }

  /// Antrenmanı tamamen bitir.
  void finish() {
    _ticker?.cancel();
    _ticker = null;
    _audio.playFinishBeep();
    _audio.voiceFinish();
    state = state.copyWith(
      status: EngineStatus.finished,
      currentStepIndex: state.queue.length - 1,
    );
  }

  /// Tur logu kaydet (otomatik geçişlerde).
  void _logRound(String label, {bool wasSkipped = false, String? blockLabel}) {
    final now = DateTime.now();
    final totalElapsed = state.totalElapsed;
    final splitTime = _lastRoundEndTime != null
        ? now.difference(_lastRoundEndTime!)
        : totalElapsed;
    _lastRoundEndTime = now;

    // blockLabel verilmemişse mevcut adımdan çıkar
    final step = state.currentStep;
    final resolvedBlock = blockLabel ?? step?.label;

    final log = RoundLog(
      roundIndex: state.roundLogs.length + 1,
      label: label,
      blockLabel: resolvedBlock,
      timestamp: totalElapsed,
      splitTime: splitTime,
      wasSkipped: wasSkipped,
    );

    state = state.copyWith(
      roundLogs: [...state.roundLogs, log],
      lastRoundSplit: () => splitTime,
    );
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(milliseconds: 50), (_) {
      _onTick();
    });
  }

  void _onTick() {
    if (state.status != EngineStatus.running) return;

    final now = DateTime.now();
    final stepElapsed =
        _pausedElapsed + now.difference(_stepStartTime ?? now);
    final totalElapsed =
        _totalPausedElapsed + now.difference(_totalStartTime ?? now);

    final step = state.currentStep;
    if (step == null) {
      finish();
      return;
    }

    _checkCountdownBeeps(step, stepElapsed);

    if (step.isCountUp) {
      state = state.copyWith(
        elapsed: stepElapsed,
        totalElapsed: totalElapsed,
      );
      return;
    }

    if (stepElapsed >= step.targetDuration) {
      state = state.copyWith(
        elapsed: step.targetDuration,
        totalElapsed: totalElapsed,
      );
      if (step.type == StepType.work) {
        _logRound(step.label, blockLabel: step.label);
        // Set bitişinde uzun tok bip çal (00:00 anı)
        _audio.playFinishBeep();
      }
      _advanceToNextStep();
    } else {
      state = state.copyWith(
        elapsed: stepElapsed,
        totalElapsed: totalElapsed,
      );
    }
  }

  void _checkCountdownBeeps(TimerStep step, Duration elapsed) {
    if (step.isCountUp) return;
    final remaining = step.targetDuration - elapsed;
    final remainSec = remaining.inSeconds;
    if (remainSec <= 3 && remainSec >= 1 && remainSec != _lastCountdownSecond) {
      _lastCountdownSecond = remainSec;
      _audio.playCountdownBeep();
    }
    if (remainSec <= 0) {
      _lastCountdownSecond = -1;
    }
  }

  void _advanceToNextStep() {
    final nextIndex = state.currentStepIndex + 1;
    if (nextIndex >= state.queue.length) {
      finish();
      return;
    }

    _pausedElapsed = Duration.zero;
    _stepStartTime = DateTime.now();
    _lastCountdownSecond = -1;

    final nextStep = state.queue[nextIndex];

    // Geçiş ses + vocal coaching
    if (nextStep.type == StepType.work) {
      _audio.playStartSignal();
      _audio.voiceStart();
    } else if (nextStep.type == StepType.rest) {
      _audio.playRestBeep();
      _audio.voiceRest();
    }

    state = state.copyWith(
      currentStepIndex: nextIndex,
      elapsed: Duration.zero,
    );

    if (nextStep.type == StepType.finish) {
      _ticker?.cancel();
      _ticker = null;
      _audio.playFinishBeep();
      _audio.voiceFinish();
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
final timerEngineProvider = StateNotifierProvider.autoDispose
    .family<TimerEngineNotifier, TimerEngineState, TimerConfig>(
  (ref, config) => TimerEngineNotifier(config),
);
