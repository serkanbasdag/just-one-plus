// ─────────────────────────────────────────────────────
// Just One+ — Reports Providers
// Raporlarım sayfasının Riverpod state management'ı.
// Period filtresi + tüm veri provider'ları.
// ─────────────────────────────────────────────────────

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/reports/reports_models.dart';
import '../../data/reports/reports_repository.dart';
import '../../data/reports/insight_engine.dart';
import '../../../home/presentation/providers/streak_provider.dart';
import '../../data/reports/training_load_models.dart';
import '../../data/measurement_service.dart';
import '../../../../core/network/supabase_client_provider.dart';

// ═══════════════════════════════════════════════════
// ZAMAN FİLTRESİ STATE
// ═══════════════════════════════════════════════════

/// Kullanıcının seçtiği rapor zaman aralığı.
final reportPeriodProvider =
    StateProvider<ReportPeriod>((ref) => ReportPeriod.weekly);

// ═══════════════════════════════════════════════════
// AKTİVİTE SEKMESİ
// ═══════════════════════════════════════════════════

/// Aktivite raporu — zaman aralığına bağımlı.
final activityReportProvider =
    FutureProvider.autoDispose<ActivityReport>((ref) async {
  final period = ref.watch(reportPeriodProvider);
  final repo = ref.read(reportsRepositoryProvider);

  return repo.getActivityReport(
    dateFrom: period.dateFrom,
    dateTo: DateTime.now(),
  );
});

/// Yıllık antrenman heatmap verisi.
final workoutHeatmapProvider =
    FutureProvider.family.autoDispose<HeatmapData, int>((ref, year) async {
  final repo = ref.read(reportsRepositoryProvider);
  return repo.getWorkoutHeatmap(year: year);
});

// ═══════════════════════════════════════════════════
// GELİŞİM SEKMESİ
// ═══════════════════════════════════════════════════

/// Kas dağılımı — zaman aralığına bağımlı.
final muscleDistributionProvider =
    FutureProvider.autoDispose<MuscleDistribution>((ref) async {
  final period = ref.watch(reportPeriodProvider);
  final repo = ref.read(reportsRepositoryProvider);

  return repo.getMuscleDistribution(
    dateFrom: period.dateFrom,
    dateTo: DateTime.now(),
  );
});

/// Volüm trendi — zaman aralığına bağımlı.
final volumeTrendProvider =
    FutureProvider.autoDispose<List<VolumePoint>>((ref) async {
  final period = ref.watch(reportPeriodProvider);
  final repo = ref.read(reportsRepositoryProvider);

  return repo.getVolumeTrend(
    dateFrom: period.dateFrom,
    dateTo: DateTime.now(),
  );
});

/// Sıralama trendi — son 6 ay.
final rankingTrendProvider =
    FutureProvider.autoDispose<List<RankingPoint>>((ref) async {
  final repo = ref.read(reportsRepositoryProvider);
  return repo.getRankingTrend(months: 6);
});

/// Personal Records — 1RM / PR takibi.
final personalRecordsProvider =
    FutureProvider.autoDispose<List<PersonalRecord>>((ref) async {
  final repo = ref.read(reportsRepositoryProvider);
  return repo.getPersonalRecords();
});

// ═══════════════════════════════════════════════════
// VÜCUT SEKMESİ
// ═══════════════════════════════════════════════════

/// Kilo trendi — zaman aralığına bağımlı.
final weightTrendProvider =
    FutureProvider.autoDispose<List<WeightPoint>>((ref) async {
  final period = ref.watch(reportPeriodProvider);
  final repo = ref.read(reportsRepositoryProvider);

  return repo.getWeightTrend(
    dateFrom: period.dateFrom,
    dateTo: DateTime.now(),
  );
});

/// Hedef kilo.
final targetWeightProvider =
    FutureProvider.autoDispose<double?>((ref) async {
  final repo = ref.read(reportsRepositoryProvider);
  return repo.getTargetWeight();
});

// ═══════════════════════════════════════════════════
// AKILLI İÇGÖRÜLER
// ═══════════════════════════════════════════════════

/// Tüm veri kaynaklarından birleştirilmiş içgörüler.
final insightsProvider =
    FutureProvider.autoDispose<List<Insight>>((ref) async {
  try {
    // Tüm bağımlılıkları paralel olarak çek
    final activityFuture = ref.watch(activityReportProvider.future);
    final muscleFuture = ref.watch(muscleDistributionProvider.future);
    final weightFuture = ref.watch(weightTrendProvider.future);
    final volumeFuture = ref.watch(volumeTrendProvider.future);
    final targetFuture = ref.watch(targetWeightProvider.future);
    final streakAsync = ref.watch(streakProvider);

    final results = await Future.wait([
      activityFuture,
      muscleFuture,
      weightFuture,
      volumeFuture,
      targetFuture,
    ]);

    final activity = results[0] as ActivityReport;
    final muscles = results[1] as MuscleDistribution;
    final weights = results[2] as List<WeightPoint>;
    final volumes = results[3] as List<VolumePoint>;
    final target = results[4] as double?;
    final streak = streakAsync.valueOrNull ?? StreakResult.empty;

    // ── ACWR hesapla (daily breakdown'dan) ──
    // RPE verisi günlük kırılımda olmadığı için süre (dk) bazlı yük kullanıyoruz
    AcuteChronicRatio? acwr;
    if (activity.dailyBreakdown.isNotEmpty) {
      final dailyLoads = activity.dailyBreakdown
          .where((d) => d.sessions > 0)
          .map((d) => DailyLoad(
                date: d.date,
                load: (d.durationSeconds / 60).toDouble(), // süre = yük proxy
              ))
          .toList();
      if (dailyLoads.isNotEmpty) {
        acwr = AcuteChronicRatio.fromDailyLoads(dailyLoads);
      }
    }

    // ── Son ölçümden BF% ve WHR ──
    // Nullable — ölçüm yoksa null kalır, insight üretilmez
    double? bodyFatPercent;
    double? whr;
    try {
      final latestMeasurement = ref.watch(latestMeasurementProvider);
      final measurement = latestMeasurement.valueOrNull;
      if (measurement != null) {
        bodyFatPercent = measurement.estimatedBodyFat;
        whr = measurement.whr;
      }
    } catch (_) {
      // Ölçüm verisi yoksa veya hata varsa sessizce geç
    }

    return InsightEngine.generate(
      activity: activity,
      muscles: muscles,
      weightHistory: weights,
      volumeTrend: volumes,
      currentStreak: streak.currentStreak,
      targetWeight: target,
      bodyFatPercent: bodyFatPercent,
      whr: whr,
      acwr: acwr,
    );
  } catch (e) {
    debugPrint('⚠️ [Insights] Error generating insights: $e');
    return <Insight>[];
  }
});

/// Egzersiz bazlı 1RM trend provider'ı.
final exerciseTrendProvider =
    FutureProvider.family.autoDispose<List<PersonalRecord>, String>(
        (ref, exerciseId) async {
  final repo = ref.read(reportsRepositoryProvider);
  return repo.getExerciseTrend(exerciseId);
});

// ═══════════════════════════════════════════════════
// ÖLÇÜM VERİSİ
// ═══════════════════════════════════════════════════

/// Tüm ölçüm geçmişi provider'ı (interaktif tarih seçici için).
/// Auth state değiştiğinde (login/logout) otomatik yeniden fetch eder.
final measurementHistoryProvider =
    FutureProvider.autoDispose<List<MeasurementRecord>>((ref) async {
  // Auth state değişimlerini dinle — kullanıcı değişince eski veriyi döndürme.
  final user = ref.watch(currentUserProvider);
  if (user == null) return [];
  final service = ref.read(measurementServiceProvider);
  return service.getMeasurementHistory();
});

/// Son ölçüm provider'ı (BF%/WHR insight'ları için).
final latestMeasurementProvider =
    FutureProvider.autoDispose<MeasurementRecord?>((ref) async {
  final history = await ref.watch(measurementHistoryProvider.future);
  if (history.isEmpty) return null;
  return history.first;
});
