// ─────────────────────────────────────────────────────
// Just One+ — User Workout Exercise Model (Kendi Rutinim)
// Supabase `user_workout_exercises` tablosunun Dart veri modeli.
// ─────────────────────────────────────────────────────

/// Kullanıcı antrenmanı içindeki tek bir egzersiz/dinlenme öğesi.
class UserWorkoutExerciseModel {
  final String id;
  final String workoutId;
  final String? exerciseId;
  final String itemType; // 'exercise' veya 'rest'
  final int sets;
  final int reps;
  final double weightKg;
  final int restSeconds;
  final int orderIndex;
  final int entryType; // 0 = reps, 1 = duration, 2 = distance
  final int primaryValue;

  const UserWorkoutExerciseModel({
    required this.id,
    required this.workoutId,
    this.exerciseId,
    this.itemType = 'exercise',
    this.sets = 3,
    this.reps = 12,
    this.weightKg = 0,
    this.restSeconds = 30,
    this.orderIndex = 0,
    this.entryType = 0,
    this.primaryValue = 12,
  });

  /// Supabase JSON → UserWorkoutExerciseModel
  factory UserWorkoutExerciseModel.fromMap(Map<String, dynamic> map) {
    return UserWorkoutExerciseModel(
      id: map['id']?.toString() ?? '',
      workoutId: map['workout_id']?.toString() ?? '',
      exerciseId: map['exercise_id']?.toString(),
      itemType: map['item_type'] as String? ?? 'exercise',
      sets: (map['sets'] as num?)?.toInt() ?? 3,
      reps: (map['reps'] as num?)?.toInt() ?? 12,
      weightKg: (map['weight_kg'] as num?)?.toDouble() ?? 0,
      restSeconds: (map['rest_seconds'] as num?)?.toInt() ?? 30,
      orderIndex: (map['order_index'] as num?)?.toInt() ?? 0,
      entryType: (map['entry_type'] as num?)?.toInt() ?? 0,
      primaryValue: (map['primary_value'] as num?)?.toInt() ?? 12,
    );
  }

  /// INSERT için Supabase JSON (id hariç — Supabase otomatik üretir).
  Map<String, dynamic> toInsertMap() {
    return {
      'workout_id': workoutId,
      'exercise_id': exerciseId,
      'item_type': itemType,
      'sets': sets,
      'reps': reps,
      'weight_kg': weightKg,
      'rest_seconds': restSeconds,
      'order_index': orderIndex,
      'entry_type': entryType,
      'primary_value': primaryValue,
    };
  }

  /// Egzersiz mi yoksa dinlenme mi?
  bool get isRest => itemType == 'rest';
  bool get isExercise => itemType == 'exercise';

  @override
  String toString() =>
      'UserWorkoutExerciseModel(order: $orderIndex, type: $itemType)';
}
