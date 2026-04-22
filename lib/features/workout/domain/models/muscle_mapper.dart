// ─────────────────────────────────────────────────────
// Just One+ — Kas Mapper (Köprü Sınıfı)
// Faz 9.39: Dinamik Anatomi Mimarisi
//
// Supabase web panelinden gelen string verileri (ör: "chest",
// "shoulders") anatomik isim ve görselleştirme verilerine
// dönüştüren yardımcı sınıf.
//
// İleride flutter_body_atlas entegrasyonu yapıldığında,
// bu sınıf MuscleCatalog.byIdOrThrow() ile eşleştirilecek.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';

/// Tek bir kas grubunun anatomik metadata'sı.
///
/// Supabase'den gelen ham string → UI'da gösterilebilir
/// anatomik bilgiye dönüşüm sonucu.
class MuscleMapResult {
  /// Web panelinden gelen orijinal anahtar (ör: "chest").
  final String key;

  /// Kullanıcıya gösterilen anatomik isim (ör: "Pectoralis Major").
  final String anatomicalName;

  /// Türkçe karşılığı (ör: "Göğüs").
  final String turkishName;

  /// Bu kas için kullanılacak renk (Birincil: Kırmızı, İkincil: Mavi).
  final Color color;

  /// Birincil mi yoksa ikincil mi?
  final bool isPrimary;

  const MuscleMapResult({
    required this.key,
    required this.anatomicalName,
    required this.turkishName,
    required this.color,
    required this.isPrimary,
  });
}

/// Supabase / CMS string verilerini anatomik görselleştirme
/// verilerine dönüştüren köprü sınıfı.
///
/// Kullanım:
/// ```dart
/// final primaries = MuscleMapper.mapPrimaries(exercise.primaryMuscles);
/// final secondaries = MuscleMapper.mapSecondaries(exercise.secondaryMuscles);
/// ```
abstract final class MuscleMapper {
  // ═══════════════════════════════════════════════════
  // RENK SABİTLERİ
  // ═══════════════════════════════════════════════════

  /// Birincil kaslar için lüks mat kırmızı.
  static const Color primaryColor = Color(0xFFE53935);

  /// İkincil kaslar için premium mavi.
  static const Color secondaryColor = Color(0xFF42A5F5);

  /// Çalışmayan kaslar / silüet için koyu gri.
  static const Color inactiveColor = Color(0xFF424242);

  /// Silüet arka planı — tamamen saydam.
  static const Color backgroundColor = Colors.transparent;

  // ═══════════════════════════════════════════════════
  // ANATOMİK İSİM HARİTASI
  // Web panelinden gelen key → (Anatomik İsim, Türkçe İsim)
  // ═══════════════════════════════════════════════════

  static const Map<String, (String, String)> _anatomyMap = {
    // ── Göğüs ──
    'chest': ('Pectoralis Major', 'Göğüs'),
    'upper_chest': ('Pectoralis Major (Clavicular)', 'Üst Göğüs'),
    'lower_chest': ('Pectoralis Major (Sternal)', 'Alt Göğüs'),

    // ── Sırt ──
    'back': ('Latissimus Dorsi', 'Sırt'),
    'lats': ('Latissimus Dorsi', 'Lat (Sırt)'),
    'upper_back': ('Trapezius', 'Üst Sırt'),
    'lower_back': ('Erector Spinae', 'Alt Sırt'),
    'rhomboids': ('Rhomboids', 'Romboidler'),

    // ── Omuz ──
    'shoulders': ('Deltoideus', 'Omuz'),
    'front_delts': ('Anterior Deltoid', 'Ön Omuz'),
    'side_delts': ('Lateral Deltoid', 'Yan Omuz'),
    'rear_delts': ('Posterior Deltoid', 'Arka Omuz'),

    // ── Kol ──
    'biceps': ('Biceps Brachii', 'Biceps'),
    'triceps': ('Triceps Brachii', 'Triceps'),
    'forearms': ('Brachioradialis', 'Ön Kol'),
    'brachialis': ('Brachialis', 'Brachialis'),

    // ── Bacak ──
    'quadriceps': ('Quadriceps Femoris', 'Quadriceps'),
    'hamstrings': ('Biceps Femoris', 'Hamstring'),
    'glutes': ('Gluteus Maximus', 'Kalça'),
    'calves': ('Gastrocnemius', 'Baldır'),
    'hip_flexors': ('Iliopsoas', 'Kalça Fleksörleri'),
    'adductors': ('Adductor Magnus', 'İç Bacak'),

    // ── Core ──
    'core': ('Rectus Abdominis', 'Karın'),
    'abs': ('Rectus Abdominis', 'Karın'),
    'obliques': ('External Oblique', 'Oblikler'),
    'transverse_abs': ('Transversus Abdominis', 'Derin Karın'),

    // ── Boyun / Diğer ──
    'neck': ('Sternocleidomastoid', 'Boyun'),
    'traps': ('Trapezius', 'Trapez'),
    'rotator_cuff': ('Infraspinatus', 'Rotator Cuff'),
  };

  // ═══════════════════════════════════════════════════
  // PUBLIC API
  // ═══════════════════════════════════════════════════

  /// Birincil kas string listesini [MuscleMapResult] listesine dönüştürür.
  static List<MuscleMapResult> mapPrimaries(List<String> muscles) {
    return muscles.map((key) => _resolve(key, isPrimary: true)).toList();
  }

  /// İkincil kas string listesini [MuscleMapResult] listesine dönüştürür.
  static List<MuscleMapResult> mapSecondaries(List<String> muscles) {
    return muscles.map((key) => _resolve(key, isPrimary: false)).toList();
  }

  /// Tüm birincil ve ikincil kasları birleşik liste olarak döndürür.
  static List<MuscleMapResult> mapAll({
    required List<String> primaries,
    required List<String> secondaries,
  }) {
    return [
      ...mapPrimaries(primaries),
      ...mapSecondaries(secondaries),
    ];
  }

  /// Tek bir string key'i anatomik isme çevirir.
  /// Eşleşme bulunamazsa key'in kendisini capitalize eder.
  static String getAnatomicalName(String key) {
    return _anatomyMap[key.toLowerCase()]?.$1 ?? _capitalize(key);
  }

  /// Tek bir string key'i Türkçe isme çevirir.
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
    );
  }

  static String _capitalize(String s) {
    if (s.isEmpty) return s;
    return s[0].toUpperCase() + s.substring(1);
  }
}
