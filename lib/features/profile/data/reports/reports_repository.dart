// ─────────────────────────────────────────────────────
// Just One+ — Reports Repository
// Supabase RPC çağrıları üzerinden rapor verisi çeker.
// Riverpod provider'lar bu sınıfı kullanır.
// ─────────────────────────────────────────────────────

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'reports_models.dart';
import '../../../../core/services/report_cache_service.dart';

/// Reports repository provider.
final reportsRepositoryProvider = Provider<ReportsRepository>((ref) {
  return ReportsRepository(
    Supabase.instance.client,
    ref.read(reportCacheServiceProvider),
  );
});

/// Rapor verilerini Supabase'den çeken repository.
class ReportsRepository {
  final SupabaseClient _client;
  final ReportCacheService _cache;

  ReportsRepository(this._client, this._cache);

  String? get _userId => _client.auth.currentUser?.id;

  // ═══════════════════════════════════════════════════
  // AKTİVİTE RAPORU
  // ═══════════════════════════════════════════════════

  /// Aktivite raporunu getirir.
  Future<ActivityReport> getActivityReport({
    DateTime? dateFrom,
    DateTime? dateTo,
  }) async {
    if (_userId == null) return ActivityReport.empty;

    try {
      final response = await _client.rpc(
        'get_activity_report',
        params: {
          'p_user_id': _userId,
          'p_date_from': dateFrom != null ? _formatDate(dateFrom) : null,
          'p_date_to': dateTo != null ? _formatDate(dateTo) : null,
        },
      );

      if (response is Map<String, dynamic>) {
        _cache.put('activity_report', response);
        return ActivityReport.fromJson(response);
      }
      return ActivityReport.empty;
    } catch (e) {
      debugPrint('❌ getActivityReport error: $e');
      final cached = _cache.get('activity_report', allowStale: true);
      if (cached != null) {
        return ActivityReport.fromJson(cached.data as Map<String, dynamic>);
      }
      rethrow;
    }
  }

  // ═══════════════════════════════════════════════════
  // KAS DAĞILIMI
  // ═══════════════════════════════════════════════════

  /// Kas grubu dağılımını getirir.
  Future<MuscleDistribution> getMuscleDistribution({
    DateTime? dateFrom,
    DateTime? dateTo,
  }) async {
    if (_userId == null) return MuscleDistribution.empty;

    try {
      final response = await _client.rpc(
        'get_muscle_distribution',
        params: {
          'p_user_id': _userId,
          'p_date_from': dateFrom != null ? _formatDate(dateFrom) : null,
          'p_date_to': dateTo != null ? _formatDate(dateTo) : null,
        },
      );

      if (response is List) {
        _cache.put('muscle_distribution', response);
        return MuscleDistribution.fromJsonList(response);
      }
      return MuscleDistribution.empty;
    } catch (e) {
      debugPrint('❌ getMuscleDistribution error: $e');
      final cached = _cache.get('muscle_distribution', allowStale: true);
      if (cached != null && cached.data is List) {
        return MuscleDistribution.fromJsonList(cached.data as List);
      }
      rethrow;
    }
  }

  // ═══════════════════════════════════════════════════
  // HEATMAP
  // ═══════════════════════════════════════════════════

  /// Yıllık antrenman heatmap verisini getirir.
  Future<HeatmapData> getWorkoutHeatmap({int? year}) async {
    if (_userId == null) return HeatmapData.empty;

    try {
      final response = await _client.rpc(
        'get_workout_heatmap',
        params: {
          'p_user_id': _userId,
          'p_year': year ?? DateTime.now().year,
        },
      );

      final currentYear = year ?? DateTime.now().year;
      if (response is List) {
        _cache.put('heatmap_$currentYear', response);
        return HeatmapData.fromJsonList(response);
      }
      return HeatmapData.empty;
    } catch (e) {
      debugPrint('❌ getWorkoutHeatmap error: $e');
      final currentYear = year ?? DateTime.now().year;
      final cached = _cache.get('heatmap_$currentYear', allowStale: true);
      if (cached != null && cached.data is List) {
        return HeatmapData.fromJsonList(cached.data as List);
      }
      rethrow;
    }
  }

  // ═══════════════════════════════════════════════════
  // VOLÜM TRENDİ
  // ═══════════════════════════════════════════════════

  /// Volüm trend verisini getirir.
  Future<List<VolumePoint>> getVolumeTrend({
    DateTime? dateFrom,
    DateTime? dateTo,
  }) async {
    if (_userId == null) return [];

    try {
      final response = await _client.rpc(
        'get_volume_trend',
        params: {
          'p_user_id': _userId,
          'p_date_from': dateFrom != null ? _formatDate(dateFrom) : null,
          'p_date_to': dateTo != null ? _formatDate(dateTo) : null,
        },
      );

      if (response is List) {
        _cache.put('volume_trend', response);
        return response
            .map((e) => VolumePoint.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      return [];
    } catch (e) {
      debugPrint('❌ getVolumeTrend error: $e');
      final cached = _cache.get('volume_trend', allowStale: true);
      if (cached != null && cached.data is List) {
        return (cached.data as List)
            .map((e) => VolumePoint.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      rethrow;
    }
  }

  // ═══════════════════════════════════════════════════
  // SIRALAMA TRENDİ
  // ═══════════════════════════════════════════════════

  /// Sıralama trend verisini getirir.
  Future<List<RankingPoint>> getRankingTrend({int months = 6}) async {
    if (_userId == null) return [];

    try {
      final response = await _client.rpc(
        'get_ranking_trend',
        params: {
          'p_user_id': _userId,
          'p_months': months,
        },
      );

      if (response is List) {
        _cache.put('ranking_trend', response);
        return response
            .map((e) => RankingPoint.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      return [];
    } catch (e) {
      debugPrint('❌ getRankingTrend error: $e');
      final cached = _cache.get('ranking_trend', allowStale: true);
      if (cached != null && cached.data is List) {
        return (cached.data as List)
            .map((e) => RankingPoint.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      rethrow;
    }
  }

  // ═══════════════════════════════════════════════════
  // KİLO TRENDİ (Mevcut measurement_service üzerinden)
  // ═══════════════════════════════════════════════════

  /// Kilo geçmişini getirir.
  Future<List<WeightPoint>> getWeightTrend({
    DateTime? dateFrom,
    DateTime? dateTo,
  }) async {
    if (_userId == null) return [];

    try {
      var query = _client
          .from('user_measurements')
          .select('measured_at, weight_kg')
          .eq('user_id', _userId!)
          .not('weight_kg', 'is', null);

      if (dateFrom != null) {
        query = query.gte('measured_at', dateFrom.toIso8601String());
      }
      if (dateTo != null) {
        query = query.lte('measured_at', dateTo.toIso8601String());
      }

      final response = await query.order('measured_at', ascending: true);

      final resultList = (response as List).map((row) {
        final m = row as Map<String, dynamic>;
        return WeightPoint(
          date: DateTime.parse(m['measured_at'] as String),
          weight: (m['weight_kg'] as num).toDouble(),
        );
      }).toList();
      
      _cache.put('weight_trend', response);
      return resultList;
    } catch (e) {
      debugPrint('❌ getWeightTrend error: $e');
      final cached = _cache.get('weight_trend', allowStale: true);
      if (cached != null && cached.data is List) {
        return (cached.data as List).map((row) {
          final m = row as Map<String, dynamic>;
          return WeightPoint(
            date: DateTime.parse(m['measured_at'] as String),
            weight: (m['weight_kg'] as num).toDouble(),
          );
        }).toList();
      }
      rethrow;
    }
  }

  // ═══════════════════════════════════════════════════
  // HEDEF KİLO
  // ═══════════════════════════════════════════════════

  /// Kullanıcının hedef kilosunu getirir.
  Future<double?> getTargetWeight() async {
    if (_userId == null) return null;

    try {
      final response = await _client
          .from('user_stats')
          .select('target_weight_kg')
          .eq('user_id', _userId!)
          .maybeSingle();

      if (response == null) return null;
      _cache.put('target_weight', response);
      return (response['target_weight_kg'] as num?)?.toDouble();
    } catch (e) {
      debugPrint('❌ getTargetWeight error: $e');
      final cached = _cache.get('target_weight', allowStale: true);
      if (cached != null && cached.data != null) {
        return ((cached.data as Map<String, dynamic>)['target_weight_kg'] as num?)?.toDouble();
      }
      rethrow;
    }
  }

  /// Kullanıcının hedef kilosunu günceller.
  Future<void> setTargetWeight(double? kg) async {
    if (_userId == null) return;

    try {
      await _client.from('user_stats').update({
        'target_weight_kg': kg,
      }).eq('user_id', _userId!);
    } catch (e) {
      debugPrint('❌ setTargetWeight error: $e');
    }
  }

  // ═══════════════════════════════════════════════════
  // PERSONAL RECORDS (1RM TAKİBİ)
  // ═══════════════════════════════════════════════════

  /// Antrenman geçmişinden egzersiz bazlı PR verilerini çıkarır.
  /// exercises_data JSONB'den set/tekrar/ağırlık parse eder.
  Future<List<PersonalRecord>> getPersonalRecords() async {
    if (_userId == null) return [];

    try {
      final response = await _client.rpc(
        'get_personal_records',
        params: {'p_user_id': _userId},
      );

      if (response is List) {
        final records = response.map((e) {
          final m = e as Map<String, dynamic>;
          return PersonalRecord(
            exerciseId: m['exercise_id'] as String? ?? '',
            exerciseName: m['exercise_name'] as String? ?? '',
            date: DateTime.tryParse(m['recorded_at']?.toString() ?? '') ?? DateTime.now(),
            weight: (m['best_weight'] as num?)?.toDouble() ?? 0,
            reps: (m['best_reps'] as num?)?.toInt() ?? 0,
          );
        }).toList();

        _cache.put('personal_records', response);
        return records;
      }
      return [];
    } catch (e) {
      debugPrint('❌ getPersonalRecords error: $e');
      final cached = _cache.get('personal_records', allowStale: true);
      if (cached != null && cached.data is List) {
        return (cached.data as List).map((e) {
          final m = e as Map<String, dynamic>;
          return PersonalRecord(
            exerciseId: m['exercise_id'] as String? ?? '',
            exerciseName: m['exercise_name'] as String? ?? '',
            date: DateTime.tryParse(m['recorded_at']?.toString() ?? '') ?? DateTime.now(),
            weight: (m['best_weight'] as num?)?.toDouble() ?? 0,
            reps: (m['best_reps'] as num?)?.toInt() ?? 0,
          );
        }).toList();
      }
      rethrow;
    }
  }

  // ═══════════════════════════════════════════════════
  // EGZERSİZ TRENDİ
  // ═══════════════════════════════════════════════════

  /// Belirli bir egzersiz için 1RM trend geçmişini RPC ile çeker.
  Future<List<PersonalRecord>> getExerciseTrend(String exerciseId) async {
    if (_userId == null) return [];

    try {
      final response = await _client.rpc(
        'get_personal_records_trend',
        params: {
          'p_user_id': _userId,
          'p_exercise_id': exerciseId,
        },
      );

      if (response is List) {
        return response.map((e) {
          final m = e as Map<String, dynamic>;
          return PersonalRecord(
            exerciseId: exerciseId,
            exerciseName: '',
            date: DateTime.tryParse(m['recorded_at']?.toString() ?? '') ?? DateTime.now(),
            weight: (m['weight'] as num?)?.toDouble() ?? 0,
            reps: (m['reps'] as num?)?.toInt() ?? 0,
          );
        }).toList();
      }
      return [];
    } catch (e) {
      debugPrint('❌ getExerciseTrend error: $e');
      rethrow;
    }
  }

  // ═══════════════════════════════════════════════════
  // YARDIMCILAR
  // ═══════════════════════════════════════════════════

  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }
}
