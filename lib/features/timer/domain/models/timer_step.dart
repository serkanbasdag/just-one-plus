// ─────────────────────────────────────────────────────
// Just One+ — Timer Step Model
// Kuyruktaki her adım: prepare, work, rest, finish.
// ─────────────────────────────────────────────────────

/// Adım tipi.
enum StepType { prepare, work, rest, cooldown, finish }

/// Kuyruktaki tek bir adım.
class TimerStep {
  final StepType type;
  final Duration targetDuration;
  final String label;
  final int? roundNumber;
  final int? totalRounds;
  final int? blockNumber;
  final int? totalBlocks;

  const TimerStep({
    required this.type,
    required this.targetDuration,
    required this.label,
    this.roundNumber,
    this.totalRounds,
    this.blockNumber,
    this.totalBlocks,
  });

  /// Adım sonsuz mu (count-up)?
  bool get isCountUp => targetDuration == Duration.zero;

  @override
  String toString() =>
      'TimerStep($type, ${targetDuration.inSeconds}s, "$label")';
}
