// ─────────────────────────────────────────────────────
// Just One+ — Uygulama Renk Paleti
// Premium, lüks ve minimalist tasarım dili için
// özelleştirilmiş renk sabitleri.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';

/// Uygulama genelinde kullanılan renk sabitleri.
/// Tüm widget'lar renkleri doğrudan hex kodu ile değil,
/// bu sınıf üzerinden referans almalıdır.
abstract final class AppColors {
  // ── Ana Marka Renkleri ──
  static const Color primary = Color(0xFF0D0D0D);
  static const Color primaryLight = Color(0xFF1A1A2E);
  static const Color accent = Color(0xFFE2B93B);
  static const Color accentLight = Color(0xFFF5D76E);

  // ── Arka Plan Renkleri ──
  static const Color backgroundDark = Color(0xFF0A0A0A);
  static const Color backgroundLight = Color(0xFFF8F8F8);
  static const Color surfaceDark = Color(0xFF1A1A1A);
  static const Color surfaceLight = Color(0xFFFFFFFF);

  // ── Metin Renkleri ──
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFFB0B0B0);
  static const Color textDark = Color(0xFF1A1A1A);
  static const Color textMuted = Color(0xFF6B6B6B);

  // ── Durum Renkleri ──
  static const Color success = Color(0xFF2ECC71);
  static const Color error = Color(0xFFE74C3C);
  static const Color warning = Color(0xFFF39C12);
  static const Color info = Color(0xFF3498DB);

  // ── Gradient Tanımları ──
  static const LinearGradient premiumGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFE2B93B), Color(0xFFD4A017)],
  );

  static const LinearGradient darkGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF1A1A2E), Color(0xFF0A0A0A)],
  );
}
