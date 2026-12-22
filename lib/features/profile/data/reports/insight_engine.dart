// ─────────────────────────────────────────────────────
// Just One+ — Insight Engine (Akıllı İçgörü Motoru)
// Ham rapor verilerini kişiselleştirilmiş, aksiyon
// odaklı içgörü mesajlarına dönüştürür.
// ─────────────────────────────────────────────────────

import '../../../workout/domain/models/muscle_mapper.dart';
import 'reports_models.dart';
import 'training_load_models.dart';

/// Tüm veri kaynaklarından içgörü üretir.
abstract final class InsightEngine {
  /// Ana içgörü üretim fonksiyonu.
  /// Tüm mevcut verileri alır, en anlamlı N içgörüyü döndürür.
  static List<Insight> generate({
    required ActivityReport activity,
    required MuscleDistribution muscles,
    required List<WeightPoint> weightHistory,
    required List<VolumePoint> volumeTrend,
    int currentStreak = 0,
    double? targetWeight,
    double? bodyFatPercent,
    double? whr,
    AcuteChronicRatio? acwr,
    int maxInsights = 4,
  }) {
    final insights = <Insight>[];

    // ── Aktivite içgörüleri ──
    insights.addAll(_activityInsights(activity));

    // ── Kas dengesizliği içgörüleri ──
    insights.addAll(_muscleInsights(muscles));

    // ── Vücut içgörüleri ──
    insights.addAll(_bodyInsights(weightHistory, targetWeight));

    // ── Volüm trendi içgörüleri ──
    insights.addAll(_volumeInsights(volumeTrend));

    // ── Streak içgörüleri ──
    insights.addAll(_streakInsights(currentStreak));

    // ── ACWR İçgörüleri ──
    insights.addAll(_acwrInsights(acwr));

    // ── Vücut Kompozisyonu İçgörüleri ──
    insights.addAll(_bodyCompositionInsights(bodyFatPercent, whr));

    // Öncelik sıralaması: warning > motivational > positive > neutral
    insights.sort((a, b) {
      const order = {
        InsightTone.warning: 0,
        InsightTone.motivational: 1,
        InsightTone.positive: 2,
        InsightTone.neutral: 3,
      };
      return (order[a.tone] ?? 3).compareTo(order[b.tone] ?? 3);
    });

    return insights.take(maxInsights).toList();
  }

  // ═══════════════════════════════════════════════════
  // AKTİVİTE İÇGÖRÜLERİ
  // ═══════════════════════════════════════════════════

  static List<Insight> _activityInsights(ActivityReport activity) {
    final insights = <Insight>[];

    if (activity.totalSessions == 0) {
      insights.add(const Insight(
        category: InsightCategory.activity,
        tone: InsightTone.motivational,
        emoji: '🎯',
        title: 'İlk adımı at!',
        message:
            'Bu dönemde henüz antrenman kaydın yok. Küçük bir başlangıç bile büyük bir fark yaratır!',
      ));
      return insights;
    }

    // Seans değişim trendi
    final change = activity.sessionChangePercent;
    if (change > 20) {
      insights.add(Insight(
        category: InsightCategory.activity,
        tone: InsightTone.positive,
        emoji: '🔥',
        title: 'Muhteşem ilerleme!',
        message:
            '${activity.totalSessions} antrenman tamamladın. '
            'Önceki döneme göre %${change.abs().toStringAsFixed(0)} artış!',
      ));
    } else if (change < -20) {
      insights.add(Insight(
        category: InsightCategory.activity,
        tone: InsightTone.motivational,
        emoji: '📉',
        title: 'Biraz yavaşladın',
        message:
            'Önceki döneme göre antrenman sayın %${change.abs().toStringAsFixed(0)} azaldı. '
            'Yarın için bir plan yap!',
      ));
    }

    // Ortalama süre içgörüsü
    if (activity.avgDurationMinutes > 0) {
      if (activity.avgDurationMinutes >= 60) {
        insights.add(Insight(
          category: InsightCategory.activity,
          tone: InsightTone.positive,
          emoji: '⏱️',
          title: 'Güçlü seanslar!',
          message:
              'Seans başına ortalama ${activity.avgDurationMinutes} dakika çalışıyorsun. '
              'Harika bir yoğunluk!',
        ));
      }
    }

    // RPE uyarısı — çoğunluk "exhausted" ise
    final exhaustedCount = activity.rpeBreakdown
        .where((r) => r.level == 'exhausted')
        .fold(0, (sum, r) => sum + r.count);
    if (exhaustedCount > activity.totalSessions * 0.5 &&
        activity.totalSessions >= 3) {
      insights.add(const Insight(
        category: InsightCategory.activity,
        tone: InsightTone.warning,
        emoji: '⚠️',
        title: 'Aşırı yükleme riski',
        message:
            'Son seanslarının çoğunluğu "Tükendim" seviyesinde. '
            'Aktif dinlenme günü eklemeyi düşün.',
      ));
    }

    return insights;
  }

  // ═══════════════════════════════════════════════════
  // KAS DENGESİZLİĞİ İÇGÖRÜLERİ
  // ═══════════════════════════════════════════════════

  static List<Insight> _muscleInsights(MuscleDistribution distribution) {
    final insights = <Insight>[];
    if (distribution.muscles.isEmpty) return insights;

    // Beklenen temel kas grupları
    const essentialMuscles = [
      'chest', 'back', 'shoulders', 'biceps', 'triceps',
      'quadriceps', 'hamstrings', 'glutes', 'abs',
    ];

    final workedMuscles =
        distribution.muscles.map((m) => m.muscle.toLowerCase()).toSet();

    // İhmal edilen kasları bul
    final neglected = essentialMuscles
        .where((m) => !workedMuscles.contains(m))
        .toList();

    if (neglected.isNotEmpty && neglected.length <= 4) {
      final names = neglected
          .map((m) => MuscleMapper.getTurkishName(m))
          .join(', ');
      insights.add(Insight(
        category: InsightCategory.progress,
        tone: InsightTone.warning,
        emoji: '⚖️',
        title: 'İhmal edilen kas grupları',
        message:
            '$names bu dönemde hiç çalışılmadı. '
            'Dengeli gelişim için bu kas gruplarını planına ekle.',
      ));
    }

    // Aşırı odaklanma uyarısı (tek kas > %40)
    final totalCount = distribution.totalCount;
    if (totalCount > 0) {
      final top = distribution.topMuscles(1);
      if (top.isNotEmpty) {
        final ratio = top.first.count / totalCount;
        if (ratio > 0.4) {
          final name = MuscleMapper.getTurkishName(top.first.muscle);
          insights.add(Insight(
            category: InsightCategory.progress,
            tone: InsightTone.warning,
            emoji: '🔍',
            title: 'Dengesiz odak',
            message:
                '$name kas grubuna çok odaklanıyorsun '
                '(seansların %${(ratio * 100).toStringAsFixed(0)}\'i). '
                'Zıt kas gruplarını dengele.',
          ));
        }
      }
    }

    return insights;
  }

  // ═══════════════════════════════════════════════════
  // VÜCUT İÇGÖRÜLERİ
  // ═══════════════════════════════════════════════════

  static List<Insight> _bodyInsights(
    List<WeightPoint> weightHistory,
    double? targetWeight,
  ) {
    final insights = <Insight>[];
    if (weightHistory.length < 2) return insights;

    final first = weightHistory.first;
    final last = weightHistory.last;
    final diff = last.weight - first.weight;
    final daysBetween = last.date.difference(first.date).inDays;

    if (daysBetween < 7) return insights; // Yeterli veri yok

    // Kilo değişim trendi
    if (diff.abs() >= 0.5) {
      final direction = diff < 0 ? 'verdin' : 'aldın';
      final emoji = diff < 0 ? '📉' : '📈';
      final tone =
          targetWeight != null
              ? ((diff < 0 && last.weight > targetWeight) ||
                      (diff > 0 && last.weight < targetWeight))
                  ? InsightTone.positive
                  : InsightTone.neutral
              : InsightTone.neutral;

      insights.add(Insight(
        category: InsightCategory.body,
        tone: tone,
        emoji: emoji,
        title: 'Kilo trendi',
        message:
            'Son $daysBetween günde ${diff.abs().toStringAsFixed(1)} kg $direction.',
      ));
    }

    // Hedef kiloya yakınlık
    if (targetWeight != null) {
      final remaining = (last.weight - targetWeight).abs();
      if (remaining < 2 && remaining > 0) {
        insights.add(Insight(
          category: InsightCategory.body,
          tone: InsightTone.motivational,
          emoji: '🎯',
          title: 'Hedefe çok yakınsın!',
          message:
              'Hedef kilona sadece ${remaining.toStringAsFixed(1)} kg kaldı. '
              'Son hamleyi yap!',
        ));
      }
    }

    return insights;
  }

  // ═══════════════════════════════════════════════════
  // VOLÜM TRENDİ İÇGÖRÜLERİ
  // ═══════════════════════════════════════════════════

  static List<Insight> _volumeInsights(List<VolumePoint> volumeTrend) {
    final insights = <Insight>[];
    if (volumeTrend.length < 4) return insights;

    // İlk yarı vs ikinci yarı ortalama karşılaştırması
    final mid = volumeTrend.length ~/ 2;
    final firstHalf = volumeTrend.sublist(0, mid);
    final secondHalf = volumeTrend.sublist(mid);

    final firstAvg =
        firstHalf.fold(0.0, (s, v) => s + v.volume) / firstHalf.length;
    final secondAvg =
        secondHalf.fold(0.0, (s, v) => s + v.volume) / secondHalf.length;

    if (firstAvg > 0) {
      final change = ((secondAvg - firstAvg) / firstAvg * 100);
      if (change > 10) {
        insights.add(Insight(
          category: InsightCategory.progress,
          tone: InsightTone.positive,
          emoji: '📊',
          title: 'Volüm artışı!',
          message:
              'Kaldırdığın toplam ağırlık %${change.toStringAsFixed(0)} arttı. '
              'Progressive overload çalışıyor!',
        ));
      }
    }

    return insights;
  }

  // ═══════════════════════════════════════════════════
  // STREAK İÇGÖRÜLERİ
  // ═══════════════════════════════════════════════════

  static List<Insight> _streakInsights(int currentStreak) {
    final insights = <Insight>[];

    if (currentStreak >= 7) {
      insights.add(Insight(
        category: InsightCategory.activity,
        tone: InsightTone.positive,
        emoji: '🔥',
        title: '$currentStreak günlük seri!',
        message: 'Muhteşem bir tutarlılık! Serini korumaya devam et.',
      ));
    } else if (currentStreak >= 3) {
      insights.add(Insight(
        category: InsightCategory.activity,
        tone: InsightTone.motivational,
        emoji: '💪',
        title: '$currentStreak günlük seri',
        message: 'İyi gidiyorsun! 7 gün hedefine ${7 - currentStreak} gün kaldı.',
      ));
    }

    return insights;
  }

  static List<Insight> _acwrInsights(AcuteChronicRatio? acwr) {
    if (acwr == null) return [];
    return switch (acwr.zone) {
      AcwrZone.danger => [
        Insight(
          category: InsightCategory.activity,
          tone: InsightTone.warning,
          emoji: '🚨',
          title: 'Aşırı yüklenme riski!',
          message:
              'ACWR: ${acwr.ratio.toStringAsFixed(2)} — Son haftaki iş yükün kronik ortalamanın çok üstünde. Sakatlık riski arttı, deload önerilir.',
        ),
      ],
      AcwrZone.caution => [
        Insight(
          category: InsightCategory.activity,
          tone: InsightTone.warning,
          emoji: '⚠️',
          title: 'İş yükü hızla artıyor',
          message:
              'ACWR: ${acwr.ratio.toStringAsFixed(2)} — Dikkat bölgesine girdin. Yükü kademeli artırmaya devam et.',
        ),
      ],
      AcwrZone.sweetSpot => [
        Insight(
          category: InsightCategory.activity,
          tone: InsightTone.positive,
          emoji: '🎯',
          title: 'Optimal antrenman yükü',
          message:
              'ACWR: ${acwr.ratio.toStringAsFixed(2)} — Sweet spot bölgesindesin, güvenli gelişim devam ediyor!',
        ),
      ],
      AcwrZone.undertraining => [
        Insight(
          category: InsightCategory.activity,
          tone: InsightTone.neutral,
          emoji: '📉',
          title: 'Antrenman yükü düşük',
          message:
              'ACWR: ${acwr.ratio.toStringAsFixed(2)} — Detraining riski var. Seans sıklığını veya yoğunluğunu artırmayı düşün.',
        ),
      ],
    };
  }

  static List<Insight> _bodyCompositionInsights(
      double? bodyFat, double? whr) {
    final results = <Insight>[];

    if (bodyFat != null) {
      if (bodyFat < 10) {
        results.add(Insight(
          category: InsightCategory.body,
          tone: InsightTone.warning,
          emoji: '⚠️',
          title: 'Çok düşük yağ oranı',
          message:
              'Tahmini yağ oranın %${bodyFat.toStringAsFixed(1)} — bu seviye uzun vadede sağlık riski taşıyabilir.',
        ));
      } else if (bodyFat > 30) {
        results.add(Insight(
          category: InsightCategory.body,
          tone: InsightTone.neutral,
          emoji: '📊',
          title: 'Yağ oranı takibi',
          message:
              'Tahmini yağ oranın %${bodyFat.toStringAsFixed(1)} — düzenli antrenman ve beslenme ile iyileşme göreceksin.',
        ));
      }
    }

    if (whr != null && whr > 0.95) {
      results.add(Insight(
        category: InsightCategory.body,
        tone: InsightTone.warning,
        emoji: '📏',
        title: 'Bel/Kalça oranı yüksek',
        message:
            'WHR: ${whr.toStringAsFixed(2)} — Kardiyovasküler sağlık için bu oranı düşürmeye çalış.',
      ));
    }

    return results;
  }
}
