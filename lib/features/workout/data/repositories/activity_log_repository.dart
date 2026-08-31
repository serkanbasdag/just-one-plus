// ─────────────────────────────────────────────────────
// Just One+ — Activity Log Repository
// activity_logs_view üzerinden birleşik sorgu katmanı.
// Sayfalama, arama, tarih filtresi, istatistik.
// Silme: activity_type'a göre doğru tablodan.
// ─────────────────────────────────────────────────────

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/activity_log_model.dart';
import '../../../league/data/repositories/league_repository.dart';

class ActivityLogRepository {
  final SupabaseClient _client;
  final LeagueRepository _leagueRepo;
  static const _view = 'activity_logs_view';
  static const int pageSize = 20;

  const ActivityLogRepository(this._client, this._leagueRepo);

  /// Sayfalanmış aktivite logları.
  ///
  /// [searchQuery] → display_name ILIKE filtresi
  /// [dateFrom], [dateTo] → completed_at aralık filtresi
  /// [activityType] → 'timer' | 'workout' | null (tümü)
  /// [offset] → pagination offset
  Future<List<ActivityLogEntry>> fetchLogs({
    String? searchQuery,
    DateTime? dateFrom,
    DateTime? dateTo,
    String? activityType,
    int offset = 0,
  }) async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) return [];

      var query = _client
          .from(_view)
          .select()
          .eq('user_id', user.id);

      // Metin filtresi
      if (searchQuery != null && searchQuery.trim().isNotEmpty) {
        query = query.ilike('display_name', '%${searchQuery.trim()}%');
      }

      // Tarih filtresi
      if (dateFrom != null) {
        final dayStart = DateTime(dateFrom.year, dateFrom.month, dateFrom.day);
        query = query.gte('completed_at', dayStart.toIso8601String());
      }
      if (dateTo != null) {
        final dayEnd =
            DateTime(dateTo.year, dateTo.month, dateTo.day, 23, 59, 59);
        query = query.lte('completed_at', dayEnd.toIso8601String());
      }

      // Tip filtresi
      if (activityType != null && activityType.isNotEmpty) {
        query = query.eq('activity_type', activityType);
      }

      // Sıralama + sayfalama
      final data = await query
          .order('completed_at', ascending: false)
          .range(offset, offset + pageSize - 1);

      return (data as List)
          .map((e) => ActivityLogEntry.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('❌ Activity log fetch error: $e');
      return [];
    }
  }

  /// Özet istatistikler — stats bar widget için.
  Future<ActivityLogStats> fetchStats() async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) return const ActivityLogStats();

      final data = await _client
          .from(_view)
          .select('total_duration_seconds, estimated_calories')
          .eq('user_id', user.id);

      final rows = data as List;
      if (rows.isEmpty) return const ActivityLogStats();

      int totalSeconds = 0;
      int totalCalories = 0;

      for (final row in rows) {
        final map = row as Map<String, dynamic>;
        totalSeconds += (map['total_duration_seconds'] as int? ?? 0);
        totalCalories += (map['estimated_calories'] as int? ?? 0);
      }

      return ActivityLogStats(
        totalSessions: rows.length,
        totalDurationSeconds: totalSeconds,
        totalCalories: totalCalories,
      );
    } catch (e) {
      debugPrint('❌ Activity log stats error: $e');
      return const ActivityLogStats();
    }
  }

  /// Kayıt silme — activity_type'a göre doğru tablodan siler.
  /// GÜVENLİK: Defence-in-depth — user_id filtresi.
  /// Silme sonrası daily_user_metrics'i yeniden hesaplatır
  /// (Ana Sayfa grafiğinin güncel kalması için).
  Future<bool> deleteEntry(ActivityLogEntry entry) async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) return false;

      // Silme öncesi metric_date'i belirle (RPC için gerekli)
      final metricDate = DateTime(
        entry.completedAt.year,
        entry.completedAt.month,
        entry.completedAt.day,
      );
      final metricDateStr =
          '${metricDate.year}-${metricDate.month.toString().padLeft(2, '0')}-${metricDate.day.toString().padLeft(2, '0')}';

      // ── Efor puanını storno et (silme öncesi) ──
      final sourceType = entry.isTimer ? 'timer' : 'workout';
      try {
        await _leagueRepo.rollbackEffortLog(
          sourceId: entry.id,
          sourceType: sourceType,
        );
      } on RollbackException catch (e) {
        if (e.code != 'ALREADY_ROLLED_BACK' && e.code != 'LOG_NOT_FOUND') rethrow;
        debugPrint('⚠️ Activity rollback skipped: ${e.code}');
      }

      final table =
          entry.isTimer ? 'timer_sessions' : 'workout_sessions';
      await _client
          .from(table)
          .delete()
          .eq('id', entry.id)
          .eq('user_id', userId);           // ✅ IDOR koruması
      debugPrint('✅ Activity log entry deleted: ${entry.displayName}');

      // ── daily_user_metrics yeniden hesapla ──
      // DB trigger'ı DELETE'te ateşlenmiyorsa bile bu RPC çağrısı
      // metrikleri doğru şekilde sıfırlar/günceller.
      try {
        await _client.rpc('update_user_daily_metrics', params: {
          'p_user_id': userId,
          'p_date': metricDateStr,
        });
        debugPrint('✅ daily_user_metrics recalculated for $metricDateStr');
      } catch (rpcErr) {
        debugPrint('⚠️ daily_user_metrics RPC hatası (silme başarılı): $rpcErr');
      }

      return true;
    } catch (e) {
      debugPrint('❌ Activity log delete error: $e');
      return false;
    }
  }
}

/// Repository provider.
final activityLogRepositoryProvider = Provider<ActivityLogRepository>((ref) {
  final leagueRepo = ref.read(leagueRepositoryProvider);
  return ActivityLogRepository(Supabase.instance.client, leagueRepo);
});
