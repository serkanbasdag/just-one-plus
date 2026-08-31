// ─────────────────────────────────────────────────────
// Just One+ — Profile Stats Repository
// Supabase RPC: get_profile_stats üzerinden aggregate
// antrenman istatistikleri + currentProfile provider.
// ─────────────────────────────────────────────────────

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/network/supabase_client_provider.dart';

// Re-export: UserProfile modeli ayrı dosyaya taşındı.
// Mevcut import'lar kırılmasın.
import 'models/user_profile.dart';
export 'models/user_profile.dart';

// ═══════════════════════════════════════════════════
// PROFILE STATS MODEL
// ═══════════════════════════════════════════════════

/// Kullanıcının toplam antrenman istatistiklerini temsil eder.
/// Veriler `workout_sessions` tablosundan aggregate edilir.
class ProfileStats {
  final int totalWorkouts;
  final int totalCalories;
  final int totalDurationMinutes;

  const ProfileStats({
    this.totalWorkouts = 0,
    this.totalCalories = 0,
    this.totalDurationMinutes = 0,
  });

  /// Boş istatistik — henüz antrenman yapılmamış.
  static const empty = ProfileStats();
}


// ═══════════════════════════════════════════════════
// PROFILE STATS REPOSITORY
// ═══════════════════════════════════════════════════

/// Profil istatistiklerini Supabase RPC üzerinden çeken repository.
class ProfileStatsRepository {
  final SupabaseClient _client;

  const ProfileStatsRepository(this._client);

  /// Kullanıcının toplam antrenman istatistiklerini getirir.
  /// RPC: `get_profile_stats`
  Future<ProfileStats> getStats(String userId) async {
    try {
      final response = await _client.rpc(
        'get_profile_stats',
        params: {'p_user_id': userId},
      );

      if (response is List && response.isNotEmpty) {
        final row = response.first as Map<String, dynamic>;
        return ProfileStats(
          totalWorkouts: (row['total_workouts'] as num?)?.toInt() ?? 0,
          totalCalories: (row['total_calories'] as num?)?.toInt() ?? 0,
          totalDurationMinutes: (row['total_duration_minutes'] as num?)?.toInt() ?? 0,
        );
      }
      return ProfileStats.empty;
    } catch (e) {
      debugPrint('❌ ProfileStats fetch error: $e');
      return ProfileStats.empty;
    }
  }

  /// Kullanıcı profil bilgilerini çeker.
  Future<UserProfile> getProfile(String userId) async {
    try {
      final response = await _client
          .from('profiles')
          .select()
          .eq('id', userId)
          .maybeSingle();

      if (response == null) return UserProfile.placeholder;
      return UserProfile.fromJson(response);
    } catch (e) {
      debugPrint('❌ UserProfile fetch error: $e');
      return UserProfile.placeholder;
    }
  }

  /// Gizlilik ayarını günceller.
  Future<bool> updatePrivacy(String userId, bool isEnabled) async {
    try {
      await _client
          .from('profiles')
          .update({'is_privacy_enabled': isEnabled})
          .eq('id', userId);
      debugPrint('✅ Privacy updated: $isEnabled');
      return true;
    } catch (e) {
      debugPrint('❌ Privacy update error: $e');
      return false;
    }
  }

  /// Birim tercihlerini günceller.
  /// Ayarlar ekranından çağrılır.
  Future<bool> updateUnitPreferences(
    String userId, {
    String? weightUnit,
    String? distanceUnit,
  }) async {
    try {
      final updates = <String, dynamic>{};
      if (weightUnit != null) updates['weight_unit'] = weightUnit;
      if (distanceUnit != null) updates['distance_unit'] = distanceUnit;
      if (updates.isEmpty) return true;

      await _client
          .from('profiles')
          .update(updates)
          .eq('id', userId);
      debugPrint('✅ Unit preferences updated: $updates');
      return true;
    } catch (e) {
      debugPrint('❌ Unit preferences update error: $e');
      return false;
    }
  }
}

// ═══════════════════════════════════════════════════
// RIVERPOD PROVIDERS
// ═══════════════════════════════════════════════════

/// Repository provider.
final profileStatsRepositoryProvider = Provider<ProfileStatsRepository>((ref) {
  final client = ref.read(supabaseClientProvider);
  return ProfileStatsRepository(client);
});

/// Mevcut kullanıcının profil bilgileri.
/// Auth state değiştiğinde (login/logout) otomatik yeniden fetch eder.
final currentProfileProvider = FutureProvider<UserProfile>((ref) async {
  // ref.watch: Auth state değişince provider otomatik yeniden tetiklenir.
  final user = ref.watch(currentUserProvider);
  if (user == null) {
    debugPrint('📊 [currentProfileProvider] user == null → placeholder döndürülüyor');
    return UserProfile.placeholder;
  }
  debugPrint('📊 [currentProfileProvider] Profil çekiliyor → userId: ${user.id.substring(0, 8)}...');
  final profile = await ref.read(profileStatsRepositoryProvider).getProfile(user.id);
  debugPrint('📊 [currentProfileProvider] Profil yüklendi → ${profile.fullName}');
  return profile;
});

/// Mevcut kullanıcının antrenman istatistikleri.
/// ref.watch ile auth state değişimlerinde otomatik yeniden fetch eder.
final profileStatsProvider = FutureProvider<ProfileStats>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) {
    debugPrint('📊 [profileStatsProvider] user == null → empty döndürülüyor');
    return ProfileStats.empty;
  }
  debugPrint('📊 [profileStatsProvider] Stats çekiliyor → userId: ${user.id.substring(0, 8)}...');
  final stats = await ref.read(profileStatsRepositoryProvider).getStats(user.id);
  debugPrint('📊 [profileStatsProvider] Stats yüklendi → workouts: ${stats.totalWorkouts}, cal: ${stats.totalCalories}, dur: ${stats.totalDurationMinutes}dk');
  return stats;
});

/// Kullanıcının kilosunu (kg) user_stats tablosundan çeker.
/// Riverpod cache sayesinde ekran açıldığında anında hazır olur.
/// Race condition önlemi: Async fetch yerine cached provider.
final userWeightProvider = FutureProvider<double>((ref) async {
  final client = ref.read(supabaseClientProvider);
  final user = ref.watch(currentUserProvider);
  if (user == null) return 70.0;

  try {
    final row = await client
        .from('user_stats')
        .select('weight_kg')
        .eq('user_id', user.id)
        .maybeSingle();
    return (row?['weight_kg'] as num?)?.toDouble() ?? 70.0;
  } catch (_) {
    return 70.0;
  }
});
