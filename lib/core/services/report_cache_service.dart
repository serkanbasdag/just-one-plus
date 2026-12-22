// ─────────────────────────────────────────────────────
// Just One+ — Report Cache Service
// Hive üzerinden rapor verilerini JSON olarak önbelleğe alır.
// Strateji: Cache-First with Network Fallback.
// ─────────────────────────────────────────────────────

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

/// Rapor verilerini Hive'da önbelleğe alır.
/// Her cache entry'si bir JSON string + timestamp tutar.
class ReportCacheService {
  static const _boxName = 'report_cache';
  static const _maxAgeMins = 30; // 30 dk sonra stale kabul

  Box<String>? _box;

  /// Hive box'ını aç. main.dart'ta Hive.initFlutter() çağrıldıktan
  /// sonra ilk kullanımda lazy-init yapılır.
  Future<void> _ensureOpen() async {
    _box ??= await Hive.openBox<String>(_boxName);
  }

  /// Veriyi cache'e yaz.
  Future<void> put(String key, dynamic jsonData) async {
    try {
      await _ensureOpen();
      final envelope = jsonEncode({
        'ts': DateTime.now().millisecondsSinceEpoch,
        'data': jsonData,
      });
      await _box!.put(key, envelope);
    } catch (e) {
      debugPrint('⚠️ Cache put error ($key): $e');
    }
  }

  /// Cache'ten oku.
  /// [allowStale] true ise süresi dolmuş veri de döner (offline fallback).
  CacheEntry? get(String key, {bool allowStale = false}) {
    try {
      if (_box == null || !_box!.isOpen) return null;
      final raw = _box!.get(key);
      if (raw == null) return null;

      final envelope = jsonDecode(raw) as Map<String, dynamic>;
      final ts = envelope['ts'] as int;
      final ageMs = DateTime.now().millisecondsSinceEpoch - ts;
      final isStale = ageMs > _maxAgeMins * 60 * 1000;

      if (isStale && !allowStale) return null;
      return CacheEntry(data: envelope['data'], isStale: isStale);
    } catch (e) {
      debugPrint('⚠️ Cache get error ($key): $e');
      return null;
    }
  }

  /// Tüm cache'i temizle.
  Future<void> clear() async {
    try {
      await _ensureOpen();
      await _box!.clear();
    } catch (e) {
      debugPrint('⚠️ Cache clear error: $e');
    }
  }
}

/// Tek bir cache girdisi.
class CacheEntry {
  final dynamic data;
  final bool isStale;
  const CacheEntry({required this.data, required this.isStale});
}

/// Riverpod provider — singleton.
final reportCacheServiceProvider = Provider<ReportCacheService>((ref) {
  return ReportCacheService();
});
