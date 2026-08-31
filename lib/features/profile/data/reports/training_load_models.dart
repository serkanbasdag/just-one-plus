// ─────────────────────────────────────────────────────
// Just One+ — Training Load Models
// sRPE (Session RPE) ve ACWR (Acute:Chronic Workload Ratio)
// Bilimsel Referanslar:
//   - sRPE: Foster et al. (2001)
//   - ACWR: Gabbett (2016) — Sakatlık önleme paradoksu
// ─────────────────────────────────────────────────────




/// sRPE (Session RPE) hesaplaması.
/// sRPE = RPE_score × duration_minutes
abstract final class SessionRPE {
  static const _rpeScores = <String, int>{
    'easy': 2,
    'moderate': 5,
    'hard': 7,
    'exhausted': 9,
  };

  /// RPE key ve süre(dk) üzerinden sRPE hesapla.
  static int calculate(String rpeLevel, int durationMinutes) {
    final score = _rpeScores[rpeLevel] ?? 5;
    return score * durationMinutes;
  }
}

/// ACWR bölgeleri.
enum AcwrZone {
  undertraining('Yetersiz Yük', 'Detraining riski — antrenman artır'),
  sweetSpot('Optimal Bölge', 'Güvenli gelişim bölgesi'),
  caution('Dikkat', 'İş yükü hızlı artıyor — temkinli ol'),
  danger('Tehlike', 'Sakatlık riski yüksek — deload önerilir');

  final String label;
  final String description;
  const AcwrZone(this.label, this.description);
}

/// ACWR (Acute:Chronic Workload Ratio).
class AcuteChronicRatio {
  final double acuteLoad;   // Son 7 günlük toplam
  final double chronicLoad; // Son 28 günlük haftalık ortalama
  final double ratio;

  const AcuteChronicRatio({
    required this.acuteLoad,
    required this.chronicLoad,
    required this.ratio,
  });

  AcwrZone get zone {
    if (ratio < 0.8) return AcwrZone.undertraining;
    if (ratio <= 1.3) return AcwrZone.sweetSpot;
    if (ratio <= 1.5) return AcwrZone.caution;
    return AcwrZone.danger;
  }

  /// Günlük yük verilerinden hesapla.
  /// [dailyLoads] — son 28+ günlük (tarih, yük) listesi.
  factory AcuteChronicRatio.fromDailyLoads(List<DailyLoad> dailyLoads) {
    if (dailyLoads.isEmpty) {
      return const AcuteChronicRatio(
        acuteLoad: 0, chronicLoad: 0, ratio: 1.0,
      );
    }

    final now = DateTime.now();
    final acute7 = now.subtract(const Duration(days: 7));
    final chronic28 = now.subtract(const Duration(days: 28));

    double acuteSum = 0;
    double chronicSum = 0;

    for (final dl in dailyLoads) {
      if (dl.date.isAfter(chronic28)) {
        chronicSum += dl.load;
      }
      if (dl.date.isAfter(acute7)) {
        acuteSum += dl.load;
      }
    }

    // Kronik = 28 günlük toplam / 4 hafta
    final chronicWeekly = chronicSum / 4.0;
    final ratio = chronicWeekly > 0
        ? acuteSum / chronicWeekly
        : (acuteSum > 0 ? 2.0 : 1.0); // Kronik 0 ise ve akut varsa tehlike

    return AcuteChronicRatio(
      acuteLoad: acuteSum,
      chronicLoad: chronicWeekly,
      ratio: double.parse(ratio.toStringAsFixed(2)),
    );
  }
}

/// Tek bir günün toplam yükü.
class DailyLoad {
  final DateTime date;
  final double load; // sRPE veya volume
  const DailyLoad({required this.date, required this.load});
}
