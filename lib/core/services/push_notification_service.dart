// ─────────────────────────────────────────────────────
// Just One+ — Push Notification Service
// Firebase Cloud Messaging (FCM) entegrasyonu.
// İzin alma, token yönetimi ve Supabase'e kaydetme.
//
// v2 — Production Hardening:
//  - Tüm debugPrint → AppLogger ile değiştirildi.
//    Release modda string interpolation maliyeti sıfır.
//
// iOS Token Akışı:
//   1. requestPermission() → iOS izin dialogu
//   2. APNs token bekleme (retry loop, 5 deneme × 2sn)
//   3. getToken() → FCM token
//   4. Supabase device_tokens → UPSERT (duplicate-check)
//   5. onTokenRefresh listener → otomatik yenileme
//
// Ziyaretçi Desteği:
//   - user_id null olsa bile token device_tokens tablosuna yazılır.
//   - Login → user_id güncellenir, Logout → user_id = null.
// ─────────────────────────────────────────────────────

import 'dart:async';
import 'dart:io';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_app_badger/flutter_app_badger.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app/router.dart';
import '../utils/app_logger.dart';

/// FCM arka plan mesaj handler'ı — top-level fonksiyon olmalıdır.
/// Widget tree dışında çalışır, sadece veri işleme yapılabilir.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  AppLogger.info(() => '🔔 [FCM] Arka plan bildirimi alındı.');
  // Not: Burada ağır iş yapılmamalı. Gerekirse local DB'ye yazılabilir.
}

/// Bildirim tıklandığında notification_id ile çağrılan callback tipi.
/// App katmanından (Riverpod erişimli) register edilir.
typedef NotificationTapCallback = void Function(String notificationId);

/// Firebase Cloud Messaging servis sınıfı.
/// Bildirim izni, token yönetimi ve foreground yakalayıcılarını barındırır.
class PushNotificationService {
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final SupabaseClient _supabase = Supabase.instance.client;

  /// Son başarıyla Supabase'e kaydedilmiş FCM token.
  /// Aynı token tekrar geldiğinde gereksiz UPDATE atılmasını engeller.
  String? _lastSavedToken;

  /// Servisin tek instance'ı — lazy singleton.
  static final PushNotificationService _instance =
      PushNotificationService._internal();

  factory PushNotificationService() => _instance;
  PushNotificationService._internal();

  /// Servisin initialize edilip edilmediğini takip eder.
  /// Birden fazla initialize() çağrısında duplicate listener'ları önler.
  /// (main.dart ve auth_provider.dart'tan çağrılabilir.)
  bool _isInitialized = false;

  /// Devam eden initialize() işlemini takip eden Future (Race condition guard).
  Future<void>? _initFuture;

  /// Cold start (terminated) durumunda bildirimden gelen route.
  /// Router henüz hazır olmadığında burada saklanır,
  /// SplashScreen geçişinde [consumePendingRoute] ile tüketilir.
  static String? _pendingNotificationRoute;

  /// Cold start durumunda bildirimden gelen notification_id.
  /// Provider henüz hazır olmadığında burada saklanır,
  /// SplashScreen geçişinde [consumePendingNotificationId] ile tüketilir.
  static String? _pendingNotificationId;

  /// Background tap'lerde markAsRead tetiklemek için callback.
  /// App katmanından (Riverpod erişimli) [registerTapCallback] ile set edilir.
  static NotificationTapCallback? _onNotificationTapped;

  // ═══════════════════════════════════════════════════
  // ANA BAŞLATMA
  // ═══════════════════════════════════════════════════

  /// Push notification servisini başlatır.
  /// Auth olan kullanıcı varsa token alır ve Supabase'e kaydeder.
  /// Foreground ve token yenileme dinleyicilerini kurar.
  Future<void> initialize() async {
    // ── Duplicate guard: Tekrar başlatmayı önle ──
    if (_isInitialized) {
      AppLogger.info(() => 'ℹ️ [FCM] Servis zaten başlatılmış — tekrar başlatma atlanıyor.');
      return;
    }

    // ── Race condition guard: Devam eden başlatma varsa onu bekle ──
    if (_initFuture != null) {
      AppLogger.info(() => '⏳ [FCM] Servis başlatma işlemi sürüyor — senkronizasyon bekleniyor.');
      await _initFuture;
      return;
    }

    final completer = Completer<void>();
    _initFuture = completer.future;

    try {
      AppLogger.info(() => '─────────────────────────────────────────');
      AppLogger.info(() => '🔔 [FCM] Push notification servisi başlatılıyor...');

      // ── Adım 1: Bildirim izni iste ──
      final permissionGranted = await _requestPermission();
      if (!permissionGranted) {
        AppLogger.info(() => '🚫 [FCM] Bildirim izni verilmedi — servis durduruluyor.');
        _isInitialized = false;
        completer.complete();
        return;
      }

      // ── Adım 2: FCM token al ve Supabase'e kaydet ──
      await _getAndSaveToken();

      // ── Adım 3: Foreground bildirim ayarları ──
      _configureForegroundNotification();

      // ── Adım 4: Foreground mesaj dinleyicisi ──
      _setupForegroundListener();

      // ── Adım 5: Token yenileme dinleyicisi ──
      _setupTokenRefreshListener();

      // ── Adım 6: Bildirime tıklama ile açma dinleyicisi ──
      _setupNotificationTapListener();

      _isInitialized = true;
      AppLogger.info(() => '✅ [FCM] Push notification servisi başarıyla başlatıldı.');
      AppLogger.info(() => '─────────────────────────────────────────');
      completer.complete();
    } catch (e) {
      AppLogger.warn(() => '[FCM] Servis başlatma sırasında genel bir hata oluştu.');
      completer.complete();
    } finally {
      _initFuture = null;
    }
  }

  // ═══════════════════════════════════════════════════
  // İZİN YÖNETİMİ
  // ═══════════════════════════════════════════════════

  /// Bildirim izni ister. true → izin verildi, false → reddedildi.
  /// iOS'ta açık izin dialogu gösterir.
  /// Android 13+ (API 33) için de izin gerekir.
  Future<bool> _requestPermission() async {
    AppLogger.info(() => '🔐 [FCM] Bildirim izni isteniyor...');

    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,       // Kesin izin iste, geçici değil
      announcement: false,
      carPlay: false,
      criticalAlert: false,
    );

    final status = settings.authorizationStatus;
    AppLogger.info(() => '🔐 [FCM] Bildirim izni durumu güncellendi.');

    return status == AuthorizationStatus.authorized ||
           status == AuthorizationStatus.provisional;
  }

  // ═══════════════════════════════════════════════════
  // TOKEN YÖNETİMİ
  // ═══════════════════════════════════════════════════

  /// iOS üzerinde APNs token'ın hazır olmasını bekler.
  /// APNs token hazır olmadan FCM getToken() çağrıldığında
  /// 'apns-token-not-set' hatası oluşmasını engeller.
  Future<bool> _waitForApnsToken({
    int maxRetries = 8,
    Duration retryDelay = const Duration(seconds: 1),
  }) async {
    if (!Platform.isIOS) return true;

    AppLogger.info(() => '🍎 [FCM] iOS APNs token kontrol ediliyor...');

    for (int attempt = 1; attempt <= maxRetries; attempt++) {
      try {
        final apnsToken = await _messaging.getAPNSToken();
        if (apnsToken != null && apnsToken.isNotEmpty) {
          AppLogger.info(() => '✅ [FCM] APNs token hazır.');
          return true;
        }
      } catch (_) {
        // Hata durumunda yeniden dene
      }

      if (attempt < maxRetries) {
        AppLogger.info(() => '⏳ [FCM] APNs token bekleniyor ($attempt/$maxRetries)...');
        await Future.delayed(retryDelay);
      }
    }

    AppLogger.warn(() => '[FCM] APNs token belirlenen sürede hazır olmadı.');
    return false;
  }

  /// FCM token'ı alır ve Supabase profiles tablosuna kaydeder.
  Future<void> _getAndSaveToken() async {
    // ── iOS: APNs token hazırlığı ──
    if (Platform.isIOS) {
      final apnsReady = await _waitForApnsToken();
      if (!apnsReady) {
        AppLogger.warn(() => '[FCM] APNs token hazır olmadığı için FCM token alma işlemi ertelendi.');
        return;
      }
    }

    // ── FCM token al ──
    try {
      AppLogger.info(() => '🔑 [FCM] FCM token alınıyor...');
      final fcmToken = await _messaging.getToken();

      if (fcmToken != null && fcmToken.isNotEmpty) {
        AppLogger.info(() => '🔑 [FCM] FCM token başarıyla alındı.');
        await _saveTokenToSupabase(fcmToken);
      } else {
        AppLogger.warn(() => '[FCM] FCM token null döndü — token alınamadı.');
      }
    } catch (_) {
      AppLogger.warn(() => '[FCM] FCM token alınamadı.');
    }
  }

  /// FCM token'ı Supabase'deki `device_tokens` tablosuna UPSERT eder.
  ///
  /// Ziyaretçi desteği: user_id null olsa bile token kaydedilir.
  /// Duplicate-check: Token daha önce kaydedilmişse ve aynıysa
  /// gereksiz UPSERT atılmaz — ağ trafiğini ve DB yükünü azaltır.
  Future<void> _saveTokenToSupabase(String token) async {
    final userId = _supabase.auth.currentUser?.id;

    // ── Duplicate-check: Aynı token'ı tekrar kaydetme ──
    if (_lastSavedToken == token) {
      AppLogger.info(() => '⏭️ [FCM] Token zaten güncel — kayıt işlemi atlanıyor.');
      return;
    }

    try {
      AppLogger.info(() => '💾 [FCM] Cihaz token kaydı Supabase\'e gönderiliyor (user: ${userId != null ? "oturum açık" : "ziyaretçi"})...');

      // SECURITY DEFINER RPC fonksiyonu kullan:
      // - auth.uid() fonksiyon içinde okunur → spoof mümkün değil
      // - Anon: user_id = NULL, Auth: user_id = auth.uid()
      // - RLS bypass → tüm edge case'ler (sahiplik devri, anon upsert) çalışır
      await _supabase.rpc('upsert_device_token', params: {
        'p_token': token,
        'p_platform': Platform.isIOS ? 'ios' : 'android',
      });

      // Başarılı — cache'i güncelle
      _lastSavedToken = token;

      AppLogger.info(() => '✅ [FCM] Cihaz token kaydı Supabase\'e başarıyla tamamlandı.');
    } on PostgrestException catch (e) {
      AppLogger.warn(() => '[FCM] Supabase PostgrestException: [${e.code}] ${e.message}');
      if (e.details != null && e.details.toString().isNotEmpty) {
        AppLogger.warn(() => '   ├─ Detay: ${e.details}');
      }
      if (e.hint != null && e.hint.toString().isNotEmpty) {
        AppLogger.warn(() => '   └─ İpucu: ${e.hint}');
      }
      if (e.code == '42501') {
        AppLogger.warn(() => '   ⚠️ [FCM RLS Uyarısı] upsert_device_token RPC yetkisi reddedildi. '
            'Lütfen 20260902_device_token_upsert_rpc.sql migrasyonunun Supabase\'e uygulandığından emin olun.');
      }
    } catch (e, stackTrace) {
      AppLogger.error(() => '[FCM] Cihaz token kaydı sırasında beklenmeyen hata: $e', e, stackTrace);
    }
  }

  // ═══════════════════════════════════════════════════
  // FOREGROUND YAPILANDIRMASI
  // ═══════════════════════════════════════════════════

  /// iOS foreground bildirim gösterimini etkinleştirir.
  /// Varsayılan olarak iOS, uygulama ön plandayken
  /// bildirimleri göstermez — bu ayar bunu açar.
  void _configureForegroundNotification() {
    _messaging.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );
  }

  /// Uygulama ön plandayken gelen bildirimleri dinler.
  void _setupForegroundListener() {
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      AppLogger.info(() => '📬 [FCM] Foreground bildirim: ${message.notification?.title}');
      AppLogger.info(() => '📬 [FCM] Data payload: ${message.data}');
    });
  }

  // ═══════════════════════════════════════════════════
  // TOKEN YENİLEME
  // ═══════════════════════════════════════════════════

  /// Token yenilendiğinde otomatik olarak Supabase'e kaydeder.
  void _setupTokenRefreshListener() {
    _messaging.onTokenRefresh.listen((newToken) async {
      AppLogger.info(() => '🔄 [FCM] Token yenileme tetiklendi.');
      await _saveTokenToSupabase(newToken);
    });
  }

  // ═══════════════════════════════════════════════════
  // BİLDİRİM TIKLAMA — COLD START & BACKGROUND
  // ═══════════════════════════════════════════════════

  /// main.dart'tan erken çağrı için — getInitialMessage sonucunu işler.
  ///
  /// ⚠️ TAMAMEN STATİK: _instance'a veya instance metodlarına ERIŞMEZ.
  static void handleInitialMessage(RemoteMessage message) {
    AppLogger.info(() => '🚀 [FCM] handleInitialMessage (static/early) çağrıldı.');

    // ── notification_id çıkar ──
    final notificationId = message.data['notification_id'] as String?;
    if (notificationId != null && notificationId.isNotEmpty) {
      _pendingNotificationId = notificationId;
      AppLogger.info(() => '📌 [FCM] Early cold start — notification ID bekletildi: $notificationId');
    }

    // ── action_route çıkar ──
    String? route = message.data['route'] as String?;
    route ??= message.data['action_route'] as String?;

    if (route != null && route.isNotEmpty) {
      // ── Route Normalizer ──
      final workoutMatch = RegExp(r'^/workouts?/(.+)$').firstMatch(route);
      if (workoutMatch != null) {
        route = '/assigned-workout-detail/${workoutMatch.group(1)}';
        AppLogger.info(() => '🧭 [FCM] Route normalize (early): '
            '${message.data['route'] ?? message.data['action_route']} → $route');
      }

      // ── Hareketsiz Üye Bildirimi (inactivity_alert) ──
      if (route == '/workouts') {
        AppLogger.info(() => 'ℹ️ [FCM] Hareketsiz üye bildirimi (early) — '
            'route saklanmadı, sadece okundu işaretlenecek.');
        return;
      }

      // ── Doğum Günü Bildirimi (birthday) ──
      if (route == '/home') {
        AppLogger.info(() => 'ℹ️ [FCM] Doğum günü bildirimi (early) — '
            'route saklanmadı, sadece okundu işaretlenecek.');
        return;
      }

      _pendingNotificationRoute = route;
      AppLogger.info(() => '📌 [FCM] Early cold start — route bekletildi: $route');
    }
  }

  /// Kullanıcı bildirime tıklayıp uygulamayı açtığında çalışır.
  void _setupNotificationTapListener() {
    // ── Cold start: getInitialMessage ──
    if (_pendingNotificationRoute == null && _pendingNotificationId == null) {
      _messaging.getInitialMessage().then((RemoteMessage? message) {
        if (message != null) {
          AppLogger.info(() => '🚀 [FCM] Cold start — bildirime tıklanarak açıldı (late fallback).');
          _handleNotificationTap(message, isColdStart: true);
        }
      });
    } else {
      AppLogger.info(() => 'ℹ️ [FCM] getInitialMessage atlandı — '
          'pending route/id zaten erken aşamada set edildi.');
    }

    // ── Uygulama arka plandayken bildirime tıklanırsa ──
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      AppLogger.info(() => '🔓 [FCM] Background → foreground — bildirime tıklandı.');
      _handleNotificationTap(message, isColdStart: false);
    });
  }

  /// Bildirim tıklama işlemi — data payload'daki route'a göre
  /// GoRouter ile navigasyon yapar.
  void _handleNotificationTap(RemoteMessage message, {bool isColdStart = false}) {
    // ── notification_id çıkar — Auto-Mark As Read için ──
    final notificationId = message.data['notification_id'] as String?;

    if (notificationId != null && notificationId.isNotEmpty) {
      if (isColdStart) {
        _pendingNotificationId = notificationId;
        AppLogger.info(() => '📌 [FCM] Cold start — notification ID bekletildi: $notificationId');
      } else {
        if (_onNotificationTapped != null) {
          _onNotificationTapped!(notificationId);
          AppLogger.info(() => '🔔 [FCM] Background tap — markAsRead tetiklendi: $notificationId');
        } else {
          AppLogger.warn(() => '[FCM] Tap callback henüz kayıtlı değil — '
              'notification_id: $notificationId işlenemedi.');
        }
      }
    } else {
      AppLogger.warn(() => '[FCM] Bildirimde notification_id bulunamadı — '
          'okundu işaretleme atlandı.');
    }

    // ── action_route çıkar — Deep Link Navigasyon için ──
    String? route = message.data['route'] as String?;
    route ??= message.data['action_route'] as String?;

    if (route != null && route.isNotEmpty) {
      // ── Route Normalizer ──
      final workoutMatch = RegExp(r'^/workouts?/(.+)$').firstMatch(route);
      if (workoutMatch != null) {
        route = '/assigned-workout-detail/${workoutMatch.group(1)}';
        AppLogger.info(() => '🧭 [FCM] Route normalize: '
            '${message.data['route'] ?? message.data['action_route']} → $route');
      }

      // ── Hareketsiz Üye Bildirimi (inactivity_alert) ──
      if (route == '/workouts') {
        AppLogger.info(() => 'ℹ️ [FCM] Hareketsiz üye bildirimi — '
            'yönlendirme atlandı, sadece okundu işaretlendi.');
        return;
      }

      // ── Doğum Günü Bildirimi (birthday) ──
      // Backend "İyi ki Doğdun" bildirimleri için /home gönderir.
      // GoRouter'da /home rotası tanımlı değildir (ana sayfa /member-home).
      // Motivasyonel bir bildirimdir, yönlendirme gerekmez.
      if (route == '/home') {
        AppLogger.info(() => 'ℹ️ [FCM] Doğum günü bildirimi — '
            'yönlendirme atlandı, sadece okundu işaretlendi.');
        return;
      }

      // ── İptal Edilen Etkinlik ──
      if (route == '/events') {
        AppLogger.info(() => 'ℹ️ [FCM] İptal edilmiş etkinlik bildirimi — '
            'ana sayfaya yönlendirilecek.');
      }

      AppLogger.info(() => '🧭 [FCM] Deep link route: $route');

      // ── Navigasyon ──
      if (isColdStart) {
        _pendingNotificationRoute = route;
        AppLogger.info(() => '📌 [FCM] Cold start — route bekletildi: $route');
      } else {
        _navigateToRoute(route);
      }
    } else {
      AppLogger.warn(() => '[FCM] Bildirimde route/action_route bulunamadı — '
          'navigasyon atlandı.');
    }
  }

  /// GoRouter ile verilen [route]'a güvenli navigasyon yapar.
  /// Deep-link ile açılan sayfalarda geri butonunun çalışması için
  /// go() yerine push() kullanır — navigation stack korunur.
  void _navigateToRoute(String route) {
    // ── Güvenlik: Geçerli route kontrolü ──
    if (route.isEmpty || route == '/') {
      AppLogger.warn(() => '[FCM] Geçersiz route: "$route" — ana sayfaya yönlendirme.');
      route = '/member-home';
    }

    final context = rootNavigatorKey.currentContext;
    if (context == null) {
      AppLogger.warn(() => '[FCM] Navigator context null — route bekletiliyor: $route');
      _pendingNotificationRoute = route;
      return;
    }

    try {
      final router = GoRouter.of(context);

      // ── Home sayfasına yönlendirme ise go() yeterli ──
      if (route == '/member-home' || route == '/trainer-dashboard') {
        AppLogger.info(() => '🧭 [FCM] Home navigasyon: $route');
        router.go(route);
        return;
      }

      // ── Diğer sayfalar: Önce home'a git, sonra push et ──
      // Bu sayede navigation stack'te her zaman bir home base olur
      // ve geri butonu + iOS swipe-back çalışır.
      AppLogger.info(() => '🧭 [FCM] Deep-link navigasyon: home → $route');
      router.go('/member-home');

      // Push'u bir sonraki frame'e ertele — go() tamamlansın
      WidgetsBinding.instance.addPostFrameCallback((_) {
        try {
          router.push(route);
        } catch (e) {
          AppLogger.error(() => '[FCM] Push navigasyon hatası: $e — ana sayfada kalınıyor.');
        }
      });
    } catch (e) {
      AppLogger.error(() => '[FCM] Navigasyon hatası: $e — ana sayfaya yönlendirme.');
      try {
        GoRouter.of(context).go('/member-home');
      } catch (_) {
        AppLogger.error(() => '[FCM] Fallback navigasyon da başarısız.');
      }
    }
  }

  /// Cold start'ta bekletilmiş notification route'unu tüketir.
  static String? consumePendingRoute() {
    final route = _pendingNotificationRoute;
    _pendingNotificationRoute = null;
    if (route != null) {
      AppLogger.info(() => '🧭 [FCM] Pending route tüketildi: $route');
    }
    return route;
  }

  /// Cold start'ta bekletilmiş notification ID'yi tüketir.
  static String? consumePendingNotificationId() {
    final id = _pendingNotificationId;
    _pendingNotificationId = null;
    if (id != null) {
      AppLogger.info(() => '🔔 [FCM] Pending notification ID tüketildi: $id');
    }
    return id;
  }

  /// App katmanından (Riverpod erişimli) tap callback kaydeder.
  static void registerTapCallback(NotificationTapCallback callback) {
    _onNotificationTapped = callback;
    AppLogger.info(() => '✅ [FCM] Notification tap callback kayıtlandı.');
  }

  // ═══════════════════════════════════════════════════
  // TOKEN YÖNETİMİ — AUTH STATE DEĞİŞİKLİKLERİ
  // ═══════════════════════════════════════════════════

  /// Auth state değiştiğinde device token'ı güncel user_id ile tekrar UPSERT eder.
  Future<void> registerDeviceToken() async {
    if (!_isInitialized) {
      await initialize();
    } else if (_initFuture != null) {
      await _initFuture;
    }

    String? token = _lastSavedToken;

    if (token == null) {
      if (Platform.isIOS) {
        final apnsReady = await _waitForApnsToken();
        if (!apnsReady) {
          AppLogger.warn(() => '[FCM] registerDeviceToken: APNs token hazır değil, işlem ertelendi.');
          return;
        }
      }

      try {
        token = await _messaging.getToken();
      } catch (_) {
        AppLogger.warn(() => '[FCM] registerDeviceToken: Token alınamadı.');
        return;
      }
    }

    if (token == null || token.isEmpty) {
      AppLogger.warn(() => '[FCM] registerDeviceToken: Geçerli token bulunamadı.');
      return;
    }

    // Cache'i sıfırla ki güncel user_id ile UPSERT atlanmasın
    _lastSavedToken = null;
    await _saveTokenToSupabase(token);
  }

  // ═══════════════════════════════════════════════════
  // TOKEN TEMİZLEME (ÇIKIŞ)
  // ═══════════════════════════════════════════════════

  /// Kullanıcı çıkış yaptığında device_tokens tablosundaki
  /// kaydı tamamen siler.
  ///
  /// Neden upsert(user_id: null) yerine delete?
  /// RLS politikası: authenticated rolünün WITH CHECK koşulu
  /// `user_id = auth.uid()` → user_id'yi null'a çevirmek engellenir.
  /// Satırı silmek güvenlidir; bir sonraki uygulama açılışında
  /// initialize() token'ı anon (user_id: null) olarak yeniden kaydeder.
  Future<void> clearToken() async {
    final token = _lastSavedToken;
    if (token == null) {
      AppLogger.warn(() => '[FCM] clearToken: Cache\'de token yok — işlem atlanıyor.');
      return;
    }

    try {
      await _supabase
          .from('device_tokens')
          .delete()
          .eq('token', token);

      _lastSavedToken = null;
      _isInitialized = false; // Sonraki açılışta yeniden initialize olsun

      AppLogger.info(() => '🧹 [FCM] device_tokens: Kayıt silindi (çıkış — ziyaretçi modu).');
    } on PostgrestException catch (e) {
      AppLogger.warn(() => '[FCM] clearToken PostgrestException: [${e.code}] ${e.message}');
    } catch (e) {
      AppLogger.warn(() => '[FCM] clearToken hatası: $e');
    }
  }

  /// Hesap silindiğinde device_tokens tablosundan kaydı tamamen siler.
  Future<void> deleteDeviceToken() async {
    final token = _lastSavedToken;
    if (token == null) {
      AppLogger.warn(() => '[FCM] deleteDeviceToken: Cache\'de token yok — işlem atlanıyor.');
      return;
    }

    try {
      await _supabase
          .from('device_tokens')
          .delete()
          .eq('token', token);

      _lastSavedToken = null;

      AppLogger.info(() => '🗑️ [FCM] device_tokens: Kayıt tamamen silindi.');
    } on PostgrestException catch (e) {
      AppLogger.warn(() => '[FCM] deleteDeviceToken PostgrestException: [${e.code}] ${e.message}');
    } catch (e) {
      AppLogger.warn(() => '[FCM] deleteDeviceToken hatası: $e');
    }
  }

  // ═══════════════════════════════════════════════════
  // UYGULAMA İKONU BADGE YÖNETİMİ
  // ═══════════════════════════════════════════════════

  /// Uygulama ikonu üzerindeki badge (rozet) sayısını günceller.
  Future<void> updateBadge(int count) async {
    try {
      final isSupported = await FlutterAppBadger.isAppBadgeSupported();
      if (!isSupported) {
        AppLogger.warn(() => '[Badge] Cihaz badge desteklemiyor.');
        return;
      }

      if (count <= 0) {
        await FlutterAppBadger.removeBadge();
        AppLogger.info(() => '🔔 [Badge] Badge sıfırlandı.');
      } else {
        await FlutterAppBadger.updateBadgeCount(count);
        AppLogger.info(() => '🔔 [Badge] Badge güncellendi: $count');
      }
    } catch (e) {
      // Badge hatası uygulamayı çökertmemeli
      AppLogger.warn(() => '[Badge] Badge güncelleme hatası: $e');
    }
  }

  /// Uygulama ikonu üzerindeki badge'i tamamen kaldırır.
  Future<void> clearBadge() async {
    await updateBadge(0);
  }
}
