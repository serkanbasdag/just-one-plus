// ─────────────────────────────────────────────────────
// Just One+ — Local Workout Repository (Offline/Sync)
// İleride Hive/SharedPreferences ile kalıcı depolama ve
// Supabase ile bulut senkronizasyonu yapılacak.
// Şimdilik mock fonksiyonlar.
// ─────────────────────────────────────────────────────

/// Yerel antrenman kayıt ve senkronizasyon deposu.
///
/// İnternet bağlantısı yokken verileri yerel depolamaya kaydeder,
/// bağlantı döndüğünde bulut ile senkronize eder.
class LocalWorkoutRepository {
  /// İnternet bağlantı durumu (mock).
  bool _isOnline = true;

  bool get isOnline => _isOnline;

  /// Bağlantı durumunu güncelle (ileride ConnectivityPlus ile).
  void updateConnectivity({required bool isOnline}) {
    _isOnline = isOnline;
  }

  /// Antrenmanı yerel depoya kaydet.
  ///
  /// İleride Hive/SharedPreferences kullanılacak.
  Future<bool> saveWorkoutLocally({
    required String workoutName,
    required Duration duration,
    required double totalVolume,
    required int exerciseCount,
    required List<Map<String, dynamic>> exercises,
  }) async {
    // TODO: Hive/SharedPreferences ile kalıcı kayıt
    await Future.delayed(const Duration(milliseconds: 200));

    // Mock: başarılı kayıt simülasyonu
    return true;
  }

  /// Yerel verileri bulut ile senkronize et.
  ///
  /// İleride Supabase RPC ile gerçek senkronizasyon yapılacak.
  Future<bool> syncWithCloud() async {
    if (!_isOnline) return false;

    // TODO: Supabase'e yerel verileri gönder
    await Future.delayed(const Duration(milliseconds: 500));

    // Mock: başarılı senkronizasyon simülasyonu
    return true;
  }
}
