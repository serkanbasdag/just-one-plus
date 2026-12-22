// ─────────────────────────────────────────────────────
// Just One+ — Daily Metrics Providers
// Riverpod state yönetimi — seçili gün, haftalık veri,
// ve seçili güne ait metrik provider'ları.
// ─────────────────────────────────────────────────────

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../home/data/models/daily_metrics_model.dart';
import '../../../home/data/repositories/daily_metrics_repository.dart';

/// Şu an seçili olan gün.
/// Varsayılan: bugün. Takvimden gün seçildiğinde güncellenir.
final selectedDateProvider = StateProvider<DateTime>((ref) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
});

/// Seçili güne ait haftanın Pazartesi günü.
DateTime _weekMondayOf(DateTime date) {
  return DateTime(date.year, date.month, date.day)
      .subtract(Duration(days: date.weekday - 1));
}

/// Seçili haftanın tüm metriklerini Supabase'den batch olarak çeker.
/// selectedDateProvider değiştiğinde otomatik yeniden tetiklenir.
final weeklyMetricsProvider =
    FutureProvider<List<DailyUserMetrics>>((ref) async {
  final selectedDate = ref.watch(selectedDateProvider);
  final monday = _weekMondayOf(selectedDate);
  final repo = ref.read(dailyMetricsRepositoryProvider);
  return repo.fetchWeeklyMetrics(monday);
});

/// Seçili güne ait metrik.
/// Haftalık listeden filtreler — ekstra API çağrısı yapmaz.
/// Veri yoksa `DailyUserMetrics.empty()` döner.
final selectedDayMetricsProvider = Provider<DailyUserMetrics>((ref) {
  final selectedDate = ref.watch(selectedDateProvider);
  final weeklyAsync = ref.watch(weeklyMetricsProvider);

  return weeklyAsync.when(
    data: (metrics) {
      final match = metrics.where((m) =>
          m.metricDate.year == selectedDate.year &&
          m.metricDate.month == selectedDate.month &&
          m.metricDate.day == selectedDate.day);
      return match.isNotEmpty
          ? match.first
          : DailyUserMetrics.empty(selectedDate);
    },
    loading: () => DailyUserMetrics.empty(selectedDate),
    error: (_, __) => DailyUserMetrics.empty(selectedDate),
  );
});

/// Haftalık veri haritası — gün bazlı hızlı erişim.
/// Key: 'yyyy-MM-dd', Value: DailyUserMetrics
final weeklyMetricsMapProvider =
    Provider<Map<String, DailyUserMetrics>>((ref) {
  final weeklyAsync = ref.watch(weeklyMetricsProvider);
  return weeklyAsync.when(
    data: (metrics) {
      final map = <String, DailyUserMetrics>{};
      for (final m in metrics) {
        final key =
            '${m.metricDate.year}-${m.metricDate.month.toString().padLeft(2, '0')}-${m.metricDate.day.toString().padLeft(2, '0')}';
        map[key] = m;
      }
      return map;
    },
    loading: () => {},
    error: (_, __) => {},
  );
});
