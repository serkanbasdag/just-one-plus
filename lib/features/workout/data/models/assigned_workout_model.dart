// ─────────────────────────────────────────────────────
// Just One+ — Assigned Workout Model
// Eğitmenin üyeye atadığı kişiselleştirilmiş antrenman.
// assigned_workouts tablosu + nested exercises join.
// ─────────────────────────────────────────────────────

import 'assigned_workout_exercise_model.dart';

/// Eğitmen tarafından bir üyeye atanmış antrenman programı.
///
/// Supabase `assigned_workouts` tablosunu temsil eder.
/// Nested join ile `assigned_workout_exercises(*, exercises(*))` verisini içerir.
///
/// [memberId] — Atanan üyenin ID'si (DİKKAT: Supabase kolon adı `member_id`).
/// [assignedBy] — Atayan eğitmenin ID'si.
/// [status] — Antrenman durumu: 'active', 'completed', 'cancelled'.
/// [level] — Antrenman seviyesi (ör: 'Başlangıç', 'Orta', 'İleri').
class AssignedWorkoutModel {
  /// Benzersiz kayıt ID'si (UUID).
  final String id;

  /// Antrenman başlığı (ör: "Üst Vücut Güç Programı").
  final String title;

  /// Antrenmanın başlama tarihi.
  final DateTime? startDate;

  /// Antrenman durumu: 'active' | 'completed' | 'cancelled'.
  final String status;

  /// Eğitmenin eklediği özel notlar.
  final String? notes;

  /// Antrenman seviyesi (ör: 'Başlangıç', 'Orta', 'İleri').
  final String? level;

  /// Atanan üyenin ID'si.
  /// DİKKAT: Supabase kolon adı `member_id` — `user_id` değil!
  final String memberId;

  /// Atayan eğitmenin ID'si.
  final String? assignedBy;

  /// Atayan eğitmenin adı soyadı (profiles join'den gelir).
  final String? assignerName;

  /// Atayan eğitmenin rolü (profiles join'den gelir).
  final String? assignerRole;

  /// Antrenman içindeki egzersiz listesi (nested join).
  final List<AssignedWorkoutExerciseModel> exercises;

  // ═══════════════════════════════════════════════════
  // TEMPLATE WORKOUT VERİLERİ — workouts(*) join'den gelir
  // ═══════════════════════════════════════════════════

  /// Orijinal antrenman şablonunun ID'si (FK → workouts).
  final String? templateWorkoutId;

  /// Template kapak görseli URL'i.
  final String? thumbnailUrl;

  /// Template açıklaması.
  final String? description;

  /// Template kategorisi (ör: Kuvvet, Kardiyo).
  final String? category;

  /// Template hedefi (ör: Genel Fitness).
  final String? goal;

  /// Template hedef kas grubu.
  final String? targetMuscleGroup;

  /// Template süresi (dakika).
  final int? durationMinutes;

  const AssignedWorkoutModel({
    required this.id,
    required this.title,
    this.startDate,
    this.status = 'active',
    this.notes,
    this.level,
    required this.memberId,
    this.assignedBy,
    this.assignerName,
    this.assignerRole,
    this.exercises = const [],
    this.templateWorkoutId,
    this.thumbnailUrl,
    this.description,
    this.category,
    this.goal,
    this.targetMuscleGroup,
    this.durationMinutes,
  });

  // ═══════════════════════════════════════════════════
  // JSON / MAP PARSE
  // ═══════════════════════════════════════════════════

  /// Supabase JSON → Model
  /// Nested join: `select('*, workouts(*), assigned_workout_exercises(*, exercises(*))')`
  factory AssignedWorkoutModel.fromMap(Map<String, dynamic> map) {
    // Nested assigned_workout_exercises join parse
    List<AssignedWorkoutExerciseModel> parsedExercises = [];
    final rawExercises = map['assigned_workout_exercises'];
    if (rawExercises is List) {
      parsedExercises = rawExercises
          .map((e) => AssignedWorkoutExerciseModel.fromMap(
              e as Map<String, dynamic>))
          .toList();
    }

    // workouts(*) template join parse
    final template = map['workouts'] as Map<String, dynamic>?;

    // profiles!assigned_by join parse (eğitmen bilgisi)
    final assigner = map['assigner'] as Map<String, dynamic>?;
    String? assignerFullName;
    if (assigner != null) {
      final firstName = assigner['first_name'] as String? ?? '';
      final lastName = assigner['last_name'] as String? ?? '';
      assignerFullName = '$firstName $lastName'.trim();
      if (assignerFullName.isEmpty) assignerFullName = null;
    }

    return AssignedWorkoutModel(
      id: map['id']?.toString() ?? '',
      title: map['title'] as String? ?? '',
      startDate: map['start_date'] != null
          ? DateTime.tryParse(map['start_date'].toString())
          : null,
      status: map['status'] as String? ?? 'active',
      notes: map['notes'] as String?,
      // Template seviyesi öncelikli — kokpit ile tutarlılık sağlar
      level: template?['level'] as String? ?? map['level'] as String?,
      memberId: map['member_id']?.toString() ?? '',
      assignedBy: map['assigned_by']?.toString(),
      assignerName: assignerFullName,
      assignerRole: assigner?['role'] as String?,
      exercises: parsedExercises,
      // Template verisi
      templateWorkoutId: map['workout_id']?.toString() ?? map['template_id']?.toString(),
      thumbnailUrl: template?['thumbnail_url'] as String?,
      description: template?['description'] as String?,
      category: template?['category'] as String?,
      goal: template?['goal'] as String?,
      targetMuscleGroup: template?['target_muscle_group'] as String?,
      durationMinutes: (template?['duration_minutes'] as num?)?.toInt(),
    );
  }

  // ═══════════════════════════════════════════════════
  // COMPUTED GETTERS — İlerleme Hesaplama
  // ═══════════════════════════════════════════════════

  /// Tamamlanan egzersiz sayısı.
  int get completedCount => exercises.where((e) => e.isCompleted).length;

  /// Toplam egzersiz sayısı.
  int get totalCount => exercises.length;

  /// İlerleme yüzdesi (0.0 – 1.0 aralığında).
  double get progressPercent =>
      totalCount > 0 ? completedCount / totalCount : 0.0;

  /// Tüm egzersizler tamamlandı mı?
  bool get isAllCompleted =>
      exercises.isNotEmpty && exercises.every((e) => e.isCompleted);

  /// Durum etiketi — UI'da badge olarak gösterilir.
  String get statusLabel {
    switch (status) {
      case 'completed':
        return 'Tamamlandı';
      case 'active':
        return 'Aktif';
      case 'cancelled':
        return 'İptal Edildi';
      default:
        return 'Bekliyor';
    }
  }

  /// Tahmini süre (dakika) — Template'ten geliyorsa o değer,
  /// yoksa egzersiz sayısı × 5 dk fallback.
  int get estimatedDuration => durationMinutes
      ?? (exercises.isNotEmpty ? exercises.length * 5 : 0);

  // ═══════════════════════════════════════════════════
  // IMMUTABLE COPY — Optimistic UI için
  // ═══════════════════════════════════════════════════

  /// Immutable kopyalama — State güncellemeleri için.
  AssignedWorkoutModel copyWith({
    String? id,
    String? title,
    DateTime? startDate,
    String? status,
    String? notes,
    String? level,
    String? memberId,
    String? assignedBy,
    String? assignerName,
    String? assignerRole,
    List<AssignedWorkoutExerciseModel>? exercises,
    String? templateWorkoutId,
    String? thumbnailUrl,
    String? description,
    String? category,
    String? goal,
    String? targetMuscleGroup,
    int? durationMinutes,
  }) {
    return AssignedWorkoutModel(
      id: id ?? this.id,
      title: title ?? this.title,
      startDate: startDate ?? this.startDate,
      status: status ?? this.status,
      notes: notes ?? this.notes,
      level: level ?? this.level,
      memberId: memberId ?? this.memberId,
      assignedBy: assignedBy ?? this.assignedBy,
      assignerName: assignerName ?? this.assignerName,
      assignerRole: assignerRole ?? this.assignerRole,
      exercises: exercises ?? this.exercises,
      templateWorkoutId: templateWorkoutId ?? this.templateWorkoutId,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      description: description ?? this.description,
      category: category ?? this.category,
      goal: goal ?? this.goal,
      targetMuscleGroup: targetMuscleGroup ?? this.targetMuscleGroup,
      durationMinutes: durationMinutes ?? this.durationMinutes,
    );
  }

  /// Template verilerinden Map oluşturur — WorkoutDetailScreen uyumu.
  /// WorkoutDetailScreen'in `widget.workout` map formatına uygun.
  Map<String, dynamic> toWorkoutMap() {
    return {
      'id': templateWorkoutId,
      'title': title,
      'description': description,
      'thumbnail_url': thumbnailUrl,
      'duration_minutes': durationMinutes ?? estimatedDuration,
      'level': level,
      'category': category,
      'goal': goal,
      'target_muscle_group': targetMuscleGroup,
      'assignerName': assignerName,
      'assignerRole': assignerRole,
    };
  }

  @override
  String toString() =>
      'AssignedWorkoutModel(id: $id, title: $title, status: $status, '
      'exercises: ${exercises.length}, completed: $completedCount/$totalCount)';
}
