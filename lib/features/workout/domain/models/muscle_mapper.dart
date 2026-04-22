// ─────────────────────────────────────────────────────
// Just One+ — Kas Mapper (Köprü Sınıfı)
// Faz 9.40: Elite Anatomy Dashboard Mimarisi
//
// Supabase web panelinden gelen string verileri (ör: "chest",
// "shoulders") anatomik isim, ikon ve engagement verilerine
// dönüştüren yardımcı sınıf.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';

/// Tek bir kas grubunun anatomik metadata'sı.
class MuscleMapResult {
  final String key;
  final String anatomicalName;
  final String turkishName;
  final Color color;
  final bool isPrimary;
  final IconData icon;
  final int engagementPercent;

  const MuscleMapResult({
    required this.key,
    required this.anatomicalName,
    required this.turkishName,
    required this.color,
    required this.isPrimary,
    required this.icon,
    required this.engagementPercent,
  });
}

/// Supabase / CMS string verilerini anatomik görselleştirme
/// verilerine dönüştüren köprü sınıfı.
abstract final class MuscleMapper {
  // ═══════════════════════════════════════════════════
  // RENK SABİTLERİ
  // ═══════════════════════════════════════════════════

  static const Color primaryColor = Color(0xFFE53935);
  static const Color secondaryColor = Color(0xFF42A5F5);
  static const Color inactiveColor = Color(0xFF424242);
  static const Color backgroundColor = Colors.transparent;

  // ═══════════════════════════════════════════════════
  // ANATOMİK İSİM + İKON + ENGAGEMENT HARİTASI
  // key → (Anatomik İsim, Türkçe İsim, İkon, Birincil %, İkincil %)
  // ═══════════════════════════════════════════════════

  static const Map<String, (String, String, IconData, int, int)> _anatomyMap = {
    'chest': ('Pectoralis Major', 'Göğüs', Icons.favorite_rounded, 40, 15),
    'upper_chest': ('Pect. Major (Clav.)', 'Üst Göğüs', Icons.favorite_rounded, 35, 10),
    'lower_chest': ('Pect. Major (Stern.)', 'Alt Göğüs', Icons.favorite_rounded, 35, 10),
    'back': ('Latissimus Dorsi', 'Sırt', Icons.airline_seat_flat_rounded, 40, 15),
    'lats': ('Latissimus Dorsi', 'Lat', Icons.airline_seat_flat_rounded, 35, 12),
    'upper_back': ('Trapezius', 'Üst Sırt', Icons.airline_seat_flat_rounded, 30, 10),
    'lower_back': ('Erector Spinae', 'Alt Sırt', Icons.airline_seat_flat_rounded, 25, 10),
    'rhomboids': ('Rhomboids', 'Romboidler', Icons.airline_seat_flat_rounded, 20, 8),
    'shoulders': ('Deltoideus', 'Omuz', Icons.accessibility_new_rounded, 35, 15),
    'front_delts': ('Anterior Deltoid', 'Ön Omuz', Icons.accessibility_new_rounded, 30, 12),
    'side_delts': ('Lateral Deltoid', 'Yan Omuz', Icons.accessibility_new_rounded, 30, 10),
    'rear_delts': ('Posterior Deltoid', 'Arka Omuz', Icons.accessibility_new_rounded, 25, 10),
    'biceps': ('Biceps Brachii', 'Biceps', Icons.fitness_center_rounded, 40, 15),
    'triceps': ('Triceps Brachii', 'Triceps', Icons.fitness_center_rounded, 35, 12),
    'forearms': ('Brachioradialis', 'Ön Kol', Icons.front_hand_rounded, 30, 10),
    'brachialis': ('Brachialis', 'Brachialis', Icons.fitness_center_rounded, 25, 8),
    'quadriceps': ('Quadriceps Femoris', 'Quadriceps', Icons.directions_walk_rounded, 40, 15),
    'hamstrings': ('Biceps Femoris', 'Hamstring', Icons.directions_walk_rounded, 35, 12),
    'glutes': ('Gluteus Maximus', 'Kalça', Icons.directions_walk_rounded, 35, 15),
    'calves': ('Gastrocnemius', 'Baldır', Icons.directions_walk_rounded, 30, 10),
    'hip_flexors': ('Iliopsoas', 'Kalça Fleksörleri', Icons.directions_walk_rounded, 20, 8),
    'adductors': ('Adductor Magnus', 'İç Bacak', Icons.directions_walk_rounded, 25, 10),
    'core': ('Rectus Abdominis', 'Karın', Icons.shield_rounded, 35, 15),
    'abs': ('Rectus Abdominis', 'Karın', Icons.shield_rounded, 35, 15),
    'obliques': ('External Oblique', 'Oblikler', Icons.shield_rounded, 25, 10),
    'transverse_abs': ('Transversus Abdominis', 'Derin Karın', Icons.shield_rounded, 20, 8),
    'neck': ('Sternocleidomastoid', 'Boyun', Icons.self_improvement_rounded, 15, 5),
    'traps': ('Trapezius', 'Trapez', Icons.airline_seat_flat_rounded, 25, 10),
    'rotator_cuff': ('Infraspinatus', 'Rotator Cuff', Icons.accessibility_new_rounded, 20, 8),
  };

  // ═══════════════════════════════════════════════════
  // PUBLIC API
  // ═══════════════════════════════════════════════════

  static List<MuscleMapResult> mapPrimaries(List<String> muscles) {
    return muscles.map((key) => _resolve(key, isPrimary: true)).toList();
  }

  static List<MuscleMapResult> mapSecondaries(List<String> muscles) {
    return muscles.map((key) => _resolve(key, isPrimary: false)).toList();
  }

  static List<MuscleMapResult> mapAll({
    required List<String> primaries,
    required List<String> secondaries,
  }) {
    return [
      ...mapPrimaries(primaries),
      ...mapSecondaries(secondaries),
    ];
  }

  static String getAnatomicalName(String key) {
    return _anatomyMap[key.toLowerCase()]?.$1 ?? _capitalize(key);
  }

  static String getTurkishName(String key) {
    return _anatomyMap[key.toLowerCase()]?.$2 ?? _capitalize(key);
  }

  // ═══════════════════════════════════════════════════
  // PRIVATE HELPERS
  // ═══════════════════════════════════════════════════

  static MuscleMapResult _resolve(String key, {required bool isPrimary}) {
    final normalized = key.toLowerCase().trim();
    final entry = _anatomyMap[normalized];

    return MuscleMapResult(
      key: normalized,
      anatomicalName: entry?.$1 ?? _capitalize(key),
      turkishName: entry?.$2 ?? _capitalize(key),
      color: isPrimary ? primaryColor : secondaryColor,
      isPrimary: isPrimary,
      icon: entry?.$3 ?? Icons.circle,
      engagementPercent: isPrimary ? (entry?.$4 ?? 20) : (entry?.$5 ?? 10),
    );
  }

  static String _capitalize(String s) {
    if (s.isEmpty) return s;
    return s[0].toUpperCase() + s.substring(1);
  }
}
