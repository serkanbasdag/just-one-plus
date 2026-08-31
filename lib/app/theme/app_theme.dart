// ─────────────────────────────────────────────────────
// Just One+ — Ana Tema Tanımı
// Kesinleşmiş kurumsal palet ile Dark-Only tema.
// Midnight Blue + Pure Black + Elevated Dark Grey
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Uygulama genelinde kullanılan ThemeData.
/// Sadece karanlık tema desteklenir — premium lüks hissiyle tasarlanmıştır.
abstract final class AppTheme {
  /// Karanlık tema — Tek ve varsayılan tema (lazy cache'li)
  static final ThemeData darkTheme = _buildDarkTheme();

  static ThemeData _buildDarkTheme() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,

      // ── Scaffold & Genel Arka Plan ──
      scaffoldBackgroundColor: AppColors.background, // Pure Black

      // ── Renk Şeması ──
      colorScheme: const ColorScheme.dark(
        primary: AppColors.primary,            // Midnight Blue
        onPrimary: AppColors.onPrimary,        // Pure White (buton metni)
        secondary: AppColors.primaryLight,     // Midnight Blue açık ton
        onSecondary: AppColors.onBackground,
        surface: AppColors.surface,            // Elevated Dark Grey
        onSurface: AppColors.onBackground,     // Pure White
        error: AppColors.error,
        onError: AppColors.onBackground,
      ),

      // ── Varsayılan Font ──
      textTheme: GoogleFonts.interTextTheme(
        ThemeData.dark().textTheme,
      ).apply(
        bodyColor: AppColors.onBackgroundMedium,    // %90 beyaz gövde
        displayColor: AppColors.onBackground,       // %100 beyaz başlık
      ),

      // ── AppBar — Şeffaf, minimal ──
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
        ),
        iconTheme: IconThemeData(color: AppColors.onBackground),
        titleTextStyle: TextStyle(
          fontFamily: 'Outfit',
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: AppColors.onBackground,
        ),
      ),

      // ── ElevatedButton: Midnight Blue arka plan, beyaz metin ──
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,       // Midnight Blue
          foregroundColor: AppColors.onPrimary,      // Pure White
          disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.4),
          disabledForegroundColor: AppColors.onPrimary.withValues(alpha: 0.4),
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
          minimumSize: const Size(double.infinity, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12), // 12dp radius
          ),
          textStyle: const TextStyle(
            fontFamily: 'Outfit',
            fontSize: 16,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.3,
          ),
        ),
      ),

      // ── OutlinedButton: Şeffaf, Midnight Blue border ──
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.onBackground,
          side: const BorderSide(color: AppColors.primary, width: 1.5),
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
          minimumSize: const Size(double.infinity, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontFamily: 'Outfit',
            fontSize: 16,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.3,
          ),
        ),
      ),

      // ── TextButton ──
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.onBackgroundSubtle,
          textStyle: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),

      // ── InputDecoration: Surface dolgulu, bordersız, focus'ta Midnight Blue ──
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface, // Elevated Dark Grey (0C0C0C)
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),

        // Varsayılan — border yok
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),

        // Focus anında — ince Midnight Blue border
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: AppColors.primary,  // Midnight Blue
            width: 1.5,
          ),
        ),

        // Hata durumu
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.error, width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.error, width: 1.5),
        ),

        // Metin stilleri
        hintStyle: const TextStyle(
          color: AppColors.onBackgroundMuted, // %40 opacity
          fontSize: 15,
        ),
        labelStyle: const TextStyle(
          color: AppColors.onBackgroundSubtle, // %70 opacity
          fontSize: 14,
        ),
        errorStyle: const TextStyle(
          color: AppColors.error,
          fontSize: 12,
        ),
      ),

      // ── CardTheme: Surface rengi, elevation 0, 16dp radius ──
      cardTheme: const CardThemeData(
        color: AppColors.surface,        // Elevated Dark Grey
        elevation: 0,                     // Flat tasarım
        shadowColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(16)), // 16dp radius
        ),
        margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),

      // ── BottomNavigationBar ──
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppColors.background,
        selectedItemColor: AppColors.onBackground,
        unselectedItemColor: AppColors.onBackgroundMuted,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
        showUnselectedLabels: true,
        selectedLabelStyle: TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
        unselectedLabelStyle: TextStyle(fontSize: 11, fontWeight: FontWeight.w400),
      ),

      // ── Divider ──
      dividerTheme: const DividerThemeData(
        color: AppColors.divider,
        thickness: 0.5,
        space: 0,
      ),

      // ── BottomSheet ──
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surfaceHighest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        showDragHandle: true,
        dragHandleColor: AppColors.onBackgroundMuted,
      ),

      // ── Dialog ──
      dialogTheme: const DialogThemeData(
        backgroundColor: AppColors.surfaceHighest,
        elevation: 0,
        // NOT: DialogTheme'de shape const RoundedRectangleBorder olarak
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(20)),
        ),
      ),

      // ── SnackBar ──
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.surfaceHigh,
        contentTextStyle: const TextStyle(
          color: AppColors.onBackgroundMedium,
          fontSize: 14,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),

      // ── Splash & Highlight ──
      splashColor: AppColors.primary.withValues(alpha: 0.1),
      highlightColor: AppColors.primary.withValues(alpha: 0.05),
    );
  }
}
