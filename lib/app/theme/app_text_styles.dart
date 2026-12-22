// ─────────────────────────────────────────────────────
// Just One+ — Tipografi Sistemi (OOM Fix v2)
// Outfit (Başlıklar) + Inter (Gövde) — Google Fonts
//
// ÖNEMLİ: Tüm TextStyle tanımları static final'dir.
// build() metotlarında GoogleFonts.outfit() / GoogleFonts.inter()
// ASLA doğrudan çağrılmamalıdır — her çağrı yeni TextStyle objesi
// oluşturur ve GC baskısı yaratır.
//
// Renk farklılıkları için: AppTextStyles.xxx.copyWith(color: ...)
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Uygulama genelinde kullanılan metin stilleri.
/// Her TextStyle tanımı bu sınıf üzerinden yapılmalıdır.
///
/// Naming convention:
///   {font}{size}w{weight}  →  outfit18w700, inter14w600
///   Suffix: Ls = letterSpacing, H = height
///
/// Renk değiştirmek için:
///   AppTextStyles.outfit18w700.copyWith(color: Colors.red)
abstract final class AppTextStyles {
  // ════════════════════════════════════════════════════
  // OUTFIT — Başlıklar, Sayısal Vurgular, CTA Butonları
  // ════════════════════════════════════════════════════

  // ── Display ──
  static final outfit40w700 = GoogleFonts.outfit(
    fontSize: 40, fontWeight: FontWeight.w700,
    letterSpacing: -1.0, height: 1.1,
  );
  static final outfit32w700 = GoogleFonts.outfit(
    fontSize: 32, fontWeight: FontWeight.w700,
    letterSpacing: -0.5, height: 1.2,
  );
  static final outfit28w800 = GoogleFonts.outfit(
    fontSize: 28, fontWeight: FontWeight.w800,
  );
  static final outfit26w800 = GoogleFonts.outfit(
    fontSize: 26, fontWeight: FontWeight.w800,
    letterSpacing: 1.2,
  );
  static final outfit24w800 = GoogleFonts.outfit(
    fontSize: 24, fontWeight: FontWeight.w800,
  );
  static final outfit24w700 = GoogleFonts.outfit(
    fontSize: 24, fontWeight: FontWeight.w700,
  );
  static final outfit24w600 = GoogleFonts.outfit(
    fontSize: 24, fontWeight: FontWeight.w600,
    letterSpacing: -0.3, height: 1.25,
  );
  static final outfit22w800 = GoogleFonts.outfit(
    fontSize: 22, fontWeight: FontWeight.w800,
  );
  static final outfit22w700 = GoogleFonts.outfit(
    fontSize: 22, fontWeight: FontWeight.w700,
  );
  static final outfit20w800 = GoogleFonts.outfit(
    fontSize: 20, fontWeight: FontWeight.w800,
  );
  static final outfit20w700 = GoogleFonts.outfit(
    fontSize: 20, fontWeight: FontWeight.w700,
  );
  static final outfit20w600 = GoogleFonts.outfit(
    fontSize: 20, fontWeight: FontWeight.w600,
    height: 1.3,
  );

  // ── Heading ──
  static final outfit18w800 = GoogleFonts.outfit(
    fontSize: 18, fontWeight: FontWeight.w800,
  );
  static final outfit18w700 = GoogleFonts.outfit(
    fontSize: 18, fontWeight: FontWeight.w700,
  );
  static final outfit18w600 = GoogleFonts.outfit(
    fontSize: 18, fontWeight: FontWeight.w600,
    height: 1.3,
  );
  static final outfit17w700 = GoogleFonts.outfit(
    fontSize: 17, fontWeight: FontWeight.w700,
    letterSpacing: 0.3,
  );
  static final outfit16w700 = GoogleFonts.outfit(
    fontSize: 16, fontWeight: FontWeight.w700,
    letterSpacing: 1,
  );
  static final outfit16w600 = GoogleFonts.outfit(
    fontSize: 16, fontWeight: FontWeight.w600,
    letterSpacing: 0.3,
  );
  static final outfit15w700 = GoogleFonts.outfit(
    fontSize: 15, fontWeight: FontWeight.w700,
    letterSpacing: 0.5,
  );
  static final outfit15w600 = GoogleFonts.outfit(
    fontSize: 15, fontWeight: FontWeight.w600,
    letterSpacing: 0.5,
  );

  // ── Label / Small ──
  static final outfit14w700 = GoogleFonts.outfit(
    fontSize: 14, fontWeight: FontWeight.w700,
    letterSpacing: 1.0,
  );
  static final outfit14w600 = GoogleFonts.outfit(
    fontSize: 14, fontWeight: FontWeight.w600,
  );
  static final outfit13w700 = GoogleFonts.outfit(
    fontSize: 13, fontWeight: FontWeight.w700,
    letterSpacing: 0.5,
  );
  static final outfit13w600 = GoogleFonts.outfit(
    fontSize: 13, fontWeight: FontWeight.w600,
  );
  static final outfit12w700 = GoogleFonts.outfit(
    fontSize: 12, fontWeight: FontWeight.w700,
    letterSpacing: 1.5,
  );
  static final outfit11w700 = GoogleFonts.outfit(
    fontSize: 11, fontWeight: FontWeight.w700,
    letterSpacing: 1.5,
  );
  static final outfit10w700 = GoogleFonts.outfit(
    fontSize: 10, fontWeight: FontWeight.w700,
  );

  // ── Mega (Timer / Stats) ──
  static final outfit48w800 = GoogleFonts.outfit(
    fontSize: 48, fontWeight: FontWeight.w800,
  );
  static final outfit72w800 = GoogleFonts.outfit(
    fontSize: 72, fontWeight: FontWeight.w800,
  );

  // ════════════════════════════════════════════════════
  // INTER — Gövde, Etiket, Meta, Input
  // ════════════════════════════════════════════════════

  // ── Body ──
  static final inter16w600 = GoogleFonts.inter(
    fontSize: 16, fontWeight: FontWeight.w600,
  );
  static final inter16w500 = GoogleFonts.inter(
    fontSize: 16, fontWeight: FontWeight.w500,
  );
  static final inter16w400 = GoogleFonts.inter(
    fontSize: 16, fontWeight: FontWeight.w400,
    height: 1.6,
  );
  static final inter15w700 = GoogleFonts.inter(
    fontSize: 15, fontWeight: FontWeight.w700,
  );
  static final inter15w600 = GoogleFonts.inter(
    fontSize: 15, fontWeight: FontWeight.w600,
  );
  static final inter15w500 = GoogleFonts.inter(
    fontSize: 15, fontWeight: FontWeight.w500,
  );
  static final inter15w400 = GoogleFonts.inter(
    fontSize: 15, fontWeight: FontWeight.w400,
    height: 1.4,
  );
  static final inter14w700 = GoogleFonts.inter(
    fontSize: 14, fontWeight: FontWeight.w700,
  );
  static final inter14w600 = GoogleFonts.inter(
    fontSize: 14, fontWeight: FontWeight.w600,
  );
  static final inter14w500 = GoogleFonts.inter(
    fontSize: 14, fontWeight: FontWeight.w500,
  );
  static final inter14w400 = GoogleFonts.inter(
    fontSize: 14, fontWeight: FontWeight.w400,
    height: 1.5,
  );
  static final inter13w700 = GoogleFonts.inter(
    fontSize: 13, fontWeight: FontWeight.w700,
  );
  static final inter13w600 = GoogleFonts.inter(
    fontSize: 13, fontWeight: FontWeight.w600,
  );
  static final inter13w500 = GoogleFonts.inter(
    fontSize: 13, fontWeight: FontWeight.w500,
  );
  static final inter13w400 = GoogleFonts.inter(
    fontSize: 13, fontWeight: FontWeight.w400,
  );

  // ── Small / Caption ──
  static final inter12w700 = GoogleFonts.inter(
    fontSize: 12, fontWeight: FontWeight.w700,
  );
  static final inter12w600 = GoogleFonts.inter(
    fontSize: 12, fontWeight: FontWeight.w600,
  );
  static final inter12w500 = GoogleFonts.inter(
    fontSize: 12, fontWeight: FontWeight.w500,
    letterSpacing: 0.5,
  );
  static final inter12w400 = GoogleFonts.inter(
    fontSize: 12, fontWeight: FontWeight.w400,
    height: 1.4,
  );
  static final inter11w700 = GoogleFonts.inter(
    fontSize: 11, fontWeight: FontWeight.w700,
  );
  static final inter11w600 = GoogleFonts.inter(
    fontSize: 11, fontWeight: FontWeight.w600,
    letterSpacing: 1,
  );
  static final inter11w500 = GoogleFonts.inter(
    fontSize: 11, fontWeight: FontWeight.w500,
    letterSpacing: 0.3,
  );
  static final inter11w400 = GoogleFonts.inter(
    fontSize: 11, fontWeight: FontWeight.w400,
    height: 1.3,
  );
  static final inter10w700 = GoogleFonts.inter(
    fontSize: 10, fontWeight: FontWeight.w700,
    letterSpacing: 1.5,
  );
  static final inter10w600 = GoogleFonts.inter(
    fontSize: 10, fontWeight: FontWeight.w600,
    letterSpacing: 1,
  );
  static final inter10w500 = GoogleFonts.inter(
    fontSize: 10, fontWeight: FontWeight.w500,
  );
  static final inter9w600 = GoogleFonts.inter(
    fontSize: 9, fontWeight: FontWeight.w600,
    letterSpacing: 1,
  );
  static final inter9w500 = GoogleFonts.inter(
    fontSize: 9, fontWeight: FontWeight.w500,
  );

  // ════════════════════════════════════════════════════
  // SEMANTIC ALIASES — Sık kullanılan roller
  // ════════════════════════════════════════════════════

  /// Ekran başlığı (Özet, Profil, vs.)
  static final screenTitle = outfit18w700;

  /// Kart başlığı
  static final cardTitle = outfit16w700;

  /// Section üst etiketi (ÇALIŞTIRILAN BÖLGELER, vb.)
  static final sectionLabel = inter10w700;

  /// Buton metni (KAYDET, PAYLAŞ, vb.)
  static final buttonLabel = outfit13w700;

  /// İstatistik değeri (büyük sayı)
  static final statValue = outfit28w800;

  /// İstatistik etiketi (KALORİ, SÜRE, vb.)
  static final statLabel = inter10w600;

  /// RPE chip text
  static final chipText = inter10w600;

  /// Input alanı hint/placeholder
  static final inputHint = inter15w400;

  /// Input alanı metni
  static final inputText = inter15w400;

  // ════════════════════════════════════════════════════
  // LEGACY ALIASES — Geriye dönük uyumluluk
  // ════════════════════════════════════════════════════

  static TextStyle get displayLarge => outfit40w700;
  static TextStyle get displayMedium => outfit32w700;
  static TextStyle get displaySmall => outfit24w600;
  static TextStyle get headlineMedium => outfit20w600;
  static TextStyle get headlineSmall => outfit18w600;
  static TextStyle get bodyLarge => inter16w400;
  static TextStyle get bodyMedium => inter14w400;
  static TextStyle get bodySmall => inter12w400;
  static TextStyle get buttonText => outfit16w600;
  static TextStyle get label => inter12w500;
  static TextStyle get overline => inter10w600;
  static TextStyle get caption => inter11w400;
}
