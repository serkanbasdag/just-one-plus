// ─────────────────────────────────────────────────────
// Just One+ — Çevre Değişkenleri Okuyucu
// .env dosyasından güvenli değer okuma katmanı.
// Değer yoksa anlamlı hata fırlatır.
// ─────────────────────────────────────────────────────

import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Çevre değişkenlerini güvenli şekilde okuyan yapılandırma sınıfı.
/// Değerler [dotenv.env] üzerinden okunur.
/// Herhangi bir anahtar eksikse [Exception] fırlatılır.
abstract final class EnvConfig {
  /// Supabase proje URL'si
  static String get supabaseUrl =>
      dotenv.env['SUPABASE_URL'] ??
      (throw Exception(
        '❌ SUPABASE_URL bulunamadı! '
        'Lütfen .env dosyasını kontrol edin.',
      ));

  /// Supabase anonim (public) API anahtarı
  static String get supabaseAnonKey =>
      dotenv.env['SUPABASE_ANON_KEY'] ??
      (throw Exception(
        '❌ SUPABASE_ANON_KEY bulunamadı! '
        'Lütfen .env dosyasını kontrol edin.',
      ));
}
