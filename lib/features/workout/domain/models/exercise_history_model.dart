// ─────────────────────────────────────────────────────
// Just One+ — Egzersiz Geçmişi Modeli
// Kullanıcının bir egzersize ait geçmiş performans verileri.
// ─────────────────────────────────────────────────────

/// Bir egzersizin belirli bir tarihdeki performans özeti.
///
/// Bu model, grafik çizimi ve 1RM analizi için kullanılır.
/// İleride Supabase'den beslenecek şekilde tasarlanmıştır.
class ExerciseHistory {
  /// Antrenmanın yapıldığı tarih.
  final DateTime date;

  /// O seanstaki en yüksek kaldırılan ağırlık (kg).
  final double maxWeight;

  /// O seanstaki en yüksek hacim (ağırlık × tekrar).
  final double maxVolume;

  /// Epley formülü ile hesaplanmış tahmini 1RM (kg).
  /// Formül: weight × (1 + reps / 30)
  final double calculated1RM;

  const ExerciseHistory({
    required this.date,
    required this.maxWeight,
    required this.maxVolume,
    required this.calculated1RM,
  });
}
