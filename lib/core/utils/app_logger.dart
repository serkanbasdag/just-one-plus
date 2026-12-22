// ─────────────────────────────────────────────────────
// Just One+ — Central Application Logger
// Production-safe loglama katmanı.
//
// Release modda TÜM konsol çıktısı sessizleştirilir.
// String interpolasyon maliyeti closure sayesinde sıfırlanır:
// → kReleaseMode'da closure çağrılmaz, string oluşturulmaz.
//
// KULLANIM:
//   AppLogger.info(() => 'Kullanıcı giriş yaptı: $email');
//   AppLogger.warn(() => 'Beklenmeyen durum: $code');
//   AppLogger.error(() => 'API hatası', e, stackTrace);
// ─────────────────────────────────────────────────────

import 'package:flutter/foundation.dart';

/// Production-safe merkezi logger.
///
/// Tüm metotlar `String Function()` closure alır.
/// Release modda closure çağrılmaz → string interpolasyon
/// maliyeti tamamen ortadan kalkar.
///
/// ```dart
/// // ✅ Doğru kullanım — release'de maliyet sıfır
/// AppLogger.info(() => 'Kullanıcı: $userId, workout: $workoutId');
///
/// // ❌ Yanlış kullanım — string her zaman oluşturulur
/// AppLogger.info(() => 'Statik mesaj'); // sorun yok ama closure gereksiz
/// debugPrint('Eski yöntem: $userId');   // string release'de de oluşturulur
/// ```
abstract final class AppLogger {
  /// Genel bilgilendirme logu.
  /// Başlatma sekansı, veri akışı, state değişimleri.
  static void info(String Function() message) {
    if (kDebugMode) debugPrint(message());
  }

  /// Uyarı seviyesi — beklenmeyen ama yönetilebilir durumlar.
  /// Fallback'ler, retry'lar, boş yanıtlar.
  static void warn(String Function() message) {
    if (kDebugMode) debugPrint('⚠️ ${message()}');
  }

  /// Hata seviyesi — yakalanan istisnalar.
  /// Debug modda konsola yazar.
  /// CrashLoggerService ile entegrasyon gerekirse buradan yapılır.
  static void error(String Function() message, [Object? error, StackTrace? stack]) {
    if (kDebugMode) {
      debugPrint('🔴 ${message()}');
      if (error != null) debugPrint('   Error: $error');
      if (stack != null) debugPrint('   $stack');
    }
  }
}
