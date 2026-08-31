// ─────────────────────────────────────────────────────
// Just One+ — TDEE Calculator
// Total Daily Energy Expenditure = BMR × Aktivite Katsayısı.
// Haftalık antrenman sıklığından otomatik katsayı çıkarır.
// ─────────────────────────────────────────────────────

/// TDEE hesaplama — pure fonksiyonlar.
abstract final class TdeeCalculator {
  /// Harris-Benedict aktivite katsayıları.
  static const _multipliers = <int, double>{
    0: 1.2,   // Sedanter
    1: 1.375, // Hafif aktif (1-2 gün)
    2: 1.375,
    3: 1.55,  // Orta aktif (3-5 gün)
    4: 1.55,
    5: 1.55,
    6: 1.725, // Çok aktif (6-7 gün)
    7: 1.725,
  };

  /// Haftalık antrenman gün sayısından TDEE hesapla.
  static int calculate(int bmr, int weeklyWorkoutDays) {
    final multiplier = _multipliers[weeklyWorkoutDays.clamp(0, 7)]!;
    return (bmr * multiplier).round();
  }

  /// Aktivite katsayı açıklaması.
  static String activityLabel(int weeklyWorkoutDays) {
    final days = weeklyWorkoutDays.clamp(0, 7);
    if (days == 0) return 'Sedanter';
    if (days <= 2) return 'Hafif Aktif';
    if (days <= 5) return 'Orta Aktif';
    return 'Çok Aktif';
  }
}
