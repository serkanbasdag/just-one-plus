// ─────────────────────────────────────────────────────
// Just One+ — Çevre Değişkenleri Okuyucu
// flutter_dotenv ile ortam dosyasından değer okuma katmanı.
// Değer yoksa anlamlı hata fırlatır.
//
// KULLANIM:
// --dart-define=ENVIRONMENT=dev  → .env.dev yüklenir
// --dart-define=ENVIRONMENT=prod → .env.prod yüklenir
// pubspec.yaml assets'ine her iki dosya da eklenmelidir.
//
// NOT: .env dosyaları APK/IPA içine asset olarak gömülür.
// Bu değerler zaten public (anon key) olduğundan
// güvenlik riski oluşturmaz.
// ─────────────────────────────────────────────────────

import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Çevre değişkenlerini güvenli şekilde okuyan yapılandırma sınıfı.
/// Değerler [.env] dosyasından runtime'da okunur.
/// Herhangi bir anahtar eksikse [Exception] fırlatılır.
abstract final class EnvConfig {
  /// Supabase proje URL'si
  static String get supabaseUrl {
    final value = dotenv.env['SUPABASE_URL'] ?? '';
    if (value.isEmpty) {
      throw Exception(
        '❌ SUPABASE_URL bulunamadı! '
        'Lütfen .env dosyasını kontrol edin.',
      );
    }
    return value;
  }

  /// Supabase anonim (public) API anahtarı
  static String get supabaseAnonKey {
    final value = dotenv.env['SUPABASE_ANON_KEY'] ?? '';
    if (value.isEmpty) {
      throw Exception(
        '❌ SUPABASE_ANON_KEY bulunamadı! '
        'Lütfen .env dosyasını kontrol edin.',
      );
    }
    return value;
  }
}
