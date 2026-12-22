// ─────────────────────────────────────────────────────
// Just One+ — Çevre Değişkenleri (Compile-Time)
// --dart-define ile derleme zamanında enjekte edilir.
// Runtime'da değiştirilemez — binary'ye gömülü sabitlerdir.
//
// KULLANIM:
// flutter run   --dart-define=ENVIRONMENT=dev \
//               --dart-define=SUPABASE_URL=... \
//               --dart-define=SUPABASE_ANON_KEY=...
//
// flutter build ios --release \
//               --dart-define=ENVIRONMENT=prod \
//               --dart-define=SUPABASE_URL=... \
//               --dart-define=SUPABASE_ANON_KEY=...
//
// GÜVENLİK: .env dosyaları artık APK/IPA'ya asset olarak
// gömülmüyor. Her build sadece kendi ortamının anahtarlarını
// içerir (dev VEYA prod — ikisi birden değil).
// ─────────────────────────────────────────────────────

/// Compile-time çevre değişkenlerini tutan yapılandırma sınıfı.
///
/// Tüm değerler `--dart-define` ile derleme zamanında sağlanır.
/// Runtime'da `.env` dosyasına bağımlılık yoktur.
abstract final class EnvConfig {
  /// Derleme zamanında --dart-define ile belirlenen ortam.
  /// Varsayılan: 'dev'
  static const String environment =
      String.fromEnvironment('ENVIRONMENT', defaultValue: 'dev');

  /// Uygulama production ortamında mı çalışıyor?
  static bool get isProd => environment == 'prod';

  /// Supabase proje URL'si (--dart-define ile sağlanır)
  static const String supabaseUrl =
      String.fromEnvironment('SUPABASE_URL');

  /// Supabase anonim (public) API anahtarı (--dart-define ile sağlanır)
  static const String supabaseAnonKey =
      String.fromEnvironment('SUPABASE_ANON_KEY');

  /// Başlatma sırasında gerekli değişkenlerin varlığını doğrular.
  /// Eksik bir anahtar varsa açıklayıcı hata fırlatır.
  static void validate() {
    if (supabaseUrl.isEmpty) {
      throw StateError(
        '❌ SUPABASE_URL bulunamadı!\n'
        'Build komutuna --dart-define=SUPABASE_URL=... eklemelisiniz.',
      );
    }
    if (supabaseAnonKey.isEmpty) {
      throw StateError(
        '❌ SUPABASE_ANON_KEY bulunamadı!\n'
        'Build komutuna --dart-define=SUPABASE_ANON_KEY=... eklemelisiniz.',
      );
    }
  }
}
