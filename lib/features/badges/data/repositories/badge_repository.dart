// ─────────────────────────────────────────────────────
// Just One+ — Badge Repository
// ─────────────────────────────────────────────────────

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/network/supabase_client_provider.dart';
import '../models/badge_model.dart';

/// Rozet işlemleri için repository sınıfı.
class BadgeRepository {
  final SupabaseClient _client;

  BadgeRepository(this._client);

  /// Tüm rozetleri getirir.
  Future<List<BadgeModel>> getAllBadges() async {
    try {
      final response = await _client
          .from('badges')
          .select()
          .eq('is_active', true)
          .order('sort_order', ascending: true);

      return response
          .map((json) => BadgeModel.fromJson(json))
          .toList();
    } catch (e) {
      debugPrint('❌ All badges fetch error: $e');
      return [];
    }
  }

  /// Kullanıcının kazandığı rozetleri getirir.
  Future<List<UserBadgeModel>> getUserBadges() async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) return [];

      final response = await _client
          .from('user_badges')
          .select('*, badges(*)')
          .eq('user_id', userId)
          .order('earned_at', ascending: false);

      return response
          .map((json) => UserBadgeModel.fromJson(json))
          .toList();
    } catch (e) {
      debugPrint('❌ User badges fetch error: $e');
      return [];
    }
  }

  /// Kullanıcının rozet sayısını getirir.
  Future<int> getUserBadgeCount() async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) return 0;

      final response = await _client
          .from('user_badges')
          .select('id')
          .eq('user_id', userId)
          .count(CountOption.exact);

      return response.count;
    } catch (e) {
      debugPrint('❌ User badge count error: $e');
      return 0;
    }
  }

  /// En son kazanılan rozeti getirir.
  Future<UserBadgeModel?> getRecentBadge() async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) return null;

      final response = await _client
          .from('user_badges')
          .select('*, badges(*)')
          .eq('user_id', userId)
          .order('earned_at', ascending: false)
          .limit(1)
          .maybeSingle();

      if (response != null) {
        return UserBadgeModel.fromJson(response);
      }

      return null;
    } catch (e) {
      debugPrint('❌ Recent badge fetch error: $e');
      return null;
    }
  }
}

// ═══════════════════════════════════════════════════
// RIVERPOD PROVIDERS
// ═══════════════════════════════════════════════════

/// Rozet repository provider
final badgeRepositoryProvider = Provider<BadgeRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return BadgeRepository(client);
});

/// Tüm aktif rozetler
final allBadgesProvider = FutureProvider<List<BadgeModel>>((ref) {
  final repository = ref.watch(badgeRepositoryProvider);
  return repository.getAllBadges();
});

/// Kullanıcının kazandığı rozetler
final userBadgesProvider = FutureProvider<List<UserBadgeModel>>((ref) {
  final repository = ref.watch(badgeRepositoryProvider);
  return repository.getUserBadges();
});

/// Kullanıcının son kazandığı rozet
final recentBadgeProvider = FutureProvider<UserBadgeModel?>((ref) {
  final repository = ref.watch(badgeRepositoryProvider);
  return repository.getRecentBadge();
});
