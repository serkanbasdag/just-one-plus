// ─────────────────────────────────────────────────────
// Just One+ — Reports Veri Modelleri
// Raporlarım sayfasının tüm veri yapıları.
// Supabase RPC yanıtlarını Flutter objelerine dönüştürür.
// ─────────────────────────────────────────────────────

/// Rapor zaman aralığı.
enum ReportPeriod {
  weekly('Haftalık', 7),
  monthly('Aylık', 30),
  threeMonths('3 Aylık', 90),
  sixMonths('6 Aylık', 180),
  yearly('Yıllık', 365),
  allTime('Tüm Zamanlar', 0);

  final String label;
  final int days;
  const ReportPeriod(this.label, this.days);

  /// Başlangıç tarihini hesaplar. allTime için null döner.
  DateTime? get dateFrom {
    if (days == 0) return null;
    return DateTime.now().subtract(Duration(days: days));
  }
}

// ═══════════════════════════════════════════════════
// AKTİVİTE RAPORU
// ═══════════════════════════════════════════════════

/// `get_activity_report` RPC sonucu.
class ActivityReport {
  final int totalSessions;
  final int totalDurationSeconds;
  final int totalCalories;
  final double totalVolumeKg;
  final List<DailyBreakdown> dailyBreakdown;
  final List<DowBreakdown> dowBreakdown;
  final List<RpeBreakdown> rpeBreakdown;
  final List<SourceBreakdown> sourceBreakdown;
  final List<LocationBreakdown> locationBreakdown;
  final int prevTotalSessions;
  final int prevTotalCalories;

  const ActivityReport({
    required this.totalSessions,
    required this.totalDurationSeconds,
    required this.totalCalories,
    required this.totalVolumeKg,
    required this.dailyBreakdown,
    required this.dowBreakdown,
    required this.rpeBreakdown,
    required this.sourceBreakdown,
    required this.locationBreakdown,
    required this.prevTotalSessions,
    required this.prevTotalCalories,
  });

  static const empty = ActivityReport(
    totalSessions: 0,
    totalDurationSeconds: 0,
    totalCalories: 0,
    totalVolumeKg: 0,
    dailyBreakdown: [],
    dowBreakdown: [],
    rpeBreakdown: [],
    sourceBreakdown: [],
    locationBreakdown: [],
    prevTotalSessions: 0,
    prevTotalCalories: 0,
  );

  /// Toplam süre dakika cinsinden.
  int get totalDurationMinutes => (totalDurationSeconds / 60).round();

  /// Seans başına ortalama süre (dakika).
  int get avgDurationMinutes =>
      totalSessions > 0 ? (totalDurationMinutes / totalSessions).round() : 0;

  /// Önceki döneme göre seans değişim yüzdesi.
  double get sessionChangePercent {
    if (prevTotalSessions == 0) return totalSessions > 0 ? 100.0 : 0.0;
    return ((totalSessions - prevTotalSessions) / prevTotalSessions * 100);
  }

  /// Önceki döneme göre kalori değişim yüzdesi.
  double get calorieChangePercent {
    if (prevTotalCalories == 0) return totalCalories > 0 ? 100.0 : 0.0;
    return ((totalCalories - prevTotalCalories) / prevTotalCalories * 100);
  }

  /// Haftalık ortalama antrenman gün sayısı (TDEE için).
  /// Son 28 gündeki antrenman günlerini 4'e böler.
  int? get avgSessionsPerWeek {
    if (dailyBreakdown.isEmpty) return null;
    final now = DateTime.now();
    final cutoff = now.subtract(const Duration(days: 28));
    final recentDays = dailyBreakdown
        .where((d) => d.date.isAfter(cutoff) && d.sessions > 0)
        .length;
    return (recentDays / 4).round().clamp(0, 7);
  }

  factory ActivityReport.fromJson(Map<String, dynamic> json) {
    return ActivityReport(
      totalSessions: (json['total_sessions'] as num?)?.toInt() ?? 0,
      totalDurationSeconds:
          (json['total_duration_seconds'] as num?)?.toInt() ?? 0,
      totalCalories: (json['total_calories'] as num?)?.toInt() ?? 0,
      totalVolumeKg: (json['total_volume_kg'] as num?)?.toDouble() ?? 0,
      dailyBreakdown: (json['daily_breakdown'] as List?)
              ?.map((e) =>
                  DailyBreakdown.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      dowBreakdown: (json['dow_breakdown'] as List?)
              ?.map(
                  (e) => DowBreakdown.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      rpeBreakdown: (json['rpe_breakdown'] as List?)
              ?.map(
                  (e) => RpeBreakdown.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      sourceBreakdown: (json['source_breakdown'] as List?)
              ?.map((e) =>
                  SourceBreakdown.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      locationBreakdown: (json['location_breakdown'] as List?)
              ?.map((e) =>
                  LocationBreakdown.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      prevTotalSessions:
          (json['prev_total_sessions'] as num?)?.toInt() ?? 0,
      prevTotalCalories:
          (json['prev_total_calories'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Günlük aktivite kırılımı.
class DailyBreakdown {
  final DateTime date;
  final int sessions;
  final int calories;
  final int durationSeconds;

  const DailyBreakdown({
    required this.date,
    required this.sessions,
    required this.calories,
    required this.durationSeconds,
  });

  factory DailyBreakdown.fromJson(Map<String, dynamic> json) {
    return DailyBreakdown(
      date: DateTime.parse(json['date'] as String),
      sessions: (json['sessions'] as num?)?.toInt() ?? 0,
      calories: (json['calories'] as num?)?.toInt() ?? 0,
      durationSeconds: (json['duration_seconds'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Haftanın günü bazlı kırılım.
class DowBreakdown {
  final int dow; // 1=Pzt ... 7=Paz
  final int count;

  const DowBreakdown({required this.dow, required this.count});

  factory DowBreakdown.fromJson(Map<String, dynamic> json) {
    return DowBreakdown(
      dow: (json['dow'] as num?)?.toInt() ?? 1,
      count: (json['count'] as num?)?.toInt() ?? 0,
    );
  }

  /// Türkçe gün adı (kısa).
  String get dayLabel {
    const days = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];
    return days[(dow - 1).clamp(0, 6)];
  }
}

/// RPE (zorluk) dağılımı.
class RpeBreakdown {
  final String level;
  final int count;

  const RpeBreakdown({required this.level, required this.count});

  factory RpeBreakdown.fromJson(Map<String, dynamic> json) {
    return RpeBreakdown(
      level: json['level'] as String? ?? 'none',
      count: (json['count'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Kaynak tipi dağılımı.
class SourceBreakdown {
  final String source;
  final int count;

  const SourceBreakdown({required this.source, required this.count});

  factory SourceBreakdown.fromJson(Map<String, dynamic> json) {
    return SourceBreakdown(
      source: json['source'] as String? ?? 'free',
      count: (json['count'] as num?)?.toInt() ?? 0,
    );
  }

  /// Türkçe kaynak adı.
  String get displayName => switch (source) {
        'free' => 'Serbest',
        'custom' => 'Rutinim',
        'wotd' => 'Günün Antrenmanı',
        'assigned' => 'Atanan',
        _ => source,
      };
}

/// Lokasyon dağılımı.
class LocationBreakdown {
  final String location;
  final int count;

  const LocationBreakdown({required this.location, required this.count});

  factory LocationBreakdown.fromJson(Map<String, dynamic> json) {
    return LocationBreakdown(
      location: json['location'] as String? ?? 'gym',
      count: (json['count'] as num?)?.toInt() ?? 0,
    );
  }

  /// Türkçe lokasyon adı.
  String get displayName => switch (location) {
        'gym' => 'Kulüpte',
        'home' => 'Evde',
        'outdoor' => 'Dışarıda',
        _ => location,
      };
}

// ═══════════════════════════════════════════════════
// KAS DAĞILIMI
// ═══════════════════════════════════════════════════

/// `get_muscle_distribution` RPC sonucu.
class MuscleDistribution {
  final List<MuscleCount> muscles;

  const MuscleDistribution({required this.muscles});

  static const empty = MuscleDistribution(muscles: []);

  /// Toplam antrenman sayısı (kas bazında).
  int get totalCount =>
      muscles.fold(0, (sum, m) => sum + m.count);

  /// İlk N kas grubu.
  List<MuscleCount> topMuscles([int n = 5]) {
    final sorted = List<MuscleCount>.from(muscles)
      ..sort((a, b) => b.count.compareTo(a.count));
    return sorted.take(n).toList();
  }

  factory MuscleDistribution.fromJsonList(List<dynamic> list) {
    return MuscleDistribution(
      muscles: list
          .map((e) => MuscleCount.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

/// Tek bir kas grubunun seans sayısı.
class MuscleCount {
  final String muscle;
  final int count;

  const MuscleCount({required this.muscle, required this.count});

  factory MuscleCount.fromJson(Map<String, dynamic> json) {
    return MuscleCount(
      muscle: json['muscle'] as String? ?? '',
      count: (json['count'] as num?)?.toInt() ?? 0,
    );
  }
}

// ═══════════════════════════════════════════════════
// ANTRENMAN HEATMAP
// ═══════════════════════════════════════════════════

/// `get_workout_heatmap` RPC sonucu.
class HeatmapData {
  final Map<DateTime, int> dateCounts;

  const HeatmapData({required this.dateCounts});

  static const empty = HeatmapData(dateCounts: {});

  factory HeatmapData.fromJsonList(List<dynamic> list) {
    final map = <DateTime, int>{};
    for (final item in list) {
      final m = item as Map<String, dynamic>;
      final date = DateTime.parse(m['date'] as String);
      final count = (m['count'] as num?)?.toInt() ?? 0;
      // Aynı tarihte hem timer hem workout olabilir — topla
      final normalized = DateTime(date.year, date.month, date.day);
      map[normalized] = (map[normalized] ?? 0) + count;
    }
    return HeatmapData(dateCounts: map);
  }
}

// ═══════════════════════════════════════════════════
// VOLÜM TRENDİ
// ═══════════════════════════════════════════════════

/// `get_volume_trend` RPC sonucu.
class VolumePoint {
  final DateTime date;
  final double volume;

  const VolumePoint({required this.date, required this.volume});

  factory VolumePoint.fromJson(Map<String, dynamic> json) {
    return VolumePoint(
      date: DateTime.parse(json['date'] as String),
      volume: (json['volume'] as num?)?.toDouble() ?? 0,
    );
  }
}

// ═══════════════════════════════════════════════════
// SIRALAMA TRENDİ
// ═══════════════════════════════════════════════════

/// `get_ranking_trend` RPC sonucu.
class RankingPoint {
  final String month; // 'YYYY-MM'
  final int rank;
  final int score;

  const RankingPoint({
    required this.month,
    required this.rank,
    required this.score,
  });

  factory RankingPoint.fromJson(Map<String, dynamic> json) {
    return RankingPoint(
      month: json['month'] as String? ?? '',
      rank: (json['rank'] as num?)?.toInt() ?? 0,
      score: (json['score'] as num?)?.toInt() ?? 0,
    );
  }

  /// Türkçe ay adı (ör: "Haz 2026").
  String get displayMonth {
    final parts = month.split('-');
    if (parts.length < 2) return month;
    const months = [
      '', 'Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz',
      'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara',
    ];
    final monthIdx = int.tryParse(parts[1]) ?? 0;
    return '${months[monthIdx.clamp(1, 12)]} ${parts[0]}';
  }
}

// ═══════════════════════════════════════════════════
// KİLO TRENDİ
// ═══════════════════════════════════════════════════

/// Ölçüm servisinden gelen kilo trend noktası.
class WeightPoint {
  final DateTime date;
  final double weight;

  const WeightPoint({required this.date, required this.weight});
}

// ═══════════════════════════════════════════════════
// İÇGÖRÜ MODELİ
// ═══════════════════════════════════════════════════

/// İçgörü kategorisi.
enum InsightCategory { activity, body, progress }

/// İçgörü önceliği / tonu.
enum InsightTone { positive, neutral, warning, motivational }

/// Tek bir akıllı içgörü kartı verisi.
class Insight {
  final InsightCategory category;
  final InsightTone tone;
  final String emoji;
  final String title;
  final String message;

  const Insight({
    required this.category,
    required this.tone,
    required this.emoji,
    required this.title,
    required this.message,
  });
}

// ═══════════════════════════════════════════════════
// PERSONAL RECORD (1RM TAKİBİ)
// ═══════════════════════════════════════════════════

/// Bir egzersizin belirli bir tarihteki en iyi set verisi + tahmini 1RM.
class PersonalRecord {
  final String exerciseId;
  final String exerciseName;
  final DateTime date;
  final double weight;
  final int reps;

  const PersonalRecord({
    required this.exerciseId,
    required this.exerciseName,
    required this.date,
    required this.weight,
    required this.reps,
  });

  /// Epley formülü: 1RM = weight × (1 + reps/30)
  /// 1 tekrar = direkt ağırlık (formül uygulanmaz).
  double get estimated1RM =>
      reps <= 1 ? weight : weight * (1 + reps / 30.0);
}
