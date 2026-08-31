// ─────────────────────────────────────────────────────
// Just One+ — System Settings Repository
// Supabase `system_settings` tablosundan (singleton row)
// bakım modu ve versiyon bilgilerini çeker.
//
// Tablo yapısı (id = 1):
//   id                  int
//   maintenance_mode    bool
//   ios_min_version     text
//   android_min_version text
//   current_app_version text
//   updated_at          timestamptz
//
// Failsafe: Hata durumunda null döner — uygulama açılışını
// ASLA bloke etmez.
// ─────────────────────────────────────────────────────

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// `system_settings` tablosundan okunan singleton ayar verisi.
class SystemSettings {
  final bool maintenanceMode;
  final String iosMinVersion;
  final String androidMinVersion;
  final String currentAppVersion;

  const SystemSettings({
    required this.maintenanceMode,
    required this.iosMinVersion,
    required this.androidMinVersion,
    required this.currentAppVersion,
  });

  /// Supabase JSON → SystemSettings
  factory SystemSettings.fromJson(Map<String, dynamic> json) {
    return SystemSettings(
      maintenanceMode: json['maintenance_mode'] as bool? ?? false,
      iosMinVersion: json['ios_min_version'] as String? ?? '1.0.0',
      androidMinVersion: json['android_min_version'] as String? ?? '1.0.0',
      currentAppVersion: json['current_app_version'] as String? ?? '1.0.0',
    );
  }
}

/// Supabase `system_settings` tablosundan veri çeken repository.
class SystemSettingsRepository {
  final SupabaseClient _client;

  SystemSettingsRepository(this._client);

  /// Singleton ayar satırını çeker.
  /// Hata durumunda `null` döner — uygulama akışını bloke etmez.
  Future<SystemSettings?> fetchSettings() async {
    try {
      final response = await _client
          .from('system_settings')
          .select()
          .eq('id', 1)
          .single();

      return SystemSettings.fromJson(response);
    } catch (e) {
      debugPrint('⚠️ [SystemSettings] Fetch hatası (sessizce geçiliyor): $e');
      return null;
    }
  }
}

/// Riverpod provider — Repository instance.
final systemSettingsRepositoryProvider = Provider<SystemSettingsRepository>(
  (ref) => SystemSettingsRepository(Supabase.instance.client),
);
