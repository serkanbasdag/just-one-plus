// ─────────────────────────────────────────────────────
// Just One+ — Workout Model (Supabase)
// Faz 15.1: workouts tablosunun Dart veri modeli.
// ─────────────────────────────────────────────────────

/// Supabase `workouts` tablosunun Dart modeli.
/// Top 10 vitrin ve antrenman kütüphanesi için kullanılır.
class WorkoutModel {
  final String id;
  final String title;
  final String? description;
  final String? thumbnailUrl;
  final int durationMinutes;
  final String level;
  final String category;
  final String goal;
  final String? targetMuscleGroup;
  final bool isTop10;
  final int? top10Order;
  final bool isPublished;
  final bool isWorkoutOfTheDay;

  const WorkoutModel({
    required this.id,
    required this.title,
    this.description,
    this.thumbnailUrl,
    required this.durationMinutes,
    required this.level,
    required this.category,
    required this.goal,
    this.targetMuscleGroup,
    this.isTop10 = false,
    this.top10Order,
    this.isPublished = true,
    this.isWorkoutOfTheDay = false,
  });

  /// Supabase JSON → WorkoutModel
  factory WorkoutModel.fromMap(Map<String, dynamic> map) {
    return WorkoutModel(
      id: map['id']?.toString() ?? '',
      title: map['title'] as String? ?? 'İsimsiz',
      description: map['description'] as String?,
      thumbnailUrl: map['thumbnail_url'] as String?,
      durationMinutes: (map['duration_minutes'] as num?)?.toInt() ?? 0,
      level: map['level'] as String? ?? 'Orta',
      category: map['category'] as String? ?? 'Kuvvet',
      goal: map['goal'] as String? ?? 'Genel Fitness',
      targetMuscleGroup: map['target_muscle_group'] as String?,
      isTop10: map['is_top_10'] as bool? ?? false,
      top10Order: (map['top_10_order'] as num?)?.toInt(),
      isPublished: map['is_published'] as bool? ?? true,
      isWorkoutOfTheDay: map['is_workout_of_the_day'] as bool? ?? false,
    );
  }

  /// WorkoutModel → Supabase JSON
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'thumbnail_url': thumbnailUrl,
      'duration_minutes': durationMinutes,
      'level': level,
      'category': category,
      'goal': goal,
      'target_muscle_group': targetMuscleGroup,
      'is_top_10': isTop10,
      'top_10_order': top10Order,
      'is_published': isPublished,
      'is_workout_of_the_day': isWorkoutOfTheDay,
    };
  }

  /// Kullanıcıya gösterilecek alt başlık.
  /// Örn: "45 dk · Orta Seviye"
  String get subtitle => '$durationMinutes dk · $level';

  @override
  String toString() => 'WorkoutModel(id: $id, title: $title, top10: $isTop10)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WorkoutModel &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}
