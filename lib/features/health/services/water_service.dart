// ─────────────────────────────────────────────────────
// Just One+ — Water Service
// Supabase entegrasyonu: water_consumption_logs tablosu
// ve get_water_report RPC üzerinden su tüketim yönetimi.
// ─────────────────────────────────────────────────────

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/network/supabase_client_provider.dart';
import '../../league/data/repositories/league_repository.dart';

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

  /// Supabase JSON → WaterEntry
  factory WaterEntry.fromJson(Map<String, dynamic> json) {
    return WaterEntry(
      id: json['id'] as String,
      amount: (json['amount_ml'] as num).toInt(),
      time: DateTime.parse(json['consumed_at'] as String).toLocal(),
      label: json['label'] as String? ?? 'Bardak',
    );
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
// DAILY WATER STAT MODEL (Haftalık/Yıllık Rapor)
// ═══════════════════════════════════════════════════

/// Tek bir günün su tüketim istatistiğini temsil eder.
class DailyWaterStat {
  final String dayLabel; // Pzt, Sal, Çar... veya Oca, Şub...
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
// WATER SERVICE — Supabase Entegrasyonu
// ═══════════════════════════════════════════════════

class WaterService {
  final SupabaseClient _client;
  final LeagueRepository _leagueRepo;

  WaterService(this._client, this._leagueRepo);

  // GÜVENLİK: Null-safe auth getter — oturum yoksa null döner, crash olmaz.
  String? get _userIdOrNull => _client.auth.currentUser?.id;

  /// Türkçe gün kısaltmaları (ISO day-of-week: 1=Pzt … 7=Paz)
  static const _dowLabels = {
    1: 'Pzt', 2: 'Sal', 3: 'Çar', 4: 'Per',
    5: 'Cum', 6: 'Cmt', 7: 'Paz',
  };

  /// Türkçe ay kısaltmaları (1=Oca … 12=Ara)
  static const _monthLabels = {
    1: 'Oca', 2: 'Şub', 3: 'Mar', 4: 'Nis',
    5: 'May', 6: 'Haz', 7: 'Tem', 8: 'Ağu',
    9: 'Eyl', 10: 'Eki', 11: 'Kas', 12: 'Ara',
  };

  // ─────────────────────────────────────────────
  // GÜNLÜK VERİ — Su Tüketim Ekranı
  // ─────────────────────────────────────────────

  /// Bugüne ait su tüketim verilerini getirir.
  Future<WaterData> getWaterData() async {
    try {
      // ── Auth guard ──
      final userId = _userIdOrNull;
      if (userId == null) {
        return const WaterData(dailyTarget: 3000, totalConsumed: 0, entries: []);
      }

      final now = DateTime.now();
      final todayStart = DateTime(now.year, now.month, now.day);
      final tomorrowStart = todayStart.add(const Duration(days: 1));

      // Paralel: loglar + hedef
      final logsFuture = _client
          .from('water_consumption_logs')
          .select()
          .eq('user_id', userId)
          .gte('consumed_at', todayStart.toUtc().toIso8601String())
          .lt('consumed_at', tomorrowStart.toUtc().toIso8601String())
          .order('consumed_at', ascending: false);

      final targetFuture = _client
          .from('user_stats')
          .select('water_target_ml')
          .eq('user_id', userId)
          .maybeSingle();

      final results = await Future.wait([logsFuture, targetFuture]);

      final logsRaw = results[0] as List;
      final targetRow = results[1] as Map<String, dynamic>?;

      final target =
          (targetRow?['water_target_ml'] as num?)?.toInt() ?? 3000;

      final entries = logsRaw
          .map((r) => WaterEntry.fromJson(r as Map<String, dynamic>))
          .toList();

      final total = entries.fold<int>(0, (sum, e) => sum + e.amount);

      return WaterData(
        dailyTarget: target,
        totalConsumed: total,
        entries: entries,
      );
    } catch (e) {
      debugPrint('❌ getWaterData error: $e');
      return const WaterData(
        dailyTarget: 3000,
        totalConsumed: 0,
        entries: [],
      );
    }
  }

  // ─────────────────────────────────────────────
  // SU EKLEME
  // ─────────────────────────────────────────────

  /// Yeni su girişi ekler.
  /// Trigger otomatik olarak daily_user_metrics'i günceller.
  Future<bool> addWater(int amount, {String label = 'Bardak'}) async {
    try {
      final userId = _userIdOrNull;
      if (userId == null) return false;

      await _client.from('water_consumption_logs').insert({
        'user_id': userId,
        'amount_ml': amount,
        'label': label,
        'consumed_at': DateTime.now().toUtc().toIso8601String(),
      });
      return true;
    } catch (e) {
      debugPrint('❌ addWater error: $e');
      return false;
    }
  }

  // ─────────────────────────────────────────────
  // SU SİLME
  // ─────────────────────────────────────────────

  /// Geçmişteki bir su girişini siler.
  /// Efor puanını storno ettikten sonra fiziksel silme yapar.
  Future<bool> deleteWater(String id) async {
    try {
      // ── GÜVENLİK: Defence-in-depth — user_id filtresi ──
      final userId = _userIdOrNull;
      if (userId == null) return false;

      // ── Efor puanını storno et (silme öncesi) ──
      try {
        await _leagueRepo.rollbackEffortLog(
          sourceId: id,
          sourceType: 'water',
        );
      } on RollbackException catch (e) {
        // Zaten storno edilmiş veya hiç efor kaydı oluşmamış — devam et
        if (e.code != 'ALREADY_ROLLED_BACK' && e.code != 'LOG_NOT_FOUND') rethrow;
        debugPrint('⚠️ Water rollback skipped: ${e.code}');
      }

      await _client
          .from('water_consumption_logs')
          .delete()
          .eq('id', id)
          .eq('user_id', userId);           // ✅ IDOR koruması
      return true;
    } catch (e) {
      debugPrint('❌ deleteWater error: $e');
      return false;
    }
  }

  // ─────────────────────────────────────────────
  // HEDEF GÜNCELLEME
  // ─────────────────────────────────────────────

  /// Günlük su hedefini günceller.
  /// Seçenek (A): Sadece bugünden itibaren geçerli.
  Future<bool> updateWaterTarget(int newTarget) async {
    try {
      final userId = _userIdOrNull;
      if (userId == null) return false;

      // 1. user_stats'ı güncelle (merkezi hedef)
      await _client
          .from('user_stats')
          .update({'water_target_ml': newTarget})
          .eq('user_id', userId);

      // 2. Bugünün daily_user_metrics.water_goal'unu güncelle
      final now = DateTime.now();
      final todayStr =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

      final goalInLiters = newTarget / 1000.0;

      await _client
          .from('daily_user_metrics')
          .update({'water_goal': goalInLiters})
          .eq('user_id', userId)
          .eq('metric_date', todayStr);

      return true;
    } catch (e) {
      debugPrint('❌ updateWaterTarget error: $e');
      return false;
    }
  }

  // ─────────────────────────────────────────────
  // RAPOR VERİSİ — get_water_report RPC
  // ─────────────────────────────────────────────

  /// Tam sayfa rapor dashboard'u için kapsamlı veri döner.
  Future<WaterReportData> getWaterReportStats() async {
    try {
      final userId = _userIdOrNull;
      if (userId == null) return _emptyReport();

      final response = await _client.rpc(
        'get_water_report',
        params: {'p_user_id': userId},
      );

      if (response == null) return _emptyReport();

      final json = response as Map<String, dynamic>;

      // ── Haftalık parse (dow → Türkçe gün adı) ──
      final weeklyRaw = (json['weekly'] as List?) ?? [];
      final weeklyStats = weeklyRaw.map((r) {
        final row = r as Map<String, dynamic>;
        final dow = (row['dow'] as num?)?.toInt() ?? 1;
        return DailyWaterStat(
          dayLabel: _dowLabels[dow] ?? '?',
          consumed: (row['consumed'] as num?)?.toInt() ?? 0,
          target: (row['target'] as num?)?.toInt() ?? 3000,
        );
      }).toList();

      // ── Aylık parse (date → MonthlyDayData) ──
      final monthlyRaw = (json['monthly'] as List?) ?? [];
      final monthlyDaily = monthlyRaw.map((r) {
        final row = r as Map<String, dynamic>;
        return MonthlyDayData(
          date: DateTime.parse(row['date'] as String),
          consumed: (row['consumed'] as num?)?.toInt() ?? 0,
          target: (row['target'] as num?)?.toInt() ?? 3000,
        );
      }).toList();

      // ── Yıllık parse (month → Türkçe ay adı) ──
      final yearlyRaw = (json['yearly'] as List?) ?? [];
      final yearlyStats = yearlyRaw.map((r) {
        final row = r as Map<String, dynamic>;
        final month = (row['month'] as num?)?.toInt() ?? 1;
        return DailyWaterStat(
          dayLabel: _monthLabels[month] ?? '?',
          consumed: (row['consumed'] as num?)?.toInt() ?? 0,
          target: (row['target'] as num?)?.toInt() ?? 3000,
        );
      }).toList();

      return WaterReportData(
        weeklyStats: weeklyStats,
        monthlyDaily: monthlyDaily,
        yearlyStats: yearlyStats,
        streakDays: (json['streak_days'] as num?)?.toInt() ?? 0,
        averageMl: (json['average_ml'] as num?)?.toInt() ?? 0,
        totalLitres: (json['total_litres'] as num?)?.toDouble() ?? 0.0,
        recordMl: (json['record_ml'] as num?)?.toInt() ?? 0,
      );
    } catch (e) {
      debugPrint('❌ getWaterReportStats error: $e');
      return _emptyReport();
    }
  }

  /// Son 7 günün su tüketim istatistiklerini getirir.
  Future<List<DailyWaterStat>> getWeeklyWaterStats() async {
    try {
      final report = await getWaterReportStats();
      return report.weeklyStats;
    } catch (_) {
      return [];
    }
  }

  /// Hata/boş durumu için fallback.
  WaterReportData _emptyReport() {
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

// ═══════════════════════════════════════════════════
// RIVERPOD PROVIDER
// ═══════════════════════════════════════════════════

/// Servis provider — SupabaseClient + LeagueRepository inject edilir.
final waterServiceProvider = Provider<WaterService>((ref) {
  final client = ref.read(supabaseClientProvider);
  final leagueRepo = ref.read(leagueRepositoryProvider);
  return WaterService(client, leagueRepo);
});
