// ─────────────────────────────────────────────────────
// Just One+ — Kas Mapper (Köprü Sınıfı)
// Faz 10.0: GitHub exercises-dataset repo uyumlu evrensel kas eşleştirmesi.
//
// Repo'dan gelen anatomik İngilizce anahtarları (ör: "pectoralis major",
// "latissimus dorsi") iç CMS key'lerine normalize eder ve UI'da
// getLocalizedName ile Türkçe gösterim sağlar.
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

/// Supabase / GitHub repo string verilerini anatomik görselleştirme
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
    'pectorals': ('Pectoralis Major', 'Göğüs', Icons.favorite_rounded, 40, 15),
    'upper_chest': ('Pect. Major (Clav.)', 'Üst Göğüs', Icons.favorite_rounded, 35, 10),
    'lower_chest': ('Pect. Major (Stern.)', 'Alt Göğüs', Icons.favorite_rounded, 35, 10),
    'back': ('Latissimus Dorsi', 'Sırt', Icons.airline_seat_flat_rounded, 40, 15),
    'lats': ('Latissimus Dorsi', 'Sırt Kası', Icons.airline_seat_flat_rounded, 35, 12),
    'upper_back': ('Trapezius', 'Üst Sırt', Icons.airline_seat_flat_rounded, 30, 10),
    'lower_back': ('Erector Spinae', 'Alt Sırt', Icons.airline_seat_flat_rounded, 25, 10),
    'rhomboids': ('Rhomboids', 'Sırt Orta', Icons.airline_seat_flat_rounded, 20, 8),
    'shoulders': ('Deltoideus', 'Omuz', Icons.accessibility_new_rounded, 35, 15),
    'delts': ('Deltoideus', 'Omuz', Icons.accessibility_new_rounded, 35, 15),
    'front_delts': ('Anterior Deltoid', 'Ön Omuz', Icons.accessibility_new_rounded, 30, 12),
    'side_delts': ('Lateral Deltoid', 'Yan Omuz', Icons.accessibility_new_rounded, 30, 10),
    'rear_delts': ('Posterior Deltoid', 'Arka Omuz', Icons.accessibility_new_rounded, 25, 10),
    'biceps': ('Biceps Brachii', 'Biceps', Icons.fitness_center_rounded, 40, 15),
    'triceps': ('Triceps Brachii', 'Triceps', Icons.fitness_center_rounded, 35, 12),
    'forearms': ('Brachioradialis', 'Ön Kol', Icons.front_hand_rounded, 30, 10),
    'brachialis': ('Brachialis', 'Ön Kol Alt', Icons.fitness_center_rounded, 25, 8),
    'quadriceps': ('Quadriceps Femoris', 'Ön Bacak', Icons.directions_walk_rounded, 40, 15),
    'quads': ('Quadriceps Femoris', 'Ön Bacak', Icons.directions_walk_rounded, 40, 15),
    'hamstrings': ('Biceps Femoris', 'Arka Bacak', Icons.directions_walk_rounded, 35, 12),
    'glutes': ('Gluteus Maximus', 'Kalça', Icons.directions_walk_rounded, 35, 15),
    'calves': ('Gastrocnemius', 'Baldır', Icons.directions_walk_rounded, 30, 10),
    'hip_flexors': ('Iliopsoas', 'Kalça Fleksörleri', Icons.directions_walk_rounded, 20, 8),
    'adductors': ('Adductor Magnus', 'İç Bacak', Icons.directions_walk_rounded, 25, 10),
    'abductors': ('Tensor Fasciae Latae', 'Dış Bacak', Icons.directions_walk_rounded, 25, 10),
    'core': ('Rectus Abdominis', 'Karın', Icons.shield_rounded, 35, 15),
    'abs': ('Rectus Abdominis', 'Karın', Icons.shield_rounded, 35, 15),
    'obliques': ('External Oblique', 'Oblikler', Icons.shield_rounded, 25, 10),
    'transverse_abs': ('Transversus Abdominis', 'Derin Karın', Icons.shield_rounded, 20, 8),
    'neck': ('Sternocleidomastoid', 'Boyun', Icons.self_improvement_rounded, 15, 5),
    'traps': ('Trapezius', 'Trapez', Icons.airline_seat_flat_rounded, 25, 10),
    'rotator_cuff': ('Infraspinatus', 'Omuz Manşeti', Icons.accessibility_new_rounded, 20, 8),
    'serratus_anterior': ('Serratus Anterior', 'Ön Testere Kası', Icons.shield_rounded, 20, 8),
  };

  // ═══════════════════════════════════════════════════
  // REPO ALİAS HARİTASI
  // GitHub exercises-dataset'ten gelen anatomik isimleri
  // iç CMS key'lerine normalize eder.
  // ═══════════════════════════════════════════════════

  static const Map<String, String> _repoAliases = {
    // Göğüs
    'pectoralis major': 'pectorals',
    'pectoralis major sternal head': 'lower_chest',
    'pectoralis major clavicular head': 'upper_chest',
    'sternal head': 'lower_chest',
    'clavicular head': 'upper_chest',
    // Sırt
    'latissimus dorsi': 'lats',
    'trapezius lower fibers': 'lower_back',
    'trapezius middle fibers': 'upper_back',
    'trapezius upper fibers': 'traps',
    'teres major': 'back',
    'teres minor': 'rotator_cuff',
    'erector spinae': 'lower_back',
    'infraspinatus': 'rotator_cuff',
    'supraspinatus': 'rotator_cuff',
    // Omuz
    'deltoid anterior': 'front_delts',
    'deltoid lateral': 'side_delts',
    'deltoid posterior': 'rear_delts',
    'anterior deltoid': 'front_delts',
    'lateral deltoid': 'side_delts',
    'posterior deltoid': 'rear_delts',
    // Kol
    'biceps brachii': 'biceps',
    'triceps brachii': 'triceps',
    'brachioradialis': 'forearms',
    'wrist extensors': 'forearms',
    'wrist flexors': 'forearms',
    'pronators': 'forearms',
    // Bacak
    'quadriceps femoris': 'quadriceps',
    'rectus femoris': 'quadriceps',
    'vastus lateralis': 'quadriceps',
    'vastus medialis': 'quadriceps',
    'biceps femoris': 'hamstrings',
    'semitendinosus': 'hamstrings',
    'semimembranosus': 'hamstrings',
    'gluteus maximus': 'glutes',
    'gluteus medius': 'glutes',
    'gluteus minimus': 'glutes',
    'gastrocnemius': 'calves',
    'soleus': 'calves',
    'tibialis anterior': 'calves',
    'iliopsoas': 'hip_flexors',
    'sartorius': 'hip_flexors',
    'adductor magnus': 'adductors',
    'adductor longus': 'adductors',
    'adductor brevis': 'adductors',
    'gracilis': 'adductors',
    'pectineus': 'adductors',
    'tensor fasciae latae': 'abductors',
    // Core
    'rectus abdominis': 'abs',
    'external oblique': 'obliques',
    'internal oblique': 'obliques',
    'transversus abdominis': 'transverse_abs',
    'serratus anterior': 'serratus_anterior',
    // Boyun / Trapez
    'sternocleidomastoid': 'neck',
    'levator scapulae': 'neck',
    'trapezius': 'traps',
    'subclavius': 'chest',
  };

  // ═══════════════════════════════════════════════════
  // PUBLIC API
  // ═══════════════════════════════════════════════════

  /// Repo'dan gelen ham anahtar → iç CMS key'ine çevirir.
  /// Örn: "pectoralis major" → "pectorals", "chest" → "chest"
  static String resolveKey(String raw) {
    final normalized = raw.toLowerCase().trim();
    // Önce alias haritasına bak
    if (_repoAliases.containsKey(normalized)) {
      return _repoAliases[normalized]!;
    }
    // Zaten bilinen bir anahtar mı?
    if (_anatomyMap.containsKey(normalized)) {
      return normalized;
    }
    // Alt çizgi ile dene (space → underscore)
    final underscored = normalized.replaceAll(' ', '_');
    if (_anatomyMap.containsKey(underscored)) {
      return underscored;
    }
    return normalized;
  }

  /// UI'da görüntülemek için lokalize isim döndürür.
  /// [locale] = 'tr' → Türkçe, 'en' → anatomik İngilizce isim.
  static String getLocalizedName(String key, [String locale = 'tr']) {
    final resolved = resolveKey(key);
    if (locale == 'tr') {
      return _anatomyMap[resolved]?.$2 ?? _capitalize(key);
    }
    return _anatomyMap[resolved]?.$1 ?? _capitalize(key);
  }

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

  /// %100'e normalize edilmiş kas efor dağılımı.
  ///
  /// Birincil kaslar toplam eforun %70'ini, ikincil kaslar %30'unu alır.
  /// Her grup kendi içinde eşit dağılır.
  /// Eğer sadece birincil veya sadece ikincil kas varsa, o grup %100 alır.
  ///
  /// Dönen iki liste: [0] = normalize edilmiş birinciller, [1] = normalize edilmiş ikinciller
  static (List<MuscleMapResult>, List<MuscleMapResult>) mapNormalized({
    required List<String> primaries,
    required List<String> secondaries,
  }) {
    final pCount = primaries.length;
    final sCount = secondaries.length;

    // Hiç kas yoksa boş dön
    if (pCount == 0 && sCount == 0) {
      return (const [], const []);
    }

    // Ağırlık hesapla
    final double primaryShare;
    final double secondaryShare;

    if (pCount > 0 && sCount > 0) {
      primaryShare = 70.0;  // Birincil kaslar toplam %70
      secondaryShare = 30.0; // İkincil kaslar toplam %30
    } else if (pCount > 0) {
      primaryShare = 100.0;
      secondaryShare = 0.0;
    } else {
      primaryShare = 0.0;
      secondaryShare = 100.0;
    }

    // Her birincil kasın payı
    final pPerMuscle = pCount > 0 ? (primaryShare / pCount).round() : 0;
    // Her ikincil kasın payı
    final sPerMuscle = sCount > 0 ? (secondaryShare / sCount).round() : 0;

    // Yuvarlama farkını telafi et — toplamı tam 100 yap
    final rawTotal = (pPerMuscle * pCount) + (sPerMuscle * sCount);
    final diff = 100 - rawTotal; // Eksik veya fazla miktar

    // Normalize edilmiş birincil kaslar
    final normalizedPrimaries = <MuscleMapResult>[];
    for (int i = 0; i < pCount; i++) {
      final key = primaries[i];
      final base = _resolve(key, isPrimary: true);
      // Yuvarlama farkını ilk kasa ekle
      final adjustedPercent = i == 0 ? pPerMuscle + diff : pPerMuscle;
      normalizedPrimaries.add(MuscleMapResult(
        key: base.key,
        anatomicalName: base.anatomicalName,
        turkishName: base.turkishName,
        color: base.color,
        isPrimary: true,
        icon: base.icon,
        engagementPercent: adjustedPercent.clamp(1, 100),
      ));
    }

    // Normalize edilmiş ikincil kaslar
    final normalizedSecondaries = <MuscleMapResult>[];
    for (int i = 0; i < sCount; i++) {
      final key = secondaries[i];
      final base = _resolve(key, isPrimary: false);
      normalizedSecondaries.add(MuscleMapResult(
        key: base.key,
        anatomicalName: base.anatomicalName,
        turkishName: base.turkishName,
        color: base.color,
        isPrimary: false,
        icon: base.icon,
        engagementPercent: sPerMuscle.clamp(1, 100),
      ));
    }

    return (normalizedPrimaries, normalizedSecondaries);
  }

  static String getAnatomicalName(String key) {
    final resolved = resolveKey(key);
    return _anatomyMap[resolved]?.$1 ?? _capitalize(key);
  }

  static String getTurkishName(String key) {
    final resolved = resolveKey(key);
    return _anatomyMap[resolved]?.$2 ?? _capitalize(key);
  }


  // ═══════════════════════════════════════════════════
  // PRIVATE HELPERS
  // ═══════════════════════════════════════════════════

  static MuscleMapResult _resolve(String key, {required bool isPrimary}) {
    final resolved = resolveKey(key);
    final entry = _anatomyMap[resolved];

    return MuscleMapResult(
      key: resolved,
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
