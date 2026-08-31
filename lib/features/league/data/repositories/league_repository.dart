// ─────────────────────────────────────────────────────
// Just One+ — League Repository
// ─────────────────────────────────────────────────────

import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/network/supabase_client_provider.dart';
import '../models/league_model.dart';
import '../models/league_membership_model.dart';
import '../models/league_status_model.dart';

/// Rollback RPC'den dönen özel hata.
/// [code] değerleri: ALREADY_ROLLED_BACK, LOG_NOT_FOUND, MISSING_PARAMETERS, INVALID_TARGET
class RollbackException implements Exception {
  final String code;
  final String message;
  const RollbackException(this.code, this.message);
  @override
  String toString() => 'RollbackException($code): $message';
}

/// Lig işlemleri ve efor storno için repository sınıfı.
class LeagueRepository {
  final SupabaseClient _client;

  LeagueRepository(this._client);

  /// Kullanıcının güncel lig durumunu getirir.
  Future<LeagueStatusModel> getUserLeagueStatus() async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) {
        throw Exception('Kullanıcı oturumu bulunamadı.');
      }

      final response = await _client.rpc(
        'get_user_league_status',
        params: {'p_user_id': userId},
      );

      debugPrint('📦 get_user_league_status raw response: $response (type: ${response.runtimeType})');

      if (response == null) {
        return const LeagueStatusModel(
          status: 'no_membership',
          score: 0.0,
          breakdown: {},
          isInPromotionZone: false,
          isInRelegationZone: false,
        );
      }

      if (response is Map) {
        return LeagueStatusModel.fromJson(Map<String, dynamic>.from(response));
      }

      // Bazı Supabase sürümlerinde JSONB yanıt List<dynamic> olarak dönebiliyor
      if (response is List && response.isNotEmpty) {
        final first = response.first;
        if (first is Map) {
          return LeagueStatusModel.fromJson(Map<String, dynamic>.from(first));
        }
      }

      // JSON string olarak gelme ihtimali
      if (response is String) {
        final decoded = jsonDecode(response);
        if (decoded is Map) {
          return LeagueStatusModel.fromJson(Map<String, dynamic>.from(decoded));
        }
      }

      return const LeagueStatusModel(
        status: 'no_membership',
        score: 0.0,
        breakdown: {},
        isInPromotionZone: false,
        isInRelegationZone: false,
      );
    } catch (e, st) {
      debugPrint('❌ League status fetch error: $e');
      debugPrint('❌ League status stack trace: $st');
      return const LeagueStatusModel(
        status: 'no_membership',
        score: 0.0,
        breakdown: {},
        isInPromotionZone: false,
        isInRelegationZone: false,
      );
    }
  }

  /// Lig liderlik tablosunu getirir.
  Future<List<LeaderboardEntryModel>> getLeaderboard({
    required int leagueId,
    String? weekKey,
  }) async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) return [];

      final params = <String, dynamic>{
        'p_league_id': leagueId,
      };
      if (weekKey != null) {
        params['p_week_key'] = weekKey;
      }

      final response = await _client.rpc(
        'get_league_leaderboard',
        params: params,
      );

      // RPC yanıtı: { "success": true, "league_id": N, "leaderboard": [...] }
      List? entries;
      if (response is Map) {
        entries = response['leaderboard'] as List?;
      } else if (response is List) {
        entries = response;
      }

      if (entries != null) {
        return entries
            .whereType<Map>()
            .map((json) {
              try {
                final map = Map<String, dynamic>.from(json);
                // RPC is_current döndürmüyorsa client-side tespit et
                final entryUserId = (map['user_id'] ?? '').toString();
                if (map['is_current'] == null && map['is_me'] == null) {
                  map['is_current'] = (entryUserId == userId);
                }
                return LeaderboardEntryModel.fromJson(map);
              } catch (e) {
                debugPrint('⚠️ Leaderboard entry parse error: $e');
                return null;
              }
            })
            .whereType<LeaderboardEntryModel>()
            .toList();
      }

      return [];
    } catch (e, st) {
      debugPrint('❌ Leaderboard fetch error: $e\n$st');
      return [];
    }
  }

  /// Lig geçmişini getirir.
  Future<List<LeagueMembershipModel>> getLeagueHistory({int limit = 10}) async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) return [];

      final response = await _client
          .from('league_memberships')
          .select()
          .eq('user_id', userId)
          .order('week_key', ascending: false)
          .limit(limit);

      return response
          .map((json) => LeagueMembershipModel.fromJson(json))
          .toList();
    } catch (e, st) {
      debugPrint('❌ League history fetch error: $e\n$st');
      return [];
    }
  }

  /// Haftalık skoru getirir.
  Future<WeeklyScoreModel?> getWeeklyScore({String? weekKey}) async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) return null;

      final baseQuery = _client
          .from('weekly_scores')
          .select()
          .eq('user_id', userId);

      final Map<String, dynamic>? response;
      if (weekKey != null) {
        response = await baseQuery.eq('week_key', weekKey).maybeSingle();
      } else {
        // En güncel olanı getir
        response = await baseQuery.order('week_key', ascending: false).limit(1).maybeSingle();
      }

      if (response != null) {
        return WeeklyScoreModel.fromJson(response);
      }

      return null;
    } catch (e, st) {
      debugPrint('❌ Weekly score fetch error: $e\n$st');
      return null;
    }
  }

  /// Sistemdeki tüm ligleri getirir.
  Future<List<LeagueModel>> getAllLeagues() async {
    try {
      final response = await _client
          .from('leagues')
          .select()
          .order('tier', ascending: true);

      return response
          .map((json) => LeagueModel.fromJson(json))
          .toList();
    } catch (e, st) {
      debugPrint('❌ All leagues fetch error: $e\n$st');
      return [];
    }
  }

  /// Aktif sezonu getirir.
  Future<SeasonModel?> getCurrentSeason() async {
    try {
      final response = await _client
          .from('seasons')
          .select()
          .eq('is_active', true)
          .limit(1)
          .maybeSingle();

      if (response != null) {
        return SeasonModel.fromJson(response);
      }

      return null;
    } catch (e, st) {
      debugPrint('❌ Current season fetch error: $e\n$st');
      return null;
    }
  }

  /// Performans geçmişi — opsiyonel sezon filtresiyle.
  Future<List<Map<String, dynamic>>> getPerformanceHistory({int? seasonId}) async {
    try {
      final params = <String, dynamic>{};
      if (seasonId != null) {
        params['p_season_id'] = seasonId;
      }

      final response = await _client.rpc(
        'get_performance_history',
        params: params,
      );

      if (response is List) {
        return response
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }

      return [];
    } catch (e, st) {
      debugPrint('❌ Performance history fetch error: $e\n$st');
      return [];
    }
  }

  /// Tüm sezonları getirir (sezon seçici için).
  Future<List<SeasonModel>> getAllSeasons() async {
    try {
      final response = await _client
          .from('seasons')
          .select()
          .order('season_number', ascending: false);

      return response
          .map((json) => SeasonModel.fromJson(json))
          .toList();
    } catch (e, st) {
      debugPrint('❌ All seasons fetch error: $e\n$st');
      return [];
    }
  }

  /// Sezon şampiyonluğu rozetleri.
  Future<List<Map<String, dynamic>>> getSeasonChampionBadges() async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) return [];

      final response = await _client.rpc(
        'get_season_champion_badges',
        params: {'p_user_id': userId},
      );

      if (response is List) {
        return response
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }

      return [];
    } catch (e, st) {
      debugPrint('❌ Season champion badges fetch error: $e\n$st');
      return [];
    }
  }

  // ─────────────────────────────────────────────
  // EFOR STORNO (Rollback)
  // ─────────────────────────────────────────────

  /// Efor kaydını storno eder (ters kayıt / negative audit log).
  /// Fiziksel silme işleminden **ÖNCE** çağrılmalıdır.
  ///
  /// [sourceId] — Kaynak kaydın ID'si (water log ID, workout session ID vb.)
  /// [sourceType] — 'workout' | 'timer' | 'water' | 'measurement'
  /// [logId] — Efor log ID'si (opsiyonel, source bilgileri yeterliyse)
  ///
  /// Başarısızlık durumunda [RollbackException] fırlatır.
  Future<void> rollbackEffortLog({
    String? sourceId,
    String? sourceType,
    String? logId,
  }) async {
    try {
      final response = await _client.rpc(
        'rollback_effort_score',
        params: {
          'p_source_id': sourceId,
          'p_source_type': sourceType,
          'p_log_id': logId,
        },
      );

      // JSONB yanıtını kontrol et
      if (response != null && response is Map<String, dynamic>) {
        if (response['success'] == false) {
          final code = response['code'] as String? ?? 'UNKNOWN';
          final message = response['message'] as String? ?? 'Rollback işlemi başarısız.';
          throw RollbackException(code, message);
        }
      }
    } catch (e) {
      if (e is RollbackException) rethrow;
      debugPrint('❌ Rollback RPC Error: $e');
      rethrow;
    }
  }
}

// ═══════════════════════════════════════════════════
// RIVERPOD PROVIDERS
// ═══════════════════════════════════════════════════

/// Lig repository provider
final leagueRepositoryProvider = Provider<LeagueRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return LeagueRepository(client);
});

/// Kullanıcının güncel lig durumu
final leagueStatusProvider = FutureProvider<LeagueStatusModel>((ref) {
  final repository = ref.watch(leagueRepositoryProvider);
  return repository.getUserLeagueStatus();
});

/// Lig liderlik tablosu (güncel hafta)
final leagueLeaderboardProvider = FutureProvider<List<LeaderboardEntryModel>>((ref) async {
  final repository = ref.watch(leagueRepositoryProvider);
  final status = await ref.watch(leagueStatusProvider.future);
  final leagueId = status.league?.id;
  if (leagueId == null) return [];
  return repository.getLeaderboard(leagueId: leagueId);
});

/// Haftalık skor provider (güncel hafta)
final weeklyScoreProvider = FutureProvider<WeeklyScoreModel?>((ref) {
  final repository = ref.watch(leagueRepositoryProvider);
  return repository.getWeeklyScore();
});

/// Performans geçmişi — sezon bazlı
final performanceHistoryProvider = FutureProvider.family<List<Map<String, dynamic>>, int?>((ref, seasonId) {
  final repository = ref.watch(leagueRepositoryProvider);
  return repository.getPerformanceHistory(seasonId: seasonId);
});

/// Tüm sezonlar listesi (sezon seçici için)
final allSeasonsProvider = FutureProvider<List<SeasonModel>>((ref) {
  final repository = ref.watch(leagueRepositoryProvider);
  return repository.getAllSeasons();
});

/// Sezon şampiyonluğu rozetleri
final seasonChampionBadgesProvider = FutureProvider<List<Map<String, dynamic>>>((ref) {
  final repository = ref.watch(leagueRepositoryProvider);
  return repository.getSeasonChampionBadges();
});

