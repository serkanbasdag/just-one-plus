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

// Configuration is supplied at build time with --dart-define.

/// Çevre değişkenlerini güvenli şekilde okuyan yapılandırma sınıfı.
/// Değerler [.env] dosyasından runtime'da okunur.
/// Herhangi bir anahtar eksikse [Exception] fırlatılır.
abstract final class EnvConfig {
  /// Supabase proje URL'si
  static String get supabaseUrl {
    const value = String.fromEnvironment('SUPABASE_URL');
    if (value.isEmpty) {
      throw Exception(
        '❌ SUPABASE_URL bulunamadı! '
        'SUPABASE_URL değerini --dart-define ile sağlayın.',
      );
    }
    return value;
  }

  /// Supabase anonim (public) API anahtarı
  static String get supabaseAnonKey {
    const value = String.fromEnvironment('SUPABASE_ANON_KEY');
    if (value.isEmpty) {
      throw Exception(
        '❌ SUPABASE_ANON_KEY bulunamadı! '
        'SUPABASE_ANON_KEY değerini --dart-define ile sağlayın.',
      );
    }
    return value;
  }
}
