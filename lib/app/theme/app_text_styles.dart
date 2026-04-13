// ─────────────────────────────────────────────────────
// Just One+ — Tipografi Tanımları
// Google Fonts ile premium tipografi sistemi.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Uygulama genelinde kullanılan metin stilleri.
/// Tüm TextStyle tanımları bu sınıf üzerinden yapılmalıdır.
abstract final class AppTextStyles {
  // ── Başlıklar ──

  /// Büyük başlık — Hero bölümleri, onboarding ekranları
  static TextStyle displayLarge = GoogleFonts.outfit(
    fontSize: 36,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
    letterSpacing: -0.5,
  );

  /// Orta başlık — Ekran başlıkları
  static TextStyle displayMedium = GoogleFonts.outfit(
    fontSize: 28,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
    letterSpacing: -0.3,
  );

  /// Küçük başlık — Bölüm başlıkları
  static TextStyle displaySmall = GoogleFonts.outfit(
    fontSize: 22,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  // ── Gövde Metinleri ──

  /// Büyük gövde metni — Açıklama paragrafları
  static TextStyle bodyLarge = GoogleFonts.inter(
    fontSize: 16,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
    height: 1.5,
  );

  /// Normal gövde metni — Genel içerik
  static TextStyle bodyMedium = GoogleFonts.inter(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
    height: 1.5,
  );

  /// Küçük gövde metni — Alt bilgiler, etiketler
  static TextStyle bodySmall = GoogleFonts.inter(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    color: AppColors.textMuted,
    height: 1.4,
  );

  // ── Buton & Etiket Metinleri ──

  /// Buton metni
  static TextStyle buttonText = GoogleFonts.outfit(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
    letterSpacing: 0.5,
  );

  /// Etiket metni — Chip, badge, tab
  static TextStyle label = GoogleFonts.inter(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: AppColors.textMuted,
    letterSpacing: 0.5,
  );

  /// Premium/Gold etiket — Upsell ve premium rozetler
  static TextStyle premiumLabel = GoogleFonts.outfit(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    color: AppColors.accent,
    letterSpacing: 1.0,
  );
}
