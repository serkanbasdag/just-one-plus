// ─────────────────────────────────────────────────────
// Just One+ — Measurement Trend Models
// Bölgesel vücut ölçüm trendleri.
// ─────────────────────────────────────────────────────

/// Tek bir vücut bölgesinin zaman serisi verisi.
class RegionalTrend {
  final String regionKey;   // 'waist_cm', 'chest_cm', vb.
  final String regionLabel; // 'Bel', 'Göğüs', vb.
  final List<TrendPoint> points;

  const RegionalTrend({
    required this.regionKey,
    required this.regionLabel,
    required this.points,
  });

  /// İlk ölçümden son ölçüme değişim (cm).
  double get changeFromFirst =>
      points.length >= 2 ? points.last.value - points.first.value : 0;

  /// İlk ölçümden son ölçüme yüzde değişim.
  double get changePercent =>
      points.length >= 2 && points.first.value > 0
          ? (changeFromFirst / points.first.value * 100)
          : 0;

  /// Pozitif artış mı?
  bool get isIncreasing => changeFromFirst > 0;
}

/// Zaman serisi noktası.
class TrendPoint {
  final DateTime date;
  final double value;
  const TrendPoint({required this.date, required this.value});
}
