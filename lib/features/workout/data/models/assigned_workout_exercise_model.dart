// ─────────────────────────────────────────────────────
// Just One+ — Assigned Workout Exercise Model
// Eğitmenin atadığı antrenman egzersiz ilişkisel modeli.
// assigned_workout_exercises tablosu + exercises(*) join.
// ─────────────────────────────────────────────────────

import '../../domain/models/exercise_model.dart';

/// Supabase'den String, num veya null gelebilen değerleri
/// güvenle int'e çevirir. DDC TypeError'larını önler.
int? _safeInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value.toString());
}

/// Supabase'den gelen değerleri güvenle double'a çevirir.
/// custom_weight gibi nullable ondalıklı alanlar için kullanılır.
double? _safeDouble(dynamic value) {
  if (value == null) return null;
  if (value is double) return value;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString());
}

/// Eğitmenin bir üyeye atadığı antrenman içindeki tekil egzersiz öğesi.
///
/// Supabase `assigned_workout_exercises` tablosunu temsil eder.
/// `exercises(*)` join ile gelen egzersiz detaylarını da içerir.
///
/// [customWeight] nullable — null ise egzersiz vücut ağırlığı ile yapılır.
/// [customRestTime] saniye cinsinden tutulur, UI'da Türkçe formata çevrilir.
class AssignedWorkoutExerciseModel {
  /// Benzersiz kayıt ID'si (UUID).
  final String id;

  /// Üst antrenman referansı (FK → assigned_workouts).
  final String assignedWorkoutId;

  /// Egzersiz referansı (FK → exercises).
  final String exerciseId;

  /// Eğitmenin atadığı set sayısı.
  final int customSets;

  /// Eğitmenin atadığı tekrar sayısı.
  final int customReps;

  /// Eğitmenin atadığı ağırlık (kg).
  /// NULL ise → vücut ağırlığı ile yapılacak egzersiz.
  final double? customWeight;

  /// Eğitmenin atadığı dinlenme süresi (SANİYE cinsinden).
  /// UI'da 60'a bölünerek dk/sn formatına çevrilir.
  final int? customRestTime;

  /// Üye tarafından tamamlandı mı?
  final bool isCompleted;

  /// Foreign key join ile gelen egzersiz detayları.
  /// `select('*, exercises(*)')` sorgusundan parse edilir.
  final ExerciseModel? exercise;

  const AssignedWorkoutExerciseModel({
    required this.id,
    required this.assignedWorkoutId,
    required this.exerciseId,
    this.customSets = 3,
    this.customReps = 10,
    this.customWeight,
    this.customRestTime,
    this.isCompleted = false,
    this.exercise,
  });

  // ═══════════════════════════════════════════════════
  // JSON / MAP PARSE
  // ═══════════════════════════════════════════════════

  /// Supabase JSON → Model
  /// Join sorgusu: `select('*, exercises(*)')` formatını parse eder.
  factory AssignedWorkoutExerciseModel.fromMap(Map<String, dynamic> map) {
    // exercises(*) join'den gelen nested obje
    // Supabase FK join: tek obje (Map) veya null gelebilir.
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

    return AssignedWorkoutExerciseModel(
      id: map['id']?.toString() ?? '',
      assignedWorkoutId: map['assigned_workout_id']?.toString() ?? '',
      exerciseId: map['exercise_id']?.toString() ?? '',
      customSets: _safeInt(map['custom_sets']) ?? 3,
      customReps: _safeInt(map['custom_reps']) ?? 10,
      customWeight: _safeDouble(map['custom_weight']),
      customRestTime: _safeInt(map['custom_rest_time']),
      isCompleted: map['is_completed'] as bool? ?? false,
      exercise: parsedExercise,
    );
  }

  // ═══════════════════════════════════════════════════
  // ZAMAN FORMATLAMA — Türkçe UX Standardı
  // ═══════════════════════════════════════════════════

  /// Dinlenme süresini Türkçe formatta gösterir.
  ///
  /// Kural: 60'a tam bölünüyorsa veya 60'tan büyükse → dakika formatı.
  /// Örnekler:
  ///   30  → "30 sn"
  ///   45  → "45 sn"
  ///   60  → "1 dk"
  ///   90  → "1 dk 30 sn"
  ///   120 → "2 dk"
  ///   180 → "3 dk"
  static String formatRestTime(int? seconds) {
    if (seconds == null || seconds <= 0) return '';
    if (seconds < 60) return '$seconds sn';

    final minutes = seconds ~/ 60;
    final remaining = seconds % 60;

    if (remaining == 0) return '$minutes dk';
    return '$minutes dk $remaining sn';
  }

  // ═══════════════════════════════════════════════════
  // COMPUTED GETTERS
  // ═══════════════════════════════════════════════════

  /// Kart alt metni: "4 Set • 12 Tekrar • 60 kg • 1 dk 30 sn"
  ///
  /// Null Safety: [customWeight] null veya 0 ise → "Vücut Ağırlığı" gösterilir.
  /// Zaman Formatı: [customRestTime] saniyeden Türkçe dk/sn formatına çevrilir.
  String get subtitle {
    final parts = <String>[];

    parts.add('$customSets Set');
    parts.add('$customReps Tekrar');

    // Ağırlık: null/0 → "Vücut Ağırlığı", aksi halde "X kg"
    if (customWeight != null && customWeight! > 0) {
      // Tam sayı ise .0 gösterme (ör: 60.0 → "60 kg")
      final weightStr = customWeight! % 1 == 0
          ? customWeight!.toInt().toString()
          : customWeight!.toStringAsFixed(1);
      parts.add('$weightStr kg');
    } else {
      parts.add('Vücut Ağırlığı');
    }

    // Dinlenme süresi: Türkçe formatlı
    final restStr = formatRestTime(customRestTime);
    if (restStr.isNotEmpty) {
      parts.add(restStr);
    }

    return parts.join(' • ');
  }

  /// Egzersiz görsel adı — join'den gelen egzersiz adı veya fallback.
  String get exerciseName => exercise?.name ?? 'Egzersiz';

  /// Güvenli görsel URL'i — ExerciseModel'in safeImageUrl'i.
  String? get imageUrl => exercise?.safeImageUrl;

  // ═══════════════════════════════════════════════════
  // IMMUTABLE COPY — Optimistic UI için
  // ═══════════════════════════════════════════════════

  /// Immutable kopyalama — Optimistic Update pattern için.
  /// Sadece değişen alanları güncelleyerek yeni instance oluşturur.
  AssignedWorkoutExerciseModel copyWith({
    String? id,
    String? assignedWorkoutId,
    String? exerciseId,
    int? customSets,
    int? customReps,
    double? customWeight,
    int? customRestTime,
    bool? isCompleted,
    ExerciseModel? exercise,
  }) {
    return AssignedWorkoutExerciseModel(
      id: id ?? this.id,
      assignedWorkoutId: assignedWorkoutId ?? this.assignedWorkoutId,
      exerciseId: exerciseId ?? this.exerciseId,
      customSets: customSets ?? this.customSets,
      customReps: customReps ?? this.customReps,
      customWeight: customWeight ?? this.customWeight,
      customRestTime: customRestTime ?? this.customRestTime,
      isCompleted: isCompleted ?? this.isCompleted,
      exercise: exercise ?? this.exercise,
    );
  }

  @override
  String toString() =>
      'AssignedWorkoutExerciseModel(exercise: ${exercise?.name}, '
      'sets: $customSets, reps: $customReps, weight: $customWeight, '
      'rest: $customRestTime, completed: $isCompleted)';
}
