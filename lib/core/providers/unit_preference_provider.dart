// ─────────────────────────────────────────────────────
// Just One+ — Unit Preference Provider
// Kullanıcının birim tercihlerini (kg/lbs, km/mi)
// Riverpod ile global olarak yönetir.
//
// DB'deki profiles tablosundan okunur.
// Tüm UI widget'ları bu provider'ları watch eder.
// ─────────────────────────────────────────────────────

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../features/profile/data/profile_stats_repository.dart';

// ═══════════════════════════════════════════════════
// DATA CLASS
// ═══════════════════════════════════════════════════

/// Kullanıcının ağırlık ve mesafe birimi tercihleri.
class UnitPreference {
  final String weightUnit;   // 'kg' veya 'lbs'
  final String distanceUnit; // 'km' veya 'mi'

  const UnitPreference({
    this.weightUnit = 'kg',
    this.distanceUnit = 'km',
  });

  /// Ağırlık birimi imperial mi?
  bool get isImperialWeight => weightUnit == 'lbs';

  /// Mesafe birimi imperial mi?
  bool get isImperialDistance => distanceUnit == 'mi';

  /// Kopya oluştur.
  UnitPreference copyWith({
    String? weightUnit,
    String? distanceUnit,
  }) {
    return UnitPreference(
      weightUnit: weightUnit ?? this.weightUnit,
      distanceUnit: distanceUnit ?? this.distanceUnit,
    );
  }

  @override
  String toString() => 'UnitPreference(weight: $weightUnit, distance: $distanceUnit)';
}

// ═══════════════════════════════════════════════════
// PROVIDERS
// ═══════════════════════════════════════════════════

/// Kullanıcının birim tercihlerini profiles tablosundan çeker.
/// Auth state değiştiğinde otomatik invalidate olur.
final unitPreferenceProvider = FutureProvider<UnitPreference>((ref) async {
  final profile = await ref.watch(currentProfileProvider.future);
  debugPrint('🔧 [unitPreferenceProvider] weight: ${profile.weightUnit}, distance: ${profile.distanceUnit}');
  return UnitPreference(
    weightUnit: profile.weightUnit,
    distanceUnit: profile.distanceUnit,
  );
});

/// Senkron erişim — UI build'larda kolayca kullanılabilir.
/// Henüz yüklenmemişse varsayılan 'kg' döner.
final weightUnitProvider = Provider<String>((ref) {
  return ref.watch(unitPreferenceProvider).valueOrNull?.weightUnit ?? 'kg';
});

/// Senkron erişim — UI build'larda kolayca kullanılabilir.
/// Henüz yüklenmemişse varsayılan 'km' döner.
final distanceUnitProvider = Provider<String>((ref) {
  return ref.watch(unitPreferenceProvider).valueOrNull?.distanceUnit ?? 'km';
});

// ═══════════════════════════════════════════════════
// UPDATE FONKSİYONU
// ═══════════════════════════════════════════════════

/// Kullanıcının birim tercihlerini Supabase profiles tablosuna yazar.
/// Ayarlar ekranından ve onboarding'den çağrılır.
Future<bool> updateUnitPreferences({
  required SupabaseClient client,
  required String userId,
  String? weightUnit,
  String? distanceUnit,
}) async {
  try {
    final updates = <String, dynamic>{};
    if (weightUnit != null) updates['weight_unit'] = weightUnit;
    if (distanceUnit != null) updates['distance_unit'] = distanceUnit;
    if (updates.isEmpty) return true;

    await client
        .from('profiles')
        .update(updates)
        .eq('id', userId);
    debugPrint('✅ Birim tercihleri güncellendi: $updates');
    return true;
  } catch (e) {
    debugPrint('❌ Birim tercihi güncelleme hatası: $e');
    return false;
  }
}
