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
  final String? imageUrl;

  /// Egzersiz filtreleme anahtarı.
  /// ExerciseModel.equipment ile eşleşir.
  final String filterKey;

  const EquipmentModel({
    required this.id,
    required this.name,
    this.imageUrl,
    required this.filterKey,
  });

  factory EquipmentModel.fromJson(Map<String, dynamic> json) {
    return EquipmentModel(
      id: json['id'] as String,
      name: json['name'] as String,
      imageUrl: json['image_url'] as String?,
      filterKey: json['filter_key'] as String? ?? json['name'] as String,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'image_url': imageUrl,
        'filter_key': filterKey,
      };
}
