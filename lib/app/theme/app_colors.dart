// ─────────────────────────────────────────────────────
// Just One+ — Kurumsal Renk Paleti
// Kesinleşmiş premium renk sistemi.
// Tüm widget'lar renkleri bu sınıf üzerinden referans alır.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';

/// Uygulama genelinde kullanılan kurumsal renk sabitleri.
/// Hex kodu doğrudan widget içinde KULLANILMAZ — her zaman bu sınıf referans alınır.
abstract final class AppColors {
  // ── Ana Marka Renkleri ──
  /// Midnight Blue — Birincil marka rengi (butonlar, vurgular, odak borderleri)
  static const Color primary = Color(0xFF00072D);

  /// Midnight Blue'nun hafif açık tonu — hover/pressed durumları için
  static const Color primaryLight = Color(0xFF0A1A4A);

  /// Midnight Blue'nun koyu tonu — subtle vurgular
  static const Color primaryDark = Color(0xFF000520);

  // ── Arka Plan & Yüzey Renkleri ──
  /// Pure Black — Ana scaffold arka planı
  static const Color background = Color(0xFF000000);

  /// Elevated Dark Grey — Kartlar, input alanları, modal yüzeyleri
  static const Color surface = Color(0xFF0C0C0C);

  /// Daha yüksek kotlu yüzey — İç içe kartlar, dropdown menüler
  static const Color surfaceHigh = Color(0xFF141414);

  /// En yüksek kotlu yüzey — Dialog, bottom sheet arka planı
  static const Color surfaceHighest = Color(0xFF1C1C1C);

  // ── Metin Renkleri ──
  /// Pure White — Birincil metinler, başlıklar (tam parlak)
  static const Color onBackground = Color(0xFFFFFFFF);

  /// Beyaz %90 opacity — Gövde metinleri (göz yorgunluğunu azaltır)
  static const Color onBackgroundMedium = Color(0xE6FFFFFF); // 0.9 opacity

  /// Beyaz %70 opacity — Alt metinler, açıklamalar, placeholder
  static const Color onBackgroundSubtle = Color(0xB3FFFFFF); // 0.7 opacity

  /// Beyaz %40 opacity — Devre dışı metinler, hint textler
  static const Color onBackgroundMuted = Color(0x66FFFFFF); // 0.4 opacity

  /// Midnight Blue üzerindeki metin — Buton yazıları
  static const Color onPrimary = Color(0xFFFFFFFF);

  // ── Durum Renkleri ──
  /// Başarılı işlemler
  static const Color success = Color(0xFF2ECC71);

  /// Hata durumları
  static const Color error = Color(0xFFE74C3C);

  /// Uyarı durumları
  static const Color warning = Color(0xFFF39C12);

  /// Bilgilendirme
  static const Color info = Color(0xFF3498DB);

  // ── Ayırıcı & Kenarlık Renkleri ──
  /// İnce ayırıcı çizgiler
  static const Color divider = Color(0xFF1A1A1A);

  /// Varsayılan kenarlık
  static const Color border = Color(0xFF222222);

  // ── Premium Gradient Tanımları ──

  /// Lüks Geçiş — Midnight Blue'dan Pure Black'e yumuşak dikey gradient.
  /// Onboarding, hero bölümleri ve premium arka planlar için kullanılır.
  static const LinearGradient premiumGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xFF00072D), // Midnight Blue
      Color(0xFF000000), // Pure Black
    ],
    stops: [0.0, 1.0],
  );

  /// Ters lüks geçiş — Black'ten Midnight Blue'ya
  static const LinearGradient premiumGradientReversed = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xFF000000), // Pure Black
      Color(0xFF00072D), // Midnight Blue
    ],
    stops: [0.0, 1.0],
  );

  /// Yatay lüks geçiş — Sol Midnight Blue → Sağ Black
  static const LinearGradient premiumGradientHorizontal = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [
      Color(0xFF00072D), // Midnight Blue
      Color(0xFF000000), // Pure Black
    ],
  );

  /// Radyal lüks geçiş — Merkezden dışa doğru
  static const RadialGradient premiumGradientRadial = RadialGradient(
    center: Alignment.center,
    radius: 1.0,
    colors: [
      Color(0xFF00072D), // Midnight Blue
      Color(0xFF000000), // Pure Black
    ],
  );
}
