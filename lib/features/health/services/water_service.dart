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
      // TODO: Supabase entegrasyonunda burası:
      // final now = DateTime.now();
      // final weekAgo = now.subtract(const Duration(days: 6));
      // final response = await supabase
      //     .from('daily_water_stats')
      //     .select()
      //     .eq('user_id', userId)
      //     .gte('date', weekAgo.toIso8601String())
      //     .order('date', ascending: true);
      await Future.delayed(const Duration(milliseconds: 500));

      // Mock: Son 7 günün verileri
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
}

// ═══════════════════════════════════════════════════
// RIVERPOD PROVIDER
// ═══════════════════════════════════════════════════

/// Servis provider — tek instance.
final waterServiceProvider = Provider<WaterService>((ref) {
  return WaterService();
});
