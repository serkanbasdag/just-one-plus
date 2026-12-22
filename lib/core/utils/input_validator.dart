// ─────────────────────────────────────────────────────
// Just One+ — Input Validator Utility
// Çift katmanlı doğrulamanın istemci tarafı katmanı.
//
// GÜVENLİK: Sunucu tarafı doğrulamanın yerini almaz,
// ek bir koruma katmanıdır (defence-in-depth).
// ─────────────────────────────────────────────────────

import 'package:flutter/services.dart';

/// Paylaşılan input validation fonksiyonları.
/// Tüm repository ve servisler bu sınıfı kullanmalıdır.
abstract final class InputValidator {
  // ── Metin Doğrulama ──

  /// Metni kırpar ve uzunluk sınırı uygular.
  static String sanitizeText(String input, {int maxLength = 500}) {
    final trimmed = input.trim();
    if (trimmed.length <= maxLength) return trimmed;
    return trimmed.substring(0, maxLength);
  }

  /// Kullanıcı adı doğrulaması (1-30 karakter).
  static String? validateDisplayName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'İsim alanı boş bırakılamaz.';
    }
    if (value.trim().length > 30) {
      return 'İsim en fazla 30 karakter olabilir.';
    }
    return null; // Geçerli
  }

  /// Bio doğrulaması (max 150 karakter).
  static String? validateBio(String? value) {
    if (value != null && value.trim().length > 150) {
      return 'Biyografi en fazla 150 karakter olabilir.';
    }
    return null; // Geçerli
  }

  // ── Sayısal Doğrulama ──

  /// Pozitif tamsayıyı sınırlar.
  static int clampInt(int value, {int min = 0, int max = 99999}) {
    return value.clamp(min, max);
  }

  /// Su tüketimi doğrulaması (1-5000 ml).
  static int validateWaterAmount(int amount) {
    return amount.clamp(1, 5000);
  }

  /// Su hedefi doğrulaması (500-10000 ml).
  static int validateWaterTarget(int target) {
    return target.clamp(500, 10000);
  }

  /// Vücut ağırlığı doğrulaması (20-300 kg).
  static double validateWeight(double value) {
    return value.clamp(20.0, 300.0);
  }

  /// Boy doğrulaması (100-250 cm).
  static double validateHeight(double value) {
    return value.clamp(100.0, 250.0);
  }

  /// Kalori doğrulaması (0-9999 kcal).
  static int validateCalories(int value) {
    return value.clamp(0, 9999);
  }

  /// Antrenman süresi doğrulaması (0-86400 saniye = max 24 saat).
  static int validateDurationSeconds(int value) {
    return value.clamp(0, 86400);
  }

  // ── Arama Sorgusu ──

  /// ILIKE sorguları için özel karakterleri escape eder.
  /// '%' ve '_' karakterleri literal olarak aranır.
  static String sanitizeSearchQuery(String query) {
    return query
        .trim()
        .replaceAll('%', r'\%')
        .replaceAll('_', r'\_');
  }
}

// ═══════════════════════════════════════════════════
// MAX VALUE INPUT FORMATTER
// ═══════════════════════════════════════════════════

/// Sayısal değeri belirli bir üst sınırla kısıtlayan TextInputFormatter.
/// Örn: MaxValueInputFormatter(300) → 300'den büyük değer girilemez.
class MaxValueInputFormatter extends TextInputFormatter {
  final int maxValue;
  const MaxValueInputFormatter(this.maxValue);

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.isEmpty) return newValue;
    final parsed = int.tryParse(newValue.text);
    if (parsed == null) return oldValue;
    if (parsed > maxValue) return oldValue;
    return newValue;
  }
}
