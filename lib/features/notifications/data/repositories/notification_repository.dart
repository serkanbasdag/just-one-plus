// ─────────────────────────────────────────────────────
// Just One+ — Notification Repository
// Supabase CRUD operasyonları + Realtime subscription.
// RLS ile güvenli — sadece auth.uid() verileri döner.
// Soft-delete: Silme işlemi deleted_at timestamp ile yapılır,
// satır DB'de kalır → cockpit batch istatistikleri korunur.
// ─────────────────────────────────────────────────────

import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/notification_model.dart';

/// Notification repository provider — singleton.
final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  return NotificationRepository(Supabase.instance.client);
});

/// Bildirim CRUD + Realtime operasyonlarını yöneten repository.
class NotificationRepository {
  final SupabaseClient _client;
  RealtimeChannel? _realtimeChannel;

  NotificationRepository(this._client);

  // ── Tablo adı sabiti ──
  static const _table = 'notifications';

  /// Bildirimleri sayfalı olarak created_at DESC sırayla çeker.
  /// [from] ve [to] Supabase `.range()` parametreleri (0-indexed, inclusive).
  /// Varsayılan: ilk 20 bildirimi getirir.
  /// GÜVENLİK: Defence-in-depth — RLS'ye ek olarak user_id filtresi.
  Future<List<AppNotification>> fetchNotifications({
    int from = 0,
    int to = 19,
  }) async {
    try {
      // ── Auth guard ──
      final userId = _client.auth.currentUser?.id;
      if (userId == null) return [];

      final response = await _client
          .from(_table)
          .select()
          .eq('user_id', userId)           // ✅ Defence-in-depth filtre
          .isFilter('deleted_at', null)         // ✅ Soft-delete filtre
          .order('created_at', ascending: false)
          .range(from, to);

      return (response as List)
          .map((json) => AppNotification.fromMap(json as Map<String, dynamic>))
          .toList();
    } catch (e, stack) {
      debugPrint('[NotificationRepository] fetchNotifications hatası: $e');
      debugPrint('[NotificationRepository] Stack: $stack');
      return [];
    }
  }

  /// Okunmamış bildirim sayısını döner.
  /// GÜVENLİK: Defence-in-depth — RLS'ye ek olarak user_id filtresi.
  Future<int> getUnreadCount() async {
    try {
      // ── Auth guard ──
      final userId = _client.auth.currentUser?.id;
      if (userId == null) return 0;

      final response = await _client
          .from(_table)
          .select()
          .eq('user_id', userId)           // ✅ Defence-in-depth filtre
          .eq('is_read', false)
          .isFilter('deleted_at', null)         // ✅ Soft-delete filtre
          .count(CountOption.exact);

      return response.count;
    } catch (e) {
      debugPrint('[NotificationRepository] getUnreadCount hatası: $e');
      return 0;
    }
  }

  /// Tekli bildirimi okundu olarak işaretler.
  /// GÜVENLİK: Defence-in-depth — user_id filtresi.
  Future<void> markAsRead(String notificationId) async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) return;

      await _client
          .from(_table)
          .update({'is_read': true})
          .eq('id', notificationId)
          .eq('user_id', userId);           // ✅ IDOR koruması
    } catch (e) {
      debugPrint('[NotificationRepository] markAsRead hatası: $e');
      rethrow;
    }
  }

  /// Tüm bildirimleri okundu işaretler.
  /// GÜVENLİ RPC — auth.uid() kullanır, parametre almaz.
  Future<void> markAllAsRead() async {
    try {
      await _client.rpc('mark_all_notifications_read');
    } catch (e) {
      debugPrint('[NotificationRepository] markAllAsRead hatası: $e');
      rethrow;
    }
  }

  /// Bildirimi soft-delete ile siler (deleted_at timestamp set eder).
  /// Satır DB'de kalır → cockpit batch istatistikleri korunur.
  /// GÜVENLİK: SECURITY DEFINER RPC — auth.uid() ile IDOR korumalı.
  /// NOT: Doğrudan .update() kullanmıyoruz çünkü SELECT RLS policy'si
  /// (deleted_at IS NULL filtresi) UPDATE sonrası row'u görünmez kılarak
  /// postgrest-dart istemcisinde exception'a neden oluyordu.
  Future<void> deleteNotification(String notificationId) async {
    try {
      await _client.rpc('soft_delete_notification', params: {
        'p_notification_id': notificationId,
      });
    } catch (e) {
      debugPrint('[NotificationRepository] deleteNotification hatası: $e');
      rethrow;
    }
  }

  /// Supabase Realtime ile yeni bildirim INSERT event'ini dinler.
  /// Her yeni bildirimde [onNewNotification] callback çağrılır.
  ///
  /// Kullanım:
  /// ```dart
  /// repository.subscribeToNewNotifications((notification) {
  ///   // state'e ekle
  /// });
  /// ```
  void subscribeToNewNotifications(
    void Function(AppNotification notification) onNewNotification,
  ) {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      debugPrint('[NotificationRepository] Realtime: Kullanıcı oturumu yok, subscription atlandı.');
      return;
    }

    // Önceki subscription varsa kapat
    _disposeChannel();

    _realtimeChannel = _client
        .channel('notifications:$userId')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: _table,
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'user_id',
            value: userId,
          ),
          callback: (payload) {
            try {
              final newRecord = payload.newRecord;
              if (newRecord.isNotEmpty) {
                final notification = AppNotification.fromMap(newRecord);
                onNewNotification(notification);
              }
            } catch (e) {
              debugPrint('[NotificationRepository] Realtime parse hatası: $e');
            }
          },
        )
        .subscribe();
  }

  /// Realtime channel'ı kapatır.
  void _disposeChannel() {
    if (_realtimeChannel != null) {
      _client.removeChannel(_realtimeChannel!);
      _realtimeChannel = null;
    }
  }

  /// Repository'yi temizler — Realtime subscription'ı kapatır.
  void dispose() {
    _disposeChannel();
  }
}
