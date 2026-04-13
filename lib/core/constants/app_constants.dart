// ─────────────────────────────────────────────────────
// Just One+ — Uygulama Geneli Sabitler
// ─────────────────────────────────────────────────────

/// Uygulama genelinde kullanılan sabit değerler.
abstract final class AppConstants {
  /// Uygulama adı
  static const String appName = 'Just One+';

  /// Uygulama versiyonu
  static const String appVersion = '1.0.0';

  /// Animasyon süreleri (milisaniye)
  static const Duration animationFast = Duration(milliseconds: 200);
  static const Duration animationNormal = Duration(milliseconds: 300);
  static const Duration animationSlow = Duration(milliseconds: 500);

  /// Sayfalama limiti
  static const int defaultPageSize = 20;

  /// Minimum şifre uzunluğu
  static const int minPasswordLength = 8;

  /// Onboarding tamamlandı mı kontrolü için SharedPreferences anahtarı
  static const String onboardingCompletedKey = 'onboarding_completed';
}
