// ─────────────────────────────────────────────────────
// Just One+ — Tipografi Sistemi
// Outfit (Başlıklar) + Inter (Gövde) — Google Fonts
// Beyaz metin hiyerarşisi opacity ile sağlanır.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Uygulama genelinde kullanılan metin stilleri.
/// Her TextStyle tanımı bu sınıf üzerinden yapılmalıdır.
///
/// Hiyerarşi kuralı:
/// - Başlıklar → [AppColors.onBackground] (tam parlak, %100 beyaz)
/// - Gövde metinleri → [AppColors.onBackgroundMedium] (%90 opacity)
/// - Alt metinler → [AppColors.onBackgroundSubtle] (%70 opacity)
/// - Pasif metinler → [AppColors.onBackgroundMuted] (%40 opacity)
abstract final class AppTextStyles {
  // ════════════════════════════════════════════════════
  // BAŞLIKLAR — Outfit (Tam parlak beyaz)
  // ════════════════════════════════════════════════════

  /// Hero başlık — Onboarding, splash, büyük tanıtım alanları
  static TextStyle displayLarge = GoogleFonts.outfit(
    fontSize: 40,
    fontWeight: FontWeight.w700,
    color: AppColors.onBackground, // %100 beyaz — tam parlak
    letterSpacing: -1.0,
    height: 1.1,
  );

  /// Ekran başlığı — Sayfa üst başlıkları
  static TextStyle displayMedium = GoogleFonts.outfit(
    fontSize: 32,
    fontWeight: FontWeight.w700,
    color: AppColors.onBackground,
    letterSpacing: -0.5,
    height: 1.2,
  );

  /// Bölüm başlığı — Kart başlıkları, section header
  static TextStyle displaySmall = GoogleFonts.outfit(
    fontSize: 24,
    fontWeight: FontWeight.w600,
    color: AppColors.onBackground,
    letterSpacing: -0.3,
    height: 1.25,
  );

  /// Alt bölüm başlığı — Liste grup başlıkları
  static TextStyle headlineMedium = GoogleFonts.outfit(
    fontSize: 20,
    fontWeight: FontWeight.w600,
    color: AppColors.onBackground,
    height: 1.3,
  );

  /// Küçük başlık — Kart iç başlıkları, tab etiketleri
  static TextStyle headlineSmall = GoogleFonts.outfit(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: AppColors.onBackground,
    height: 1.3,
  );

  // ════════════════════════════════════════════════════
  // GÖVDE METİNLERİ — Inter (%90 opacity beyaz)
  // ════════════════════════════════════════════════════

  /// Büyük gövde — Açıklama paragrafları, onboarding alt metinleri
  static TextStyle bodyLarge = GoogleFonts.inter(
    fontSize: 16,
    fontWeight: FontWeight.w400,
    color: AppColors.onBackgroundMedium, // %90 opacity — göz yorgunluğunu azaltır
    height: 1.6,
  );

  /// Normal gövde — Genel içerik, liste öğeleri
  static TextStyle bodyMedium = GoogleFonts.inter(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: AppColors.onBackgroundMedium,
    height: 1.5,
  );

  /// Küçük gövde — Alt bilgiler, tarihler, meta veriler
  static TextStyle bodySmall = GoogleFonts.inter(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    color: AppColors.onBackgroundSubtle, // %70 opacity — alt metin hiyerarşisi
    height: 1.4,
  );

  // ════════════════════════════════════════════════════
  // BUTON & ETİKET — Outfit (özel stiller)
  // ════════════════════════════════════════════════════

  /// Buton metni — ElevatedButton, TextButton içerikleri
  static TextStyle buttonText = GoogleFonts.outfit(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: AppColors.onPrimary, // Buton üzerinde tam beyaz
    letterSpacing: 0.3,
  );

  /// Etiket — Chip, badge, küçük kategori etiketleri
  static TextStyle label = GoogleFonts.inter(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: AppColors.onBackgroundSubtle, // %70 opacity
    letterSpacing: 0.5,
  );

  /// Overline — Üst etiket, kategori göstergesi
  static TextStyle overline = GoogleFonts.inter(
    fontSize: 10,
    fontWeight: FontWeight.w600,
    color: AppColors.onBackgroundMuted, // %40 opacity
    letterSpacing: 1.5,
  );

  /// Caption — Çok küçük yardımcı metinler, zaman damgaları
  static TextStyle caption = GoogleFonts.inter(
    fontSize: 11,
    fontWeight: FontWeight.w400,
    color: AppColors.onBackgroundMuted,
    height: 1.3,
  );

  // ════════════════════════════════════════════════════
  // INPUT ALANLARı — Inter
  // ════════════════════════════════════════════════════

  /// Input metni — Kullanıcının yazdığı metin
  static TextStyle inputText = GoogleFonts.inter(
    fontSize: 15,
    fontWeight: FontWeight.w400,
    color: AppColors.onBackground,
    height: 1.4,
  );

  /// Hint/placeholder metni
  static TextStyle inputHint = GoogleFonts.inter(
    fontSize: 15,
    fontWeight: FontWeight.w400,
    color: AppColors.onBackgroundMuted,
    height: 1.4,
  );
}
