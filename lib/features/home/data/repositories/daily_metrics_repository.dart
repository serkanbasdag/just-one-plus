// ─────────────────────────────────────────────────────
// Just One+ — Daily Metrics Repository
// Supabase'den haftalık batch veri çekme katmanı.
// RLS ile güvenli — sadece auth.uid() verileri döner.
// ─────────────────────────────────────────────────────

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/daily_metrics_model.dart';

/// Daily metrics repository provider.
final dailyMetricsRepositoryProvider = Provider<DailyMetricsRepository>((ref) {
  return DailyMetricsRepository(Supabase.instance.client);
});

/// Günlük kullanıcı metriklerini yöneten repository.
class DailyMetricsRepository {
  final SupabaseClient _client;

  DailyMetricsRepository(this._client);

  /// Belirtilen haftanın (Pazartesi → Pazar) metriklerini batch olarak çeker.
  ///
  /// [weekStart] haftanın Pazartesi günü olmalıdır.
  /// Dönen liste 0–7 eleman içerebilir (veri olmayan günler dahil değil).
  Future<List<DailyUserMetrics>> fetchWeeklyMetrics(DateTime weekStart) async {
    final start = _formatDate(weekStart);
    final end = _formatDate(weekStart.add(const Duration(days: 6)));

    debugPrint('📅 [weeklyMetrics] fetchWeeklyMetrics çağrıldı → start: $start, end: $end');

    try {
      final response = await _client
          .from('daily_user_metrics')
          .select()
          .gte('metric_date', start)
          .lte('metric_date', end)
          .order('metric_date', ascending: true);

      final metrics = (response as List)
          .map((json) => DailyUserMetrics.fromJson(json as Map<String, dynamic>))
          .toList();

      debugPrint('📅 [weeklyMetrics] ${metrics.length} gün verisi yüklendi ($start → $end)');
      return metrics;
    } catch (e) {
      debugPrint('❌ [weeklyMetrics] fetchWeeklyMetrics hatası: $e');
      return [];
    }
  }

  /// Belirli bir güne ait metriği çeker.
  /// Veri yoksa `null` döner.
  Future<DailyUserMetrics?> fetchDayMetrics(DateTime date) async {
    final dateStr = _formatDate(date);

    try {
      final response = await _client
          .from('daily_user_metrics')
          .select()
          .eq('metric_date', dateStr)
          .maybeSingle();

      if (response == null) {
        debugPrint('📅 [dayMetrics] $dateStr için veri yok');
        return null;
      }
      debugPrint('📅 [dayMetrics] $dateStr verisi yüklendi');
      return DailyUserMetrics.fromJson(response);
    } catch (e) {
      debugPrint('❌ [dayMetrics] fetchDayMetrics hatası: $e');
      return null;
    }
  }

  /// Tarih formatlama yardımcısı: yyyy-MM-dd
  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }
}
