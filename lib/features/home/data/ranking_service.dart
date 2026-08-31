// ─────────────────────────────────────────────────────
// Just One+ — Ranking Service
// Supabase RPC: get_leaderboard üzerinden
// periyot bazlı liderlik tablosu.
// ─────────────────────────────────────────────────────

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/network/supabase_client_provider.dart';
import '../../../shared/utils/mask_name.dart';

// ═══════════════════════════════════════════════════
// LEADERBOARD ENTRY MODEL
// ═══════════════════════════════════════════════════

/// Liderlik tablosundaki tek bir kullanıcı satırını temsil eder.
class LeaderboardEntry {
  final String userId;
  final String fullName;
  final String? avatarUrl;
  final int rank;
  final int score;
  final bool isMasked;
  final String trend; // 'up', 'down', 'stable'
  final int trendValue;

  const LeaderboardEntry({
    required this.userId,
    required this.fullName,
    this.avatarUrl,
    required this.rank,
    required this.score,
    required this.isMasked,
    required this.trend,
    required this.trendValue,
  });
}

// ═══════════════════════════════════════════════════
// CURRENT USER STATUS MODEL
// ═══════════════════════════════════════════════════

/// Mevcut kullanıcının liderlik tablosundaki durumunu temsil eder.
class CurrentUserStatus {
  final LeaderboardEntry entry;
  final int pointsToNextRank;
  final String? nextRivalName;

  const CurrentUserStatus({
    required this.entry,
    required this.pointsToNextRank,
    this.nextRivalName,
  });
}

// ═══════════════════════════════════════════════════
// LEADERBOARD RESULT MODEL
// ═══════════════════════════════════════════════════

/// Liderlik tablosu sorgu sonucu — liste + kullanıcı durumu.
class LeaderboardResult {
  final List<LeaderboardEntry> entries;
  final CurrentUserStatus currentUser;

  const LeaderboardResult({
    required this.entries,
    required this.currentUser,
  });
}

// ═══════════════════════════════════════════════════
// RANKING SERVICE
// ═══════════════════════════════════════════════════

/// Supabase RPC üzerinden liderlik tablosu verilerini yönetir.
class RankingService {
  final SupabaseClient _client;

  RankingService(this._client);

  /// Liderlik tablosunu getirir.
  ///
  /// [period]: 'monthly', 'yearly', 'allTime'
  /// [date]: Opsiyonel tarih filtresi ('2026-04' veya '2026')
  Future<LeaderboardResult> getLeaderboard(
      String period, String? date) async {
    try {
      final currentUserId = _client.auth.currentUser?.id;

      final response = await _client.rpc(
        'get_leaderboard',
        params: {
          'p_period': period,
          'p_date': date,
        },
      );

      final rows = (response as List?) ?? [];

      // ── RPC sonucunu parse et ──
      final entries = <LeaderboardEntry>[];
      LeaderboardEntry? currentUserEntry;
      int currentUserIndex = -1;

      for (int i = 0; i < rows.length; i++) {
        final row = rows[i] as Map<String, dynamic>;
        final entry = LeaderboardEntry(
          userId: row['user_id'] as String,
          fullName: row['full_name'] as String? ?? 'Kullanıcı',
          avatarUrl: null,
          rank: (row['rank'] as num).toInt(),
          score: (row['score'] as num).toInt(),
          isMasked: row['is_masked'] as bool? ?? false,
          trend: 'stable', // V1: Trend hesaplaması ileride eklenecek
          trendValue: 0,
        );

        entries.add(entry);

        if (entry.userId == currentUserId) {
          currentUserEntry = entry;
          currentUserIndex = i;
        }
      }

      // ── Kullanıcı listede yoksa boş entry ──
      currentUserEntry ??= LeaderboardEntry(
        userId: currentUserId ?? '',
        fullName: 'Kullanıcı',
        rank: entries.length + 1,
        score: 0,
        isMasked: false,
        trend: 'stable',
        trendValue: 0,
      );

      // ── Bir üst sıradaki rakibi bul ──
      int pointsToNext = 0;
      String? nextRivalName;
      if (currentUserIndex > 0) {
        final rival = entries[currentUserIndex - 1];
        pointsToNext = rival.score - currentUserEntry.score;
        nextRivalName = rival.isMasked
            ? maskName(rival.fullName)
            : rival.fullName;
      }

      return LeaderboardResult(
        entries: entries,
        currentUser: CurrentUserStatus(
          entry: currentUserEntry,
          pointsToNextRank: pointsToNext,
          nextRivalName: nextRivalName,
        ),
      );
    } catch (e) {
      debugPrint('❌ Leaderboard fetch error: $e');
      return _emptyResult();
    }
  }

  /// Hata/boş durumu için fallback.
  LeaderboardResult _emptyResult() {
    return LeaderboardResult(
      entries: const [],
      currentUser: CurrentUserStatus(
        entry: LeaderboardEntry(
          userId: _client.auth.currentUser?.id ?? '',
          fullName: 'Kullanıcı',
          rank: 0,
          score: 0,
          isMasked: false,
          trend: 'stable',
          trendValue: 0,
        ),
        pointsToNextRank: 0,
      ),
    );
  }
}

// ═══════════════════════════════════════════════════
// USER RANK RESULT MODEL
// ═══════════════════════════════════════════════════

/// Tek bir kullanıcının sıralama bilgisi.
/// `get_user_rank` RPC sonucu.
class UserRankResult {
  final int rank;
  final int score;
  final int totalPlayers;

  const UserRankResult({
    required this.rank,
    required this.score,
    required this.totalPlayers,
  });

  /// Sıralama verisi yoksa.
  static const empty = UserRankResult(rank: 0, score: 0, totalPlayers: 0);
}

// ═══════════════════════════════════════════════════
// RIVERPOD PROVIDER
// ═══════════════════════════════════════════════════

/// Servis provider — SupabaseClient inject edilir.
final rankingServiceProvider = Provider<RankingService>((ref) {
  final client = ref.read(supabaseClientProvider);
  return RankingService(client);
});

/// Ana sayfa sıralama kartı — her zaman güncel ayın sıralaması.
final homeMonthlyRankProvider = FutureProvider<UserRankResult>((ref) async {
  final client = ref.read(supabaseClientProvider);
  final userId = client.auth.currentUser?.id;
  if (userId == null) return UserRankResult.empty;

  try {
    final now = DateTime.now();
    final dateStr = '${now.year}-${now.month.toString().padLeft(2, '0')}';

    final response = await client.rpc(
      'get_user_rank',
      params: {
        'p_user_id': userId,
        'p_period': 'monthly',
        'p_date': dateStr,
      },
    );

    if (response is List && response.isNotEmpty) {
      final row = response.first as Map<String, dynamic>;
      return UserRankResult(
        rank: (row['user_rank'] as num?)?.toInt() ?? 0,
        score: (row['user_score'] as num?)?.toInt() ?? 0,
        totalPlayers: (row['total_players'] as num?)?.toInt() ?? 0,
      );
    }
    return UserRankResult.empty;
  } catch (e) {
    debugPrint('❌ Home monthly rank error: $e');
    return UserRankResult.empty;
  }
});
