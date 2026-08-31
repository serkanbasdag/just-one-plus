// ─────────────────────────────────────────────────────
// Just One+ — Timer History Repository
// Supabase CRUD + istatistik sorguları.
// Riverpod provider entegrasyonu.
// ─────────────────────────────────────────────────────

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/timer_session_model.dart';
import '../../domain/models/timer_mode.dart';
import '../../presentation/providers/timer_engine_provider.dart';
import '../../../league/data/repositories/league_repository.dart';

class TimerHistoryRepository {
  final SupabaseClient _client;
  final LeagueRepository _leagueRepo;
  static const _table = 'timer_sessions';

  const TimerHistoryRepository(this._client, this._leagueRepo);

  /// Tamamlanan bir timer oturumunu kaydet.
  ///
  /// [engineState] — Motor durumu (config, elapsed, logs)
  /// [rpeLevel] — Zorluk derecesi key'i (opsiyonel)
  /// [estimatedCalories] — Hesaplanan/girilen kalori (opsiyonel)
  /// [heartRateAvg] — Ortalama nabız (opsiyonel)
  /// [workoutName] — Kullanıcının verdiği antrenman ismi (opsiyonel)
  /// [workoutNote] — Kullanıcının notu (opsiyonel)
  Future<void> saveSession({
    required TimerEngineState engineState,
    String? rpeLevel,
    int? estimatedCalories,
    int? heartRateAvg,
    String? workoutName,
    String? workoutNote,
  }) async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) return; // Misafir kullanıcı → kayıt yok

      final config = engineState.config;

      // Flutter cihaz yerel tarihi → metric_date (timezone-agnostic)
      final now = DateTime.now();
      final metricDate =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

      final session = TimerSession(
        id: '', // Supabase auto-generate
        userId: user.id,
        moduleType: config.mode.name,
        config: {
          'mode': config.mode.name,
          'blocks': config.blocks.map((b) => {
            'work_seconds': b.workDuration.inSeconds,
            'rest_seconds': b.restDuration.inSeconds,
            'rounds': b.rounds,
          }).toList(),
          'rest_between_blocks_seconds': config.restBetweenBlocks.inSeconds,
          'is_death_by': config.isDeathBy,
        },
        totalDurationSeconds: engineState.totalElapsed.inSeconds,
        roundCount: engineState.roundCounter,
        avgRoundSeconds: engineState.averageRoundSeconds,
        roundLogs: engineState.roundLogs,
        createdAt: now,
        workoutName: workoutName,
        workoutNote: workoutNote,
        estimatedCalories: estimatedCalories,
        rpeLevel: rpeLevel,
        heartRateAvg: heartRateAvg,
      );

      final insertData = session.toInsertJson();
      // metric_date model dışında tutulur (DB-only alan)
      insertData['metric_date'] = metricDate;

      await _client.from(_table).insert(insertData);
      debugPrint('✅ Timer session saved: ${config.mode.name} | '
          'Name: ${workoutName ?? '-'} | '
          'RPE: ${rpeLevel ?? 'Yok'} | '
          'Cal: ${estimatedCalories ?? 0} | '
          'HR: ${heartRateAvg ?? '-'}');
    } catch (e) {
      debugPrint('❌ Timer session save error: $e');
    }
  }

  /// Oturumları getir — opsiyonel modül filtresiyle.
  Future<List<TimerSession>> fetchSessions({TimerMode? mode}) async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) return [];

      var query = _client.from(_table).select();

      if (mode != null) {
        query = query.eq('module_type', mode.name);
      }

      final data = await query
          .eq('user_id', user.id)
          .order('created_at', ascending: false)
          .limit(50);

      return (data as List)
          .map((e) => TimerSession.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('❌ Timer sessions fetch error: $e');
      return [];
    }
  }

  /// Kümülatif istatistikler — toplam oturum ve süre.
  Future<TimerOverallStats> fetchOverallStats() async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) return const TimerOverallStats();

      final data = await _client
          .from(_table)
          .select('total_duration_seconds')
          .eq('user_id', user.id);

      final rows = data as List;
      if (rows.isEmpty) return const TimerOverallStats();

      final totalSeconds = rows.fold<int>(
        0,
        (sum, row) => sum + ((row as Map)['total_duration_seconds'] as int? ?? 0),
      );

      return TimerOverallStats(
        totalSessions: rows.length,
        totalDurationSeconds: totalSeconds,
      );
    } catch (e) {
      debugPrint('❌ Timer stats fetch error: $e');
      return const TimerOverallStats();
    }
  }

  /// Oturumu sil.
  /// Efor puanını storno ettikten sonra fiziksel silme yapar.
  /// GÜVENLİK: Defence-in-depth — user_id filtresi.
  Future<void> deleteSession(String id) async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) return;

      // ── Efor puanını storno et (silme öncesi) ──
      try {
        await _leagueRepo.rollbackEffortLog(
          sourceId: id,
          sourceType: 'timer',
        );
      } on RollbackException catch (e) {
        if (e.code != 'ALREADY_ROLLED_BACK' && e.code != 'LOG_NOT_FOUND') rethrow;
        debugPrint('⚠️ Timer rollback skipped: ${e.code}');
      }

      await _client
          .from(_table)
          .delete()
          .eq('id', id)
          .eq('user_id', userId);           // ✅ IDOR koruması
    } catch (e) {
      debugPrint('❌ Timer session delete error: $e');
    }
  }
}

/// Repository provider.
final timerHistoryRepositoryProvider = Provider<TimerHistoryRepository>((ref) {
  final leagueRepo = ref.read(leagueRepositoryProvider);
  return TimerHistoryRepository(Supabase.instance.client, leagueRepo);
});

/// Sessions listesi provider (filtrelenebilir).
final timerSessionsProvider =
    FutureProvider.family<List<TimerSession>, TimerMode?>((ref, mode) async {
  final repo = ref.read(timerHistoryRepositoryProvider);
  return repo.fetchSessions(mode: mode);
});

/// Genel istatistik provider.
final timerOverallStatsProvider =
    FutureProvider<TimerOverallStats>((ref) async {
  final repo = ref.read(timerHistoryRepositoryProvider);
  return repo.fetchOverallStats();
});
