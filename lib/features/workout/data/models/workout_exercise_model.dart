// ─────────────────────────────────────────────────────
// Just One+ — Workout Exercise Model
// Faz 16.1: Supabase workout_exercises ilişkisel model
// ─────────────────────────────────────────────────────

import '../../../workout/domain/models/exercise_model.dart';

/// Supabase'den String, num veya null gelebilen değerleri
/// güvenle int'e çevirir. DDC TypeError'larını önler.
int? _safeInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value.toString());
}

/// Bir antrenman içindeki tek bir egzersiz/dinlenme öğesini temsil eder.
/// Supabase `workout_exercises` tablosu + `exercises(*)` join'inden gelir.
class WorkoutExerciseModel {
  final String id;
  final String workoutId;
  final String? exerciseId;
  final int sets;
  final int reps;
  final int restSeconds;
  final int orderIndex;

  /// 'exercise' veya 'rest' — Kokpit'ten belirlenir.
  final String itemType;

  /// Foreign key join ile gelen egzersiz detayları.
  /// `item_type == 'rest'` olduğunda null olacaktır.
  final ExerciseModel? exercise;

  const WorkoutExerciseModel({
    required this.id,
    required this.workoutId,
    this.exerciseId,
    this.sets = 3,
    this.reps = 10,
    this.restSeconds = 60,
    this.orderIndex = 0,
    this.itemType = 'exercise',
    this.exercise,
  });

  /// Supabase JSON → WorkoutExerciseModel
  /// join sorgusu: `select('*, exercises(*)')` formatını parse eder.
  factory WorkoutExerciseModel.fromMap(Map<String, dynamic> map) {
    // exercises(*) join'den gelen nested obje
    // Supabase FK join sonucu: tek obje (Map) veya null gelebilir.
    // Bazı edge case'lerde List olarak da dönebilir — ilk elemanı al.
    ExerciseModel? parsedExercise;
    final rawExercise = map['exercises'];
    if (rawExercise != null) {
      if (rawExercise is Map<String, dynamic>) {
        parsedExercise = ExerciseModel.fromJson(rawExercise);
      } else if (rawExercise is List && rawExercise.isNotEmpty) {
        parsedExercise = ExerciseModel.fromJson(
            rawExercise.first as Map<String, dynamic>);
      }
    }

    return WorkoutExerciseModel(
      id: map['id']?.toString() ?? '',
      workoutId: map['workout_id']?.toString() ?? '',
      exerciseId: map['exercise_id']?.toString(),
      sets: _safeInt(map['sets']) ?? 3,
      reps: _safeInt(map['reps']) ?? 10,
      restSeconds: _safeInt(map['rest_seconds']) ?? 60,
      orderIndex: _safeInt(map['order_index']) ?? 0,
      itemType: map['item_type'] as String? ?? 'exercise',
      exercise: parsedExercise,
    );
  }

  /// Egzersiz mi yoksa dinlenme mi?
  bool get isRest => itemType == 'rest';
  bool get isExercise => itemType == 'exercise';

  /// Kart alt metni: "3 Set • 12 Tekrar"
  String get subtitle => '$sets Set • $reps Tekrar';

  @override
  String toString() =>
      'WorkoutExerciseModel(order: $orderIndex, type: $itemType, exercise: ${exercise?.name})';
}
