// ─────────────────────────────────────────────────────
// Just One+ — User Workout Model (Kendi Rutinim)
// Supabase `user_workouts` tablosunun Dart veri modeli.
// ─────────────────────────────────────────────────────

/// Kullanıcının oluşturduğu kişisel antrenman modeli.
class UserWorkoutModel {
  final String id;
  final String userId;
  final String name;
  final String? description;
  final int workoutType; // 0 = Liste, 1 = Sıralı
  final String level;
  final List<String> targetArea;
  final String goal;
  final String category;
  final int durationMinutes;
  final DateTime createdAt;

  const UserWorkoutModel({
    required this.id,
    required this.userId,
    required this.name,
    this.description,
    this.workoutType = 0,
    this.level = 'Başlangıç',
    this.targetArea = const [],
    this.goal = 'Kilo Vermek',
    this.category = 'Kuvvet',
    this.durationMinutes = 10,
    required this.createdAt,
  });

  /// Supabase JSON → UserWorkoutModel
  factory UserWorkoutModel.fromMap(Map<String, dynamic> map) {
    // target_area: Supabase text[] → Dart List<String>
    List<String> parseTargetArea(dynamic raw) {
      if (raw == null) return [];
      if (raw is List) return List<String>.from(raw);
      if (raw is String && raw.isNotEmpty) return [raw];
      return [];
    }

    return UserWorkoutModel(
      id: map['id']?.toString() ?? '',
      userId: map['user_id']?.toString() ?? '',
      name: map['name'] as String? ?? 'İsimsiz',
      description: map['description'] as String?,
      workoutType: (map['workout_type'] as num?)?.toInt() ?? 0,
      level: map['level'] as String? ?? 'Başlangıç',
      targetArea: parseTargetArea(map['target_area']),
      goal: map['goal'] as String? ?? 'Kilo Vermek',
      category: map['category'] as String? ?? 'Kuvvet',
      durationMinutes: (map['duration_minutes'] as num?)?.toInt() ?? 10,
      createdAt: map['created_at'] != null
          ? DateTime.parse(map['created_at'] as String)
          : DateTime.now(),
    );
  }

  /// UserWorkoutModel → Supabase INSERT JSON
  /// `id` ve `created_at` Supabase tarafından otomatik oluşturulur.
  Map<String, dynamic> toInsertMap() {
    return {
      'user_id': userId,
      'name': name,
      'description': description,
      'workout_type': workoutType,
      'level': level,
      'target_area': targetArea,
      'goal': goal,
      'category': category,
      'duration_minutes': durationMinutes,
    };
  }

  /// Kullanıcıya gösterilecek alt başlık.
  /// Örn: "30 dk · Orta · Kuvvet"
  String get subtitle => '$durationMinutes dk · $level · $category';

  /// Antrenman tipi etiketi
  String get typeLabel => workoutType == 1 ? 'SIRALI' : 'LİSTE';

  @override
  String toString() => 'UserWorkoutModel(id: $id, name: $name)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UserWorkoutModel &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}
