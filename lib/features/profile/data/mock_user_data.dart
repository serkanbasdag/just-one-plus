// ─────────────────────────────────────────────────────
// Just One+ — Mock Kullanıcı Verisi
// Profil ekranı geliştirme aşamasında kullanılacak
// statik kullanıcı modeli.
// ─────────────────────────────────────────────────────

/// Profil ekranında gösterilecek mock kullanıcı verisi.
/// Backend entegrasyonu yapıldığında bu dosya kaldırılacak.
class MockUserData {
  static const String name = 'Serkan Başdağ';
  static const String id = 'JOSC-0000001';
  static final DateTime registrationDate = DateTime(2024, 9, 15);

  // ── İstatistikler ──
  static const int totalWorkouts = 42;
  static const int totalCalories = 15400;
  static const int totalDurationMinutes = 1850;

  /// İsmin baş harfleri (Avatar için)
  static String get initials {
    final parts = name.split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}';
    }
    return parts[0][0];
  }
}
