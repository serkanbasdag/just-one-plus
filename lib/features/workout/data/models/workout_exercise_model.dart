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

/// Supabase'den gelen değerleri güvenle double'a çevirir.
double? _safeDouble(dynamic value) {
  if (value == null) return null;
  if (value is double) return value;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString());
}

/// Bir antrenman içindeki tek bir egzersiz/dinlenme öğesini temsil eder.
/// Supabase `workout_exercises` ve `user_workout_exercises` tablolarından gelir.
/// `exercises(*)` join ile egzersiz detaylarını da içerir.
class WorkoutExerciseModel {
  final String id;
  final String workoutId;
  final String? exerciseId;
  final int sets;
  final int reps;

  /// Ağırlık (kg cinsinden).
  /// `user_workout_exercises` tablosunda `weight_kg` olarak tutulur.
  /// Template tablolarında bu alan olmayabilir → null.
  /// null ise → vücut ağırlığı egzersizi.
  final double? weight;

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
    this.weight,
    this.restSeconds = 60,
    this.orderIndex = 0,
    this.itemType = 'exercise',
    this.exercise,
  });

  /// Supabase JSON → WorkoutExerciseModel
  /// join sorgusu: `select('*, exercises(*)')` formatını parse eder.
  /// Hem `workout_exercises` hem `user_workout_exercises` tablolarıyla uyumlu.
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

    // weight: user_workout_exercises → 'weight_kg', workout_exercises → 'weight'
    final parsedWeight = _safeDouble(map['weight_kg']) ?? _safeDouble(map['weight']);

    return WorkoutExerciseModel(
      id: map['id']?.toString() ?? '',
      workoutId: map['workout_id']?.toString() ?? '',
      exerciseId: map['exercise_id']?.toString(),
      sets: _safeInt(map['sets']) ?? 3,
      reps: _safeInt(map['reps']) ?? 10,
      weight: parsedWeight,
      restSeconds: _safeInt(map['rest_seconds']) ?? 60,
      orderIndex: _safeInt(map['order_index']) ?? 0,
      itemType: map['item_type'] as String? ?? 'exercise',
      exercise: parsedExercise,
    );
  }

  /// Egzersiz mi yoksa dinlenme mi?
  bool get isRest => itemType == 'rest';
  bool get isExercise => itemType == 'exercise';

  /// Kart alt metni: "3 Set • 12 Tekrar • 60 kg"
  String get subtitle {
    final base = '$sets Set • $reps Tekrar';
    if (weight != null && weight! > 0) {
      final weightStr = weight! % 1 == 0
          ? weight!.toInt().toString()
          : weight!.toStringAsFixed(1);
      return '$base • $weightStr kg';
    }
    return base;
  }

  @override
  String toString() =>
      'WorkoutExerciseModel(order: $orderIndex, type: $itemType, '
      'exercise: ${exercise?.name}, weight: $weight)';
}
