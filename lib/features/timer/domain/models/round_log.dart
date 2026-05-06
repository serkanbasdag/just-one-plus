// ─────────────────────────────────────────────────────
// Just One+ — Round Log Model
// Antrenman sırasında tur/adım geçişlerini kaydeder.
// Bitiş ekranında delta analizi için kullanılır.
// ─────────────────────────────────────────────────────

/// Tek bir tur/adım kaydı.
class RoundLog {
  final int roundIndex;
  final String label;
  final Duration timestamp; // Antrenman başlangıcından itibaren
  final Duration splitTime; // Bu turun süresi
  final bool wasSkipped;

  const RoundLog({
    required this.roundIndex,
    required this.label,
    required this.timestamp,
    required this.splitTime,
    this.wasSkipped = false,
  });

  @override
  String toString() =>
      'RoundLog(#$roundIndex "$label" @${timestamp.inSeconds}s split:${splitTime.inSeconds}s${wasSkipped ? " [SKIPPED]" : ""})';
}
