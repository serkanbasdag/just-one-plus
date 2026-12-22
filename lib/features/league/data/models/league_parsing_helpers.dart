// ─────────────────────────────────────────────────────
// Just One+ — League Parsing Helpers
// Tip güvenli, esnek JSON parse yardımcı fonksiyonları.
// String/int/double dönüşümleri ve flat/nested JSON toleransı.
// ─────────────────────────────────────────────────────

import 'dart:convert';

/// Güvenli integer dönüştürücü.
/// null, int, double, num veya String formatındaki sayıları int'e çevirir.
int? parseInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return null;
    return int.tryParse(trimmed) ?? (double.tryParse(trimmed)?.toInt());
  }
  return null;
}

/// Güvenli double dönüştürücü.
/// null, int, double, num veya String formatındaki sayıları double'a çevirir.
double parseDouble(dynamic value, {double defaultValue = 0.0}) {
  if (value == null) return defaultValue;
  if (value is double) return value;
  if (value is num) return value.toDouble();
  if (value is String) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return defaultValue;
    return double.tryParse(trimmed) ?? defaultValue;
  }
  return defaultValue;
}

/// Nullable double dönüştürücü.
double? parseDoubleNullable(dynamic value) {
  if (value == null) return null;
  if (value is double) return value;
  if (value is num) return value.toDouble();
  if (value is String) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return null;
    return double.tryParse(trimmed);
  }
  return null;
}

/// Güvenli boolean dönüştürücü.
/// bool, num (1/0), String ('true', 'false', '1', '0', 't', 'f') destekler.
bool parseBool(dynamic value, {bool defaultValue = false}) {
  if (value == null) return defaultValue;
  if (value is bool) return value;
  if (value is num) return value != 0;
  if (value is String) {
    final lower = value.toLowerCase().trim();
    if (lower == 'true' || lower == 't' || lower == '1') return true;
    if (lower == 'false' || lower == 'f' || lower == '0') return false;
  }
  return defaultValue;
}

/// Nullable boolean dönüştürücü.
bool? parseBoolNullable(dynamic value) {
  if (value == null) return null;
  if (value is bool) return value;
  if (value is num) return value != 0;
  if (value is String) {
    final lower = value.toLowerCase().trim();
    if (lower == 'true' || lower == 't' || lower == '1') return true;
    if (lower == 'false' || lower == 'f' || lower == '0') return false;
  }
  return null;
}

/// Breakdown map dönüştürücü.
/// `Map<dynamic, dynamic>`, JSON string veya nested yapılardan
/// `Map<String, double>` üretir.
Map<String, double> parseBreakdown(dynamic raw) {
  if (raw == null) return {};
  if (raw is String) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty || trimmed == '{}') return {};
    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is Map) {
        return decoded.map(
          (k, v) => MapEntry(k.toString(), parseDouble(v)),
        );
      }
    } catch (_) {}
    return {};
  }
  if (raw is Map) {
    final result = <String, double>{};
    raw.forEach((k, v) {
      result[k.toString()] = parseDouble(v);
    });
    return result;
  }
  return {};
}

/// Güvenli DateTime dönüştürücü.
DateTime? parseDateTime(dynamic value) {
  if (value == null) return null;
  if (value is DateTime) return value.toLocal();
  if (value is String) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return null;
    return DateTime.tryParse(trimmed)?.toLocal();
  }
  return null;
}
