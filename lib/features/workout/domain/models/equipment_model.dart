// ─────────────────────────────────────────────────────
// Just One+ — Teçhizat Modeli
// Faz 9.46: CMS-ready ekipman tanımı.
// İleride Supabase'den beslenecek şekilde JSON-uyumlu.
// ─────────────────────────────────────────────────────

/// Bir teçhizat/ekipman tanımı.
///
/// [filterKey] mevcut egzersiz verisindeki `equipment`
/// alanıyla eşleştirilir. CMS geçişinde kaldırılabilir.
class EquipmentModel {
  final String id;
  final String name;
  final String? nameTr;
  final bool showTurkishName;
  final String? imageUrl;
  final int exerciseCount;

  /// Egzersiz filtreleme anahtarı.
  /// ExerciseModel.equipment ile eşleşir.
  /// Backend view'ında ayrı alan yok — `name` doğrudan filterKey olarak kullanılır.
  String get filterKey => name;

  /// UI'da gösterilecek isim.
  /// Kural: showTurkishName=true ve nameTr doluysa Türkçe adı kullan, değilse İngilizce.
  /// Her durumda ilk harf büyük (Capitalize).
  String get displayName {
    final raw = (showTurkishName && nameTr != null && nameTr!.isNotEmpty)
        ? nameTr!
        : name;
    return raw.isEmpty ? raw : '${raw[0].toUpperCase()}${raw.substring(1)}';
  }

  const EquipmentModel({
    required this.id,
    required this.name,
    this.nameTr,
    this.showTurkishName = false,
    this.imageUrl,
    this.exerciseCount = 0,
  });

  factory EquipmentModel.fromJson(Map<String, dynamic> json) {
    return EquipmentModel(
      id: json['id'] as String,
      name: json['name'] as String,
      nameTr: json['name_tr'] as String?,
      showTurkishName: json['show_turkish_name'] as bool? ?? false,
      imageUrl: json['image_url'] as String?,
      exerciseCount: (json['exercise_count'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'name_tr': nameTr,
        'show_turkish_name': showTurkishName,
        'image_url': imageUrl,
        'exercise_count': exerciseCount,
      };
}
