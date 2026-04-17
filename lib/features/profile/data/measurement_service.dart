// ─────────────────────────────────────────────────────
// Just One+ — Measurement Service
// DB-Ready: Şimdilik mock, ileride Supabase entegrasyonu.
// ─────────────────────────────────────────────────────

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Ölçüm verilerini yönetecek servis katmanı.
/// İleride Supabase SDK çağrılarına dönüştürülecek.
class MeasurementService {
  /// Ölçüm verilerini veritabanına kaydeder.
  ///
  /// [data] anahtarları: boy, kilo, boyun, bel, kalca,
  /// gogus, omuz, sagKol, solKol, sagBilek, solBilek,
  /// sagUstBacak, solUstBacak, sagKalf, solKalf
  ///
  /// Başarılı ise `true`, hata durumunda `false` döner.
  Future<bool> saveMeasurements(Map<String, dynamic> data) async {
    try {
      // TODO: Supabase entegrasyonunda burası:
      // await supabase.from('measurements').insert(data);
      await Future.delayed(const Duration(seconds: 1));
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Kullanıcının son ölçümlerini getirir.
  ///
  /// İleride Supabase'den çekilecek.
  Future<Map<String, dynamic>?> getLatestMeasurements() async {
    try {
      // TODO: Supabase entegrasyonunda burası:
      // final response = await supabase
      //     .from('measurements')
      //     .select()
      //     .eq('user_id', userId)
      //     .order('created_at', ascending: false)
      //     .limit(1)
      //     .maybeSingle();
      await Future.delayed(const Duration(milliseconds: 500));
      return null; // Henüz kayıt yok
    } catch (_) {
      return null;
    }
  }
}

// ═══════════════════════════════════════════════════
// RIVERPOD PROVIDER
// ═══════════════════════════════════════════════════

/// Servis provider — tek instance.
final measurementServiceProvider = Provider<MeasurementService>((ref) {
  return MeasurementService();
});
