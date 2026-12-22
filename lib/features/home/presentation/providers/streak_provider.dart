// ─────────────────────────────────────────────────────
// Just One+ — Streak Provider
// Supabase RPC: get_user_streak üzerinden
// ardışık antrenman günü sayısı.
// ─────────────────────────────────────────────────────

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/supabase_client_provider.dart';

// ═══════════════════════════════════════════════════
// STREAK RESULT MODEL
// ═══════════════════════════════════════════════════

/// Kullanıcının ardışık antrenman seri bilgisi.
class StreakResult {
  final int currentStreak;
  final bool hasTrainedToday;

  const StreakResult({
    required this.currentStreak,
    required this.hasTrainedToday,
  });

  /// Seri verisi yoksa / hata durumu.
  static const empty = StreakResult(currentStreak: 0, hasTrainedToday: false);
}

// ═══════════════════════════════════════════════════
// RIVERPOD PROVIDER
// ═══════════════════════════════════════════════════

/// Kullanıcının mevcut ardışık antrenman serisini çeker.
/// workout_sessions + timer_sessions'dan UNION ile hesaplanır.
final streakProvider = FutureProvider<StreakResult>((ref) async {
  final client = ref.read(supabaseClientProvider);
  final userId = client.auth.currentUser?.id;
  if (userId == null) {
    debugPrint('🔥 [streakProvider] userId == null → empty döndürülüyor');
    return StreakResult.empty;
  }

  debugPrint('🔥 [streakProvider] Streak çekiliyor → userId: ${userId.substring(0, 8)}...');

  try {
    final response = await client.rpc(
      'get_user_streak',
      params: {'p_user_id': userId},
    );

    if (response is List && response.isNotEmpty) {
      final row = response.first as Map<String, dynamic>;
      final result = StreakResult(
        currentStreak: (row['current_streak'] as num?)?.toInt() ?? 0,
        hasTrainedToday: row['has_trained_today'] as bool? ?? false,
      );
      debugPrint('🔥 [streakProvider] Streak yüklendi → seri: ${result.currentStreak}, bugün: ${result.hasTrainedToday}');
      return result;
    }
    debugPrint('🔥 [streakProvider] Streak verisi boş → empty döndürülüyor');
    return StreakResult.empty;
  } catch (e) {
    debugPrint('❌ [streakProvider] Streak fetch error: $e');
    return StreakResult.empty;
  }
});
