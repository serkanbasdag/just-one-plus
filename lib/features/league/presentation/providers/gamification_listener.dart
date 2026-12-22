// ─────────────────────────────────────────────────────
// Just One+ — Gamification Realtime Listener
//
// Supabase Realtime ile `user_badges` tablosunu dinler.
// Yeni rozet kazanıldığında badge_earned_overlay'i tetikler.
//
// Kullanım:
//   MemberHomeScreen'de initState içinde başlatılır,
//   dispose'da kapatılır.
// ─────────────────────────────────────────────────────

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../badges/data/models/badge_model.dart';
import '../../../badges/presentation/widgets/badge_earned_overlay.dart';

// ═══════════════════════════════════════════════════
// GAMIFICATION LISTENER SERVICE
// ═══════════════════════════════════════════════════

/// Supabase Realtime ile rozet ve lig olaylarını dinler.
/// Yeni rozet geldiğinde `BadgeEarnedOverlay` gösterir.
class GamificationListenerService {
  final SupabaseClient _client;
  final BuildContext Function() _contextGetter;

  /// Yeni rozet kazanıldığında çağrılır — provider invalidation için.
  final VoidCallback? onBadgeEarned;

  RealtimeChannel? _badgeChannel;

  /// Aynı rozet için overlay'in tekrar tetiklenmesini önlemek için
  /// son 60 saniyede gösterilen rozetleri takip eder.
  final Set<String> _recentlyShownBadges = {};

  GamificationListenerService(this._client, this._contextGetter, {this.onBadgeEarned});

  /// Dinlemeyi başlatır — user_badges tablosunu izler.
  void start() {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      debugPrint('❌ [GamificationListener] Kullanıcı oturumu yok, dinleme atlandı.');
      return;
    }

    // Önceki subscription varsa kapat
    stop();

    debugPrint('🎮 [GamificationListener] Realtime dinleme başlatıldı (user: $userId)');

    _badgeChannel = _client
        .channel('gamification:badges:$userId')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'user_badges',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'user_id',
            value: userId,
          ),
          callback: (payload) {
            _handleNewBadge(payload.newRecord);
          },
        )
        .subscribe();
  }

  /// Yeni rozet verisi geldiğinde çağrılır.
  Future<void> _handleNewBadge(Map<String, dynamic> record) async {
    try {
      final badgeId = record['badge_id'] as String?;
      if (badgeId == null) return;

      // Duplikat kontrolü — 60 saniye cooldown
      if (_recentlyShownBadges.contains(badgeId)) {
        debugPrint('🎮 [GamificationListener] Badge $badgeId zaten gösterildi, atlanıyor.');
        return;
      }
      _recentlyShownBadges.add(badgeId);
      Timer(const Duration(seconds: 60), () => _recentlyShownBadges.remove(badgeId));

      // Rozet detaylarını çek (user_badges sadece badge_id tutar)
      final badgeData = await _client
          .from('badges')
          .select()
          .eq('id', badgeId)
          .maybeSingle();

      if (badgeData == null) {
        debugPrint('❌ [GamificationListener] Badge $badgeId bulunamadı.');
        return;
      }

      final badge = BadgeModel.fromJson(badgeData);
      debugPrint('🏅 [GamificationListener] Yeni rozet kazanıldı: ${badge.displayName}');

      // Badge provider'larını invalidate et
      onBadgeEarned?.call();

      // Ana thread'de overlay'i göster
      WidgetsBinding.instance.addPostFrameCallback((_) {
        try {
          final ctx = _contextGetter();
          BadgeEarnedOverlay.show(ctx, badge);
        } catch (e) {
          debugPrint('❌ [GamificationListener] Context erişim hatası: $e');
        }
      });
    } catch (e) {
      debugPrint('❌ [GamificationListener] Badge overlay hatası: $e');
    }
  }

  /// Dinlemeyi durdurur.
  void stop() {
    if (_badgeChannel != null) {
      _client.removeChannel(_badgeChannel!);
      _badgeChannel = null;
      debugPrint('🎮 [GamificationListener] Realtime dinleme durduruldu.');
    }
  }

  /// Kaynakları temizler.
  void dispose() {
    stop();
    _recentlyShownBadges.clear();
  }
}
