// ─────────────────────────────────────────────────────
// Just One+ — Version Check Service
// Platform-aware sürüm karşılaştırma servisi.
//
// Görevler:
//   1. package_info_plus ile cihazın mevcut sürümünü alır.
//   2. dart:io Platform ile iOS/Android ayrımı yapar.
//   3. Semantic versioning (major.minor.patch) karşılaştırması.
//   4. Build number (+27 gibi) güvenli şekilde strip edilir.
//
// Sonuç Senaryoları:
//   • maintenance   → Bakım modu aktif
//   • forceUpdate   → currentVersion < minVersion
//   • softUpdate    → currentVersion < currentAppVersion
//   • upToDate      → Güncel
//
// Store linkleri Flutter tarafında hardcode olarak tanımlıdır.
// ─────────────────────────────────────────────────────

import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../config/env_config.dart';
import '../data/system_settings_repository.dart';

/// Sürüm kontrolü sonucu.
enum UpdateStatus {
  /// Bakım modu aktif — uygulama erişilemez.
  maintenance,

  /// Zorunlu güncelleme — cihazdaki sürüm < minimum sürüm.
  forceUpdate,

  /// İsteğe bağlı güncelleme — cihazdaki sürüm < güncel sürüm.
  softUpdate,

  /// Güncel — hiçbir aksiyon gerekmez.
  upToDate,
}

/// Sürüm kontrol sonucunu ve gerekli meta veriyi taşır.
class VersionCheckResult {
  final UpdateStatus status;
  final String? storeUrl;

  const VersionCheckResult({
    required this.status,
    this.storeUrl,
  });

  /// Hiçbir sorun yok — direkt devam et.
  static const upToDate = VersionCheckResult(status: UpdateStatus.upToDate);
}

/// Platform-aware sürüm karşılaştırma servisi.
class VersionCheckService {
  const VersionCheckService._();

  // ── Hardcoded Store Linkleri ──
  // Uygulama yayınlandığında gerçek linklerle güncellenecek.
  static const String _iosStoreUrl =
      'https://apps.apple.com/tr/app/just-one/id000000000';
  static const String _androidStoreUrl =
      'https://play.google.com/store/apps/details?id=com.justone.app';

  /// System settings verisini değerlendirir ve sonuç döner.
  ///
  /// [settings] null ise (fetch hatası) → [VersionCheckResult.upToDate]
  /// döner ve uygulama normal akışına devam eder (fail-safe).
  static Future<VersionCheckResult> check(SystemSettings? settings) async {
    // ── Production-Only Guard ──
    // Debug modunda veya dev/staging ortamında versiyon kontrolü atlanır.
    // Bu pop-up sadece production (canlı) sürümde gösterilir.
    if (kDebugMode || !EnvConfig.isProd) {
      debugPrint(
        '⏭️ [VersionCheck] Production değil — kontrol atlanıyor. '
        '(kDebugMode: $kDebugMode, environment: ${EnvConfig.environment})',
      );
      return VersionCheckResult.upToDate;
    }

    // ── Fail-safe: Settings alınamadıysa sessizce geç ──
    if (settings == null) {
      debugPrint('ℹ️ [VersionCheck] Settings null — kontrol atlanıyor.');
      return VersionCheckResult.upToDate;
    }

    // ── Bakım Modu Kontrolü (en yüksek öncelik) ──
    if (settings.maintenanceMode) {
      debugPrint('🔧 [VersionCheck] Bakım modu aktif.');
      return const VersionCheckResult(status: UpdateStatus.maintenance);
    }

    // ── Platform'a göre minimum sürüm ve store URL seç ──
    final String minVersion;
    final String storeUrl;

    if (Platform.isIOS) {
      minVersion = settings.iosMinVersion;
      storeUrl = _iosStoreUrl;
    } else {
      minVersion = settings.androidMinVersion;
      storeUrl = _androidStoreUrl;
    }

    // ── Cihazdaki mevcut sürümü al ──
    final packageInfo = await PackageInfo.fromPlatform();
    final currentVersion = packageInfo.version; // "1.0.0"

    debugPrint(
      '📱 [VersionCheck] '
      'Cihaz: $currentVersion | '
      'Min: $minVersion | '
      'Güncel: ${settings.currentAppVersion} | '
      'Platform: ${Platform.isIOS ? "iOS" : "Android"}',
    );

    // ── Zorunlu Güncelleme: currentVersion < minVersion ──
    if (_isVersionLessThan(currentVersion, minVersion)) {
      debugPrint('🚨 [VersionCheck] ZORUNLU GÜNCELLEME gerekli!');
      return VersionCheckResult(
        status: UpdateStatus.forceUpdate,
        storeUrl: storeUrl,
      );
    }

    // ── İsteğe Bağlı Güncelleme: currentVersion < currentAppVersion ──
    if (_isVersionLessThan(currentVersion, settings.currentAppVersion)) {
      debugPrint('💡 [VersionCheck] İsteğe bağlı güncelleme mevcut.');
      return VersionCheckResult(
        status: UpdateStatus.softUpdate,
        storeUrl: storeUrl,
      );
    }

    // ── Güncel ──
    debugPrint('✅ [VersionCheck] Uygulama güncel.');
    return VersionCheckResult.upToDate;
  }

  /// Semantic version karşılaştırması: `a < b` mi?
  ///
  /// Format: "major.minor.patch" veya "major.minor.patch+buildNumber"
  /// Build number (+27 gibi) karşılaştırmada dikkate alınmaz,
  /// sadece major.minor.patch kısmı değerlendirilir.
  ///
  /// Geçersiz format → `false` döner (fail-safe).
  static bool _isVersionLessThan(String a, String b) {
    try {
      final partsA = _parseVersion(a);
      final partsB = _parseVersion(b);

      // Major karşılaştırma
      if (partsA[0] != partsB[0]) return partsA[0] < partsB[0];
      // Minor karşılaştırma
      if (partsA[1] != partsB[1]) return partsA[1] < partsB[1];
      // Patch karşılaştırma
      return partsA[2] < partsB[2];
    } catch (e) {
      debugPrint('⚠️ [VersionCheck] Versiyon parse hatası: a=$a, b=$b — $e');
      return false; // Fail-safe: parse hatasında güncelleme zorunluluğu yok
    }
  }

  /// "1.0.0+27" → [1, 0, 0]
  /// "2.3.1"    → [2, 3, 1]
  ///
  /// Build number (+N) varsa strip edilir.
  /// Eksik segment varsa 0 ile tamamlanır (ör. "1.0" → [1, 0, 0]).
  static List<int> _parseVersion(String version) {
    // Build number'ı strip et: "1.0.0+27" → "1.0.0"
    final semver = version.split('+').first;

    final segments = semver.split('.');
    return [
      segments.isNotEmpty ? int.parse(segments[0]) : 0,
      segments.length > 1 ? int.parse(segments[1]) : 0,
      segments.length > 2 ? int.parse(segments[2]) : 0,
    ];
  }
}
