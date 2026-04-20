// ─────────────────────────────────────────────────────
// Just One+ — Water Service
// DB-Ready: Şimdilik mock, ileride Supabase entegrasyonu.
// Faz 9.20: Su Tüketimi ve Dinamik Hedef Modülü
// ─────────────────────────────────────────────────────

import 'package:flutter_riverpod/flutter_riverpod.dart';

// ═══════════════════════════════════════════════════
// WATER ENTRY MODEL
// ═══════════════════════════════════════════════════

/// Tek bir su tüketim kaydını temsil eder.
class WaterEntry {
  final String id;
  final int amount; // ml
  final DateTime time;
  final String label; // Bardak, Şişe, Matara

  const WaterEntry({
    required this.id,
    required this.amount,
    required this.time,
    required this.label,
  });

  /// Formatlı saat (HH:mm)
  String get formattedTime {
    return '${time.hour.toString().padLeft(2, '0')}:'
        '${time.minute.toString().padLeft(2, '0')}';
  }
}

// ═══════════════════════════════════════════════════
// WATER DATA MODEL
// ═══════════════════════════════════════════════════

/// Günlük su tüketim verilerini temsil eder.
class WaterData {
  final int dailyTarget; // ml
  final int totalConsumed; // ml
  final List<WaterEntry> entries;

  const WaterData({
    required this.dailyTarget,
    required this.totalConsumed,
    required this.entries,
  });

  /// İlerleme yüzdesi (0.0 - 1.0)
  double get progress =>
      dailyTarget > 0 ? (totalConsumed / dailyTarget).clamp(0.0, 1.0) : 0.0;

  /// Kalan ml
  int get remaining => (dailyTarget - totalConsumed).clamp(0, dailyTarget);
}

// ═══════════════════════════════════════════════════
// WATER SERVICE
// ═══════════════════════════════════════════════════

/// Su tüketim verilerini yönetecek servis katmanı.
/// İleride Supabase SDK çağrılarına dönüştürülecek.
// ═══════════════════════════════════════════════════
// DAILY WATER STAT MODEL (Haftalık Rapor)
// ═══════════════════════════════════════════════════

/// Tek bir günün su tüketim istatistiğini temsil eder.
class DailyWaterStat {
  final String dayLabel; // Pzt, Sal, Çar...
  final int consumed; // ml
  final int target; // ml

  const DailyWaterStat({
    required this.dayLabel,
    required this.consumed,
    required this.target,
  });

  /// Hedefe ulaşıldı mı?
  bool get targetReached => consumed >= target;
}

class WaterService {
  // ── Mock Veri ──
  int _dailyTarget = 3000; // Varsayılan günlük hedef (ml)
  final List<WaterEntry> _entries = [
    WaterEntry(
      id: 'w1',
      amount: 250,
      time: DateTime(2026, 4, 18, 7, 30),
      label: 'Bardak',
    ),
    WaterEntry(
      id: 'w2',
      amount: 500,
      time: DateTime(2026, 4, 18, 9, 15),
      label: 'Şişe',
    ),
    WaterEntry(
      id: 'w3',
      amount: 250,
      time: DateTime(2026, 4, 18, 11, 0),
      label: 'Bardak',
    ),
    WaterEntry(
      id: 'w4',
      amount: 250,
      time: DateTime(2026, 4, 18, 13, 45),
      label: 'Bardak',
    ),
  ];

  /// Günlük su tüketim verilerini getirir.
  ///
  /// [dailyTarget]: Günlük hedef (ml)
  /// [totalConsumed]: Toplam içilen miktar (ml)
  /// [entries]: Geçmiş giriş listesi
  Future<WaterData> getWaterData() async {
    try {
      // TODO: Supabase entegrasyonunda burası:
      // final response = await supabase
      //     .from('water_entries')
      //     .select()
      //     .eq('user_id', userId)
      //     .gte('created_at', todayStart)
      //     .order('created_at', ascending: false);
      await Future.delayed(const Duration(milliseconds: 400));

      final total = _entries.fold<int>(0, (sum, e) => sum + e.amount);

      return WaterData(
        dailyTarget: _dailyTarget,
        totalConsumed: total,
        entries: List.from(_entries),
      );
    } catch (_) {
      return const WaterData(
        dailyTarget: 3000,
        totalConsumed: 0,
        entries: [],
      );
    }
  }

  /// Yeni su girişi ekler.
  ///
  /// [amount]: İçilen miktar (ml)
  /// [label]: Kaynak etiketi (Bardak, Şişe, Matara)
  Future<bool> addWater(int amount, {String label = 'Bardak'}) async {
    try {
      // TODO: Supabase entegrasyonunda burası:
      // await supabase.from('water_entries').insert({
      //   'user_id': userId,
      //   'amount': amount,
      //   'label': label,
      //   'created_at': DateTime.now().toIso8601String(),
      // });
      await Future.delayed(const Duration(milliseconds: 300));

      _entries.insert(
        0,
        WaterEntry(
          id: 'w${DateTime.now().millisecondsSinceEpoch}',
          amount: amount,
          time: DateTime.now(),
          label: label,
        ),
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Geçmişteki bir su girişini siler.
  ///
  /// [id]: Silinecek girişin ID'si.
  Future<bool> deleteWater(String id) async {
    try {
      // TODO: Supabase entegrasyonunda burası:
      // await supabase
      //     .from('water_entries')
      //     .delete()
      //     .eq('id', id);
      await Future.delayed(const Duration(milliseconds: 300));

      _entries.removeWhere((e) => e.id == id);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Günlük su hedefini günceller.
  ///
  /// [newTarget]: Yeni hedef (ml)
  Future<bool> updateWaterTarget(int newTarget) async {
    try {
      // TODO: Supabase entegrasyonunda burası:
      // await supabase
      //     .from('user_settings')
      //     .update({'water_target': newTarget})
      //     .eq('user_id', userId);
      await Future.delayed(const Duration(milliseconds: 300));

      _dailyTarget = newTarget;
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Son 7 günün su tüketim istatistiklerini getirir.
  ///
  /// Her gün için tüketilen miktar ve hedef bilgisini döner.
  /// İleride Supabase'den çekilecek.
  Future<List<DailyWaterStat>> getWeeklyWaterStats() async {
    try {
      await Future.delayed(const Duration(milliseconds: 500));
      return const [
        DailyWaterStat(dayLabel: 'Pzt', consumed: 3200, target: 3000),
        DailyWaterStat(dayLabel: 'Sal', consumed: 1500, target: 3000),
        DailyWaterStat(dayLabel: 'Çar', consumed: 2800, target: 3000),
        DailyWaterStat(dayLabel: 'Per', consumed: 3000, target: 3000),
        DailyWaterStat(dayLabel: 'Cum', consumed: 2100, target: 3000),
        DailyWaterStat(dayLabel: 'Cmt', consumed: 3500, target: 3000),
        DailyWaterStat(dayLabel: 'Paz', consumed: 1250, target: 3000),
      ];
    } catch (_) {
      return [];
    }
  }

  /// Tam sayfa rapor dashboard'u için kapsamlı veri döner.
  ///
  /// Haftalık, aylık ve yıllık grafik verileri + özet metrikler.
  Future<WaterReportData> getWaterReportStats() async {
    try {
      await Future.delayed(const Duration(milliseconds: 600));

      // ── Haftalık (7 gün) ──
      const weeklyStats = [
        DailyWaterStat(dayLabel: 'Pzt', consumed: 3200, target: 3000),
        DailyWaterStat(dayLabel: 'Sal', consumed: 1500, target: 3000),
        DailyWaterStat(dayLabel: 'Çar', consumed: 2800, target: 3000),
        DailyWaterStat(dayLabel: 'Per', consumed: 3000, target: 3000),
        DailyWaterStat(dayLabel: 'Cum', consumed: 2100, target: 3000),
        DailyWaterStat(dayLabel: 'Cmt', consumed: 3500, target: 3000),
        DailyWaterStat(dayLabel: 'Paz', consumed: 1250, target: 3000),
      ];

      // ── Aylık (30 gün trend + takvim) ──
      final now = DateTime(2026, 4, 19);
      final monthlyDaily = List.generate(30, (i) {
        final date = now.subtract(Duration(days: 29 - i));
        final consumed = [
          2800, 3100, 2200, 3000, 2500, 1800, 3200,
          2900, 2100, 3500, 2700, 1500, 3000, 2400,
          3100, 2000, 2600, 3300, 2800, 1900, 3000,
          2500, 3200, 2100, 2800, 3500, 2400, 3000,
          2700, 1250,
        ][i];
        return MonthlyDayData(
          date: date,
          consumed: consumed,
          target: 3000,
        );
      });

      // ── Yıllık (12 ay ortalamaları) ──
      const yearlyStats = [
        DailyWaterStat(dayLabel: 'Oca', consumed: 2200, target: 3000),
        DailyWaterStat(dayLabel: 'Şub', consumed: 2400, target: 3000),
        DailyWaterStat(dayLabel: 'Mar', consumed: 2600, target: 3000),
        DailyWaterStat(dayLabel: 'Nis', consumed: 2450, target: 3000),
        DailyWaterStat(dayLabel: 'May', consumed: 2800, target: 3000),
        DailyWaterStat(dayLabel: 'Haz', consumed: 3100, target: 3000),
        DailyWaterStat(dayLabel: 'Tem', consumed: 3400, target: 3000),
        DailyWaterStat(dayLabel: 'Ağu', consumed: 3200, target: 3000),
        DailyWaterStat(dayLabel: 'Eyl', consumed: 2900, target: 3000),
        DailyWaterStat(dayLabel: 'Eki', consumed: 2700, target: 3000),
        DailyWaterStat(dayLabel: 'Kas', consumed: 2500, target: 3000),
        DailyWaterStat(dayLabel: 'Ara', consumed: 2300, target: 3000),
      ];

      return WaterReportData(
        weeklyStats: weeklyStats,
        monthlyDaily: monthlyDaily,
        yearlyStats: yearlyStats,
        streakDays: 5,
        averageMl: 2450,
        totalLitres: 72.5,
        recordMl: 3500,
      );
    } catch (_) {
      return const WaterReportData(
        weeklyStats: [],
        monthlyDaily: [],
        yearlyStats: [],
        streakDays: 0,
        averageMl: 0,
        totalLitres: 0,
        recordMl: 0,
      );
    }
  }
}

// ═══════════════════════════════════════════════════
// MONTHLY DAY DATA MODEL
// ═══════════════════════════════════════════════════

/// Aylık takvim + trend grafiği için tek gün verisi.
class MonthlyDayData {
  final DateTime date;
  final int consumed;
  final int target;

  const MonthlyDayData({
    required this.date,
    required this.consumed,
    required this.target,
  });

  bool get targetReached => consumed >= target;
}

// ═══════════════════════════════════════════════════
// WATER REPORT DATA MODEL
// ═══════════════════════════════════════════════════

/// Tam sayfa rapor dashboard'u için kapsamlı veri modeli.
class WaterReportData {
  final List<DailyWaterStat> weeklyStats;
  final List<MonthlyDayData> monthlyDaily;
  final List<DailyWaterStat> yearlyStats;
  final int streakDays;
  final int averageMl;
  final double totalLitres;
  final int recordMl;

  const WaterReportData({
    required this.weeklyStats,
    required this.monthlyDaily,
    required this.yearlyStats,
    required this.streakDays,
    required this.averageMl,
    required this.totalLitres,
    required this.recordMl,
  });
}

// ═══════════════════════════════════════════════════
// RIVERPOD PROVIDER
// ═══════════════════════════════════════════════════

/// Servis provider — tek instance.
final waterServiceProvider = Provider<WaterService>((ref) {
  return WaterService();
});
