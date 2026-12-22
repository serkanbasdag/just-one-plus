// ─────────────────────────────────────────────────────
// Just One+ — Push Notification Service
// Firebase Cloud Messaging (FCM) entegrasyonu.
// İzin alma, token yönetimi ve Supabase'e kaydetme.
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
import 'package:flutter/foundation.dart';
import 'package:flutter_app_badger/flutter_app_badger.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app/router.dart';

/// FCM arka plan mesaj handler'ı — top-level fonksiyon olmalıdır.
/// Widget tree dışında çalışır, sadece veri işleme yapılabilir.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint('🔔 [FCM] Arka plan bildirimi alındı.');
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
      debugPrint('ℹ️ [FCM] Servis zaten başlatılmış — tekrar başlatma atlanıyor.');
      return;
    }

    // ── Race condition guard: Devam eden başlatma varsa onu bekle ──
    if (_initFuture != null) {
      debugPrint('⏳ [FCM] Servis başlatma işlemi sürüyor — senkronizasyon bekleniyor.');
      await _initFuture;
      return;
    }

    final completer = Completer<void>();
    _initFuture = completer.future;

    try {
      debugPrint('─────────────────────────────────────────');
      debugPrint('🔔 [FCM] Push notification servisi başlatılıyor...');

      // ── Adım 1: Bildirim izni iste ──
      final permissionGranted = await _requestPermission();
      if (!permissionGranted) {
        debugPrint('🚫 [FCM] Bildirim izni verilmedi — servis durduruluyor.');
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
      debugPrint('✅ [FCM] Push notification servisi başarıyla başlatıldı.');
      debugPrint('─────────────────────────────────────────');
      completer.complete();
    } catch (e) {
      debugPrint('⚠️ [FCM] Servis başlatma sırasında genel bir hata oluştu.');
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
    debugPrint('🔐 [FCM] Bildirim izni isteniyor...');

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
    debugPrint('🔐 [FCM] Bildirim izni durumu güncellendi.');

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

    debugPrint('🍎 [FCM] iOS APNs token kontrol ediliyor...');

    for (int attempt = 1; attempt <= maxRetries; attempt++) {
      try {
        final apnsToken = await _messaging.getAPNSToken();
        if (apnsToken != null && apnsToken.isNotEmpty) {
          debugPrint('✅ [FCM] APNs token hazır.');
          return true;
        }
      } catch (_) {
        // Hata durumunda yeniden dene
      }

      if (attempt < maxRetries) {
        debugPrint('⏳ [FCM] APNs token bekleniyor ($attempt/$maxRetries)...');
        await Future.delayed(retryDelay);
      }
    }

    debugPrint('⚠️ [FCM] APNs token belirlenen sürede hazır olmadı.');
    return false;
  }

  /// FCM token'ı alır ve Supabase profiles tablosuna kaydeder.
  Future<void> _getAndSaveToken() async {
    // ── iOS: APNs token hazırlığı ──
    if (Platform.isIOS) {
      final apnsReady = await _waitForApnsToken();
      if (!apnsReady) {
        debugPrint('❌ [FCM] APNs token hazır olmadığı için FCM token alma işlemi ertelendi.');
        return;
      }
    }

    // ── FCM token al ──
    try {
      debugPrint('🔑 [FCM] FCM token alınıyor...');
      final fcmToken = await _messaging.getToken();

      if (fcmToken != null && fcmToken.isNotEmpty) {
        debugPrint('🔑 [FCM] FCM token başarıyla alındı.');
        await _saveTokenToSupabase(fcmToken);
      } else {
        debugPrint('❌ [FCM] FCM token null döndü — token alınamadı.');
      }
    } catch (_) {
      debugPrint('❌ [FCM] FCM token alınamadı.');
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
      debugPrint('⏭️ [FCM] Token zaten güncel — kayıt işlemi atlanıyor.');
      return;
    }

    try {
      debugPrint('💾 [FCM] Cihaz token kaydı Supabase\'e gönderiliyor (user: ${userId != null ? "oturum açık" : "ziyaretçi"})...');

      await _supabase.from('device_tokens').upsert({
        'token': token,
        'platform': Platform.isIOS ? 'ios' : 'android',
        'user_id': userId,
        'last_active_at': DateTime.now().toUtc().toIso8601String(),
      }, onConflict: 'token');

      // Başarılı — cache'i güncelle
      _lastSavedToken = token;

      debugPrint('✅ [FCM] Cihaz token kaydı Supabase\'e başarıyla tamamlandı.');
    } on PostgrestException catch (e) {
      debugPrint('❌ [FCM] Supabase PostgrestException: [${e.code}] ${e.message}');
      if (e.details != null && e.details.toString().isNotEmpty) {
        debugPrint('   ├─ Detay: ${e.details}');
      }
      if (e.hint != null && e.hint.toString().isNotEmpty) {
        debugPrint('   └─ İpucu: ${e.hint}');
      }
      if (e.code == '42501') {
        debugPrint('   ⚠️ [FCM RLS Uyarısı] device_tokens tablosu RLS politikası bu işlemi reddetti. '
            'Lütfen 20260825_fix_device_tokens_rls.sql migrasyonunun Supabase\'e uygulandığından emin olun.');
      }
    } catch (e, stackTrace) {
      debugPrint('❌ [FCM] Cihaz token kaydı sırasında beklenmeyen hata: $e');
      debugPrint('   └─ Stack: $stackTrace');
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
      debugPrint('📬 [FCM] Foreground bildirim: ${message.notification?.title}');
      debugPrint('📬 [FCM] Data payload: ${message.data}');

      // Not: Foreground'da bildirim gösterimi iOS'ta yukarıdaki
      // setForegroundNotificationPresentationOptions ile sağlanır.
      // Android'de ise varsayılan olarak notification payload
      // sistem tarafından gösterilir.
      //
      // İleri aşamada flutter_local_notifications ile
      // özelleştirilmiş foreground bildirim gösterilebilir.
    });
  }

  // ═══════════════════════════════════════════════════
  // TOKEN YENİLEME
  // ═══════════════════════════════════════════════════

  /// Token yenilendiğinde otomatik olarak Supabase'e kaydeder.
  /// Firebase zaman zaman token'ı yeniler (güvenlik veya
  /// uygulama güncellemesi sonrası).
  /// Duplicate-check sayesinde aynı token gelirse UPDATE atılmaz.
  void _setupTokenRefreshListener() {
    _messaging.onTokenRefresh.listen((newToken) async {
      debugPrint('🔄 [FCM] Token yenileme tetiklendi.');
      await _saveTokenToSupabase(newToken);
    });
  }

  // ═══════════════════════════════════════════════════
  // BİLDİRİM TIKLAMA — COLD START & BACKGROUND
  // ═══════════════════════════════════════════════════

  /// main.dart'tan erken çağrı için — getInitialMessage sonucunu işler.
  ///
  /// ⚠️ TAMAMEN STATİK: _instance'a veya instance metodlarına ERIŞMEZ.
  /// main.dart'ın çok erken aşamasında çağrılır — singleton'ın iç state'i
  /// (Supabase, FirebaseMessaging vb.) henüz hazır olmayabilir.
  /// Sadece statik _pendingNotificationRoute ve _pendingNotificationId'yi set eder.
  /// SplashScreen geçişinde consumePendingRoute() ile tüketilir.
  static void handleInitialMessage(RemoteMessage message) {
    debugPrint('🚀 [FCM] handleInitialMessage (static/early) çağrıldı.');

    // ── notification_id çıkar ──
    final notificationId = message.data['notification_id'] as String?;
    if (notificationId != null && notificationId.isNotEmpty) {
      _pendingNotificationId = notificationId;
      debugPrint('📌 [FCM] Early cold start — notification ID bekletildi: $notificationId');
    }

    // ── action_route çıkar ──
    String? route = message.data['route'] as String?;
    route ??= message.data['action_route'] as String?;

    if (route != null && route.isNotEmpty) {
      // ── Route Normalizer ──
      final workoutMatch = RegExp(r'^/workouts?/(.+)$').firstMatch(route);
      if (workoutMatch != null) {
        route = '/assigned-workout-detail/${workoutMatch.group(1)}';
        debugPrint('🧭 [FCM] Route normalize (early): '
            '${message.data['route'] ?? message.data['action_route']} → $route');
      }

      // ── Hareketsiz Üye Bildirimi (inactivity_alert) ──
      // Backend "Seni Özledik" bildirimleri için ID'siz /workouts gönderir.
      // Bu motivasyonel bir bildirimdir — cold start'ta pending route olarak
      // saklamaya gerek yok. markAsRead, SplashScreen'de pending ID ile tetiklenecek.
      if (route == '/workouts') {
        debugPrint('ℹ️ [FCM] Hareketsiz üye bildirimi (early) — '
            'route saklanmadı, sadece okundu işaretlenecek.');
        return;
      }

      _pendingNotificationRoute = route;
      debugPrint('📌 [FCM] Early cold start — route bekletildi: $route');
    }
  }

  /// Kullanıcı bildirime tıklayıp uygulamayı açtığında
  /// (cold start veya background'dan) çalışır.
  void _setupNotificationTapListener() {
    // ── Cold start: getInitialMessage ──
    // main.dart'ta handleInitialMessage ile erken çağrıldıysa
    // pending route/id zaten set edilmiştir — tekrar çağırmaya gerek yok.
    if (_pendingNotificationRoute == null && _pendingNotificationId == null) {
      _messaging.getInitialMessage().then((RemoteMessage? message) {
        if (message != null) {
          debugPrint('🚀 [FCM] Cold start — bildirime tıklanarak açıldı (late fallback).');
          _handleNotificationTap(message, isColdStart: true);
        }
      });
    } else {
      debugPrint('ℹ️ [FCM] getInitialMessage atlandı — '
          'pending route/id zaten erken aşamada set edildi.');
    }

    // ── Uygulama arka plandayken bildirime tıklanırsa ──
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      debugPrint('🔓 [FCM] Background → foreground — bildirime tıklandı.');
      _handleNotificationTap(message, isColdStart: false);
    });
  }

  /// Bildirim tıklama işlemi — data payload'daki route'a göre
  /// GoRouter ile navigasyon yapar ve notification_id ile
  /// okundu işaretleme tetikler.
  ///
  /// Güvenlik: null, boş veya sadece '/' olan route'lar filtrelenir.
  /// Geçersiz route'larda ana sayfaya yönlendirilir.
  void _handleNotificationTap(RemoteMessage message, {bool isColdStart = false}) {
    // ── notification_id çıkar — Auto-Mark As Read için ──
    final notificationId = message.data['notification_id'] as String?;

    if (notificationId != null && notificationId.isNotEmpty) {
      if (isColdStart) {
        // Provider henüz hazır değil — SplashScreen'de tüketilecek.
        _pendingNotificationId = notificationId;
        debugPrint('📌 [FCM] Cold start — notification ID bekletildi: $notificationId');
      } else {
        // Background → foreground — callback ile anında işle.
        if (_onNotificationTapped != null) {
          _onNotificationTapped!(notificationId);
          debugPrint('🔔 [FCM] Background tap — markAsRead tetiklendi: $notificationId');
        } else {
          debugPrint('⚠️ [FCM] Tap callback henüz kayıtlı değil — '
              'notification_id: $notificationId işlenemedi.');
        }
      }
    } else {
      debugPrint('⚠️ [FCM] Bildirimde notification_id bulunamadı — '
          'okundu işaretleme atlandı.');
    }

    // ── action_route çıkar — Deep Link Navigasyon için ──
    String? route = message.data['route'] as String?;
    // action_route key'i de kontrol et (backend uyumluluğu)
    route ??= message.data['action_route'] as String?;

    if (route != null && route.isNotEmpty) {
      // ── Route Normalizer ──
      // Backend /workout/{id} formatında gönderir,
      // uygulama /assigned-workout-detail/{id} bekler.
      final workoutMatch = RegExp(r'^/workouts?/(.+)$').firstMatch(route);
      if (workoutMatch != null) {
        route = '/assigned-workout-detail/${workoutMatch.group(1)}';
        debugPrint('🧭 [FCM] Route normalize: '
            '${message.data['route'] ?? message.data['action_route']} → $route');
      }

      // ── Hareketsiz Üye Bildirimi (inactivity_alert) ──
      // Backend "Seni Özledik" bildirimleri için ID'siz /workouts gönderir.
      // Bu motivasyonel bir bildirimdir, belirli bir sayfaya yönlendirme
      // gerekmez — markAsRead zaten yukarıda tetiklendi.
      if (route == '/workouts') {
        debugPrint('ℹ️ [FCM] Hareketsiz üye bildirimi — '
            'yönlendirme atlandı, sadece okundu işaretlendi.');
        return;
      }

      // ── İptal Edilen Etkinlik ──
      // Backend iptal bildirimleri için ID'siz /events gönderir.
      // GoRouter'da /events → memberHome redirect tanımlı.
      if (route == '/events') {
        debugPrint('ℹ️ [FCM] İptal edilmiş etkinlik bildirimi — '
            'ana sayfaya yönlendirilecek.');
      }

      debugPrint('🧭 [FCM] Deep link route: $route');

      // ── Navigasyon ──
      if (isColdStart) {
        // Terminated state: Router henüz hazır değil.
        // Route'u beklet — SplashScreen geçişinde tüketilecek.
        _pendingNotificationRoute = route;
        debugPrint('📌 [FCM] Cold start — route bekletildi: $route');
      } else {
        // Background state: Router hazır — doğrudan yönlendir.
        _navigateToRoute(route);
      }
    } else {
      debugPrint('⚠️ [FCM] Bildirimde route/action_route bulunamadı — '
          'navigasyon atlandı.');
    }
  }

  /// GoRouter ile verilen [route]'a güvenli navigasyon yapar.
  ///
  /// navigatorKey.currentContext null ise (widget tree hazır değilse)
  /// veya route geçersizse navigasyon atlanır.
  void _navigateToRoute(String route) {
    // ── Güvenlik: Geçerli route kontrolü ──
    if (route.isEmpty || route == '/') {
      debugPrint('⚠️ [FCM] Geçersiz route: "$route" — ana sayfaya yönlendirme.');
      route = '/member-home';
    }

    final context = rootNavigatorKey.currentContext;
    if (context == null) {
      debugPrint('⚠️ [FCM] Navigator context null — route bekletiliyor: $route');
      _pendingNotificationRoute = route;
      return;
    }

    try {
      debugPrint('🧭 [FCM] Navigasyon: $route');
      GoRouter.of(context).go(route);
    } catch (e) {
      debugPrint('❌ [FCM] Navigasyon hatası: $e — ana sayfaya yönlendirme.');
      try {
        GoRouter.of(context).go('/member-home');
      } catch (_) {
        debugPrint('❌ [FCM] Fallback navigasyon da başarısız.');
      }
    }
  }

  /// Cold start'ta bekletilmiş notification route'unu tüketir.
  /// SplashScreen → Home geçişinde çağrılmalıdır.
  ///
  /// Dönen route varsa, çağıran taraf GoRouter ile yönlendirme yapar.
  /// Route tüketildikten sonra null'lanır (tek seferlik).
  static String? consumePendingRoute() {
    final route = _pendingNotificationRoute;
    _pendingNotificationRoute = null;
    if (route != null) {
      debugPrint('🧭 [FCM] Pending route tüketildi: $route');
    }
    return route;
  }

  /// Cold start'ta bekletilmiş notification ID'yi tüketir.
  /// SplashScreen geçişinde çağrılır — route olup olmamasından bağımsız.
  /// ID tüketildikten sonra null'lanır (tek seferlik).
  static String? consumePendingNotificationId() {
    final id = _pendingNotificationId;
    _pendingNotificationId = null;
    if (id != null) {
      debugPrint('🔔 [FCM] Pending notification ID tüketildi: $id');
    }
    return id;
  }

  /// App katmanından (Riverpod erişimli) tap callback kaydeder.
  /// Background → foreground tap'lerde doğrudan çağrılır.
  static void registerTapCallback(NotificationTapCallback callback) {
    _onNotificationTapped = callback;
    debugPrint('✅ [FCM] Notification tap callback kayıtlandı.');
  }

  // ═══════════════════════════════════════════════════
  // TOKEN YÖNETİMİ — AUTH STATE DEĞİŞİKLİKLERİ
  // ═══════════════════════════════════════════════════

  /// Auth state değiştiğinde (login/session restore) device token'ı
  /// güncel user_id ile tekrar UPSERT eder.
  /// Token daha önce alınmışsa cache'den kullanır,
  /// alınmamışsa FCM'den yeni token alır.
  Future<void> registerDeviceToken() async {
    // ── Servis henüz initialize edilmediyse veya devam ediyorsa bekle ──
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
          debugPrint('⚠️ [FCM] registerDeviceToken: APNs token hazır değil, işlem ertelendi.');
          return;
        }
      }

      try {
        token = await _messaging.getToken();
      } catch (_) {
        debugPrint('⚠️ [FCM] registerDeviceToken: Token alınamadı.');
        return;
      }
    }

    if (token == null || token.isEmpty) {
      debugPrint('⚠️ [FCM] registerDeviceToken: Geçerli token bulunamadı.');
      return;
    }

    // Cache'i sıfırla ki güncel user_id ile UPSERT atlanmasın
    // (user_id değişmiş olabilir — login/logout)
    _lastSavedToken = null;
    await _saveTokenToSupabase(token);
  }

  // ═══════════════════════════════════════════════════
  // TOKEN TEMİZLEME (ÇIKIŞ)
  // ═══════════════════════════════════════════════════

  /// Kullanıcı çıkış yaptığında device_tokens tablosundaki
  /// kaydın user_id alanını null yapar.
  /// Token kaydı silinmez — cihaz ziyaretçi olarak
  /// pazarlama bildirimleri almaya devam eder.
  /// _lastSavedToken cache'i korunur (token hâlâ geçerli).
  Future<void> clearToken() async {
    final token = _lastSavedToken;
    if (token == null) {
      debugPrint('⚠️ [FCM] clearToken: Cache\'de token yok — işlem atlanıyor.');
      return;
    }

    try {
      await _supabase.from('device_tokens').upsert({
        'token': token,
        'platform': Platform.isIOS ? 'ios' : 'android',
        'user_id': null,
        'last_active_at': DateTime.now().toUtc().toIso8601String(),
      }, onConflict: 'token');

      // NOT: _lastSavedToken sıfırlanmıyor — token hâlâ geçerli.
      // Bir sonraki login'de registerDeviceToken() ile user_id güncellenecek.

      debugPrint('🧹 [FCM] device_tokens: user_id null yapıldı (ziyaretçi modu).');
    } on PostgrestException catch (e) {
      debugPrint('⚠️ [FCM] clearToken PostgrestException: [${e.code}] ${e.message}');
    } catch (e) {
      debugPrint('⚠️ [FCM] clearToken hatası: $e');
    }
  }

  /// Hesap silindiğinde device_tokens tablosundan kaydı tamamen siler.
  /// clearToken()'dan farklı olarak kayıt geri dönüşsüz silinir.
  Future<void> deleteDeviceToken() async {
    final token = _lastSavedToken;
    if (token == null) {
      debugPrint('⚠️ [FCM] deleteDeviceToken: Cache\'de token yok — işlem atlanıyor.');
      return;
    }

    try {
      await _supabase
          .from('device_tokens')
          .delete()
          .eq('token', token);

      _lastSavedToken = null;

      debugPrint('🗑️ [FCM] device_tokens: Kayıt tamamen silindi.');
    } on PostgrestException catch (e) {
      debugPrint('⚠️ [FCM] deleteDeviceToken PostgrestException: [${e.code}] ${e.message}');
    } catch (e) {
      debugPrint('⚠️ [FCM] deleteDeviceToken hatası: $e');
    }
  }

  // ═══════════════════════════════════════════════════
  // UYGULAMA İKONU BADGE YÖNETİMİ
  // ═══════════════════════════════════════════════════

  /// Uygulama ikonu üzerindeki badge (rozet) sayısını günceller.
  /// [count] = 0 ise badge tamamen kaldırılır.
  /// iOS: UIApplication.applicationIconBadgeNumber
  /// Android: Launcher shortcut badge (destekleyen cihazlarda)
  Future<void> updateBadge(int count) async {
    try {
      final isSupported = await FlutterAppBadger.isAppBadgeSupported();
      if (!isSupported) {
        debugPrint('⚠️ [Badge] Cihaz badge desteklemiyor.');
        return;
      }

      if (count <= 0) {
        await FlutterAppBadger.removeBadge();
        debugPrint('🔔 [Badge] Badge sıfırlandı.');
      } else {
        await FlutterAppBadger.updateBadgeCount(count);
        debugPrint('🔔 [Badge] Badge güncellendi: $count');
      }
    } catch (e) {
      // Badge hatası uygulamayı çökertmemeli
      debugPrint('⚠️ [Badge] Badge güncelleme hatası: $e');
    }
  }

  /// Uygulama ikonu üzerindeki badge'i tamamen kaldırır.
  /// Kısa yol: `updateBadge(0)` ile aynı işlev.
  Future<void> clearBadge() async {
    await updateBadge(0);
  }
}
