// ─────────────────────────────────────────────────────
// Just One+ — Round Log Model
// Antrenman sırasında tur/adım geçişlerini kaydeder.
// Bitiş ekranında hiyerarşik delta analizi için.
// ─────────────────────────────────────────────────────

/// Tek bir tur/adım kaydı.
class RoundLog {
  final int roundIndex;
  final String label;
  final String? blockLabel; // Bağlı olduğu set/blok (ör: "AMRAP 1/2")
  final Duration timestamp;
  final Duration splitTime;
  final bool wasSkipped;

  const RoundLog({
    required this.roundIndex,
    required this.label,
    this.blockLabel,
    required this.timestamp,
    required this.splitTime,
    this.wasSkipped = false,
  });

  @override
  String toString() =>
      'RoundLog(#$roundIndex "$label" block:"$blockLabel" @${timestamp.inSeconds}s split:${splitTime.inSeconds}s${wasSkipped ? " [SKIPPED]" : ""})';
}
