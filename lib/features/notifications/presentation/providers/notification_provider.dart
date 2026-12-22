// ─────────────────────────────────────────────────────
// Just One+ — Notification State Management
// StateNotifier + Riverpod providers.
// Pagination + Lazy Loading + Realtime subscription.
// Badge sayısı Supabase'den bir kez çekilir, sonra lokal güncellenir.
// ─────────────────────────────────────────────────────

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/push_notification_service.dart';
import '../../data/models/notification_model.dart';
import '../../data/repositories/notification_repository.dart';

// ─────────────────────────────────────────────────────
// STATE
// ─────────────────────────────────────────────────────

/// Bildirim listesi state'i — yükleme, hata, pagination ve veri durumlarını yönetir.
class NotificationsState {
  final List<AppNotification> notifications;
  final bool isLoading;
  final bool isLoadingMore;
  final bool hasMore;
  final int unreadCount;
  final bool hasNewNotification;
  final String? error;

  const NotificationsState({
    this.notifications = const [],
    this.isLoading = false,
    this.isLoadingMore = false,
    this.hasMore = true,
    this.unreadCount = 0,
    this.hasNewNotification = false,
    this.error,
  });

  NotificationsState copyWith({
    List<AppNotification>? notifications,
    bool? isLoading,
    bool? isLoadingMore,
    bool? hasMore,
    int? unreadCount,
    bool? hasNewNotification,
    String? error,
  }) {
    return NotificationsState(
      notifications: notifications ?? this.notifications,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      hasMore: hasMore ?? this.hasMore,
      unreadCount: unreadCount ?? this.unreadCount,
      hasNewNotification: hasNewNotification ?? this.hasNewNotification,
      error: error,
    );
  }
}

// ─────────────────────────────────────────────────────
// STATE NOTIFIER
// ─────────────────────────────────────────────────────

/// Bildirim CRUD + pagination operasyonlarını yöneten StateNotifier.
/// Realtime subscription ile yeni bildirim geldiğinde banner gösterir.
/// Badge sayısı (unreadCount) ilk yüklemede Supabase'den çekilir,
/// sonrasında lokal state üzerinden artırılır/azaltılır (N+1 sorgu önlemi).
class NotificationsNotifier extends StateNotifier<NotificationsState> {
  final NotificationRepository _repository;

  /// Sayfa başına çekilecek bildirim sayısı.
  static const _pageSize = 20;

  NotificationsNotifier(this._repository) : super(const NotificationsState()) {
    // İlk yüklemede bildirimleri çek ve realtime'ı başlat
    fetchAll();
    _initRealtime();
  }

  // ═══════════════════════════════════════════════════
  // FETCH — İlk Sayfa + Tam Sıfırlama
  // ═══════════════════════════════════════════════════

  /// İlk sayfayı + gerçek okunmamış sayısını Supabase'den çeker.
  /// Pull-to-refresh ve banner'dan "Yeni bildirimleri yükle" için de kullanılır.
  /// Listeyi tamamen sıfırlar.
  /// NOT: getUnreadCount() sadece burada çağrılır — N+1 sorgu problemi önlenir.
  Future<void> fetchAll() async {
    state = state.copyWith(
      isLoading: true,
      error: null,
      hasNewNotification: false,
    );

    try {
      // İlk sayfa + unread count paralel çekilir — tek roundtrip
      final results = await Future.wait([
        _repository.fetchNotifications(from: 0, to: _pageSize - 1),
        _repository.getUnreadCount(),
      ]);

      final notifications = results[0] as List<AppNotification>;
      final unreadCount = results[1] as int;

      if (mounted) {
        state = state.copyWith(
          notifications: notifications,
          isLoading: false,
          hasMore: notifications.length >= _pageSize,
          unreadCount: unreadCount,
        );
      }
    } catch (e) {
      debugPrint('[NotificationsNotifier] fetchAll hatası: $e');
      if (mounted) {
        state = state.copyWith(
          isLoading: false,
          error: 'Bildirimler yüklenemedi',
        );
      }
    }

    // Native badge'ı senkronize et
    _syncNativeBadge();
  }

  // ═══════════════════════════════════════════════════
  // FETCH MORE — Sonraki Sayfa (Lazy Loading)
  // ═══════════════════════════════════════════════════

  /// Sonraki sayfayı çeker ve mevcut listeye ekler.
  /// Offset olarak `state.notifications.length` kullanılır —
  /// silinen bildirimler otomatik olarak hesaba katılır.
  /// getUnreadCount() ÇAĞRILMAZ — lokal state yeterlidir.
  Future<void> fetchMore() async {
    if (state.isLoadingMore || !state.hasMore) return;

    state = state.copyWith(isLoadingMore: true);

    try {
      final from = state.notifications.length;
      final to = from + _pageSize - 1;

      final newNotifications = await _repository.fetchNotifications(
        from: from,
        to: to,
      );

      if (mounted) {
        state = state.copyWith(
          notifications: [...state.notifications, ...newNotifications],
          isLoadingMore: false,
          hasMore: newNotifications.length >= _pageSize,
        );
      }
    } catch (e) {
      debugPrint('[NotificationsNotifier] fetchMore hatası: $e');
      if (mounted) {
        state = state.copyWith(isLoadingMore: false);
      }
    }
  }

  // ═══════════════════════════════════════════════════
  // OKUNDU İŞARETLEME
  // ═══════════════════════════════════════════════════

  /// Tekli bildirimi okundu/okunmamış olarak toggle eder.
  /// unreadCount lokal olarak güncellenir (Supabase sorgusu yapılmaz).
  Future<void> toggleRead(String notificationId) async {
    // Mevcut bildirimi bul
    final index = state.notifications.indexWhere((n) => n.id == notificationId);
    if (index == -1) return;

    final current = state.notifications[index];
    final newReadStatus = !current.isRead;
    final previousUnreadCount = state.unreadCount;

    // Optimistic UI güncelleme
    final updated = List<AppNotification>.from(state.notifications);
    updated[index] = current.copyWith(isRead: newReadStatus);

    // Lokal unread count güncelleme
    final delta = newReadStatus ? -1 : 1;
    final newUnreadCount = (previousUnreadCount + delta).clamp(0, 999999);

    state = state.copyWith(
      notifications: updated,
      unreadCount: newUnreadCount,
    );

    try {
      if (newReadStatus) {
        await _repository.markAsRead(notificationId);
      }
      // Not: Okunmamış yapma (is_read = false) API'si şu an yok,
      // optimistic güncelleme yeterli. İleride gerekirse eklenebilir.
    } catch (e) {
      // Hata durumunda geri al
      debugPrint('[NotificationsNotifier] toggleRead hatası: $e');
      final reverted = List<AppNotification>.from(state.notifications);
      reverted[index] = current;
      if (mounted) {
        state = state.copyWith(
          notifications: reverted,
          unreadCount: previousUnreadCount,
        );
      }
    }

    // Native badge'ı senkronize et
    _syncNativeBadge();
  }

  /// Tekli bildirimi okundu olarak işaretler (toggle değil, sadece okundu).
  /// unreadCount lokal olarak azaltılır.
  ///
  /// Bildirim lokal listede yoksa (cold start, fetchAll henüz çalışmadı)
  /// sadece DB'ye okundu isteği atar — lokal state matematiği yapmaz.
  /// Sonraki fetchAll doğru unreadCount'u DB'den çekecektir.
  Future<void> markAsRead(String notificationId) async {
    final index = state.notifications.indexWhere((n) => n.id == notificationId);

    // ── Bildirim lokal listede yok (cold start / henüz fetchAll çalışmadı) ──
    // Sadece DB'ye okundu isteği at — lokal state matematiği yapma.
    // Race condition önlemi: fetchAll taze unreadCount'u DB'den çekecek.
    if (index == -1) {
      try {
        await _repository.markAsRead(notificationId);
        debugPrint('[NotificationsNotifier] markAsRead (remote-only): $notificationId');
      } catch (e) {
        debugPrint('[NotificationsNotifier] markAsRead (remote-only) hatası: $e');
      }
      return;
    }

    final current = state.notifications[index];
    if (current.isRead) return; // Zaten okunmuş

    final previousUnreadCount = state.unreadCount;

    // Optimistic UI güncelleme
    final updated = List<AppNotification>.from(state.notifications);
    updated[index] = current.copyWith(isRead: true);
    final newUnreadCount = (previousUnreadCount - 1).clamp(0, 999999);

    state = state.copyWith(
      notifications: updated,
      unreadCount: newUnreadCount,
    );

    try {
      await _repository.markAsRead(notificationId);
    } catch (e) {
      // Hata durumunda geri al
      debugPrint('[NotificationsNotifier] markAsRead hatası: $e');
      final reverted = List<AppNotification>.from(state.notifications);
      reverted[index] = current;
      if (mounted) {
        state = state.copyWith(
          notifications: reverted,
          unreadCount: previousUnreadCount,
        );
      }
    }

    // Native badge'ı senkronize et
    _syncNativeBadge();
  }

  /// Tüm bildirimleri toplu okundu işaretler.
  /// GÜVENLİ RPC — auth.uid() kullanır.
  /// unreadCount sıfırlanır.
  Future<void> markAllAsRead() async {
    // Optimistic UI güncelleme
    final previous = state.notifications;
    final previousUnreadCount = state.unreadCount;
    final updated = state.notifications
        .map((n) => n.copyWith(isRead: true))
        .toList();
    state = state.copyWith(
      notifications: updated,
      unreadCount: 0,
    );

    try {
      await _repository.markAllAsRead();
    } catch (e) {
      // Hata durumunda geri al
      debugPrint('[NotificationsNotifier] markAllAsRead hatası: $e');
      if (mounted) {
        state = state.copyWith(
          notifications: previous,
          unreadCount: previousUnreadCount,
        );
      }
    }

    // Tüm bildirimler okundu — badge'ı sıfırla
    _syncNativeBadge();
  }

  // ═══════════════════════════════════════════════════
  // SİLME
  // ═══════════════════════════════════════════════════

  /// Bildirimi soft-delete ile siler (deleted_at set eder, satır korunur).
  /// Başarılıysa `true`, hata olursa `false` döner — UI SnackBar için.
  /// Silinen bildirim okunmamışsa unreadCount lokal olarak azaltılır.
  ///
  /// OFFSET KAYMASI ÖNLEMİ: Sonraki fetchMore() çağrısı
  /// `state.notifications.length` değerini offset olarak kullanır.
  /// Silinen bildirim lokal listeden çıkarıldığı için offset
  /// otomatik olarak doğru değere kayar — ek hesaplama gerekmez.
  Future<bool> delete(String notificationId) async {
    // Silinecek bildirimi bul (okunmamış mı kontrolü için)
    final deletedNotification = state.notifications
        .where((n) => n.id == notificationId)
        .firstOrNull;

    // Önceki state'i kaydet (hata durumunda geri almak için)
    final previous = state.notifications;
    final previousUnreadCount = state.unreadCount;

    // Optimistic UI güncelleme
    final updated = state.notifications
        .where((n) => n.id != notificationId)
        .toList();

    // Silinen bildirim okunmamışsa unreadCount azalt
    final newUnreadCount =
        (deletedNotification != null && !deletedNotification.isRead)
            ? (previousUnreadCount - 1).clamp(0, 999999)
            : previousUnreadCount;

    state = state.copyWith(
      notifications: updated,
      unreadCount: newUnreadCount,
    );

    try {
      await _repository.deleteNotification(notificationId);
      // Silme sonrası badge'ı senkronize et
      _syncNativeBadge();
      return true;
    } catch (e) {
      // Hata durumunda geri al
      debugPrint('[NotificationsNotifier] delete hatası: $e');
      if (mounted) {
        state = state.copyWith(
          notifications: previous,
          unreadCount: previousUnreadCount,
        );
      }
      // Silme sonrası badge'ı senkronize et
      _syncNativeBadge();
      return false;
    }
  }

  // ═══════════════════════════════════════════════════
  // REALTIME — Offset Kayması Önlemli
  // ═══════════════════════════════════════════════════

  /// Supabase Realtime subscription başlatır.
  /// Yeni bildirim geldiğinde listeyi manipüle etmek yerine
  /// "Yeni bildirimleriniz var" banner'ı gösterir.
  /// Bu yaklaşım, pagination offset kaymasını önler.
  void _initRealtime() {
    _repository.subscribeToNewNotifications((notification) {
      if (mounted) {
        // unreadCount lokal artır + banner göster
        state = state.copyWith(
          hasNewNotification: true,
          unreadCount: state.unreadCount + 1,
        );
        // Native badge'ı güncelle
        _syncNativeBadge();
      }
    });
  }

  /// "Yeni bildirimleriniz var" banner'ına tıklandığında çağrılır.
  /// Listeyi tamamen sıfırlayarak en güncel verileri çeker.
  Future<void> loadNewNotifications() async {
    await fetchAll();
  }

  @override
  void dispose() {
    _repository.dispose();
    super.dispose();
  }

  // ═══════════════════════════════════════════════════
  // NATIVE BADGE SENKRONİZASYONU
  // ═══════════════════════════════════════════════════

  /// Uygulama ikonu badge'ını mevcut unreadCount ile senkronize eder.
  /// Her state değişikliğinden sonra çağrılır.
  void _syncNativeBadge() {
    final count = state.unreadCount;
    PushNotificationService().updateBadge(count);
  }
}

// ─────────────────────────────────────────────────────
// PROVIDERS
// ─────────────────────────────────────────────────────

/// Bildirim listesi + CRUD operasyonları provider'ı.
final notificationsProvider =
    StateNotifierProvider<NotificationsNotifier, NotificationsState>((ref) {
  final repository = ref.read(notificationRepositoryProvider);
  return NotificationsNotifier(repository);
});

/// Okunmamış bildirim sayısı — AppBar badge için.
/// Supabase'den ilk yüklemede çekilen ve sonrasında lokal güncellenen
/// gerçek toplam okunmamış sayısını kullanır.
final unreadNotificationCountProvider = Provider<int>((ref) {
  final state = ref.watch(notificationsProvider);
  return state.unreadCount;
});
