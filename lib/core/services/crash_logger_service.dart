// ─────────────────────────────────────────────────────
// Just One+ — Crash Logger Service (Singleton)
// Global hata yakalama → Supabase'e raporlama.
// Offline queue: Ağ yoksa lokal kuyruğa al, sonra gönder.
//
// v2 — Stabilizasyon Güncellemesi:
//  - Sync-safe API: FlutterError.onError gibi sync callback'lerden
//    güvenle çağrılabilir (in-memory queue + microtask flush).
//  - Completer-tabanlı lazy init: Race condition önlendi.
//  - kDebugMode guard kaldırıldı: Debug modda da Supabase'e gönderir.
//  - RLS rejection görünür kılındı: Supabase insert hataları loglanır.
// ─────────────────────────────────────────────────────

import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Uygulama genelinde hata yakalama ve Supabase'e loglama servisi.
///
/// Singleton pattern — uygulama boyunca tek instance.
/// İki API sunar:
///  - [reportErrorSync] / [reportFlutterErrorSync] → Sync callback'ler için
///    (FlutterError.onError, PlatformDispatcher.onError)
///  - [reportError] / [reportFlutterError] → Async context'ler için
///    (runZonedGuarded, try-catch blokları)
class CrashLoggerService {
  CrashLoggerService._();
  static final CrashLoggerService instance = CrashLoggerService._();

  static const _table = 'app_crash_logs';
  static const _queueKey = 'crash_log_queue_v1';

  /// Lazy-init: cihaz ve app bilgisi ilk hatada toplanır.
  Map<String, String>? _deviceInfo;
  PackageInfo? _packageInfo;

  /// Completer-tabanlı init — race condition önler.
  /// İlk çağrı async işlemi başlatır, sonrakiler aynı Future'ı bekler.
  Completer<void>? _initCompleter;

  /// In-memory sync queue — sync callback'lerden gelen payload'lar
  /// burada birikir, microtask ile flush edilir.
  final List<Map<String, dynamic>> _memoryQueue = [];
  bool _flushScheduled = false;

  // ═══════════════════════════════════════════════════
  // BAŞLATMA — Completer ile thread-safe lazy init
  // ═══════════════════════════════════════════════════

  Future<void> _ensureInitialized() async {
    if (_initCompleter != null) return _initCompleter!.future;
    _initCompleter = Completer<void>();

    try {
      _packageInfo = await PackageInfo.fromPlatform();
    } catch (_) {
      // Package info alınamazsa devam et
    }

    try {
      _deviceInfo = await _collectDeviceInfo();
    } catch (_) {
      // Cihaz bilgisi alınamazsa devam et
    }

    _initCompleter!.complete();
  }

  /// Cihaz model, OS bilgisi toplar.
  Future<Map<String, String>> _collectDeviceInfo() async {
    final deviceInfo = DeviceInfoPlugin();

    if (Platform.isIOS) {
      final ios = await deviceInfo.iosInfo;
      return {
        'device_model': ios.utsname.machine,
        'os_name': 'iOS',
        'os_version': ios.systemVersion,
        'device_brand': 'Apple',
      };
    } else if (Platform.isAndroid) {
      final android = await deviceInfo.androidInfo;
      return {
        'device_model': android.model,
        'os_name': 'Android',
        'os_version': android.version.release,
        'device_brand': android.brand,
      };
    }

    return {
      'device_model': 'unknown',
      'os_name': Platform.operatingSystem,
      'os_version': Platform.operatingSystemVersion,
      'device_brand': 'unknown',
    };
  }

  // ═══════════════════════════════════════════════════
  // PUBLIC API — SYNC-SAFE (void dönüş, await gerektirmez)
  // FlutterError.onError, PlatformDispatcher.onError gibi
  // sync callback'lerden güvenle çağrılabilir.
  // ═══════════════════════════════════════════════════

  /// Flutter framework hatalarını sync-safe raporlar.
  /// [FlutterError.onError] callback'inden çağrılmak üzere tasarlandı.
  void reportFlutterErrorSync(FlutterErrorDetails details) {
    reportErrorSync(
      error: details.exception,
      stackTrace: details.stack,
      source: 'FlutterError',
      severity: 'error',
      extra: {
        'library': details.library,
        'context': details.context?.toDescription(),
      },
    );
  }

  /// Genel hataları sync-safe raporlar.
  /// Sync callback'lerden (PlatformDispatcher.onError, etc.) çağrılabilir.
  void reportErrorSync({
    required Object error,
    StackTrace? stackTrace,
    required String source,
    String severity = 'error',
    String? currentRoute,
    Map<String, dynamic>? extra,
  }) {
    // ── Her zaman konsola yaz ──
    debugPrint('🔴 [$source] $error');
    if (stackTrace != null) {
      debugPrint('$stackTrace');
    }

    try {
      final payload = _buildPayload(
        error: error,
        stackTrace: stackTrace,
        source: source,
        severity: severity,
        currentRoute: currentRoute,
        extra: extra,
      );

      // In-memory queue'ya ekle (senkron, anında)
      _memoryQueue.add(payload);

      // Microtask ile flush planla (async ama non-blocking)
      _scheduleFlush();
    } catch (e) {
      debugPrint('⚠️ [CrashLogger] Sync report error (swallowed): $e');
    }
  }

  // ═══════════════════════════════════════════════════
  // PUBLIC API — ASYNC (await edilebilir)
  // runZonedGuarded, try-catch gibi async context'ler için.
  // ═══════════════════════════════════════════════════

  /// Flutter framework hatalarını raporlar (build, layout, paint).
  Future<void> reportFlutterError(FlutterErrorDetails details) async {
    await _report(
      error: details.exception,
      stackTrace: details.stack,
      source: 'FlutterError',
      severity: 'error',
      extra: {
        'library': details.library,
        'context': details.context?.toDescription(),
      },
    );
  }

  /// Genel hataları raporlar.
  Future<void> reportError({
    required Object error,
    StackTrace? stackTrace,
    required String source,
    String severity = 'error',
    String? currentRoute,
    Map<String, dynamic>? extra,
  }) async {
    await _report(
      error: error,
      stackTrace: stackTrace,
      source: source,
      severity: severity,
      currentRoute: currentRoute,
      extra: extra,
    );
  }

  /// Uygulama açılışında bekleyen offline logları gönderir.
  Future<void> flushOfflineQueue() async {
    try {
      // Önce bellekteki logları da flush et
      await _flushMemoryQueue();

      final prefs = await SharedPreferences.getInstance();
      final queueJson = prefs.getStringList(_queueKey);
      if (queueJson == null || queueJson.isEmpty) {
        debugPrint('📤 [CrashLogger] Offline queue empty, nothing to flush.');
        return;
      }

      debugPrint('📤 [CrashLogger] Flushing ${queueJson.length} queued logs...');
      await _trySendQueued();

      // Flush sonrası kalan sayıyı raporla
      final remaining = prefs.getStringList(_queueKey);
      final sentCount = queueJson.length - (remaining?.length ?? 0);
      debugPrint('📤 [CrashLogger] Flush complete: '
          '$sentCount sent, ${remaining?.length ?? 0} remaining.');
    } catch (e) {
      debugPrint('⚠️ [CrashLogger] Queue flush error: $e');
    }
  }

  // ═══════════════════════════════════════════════════
  // PRIVATE — In-Memory Queue Flush
  // ═══════════════════════════════════════════════════

  /// Microtask ile flush planlar — çoklu sync hata raporlarını birleştirir.
  void _scheduleFlush() {
    if (_flushScheduled) return;
    _flushScheduled = true;
    Future.microtask(() async {
      _flushScheduled = false;
      try {
        await _flushMemoryQueue();
      } catch (e) {
        debugPrint('⚠️ [CrashLogger] Microtask flush error: $e');
      }
    });
  }

  /// In-memory queue'daki tüm payload'ları SharedPreferences'a ve Supabase'e gönderir.
  Future<void> _flushMemoryQueue() async {
    if (_memoryQueue.isEmpty) return;

    // Queue'yu kopyala ve temizle (yeni hatalar gelebilir)
    final batch = List<Map<String, dynamic>>.from(_memoryQueue);
    _memoryQueue.clear();

    for (final payload in batch) {
      await _queueLocally(payload);
    }

    // Debug ve Release modda Supabase'e gönder
    await _trySendQueued();
  }

  // ═══════════════════════════════════════════════════
  // PRIVATE — Hata İşleme Pipeline (Async)
  // ═══════════════════════════════════════════════════

  Future<void> _report({
    required Object error,
    StackTrace? stackTrace,
    required String source,
    required String severity,
    String? currentRoute,
    Map<String, dynamic>? extra,
  }) async {
    // Her zaman konsola yaz (debug + release)
    debugPrint('🔴 [$source] $error');
    if (stackTrace != null) {
      debugPrint('$stackTrace');
    }

    try {
      await _ensureInitialized();

      final payload = _buildPayload(
        error: error,
        stackTrace: stackTrace,
        source: source,
        severity: severity,
        currentRoute: currentRoute,
        extra: extra,
      );

      // ── Strateji: Önce lokale yaz, sonra Supabase'e gönder ──
      await _queueLocally(payload);

      // Debug ve Release modda Supabase'e gönder
      await _trySendQueued();
    } catch (e) {
      // Logger kendisi çökerse → sadece konsola yaz, recursive loop yok
      debugPrint('⚠️ [CrashLogger] Self-error (swallowed): $e');
    }
  }

  /// Hata payload'ını oluşturur.
  Map<String, dynamic> _buildPayload({
    required Object error,
    StackTrace? stackTrace,
    required String source,
    required String severity,
    String? currentRoute,
    Map<String, dynamic>? extra,
  }) {
    // Kullanıcı ID'si (varsa)
    String? userId;
    try {
      userId = Supabase.instance.client.auth.currentUser?.id;
    } catch (_) {
      // Auth henüz hazır değilse null kalır
    }

    return {
      'user_id': userId,
      'error_message': _truncate(error.toString(), 2000),
      'stack_trace': stackTrace != null
          ? _truncate(stackTrace.toString(), 8000)
          : null,
      'error_source': source,
      'app_version': _packageInfo?.version,
      'build_number': _packageInfo?.buildNumber,
      'current_route': currentRoute,
      'device_model': _deviceInfo?['device_model'],
      'os_name': _deviceInfo?['os_name'],
      'os_version': _deviceInfo?['os_version'],
      'device_brand': _deviceInfo?['device_brand'],
      'severity': severity,
      'extra_data': extra,
    };
  }

  /// Kuyruktaki logları Supabase'e göndermeyi dener.
  /// Başarılı gönderilen loglar kuyruktan silinir.
  Future<void> _trySendQueued() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final queue = prefs.getStringList(_queueKey);
      if (queue == null || queue.isEmpty) return;

      final remaining = <String>[];
      for (final jsonStr in queue) {
        try {
          final payload = jsonDecode(jsonStr) as Map<String, dynamic>;
          await Supabase.instance.client.from(_table).insert(payload);
        } catch (e) {
          // ── RLS rejection veya ağ hatası görünür kılındı ──
          debugPrint('⚠️ [CrashLogger] Supabase insert failed: $e');
          remaining.add(jsonStr);
        }
      }

      if (remaining.isEmpty) {
        await prefs.remove(_queueKey);
      } else {
        await prefs.setStringList(_queueKey, remaining);
      }
    } catch (e) {
      debugPrint('⚠️ [CrashLogger] Send queued failed: $e');
    }
  }

  /// Offline kuyruğa ekle (SharedPreferences).
  Future<void> _queueLocally(Map<String, dynamic> payload) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final queue = prefs.getStringList(_queueKey) ?? [];

      // Kuyruk boyutunu sınırla (max 50 log)
      if (queue.length >= 50) {
        queue.removeAt(0); // En eski logu at
      }

      queue.add(jsonEncode(payload));
      await prefs.setStringList(_queueKey, queue);
      debugPrint('📥 [CrashLogger] Log queued locally (${queue.length} total).');
    } catch (e) {
      debugPrint('⚠️ [CrashLogger] Local queue error: $e');
    }
  }

  /// Uzun metinleri güvenli şekilde kırp.
  String _truncate(String text, int maxLength) {
    if (text.length <= maxLength) return text;
    return '${text.substring(0, maxLength)}… [truncated]';
  }
}
