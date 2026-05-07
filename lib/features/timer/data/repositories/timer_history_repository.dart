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
import '../../domain/models/round_log.dart';
import '../../presentation/providers/timer_engine_provider.dart';

class TimerHistoryRepository {
  final SupabaseClient _client;
  static const _table = 'timer_sessions';

  const TimerHistoryRepository(this._client);

  /// Tamamlanan bir timer oturumunu kaydet.
  Future<void> saveSession({
    required TimerEngineState engineState,
  }) async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) return; // Misafir kullanıcı → kayıt yok

      final config = engineState.config;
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
        createdAt: DateTime.now(),
      );

      await _client.from(_table).insert(session.toInsertJson());
      debugPrint('✅ Timer session saved: ${config.mode.name}');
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
  Future<void> deleteSession(String id) async {
    try {
      await _client.from(_table).delete().eq('id', id);
    } catch (e) {
      debugPrint('❌ Timer session delete error: $e');
    }
  }
}

/// Repository provider.
final timerHistoryRepositoryProvider = Provider<TimerHistoryRepository>((ref) {
  return TimerHistoryRepository(Supabase.instance.client);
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
