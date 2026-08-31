// ─────────────────────────────────────────────────────
// Just One+ — Uygulama Giriş Noktası (Failsafe)
// Zırhlı başlatma mimarisi + Global Crash Management.
//
// Üçlü Katman Hata Yakalama:
//  1. FlutterError.onError        → Widget tree hataları
//  2. PlatformDispatcher.onError   → Platform/izole hataları
//  3. runZonedGuarded              → Async zone hataları
//
// Çift Raporlama:
//  • CrashLoggerService → Supabase app_crash_logs tablosu
//  • Firebase Crashlytics → Firebase Console (Beta)
//
// Hiçbir exception uygulamayı iOS seviyesinde çökertmez.
// ─────────────────────────────────────────────────────

import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart' show kDebugMode, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'app/app.dart';
import 'core/config/env_config.dart';
import 'core/services/crash_logger_service.dart';
import 'core/services/push_notification_service.dart';
import 'firebase_options.dart';

void main() {
  // ══════════════════════════════════════════════════════
  // GLOBAL HATA YAKALAMA — Üçlü Katman
  // ══════════════════════════════════════════════════════

  // ── Katman 1: Flutter Framework Hataları ──
  // Widget tree hataları: build, layout, paint, gesture.
  //
  // OOM Fix v7: Layout/overflow hataları her frame'de fırlıyor (60/s).
  // CrashLogger her birini kuyruğa alınca 1.8GB spike oluşuyordu.
  // Çözüm: layout hatalarını filtrele + deduplike + rate limit.
  final Map<String, DateTime> errorCooldowns = {};
  int errorCountThisMinute = 0;
  DateTime minuteStart = DateTime.now();

  FlutterError.onError = (FlutterErrorDetails details) {
    // Debug modda kırmızı ekranı koru
    FlutterError.presentError(details);

    // ── Firebase Crashlytics — TÜM Flutter hatalarını raporla ──
    // Crashlytics kendi dedup/rate-limit'ini yapar.
    FirebaseCrashlytics.instance.recordFlutterFatalError(details);

    // ── Layout/overflow ve eksik asset hatalarını CrashLogger'a GÖNDERME ──
    // Layout hataları kozmetik ve her frame'de tekrar eder → OOM.
    // Asset hataları kasıtlı olarak silinen görseller için beklenen durumdur.
    final errorStr = details.exception.toString();
    if (errorStr.contains('overflowed') ||
        errorStr.contains('overflow') ||
        errorStr.contains('RenderFlex') ||
        errorStr.contains('RenderBox was not laid out') ||
        errorStr.contains('Unable to load asset') ||
        details.library == 'rendering library') {
      return; // Sessizce atla
    }

    // ── Deduplication: Aynı hatayı 30 saniye içinde tekrar loglama ──
    final errorKey = '${details.library}:${details.exception.runtimeType}';
    final now = DateTime.now();
    final lastSeen = errorCooldowns[errorKey];
    if (lastSeen != null && now.difference(lastSeen).inSeconds < 30) {
      return; // Cooldown süresi dolmadı
    }
    errorCooldowns[errorKey] = now;

    // ── Rate limit: Dakikada max 20 hata ──
    if (now.difference(minuteStart).inSeconds >= 60) {
      errorCountThisMinute = 0;
      minuteStart = now;
    }
    errorCountThisMinute++;
    if (errorCountThisMinute > 20) return;

    // Sync-safe: in-memory queue → microtask flush → Supabase
    CrashLoggerService.instance.reportFlutterErrorSync(details);
  };

  // ── Katman 2: Platform / Dart İzole Hataları ──
  // Native platform hataları ve isolate'lerden gelen hatalar.
  PlatformDispatcher.instance.onError = (error, stack) {
    // ── Firebase Crashlytics — Platform/izole hataları ──
    FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);

    // Sync-safe: in-memory queue → microtask flush → Supabase
    CrashLoggerService.instance.reportErrorSync(
      error: error,
      stackTrace: stack,
      source: 'PlatformDispatcher',
      severity: 'fatal',
    );
    return true; // Hatayı yuttuk — uygulama çökmez
  };

  // ── Katman 3: Zone-level Hatalar (async dahil) ──
  // try-catch ile yakalanmayan async hatalar burada yakalanır.
  runZonedGuarded(
    () => _bootstrapApp(),
    (error, stackTrace) {
      // ── Kasıtlı silinen asset hataları → sessizce atla ──
      if (error.toString().contains('Unable to load asset')) {
        return;
      }

      // ── Firebase Crashlytics — Zone-level hatalar ──
      FirebaseCrashlytics.instance.recordError(error, stackTrace);

      // Sync-safe: in-memory queue → microtask flush → Supabase
      CrashLoggerService.instance.reportErrorSync(
        error: error,
        stackTrace: stackTrace,
        source: 'runZonedGuarded',
        severity: 'error',
      );
    },
  );
}

/// Asenkron başlatma sekansı — tamamen failsafe.
/// Hata olursa kırmızı Error UI render eder, KESİNLİKLE çökmez.
Future<void> _bootstrapApp() async {
  try {
    // ══════════════════════════════════════════════════════
    // ADIM 1: Flutter engine — runZonedGuarded İÇİNDE başlat.
    // Zone mismatch fix: binding ve runApp() aynı zone'da olmalı.
    // ══════════════════════════════════════════════════════
    WidgetsFlutterBinding.ensureInitialized();

    // ── Hive Offline Cache ──
    await Hive.initFlutter();
    debugPrint('💾 Hive offline cache başlatıldı.');

    // ══════════════════════════════════════════════════════
    // ADIM 1.1: GoogleFonts Runtime Fetch Kapatma (OOM Fix v5)
    // Inter ve Outfit fontları assets/fonts/'ta bundle edildi.
    // Runtime indirme kapatıldı → HTTP client + parse overhead = 0.
    // ══════════════════════════════════════════════════════
    GoogleFonts.config.allowRuntimeFetching = false;

    // ══════════════════════════════════════════════════════
    // ADIM 1.5: Image Cache Limiti (OOM Fix v4)
    // Tüm görseller artık ResizeImage/memCacheWidth ile
    // boyut sınırlı. 50MB / 80 resim yeterli.
    // ══════════════════════════════════════════════════════
    PaintingBinding.instance.imageCache.maximumSizeBytes = 50 * 1024 * 1024; // 50 MB
    PaintingBinding.instance.imageCache.maximumSize = 80; // max 80 resim

    // ── Türkçe locale ──
    await initializeDateFormatting('tr_TR', null);

    // ── Platform-native ayarlar (web'de desteklenmez) ──
    if (!kIsWeb) {
      SystemChrome.setSystemUIOverlayStyle(
        const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
        ),
      );
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
      ]);
    }

    // ── Çevre değişkenleri (dinamik ortam seçimi) ──
    // --dart-define=ENVIRONMENT=prod → .env.prod yüklenir
    // Varsayılan (tanımsız veya dev) → .env.dev yüklenir
    const String environment = String.fromEnvironment('ENVIRONMENT', defaultValue: 'dev');
    const String envFile = environment == 'prod' ? '.env.prod' : '.env.dev';
    await dotenv.load(fileName: envFile);
    debugPrint('🔐 Çevre değişkenleri $envFile dosyasından yüklendi. [ORTAM: ${environment.toUpperCase()}]');

    // ── Supabase istemcisini başlat ──
    // Guard: Tekrar başlatma durumunda (kill → reopen) crash'ı önle.
    try {
      await Supabase.initialize(
        url: EnvConfig.supabaseUrl,
        anonKey: EnvConfig.supabaseAnonKey,
      );
      debugPrint('🚀 Supabase bağlantısı kuruldu.');
    } catch (e) {
      // Zaten başlatılmışsa devam et (kill → reopen senaryosu)
      debugPrint('⚠️ Supabase init: $e (muhtemelen zaten başlatılmış)');
    }

    // ── Firebase başlat ──
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      debugPrint('🔥 Firebase bağlantısı kuruldu.');

      // ── FCM arka plan handler'ını kaydet (top-level) ──
      // Apple Developer hesabı aktif — APNs entegrasyonu hazır.
      // Tüm modlarda (debug + release) background handler kayıtlanır.
      // Bu sayede gerçek cihazda debug modda da push testi yapılabilir.
      FirebaseMessaging.onBackgroundMessage(
        firebaseMessagingBackgroundHandler,
      );
      debugPrint('🔔 [FCM] Background handler kayıtlandı.');

      // ══════════════════════════════════════════════════
      // FCM COLD START — ERKEN getInitialMessage
      // ══════════════════════════════════════════════════
      // SplashScreen ~2.1 saniyede tamamlanır, PushNotificationService
      // ise 3 saniye gecikmeli başlar. Bu race condition'ı önlemek için
      // getInitialMessage'ı Firebase init'ten HEMEN SONRA çağırıyoruz.
      //
      // ⚠️ handleInitialMessage TAMAMEN STATİK — singleton instance'a
      // veya Supabase/FCM servislerine erişmez. Sadece statik
      // _pendingNotificationRoute ve _pendingNotificationId'yi set eder.
      // SplashScreen geçişinde consumePendingRoute() ile tüketilir.
      // ══════════════════════════════════════════════════
      if (!kIsWeb) {
        // DİKKAT: Burada kesinlikle 'await' KULLANILMAMALIDIR!
        // Main thread'i bloke etmemesi için işlem .then() ile sarmalanır.
        // await kullanıldığında iOS'ta runApp()'e ulaşılamıyor ve
        // uygulama siyah ekranda kalıyordu (main thread deadlock).
        FirebaseMessaging.instance.getInitialMessage().then((initialMessage) {
          if (initialMessage != null) {
            debugPrint('🚀 [FCM] Cold start — initialMessage yakalandı (early).');
            PushNotificationService.handleInitialMessage(initialMessage);
          }
        }).catchError((e) {
          debugPrint('⚠️ FCM getInitialMessage hatası: $e');
        });
      }
    } catch (e) {
      // Firebase hatası uygulamayı çökertmemeli
      debugPrint('⚠️ Firebase init: $e');
    }

    // ══════════════════════════════════════════════════
    // BAŞARI: Normal uygulamayı başlat
    // ══════════════════════════════════════════════════
    debugPrint('✅ Just One+ başlatılıyor...');
    runApp(
      const ProviderScope(
        child: JustOnePlusApp(),
      ),
    );

    // ════════════════════════════════════════════════
    // OFFLINE CRASH LOG QUEUE — Bekleyen logları gönder
    // Önceki oturumda kuyruklanmış crash logları
    // şimdi Supabase'e gönderilir.
    // ════════════════════════════════════════════════
    await CrashLoggerService.instance.flushOfflineQueue();

    // ══════════════════════════════════════════════════
    // Push Notification — GECİKMELİ BAŞLATMA
    // Tüm kullanıcılar (giriş yapmış + ziyaretçi) için çalışır.
    // device_tokens tablosuna UPSERT — ziyaretçilerde user_id = null.
    // ══════════════════════════════════════════════════
    if (!kIsWeb) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        // UI tamamen yüklenene kadar bekle
        await Future.delayed(const Duration(seconds: 3));

        debugPrint('🔔 [FCM] Push notification init başlatılıyor...');
        PushNotificationService().initialize();
      });
    }
  } catch (error, stackTrace) {
    // ══════════════════════════════════════════════════
    // HATA: iOS crash OLMAZ — hatayı ekranda gösterir.
    // Debugger bağlanamasa bile hatayı okuyabiliriz.
    // Fatal init hatası Supabase'e de raporlanır.
    // ══════════════════════════════════════════════════
    debugPrint('💀 FATAL INIT ERROR: $error');
    debugPrint('$stackTrace');

    // Fatal init hatasını Supabase'e raporla (sync-safe)
    CrashLoggerService.instance.reportErrorSync(
      error: error,
      stackTrace: stackTrace,
      source: 'FatalInit',
      severity: 'fatal',
    );

    runApp(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          backgroundColor: Colors.black,
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 40),
                    const Icon(
                      Icons.error_outline_rounded,
                      color: Colors.redAccent,
                      size: 64,
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Just One+ — Fatal Init Error',
                      style: TextStyle(
                        color: Colors.redAccent,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Uygulama başlatılırken kritik bir hata oluştu.\n'
                      'Aşağıdaki detayları geliştirici ile paylaşın:',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1A1A1A),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.redAccent.withValues(alpha: 0.3),
                        ),
                      ),
                      child: SelectableText(
                        // GÜVENLİK: Production'da stack trace gösterilmez.
                        // Sadece debug modda tam hata detayı görünür.
                        kDebugMode
                            ? '${error.runtimeType}: $error\n\n$stackTrace'
                            : 'Hata Kodu: ${error.runtimeType.hashCode.toRadixString(16).toUpperCase()}\n\n'
                              'Bu hatayı destek ekibimize bildirirken '
                              'yukarıdaki kodu paylaşın.\n\n'
                              'Uygulama sürümü: 1.0.0',
                        style: const TextStyle(
                          color: Colors.white60,
                          fontSize: 11,
                          fontFamily: 'Courier',
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
