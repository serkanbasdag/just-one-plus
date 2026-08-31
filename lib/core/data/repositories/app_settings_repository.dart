// ─────────────────────────────────────────────────────
// Just One+ — App Settings Repository (Supabase)
// `app_settings` tablosundan anahtar-değer çiftlerini çeker.
// Showcase (vitrin) görsel URL'leri burada sorgulanır.
// ─────────────────────────────────────────────────────

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Supabase `app_settings` tablosuna erişim sağlayan repository.
///
/// Tablo şeması:
/// ```sql
/// key   TEXT UNIQUE NOT NULL
/// value TEXT NULL
/// ```
class AppSettingsRepository {
  final SupabaseClient _client;
  static const _table = 'app_settings';

  AppSettingsRepository(this._client);

  /// Tek bir [key] için `key`, `value` ve `metadata` sütunlarını çeker.
  ///
  /// Dönüş: Satır bulunduysa `{ 'key': '...', 'value': '...', 'metadata': {...} }`,
  /// bulunamadıysa `null`.
  Future<Map<String, dynamic>?> getSettingWithMetadata(String key) async {
    try {
      final List<dynamic> response = await _client
          .from(_table)
          .select('key, value, metadata')
          .eq('key', key)
          .limit(1);

      if (response.isEmpty) {
        debugPrint('[AppSettings] key="$key" bulunamadı');
        return null;
      }

      return response.first as Map<String, dynamic>;
    } catch (e) {
      debugPrint('[AppSettings] getSettingWithMetadata("$key") error: $e');
      return null;
    }
  }

  /// Verilen [keys] listesindeki ayarları tek sorguda çeker.
  ///
  /// Dönen Map: `{ 'showcase.free_workout': 'https://...', ... }`
  /// Bulunamayan veya null olan key'ler Map'te yer almaz.
  Future<Map<String, String>> getSettingsByKeys(List<String> keys) async {
    try {
      final List<dynamic> response = await _client
          .from(_table)
          .select('key, value')
          .inFilter('key', keys);

      final Map<String, String> result = {};
      for (final row in response) {
        final map = row as Map<String, dynamic>;
        final key = map['key'] as String?;
        final value = map['value'] as String?;
        if (key != null && value != null && value.isNotEmpty) {
          result[key] = value;
        }
      }

      debugPrint('[AppSettings] ${result.length}/${keys.length} ayar yüklendi');
      return result;
    } on TypeError catch (e) {
      debugPrint('[AppSettings] DDC TypeError: $e');
      return {};
    } catch (e) {
      debugPrint('[AppSettings] getSettingsByKeys error: $e');
      return {};
    }
  }
}
