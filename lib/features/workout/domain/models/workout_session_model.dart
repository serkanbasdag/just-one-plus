// ─────────────────────────────────────────────────────
// Just One+ — Antrenman Oturum Modeli
// Domain-Driven Design: Bir antrenman seansının tüm verisi.
// Egzersizler ve setleri kapsayan üst seviye model.
// ─────────────────────────────────────────────────────

import 'package:equatable/equatable.dart';

import 'exercise_model.dart';
import 'workout_set_model.dart';

/// Bir egzersiz ve ona ait setlerin birleşimi.
///
/// Superset desteği için `supersetGroupId` alanı bulunur.
/// Aynı `supersetGroupId`'ye sahip egzersizler birlikte yapılır.
class ExerciseWithSets extends Equatable {
  /// Egzersiz tanımı.
  final ExerciseModel exercise;

  /// Bu egzersize ait setler.
  final List<WorkoutSetModel> sets;

  /// Superset grup ID'si (null ise tekil egzersiz).
  final String? supersetGroupId;

  /// Dinlenme süresi (saniye).
  final int restSeconds;

  /// Eğitmen notu.
  final String? trainerNote;

  const ExerciseWithSets({
    required this.exercise,
    required this.sets,
    this.supersetGroupId,
    this.restSeconds = 90,
    this.trainerNote,
  });

  /// JSON'dan model oluşturma.
  factory ExerciseWithSets.fromJson(Map<String, dynamic> json) {
    return ExerciseWithSets(
      exercise: ExerciseModel.fromJson(
          json['exercise'] is Map<String, dynamic>
              ? json['exercise'] as Map<String, dynamic>
              : <String, dynamic>{}),
      sets: json['sets'] != null
          ? (json['sets'] as List<dynamic>)
              .map((s) => WorkoutSetModel.fromJson(s as Map<String, dynamic>))
              .toList()
          : [],
      supersetGroupId: json['superset_group_id'] as String?,
      restSeconds: json['rest_seconds'] as int? ?? 90,
      trainerNote: json['trainer_note'] as String?,
    );
  }

  /// Modeli JSON'a çevirme.
  Map<String, dynamic> toJson() {
    return {
      'exercise': exercise.toJson(),
      'sets': sets.map((s) => s.toJson()).toList(),
      'superset_group_id': supersetGroupId,
      'rest_seconds': restSeconds,
      'trainer_note': trainerNote,
    };
  }

  /// Kopya oluşturma.
  ExerciseWithSets copyWith({
    ExerciseModel? exercise,
    List<WorkoutSetModel>? sets,
    String? supersetGroupId,
    int? restSeconds,
    String? trainerNote,
  }) {
    return ExerciseWithSets(
      exercise: exercise ?? this.exercise,
      sets: sets ?? this.sets,
      supersetGroupId: supersetGroupId ?? this.supersetGroupId,
      restSeconds: restSeconds ?? this.restSeconds,
      trainerNote: trainerNote ?? this.trainerNote,
    );
  }

  @override
  List<Object?> get props => [exercise, sets, supersetGroupId, restSeconds, trainerNote];
}

/// Tam bir antrenman seansı.
///
/// Başlangıç-bitiş zamanı, toplam volüm hesabı ve
/// tüm egzersizleri setleriyle birlikte kapsar.
class WorkoutSessionModel extends Equatable {
  /// Benzersiz tanımlayıcı.
  final String id;

  /// Antrenman başlığı (ör: "Full Body Burner").
  final String title;

  /// Antrenman açıklaması / alt başlık.
  final String? subtitle;

  /// Antrenman görseli (kart arka planı için).
  final String? imageAsset;

  /// Başlangıç zamanı.
  final DateTime? startTime;

  /// Bitiş zamanı.
  final DateTime? endTime;

  /// Toplam hacim (kg × tekrar toplamı).
  final double totalVolume;

  /// Tahmini süre (dakika).
  final int estimatedMinutes;

  /// Zorluk seviyesi (ör: "Başlangıç", "Orta", "İleri").
  final String difficulty;

  /// Bu antrenmandaki egzersizler ve setleri.
  final List<ExerciseWithSets> exercises;

  /// Eğitmen tarafından mı atandı?
  final bool isFromTrainer;

  /// Kullanıcı favori olarak işaretledi mi?
  final bool isFavorite;

  /// Antrenmanı atayan kişinin adı (DB-Ready).
  final String? assignerName;

  /// Atayan kişinin rolü (ör: 'Eğitmen', 'Sistem').
  final String? assignerRole;

  /// Atanma tarihi.
  final DateTime? assignedDate;

  /// Kullanıcı bu atanmış antrenmanı okudu mu?
  final bool isRead;

  const WorkoutSessionModel({
    required this.id,
    required this.title,
    this.subtitle,
    this.imageAsset,
    this.startTime,
    this.endTime,
    this.totalVolume = 0,
    this.estimatedMinutes = 30,
    this.difficulty = 'Orta Seviye',
    this.exercises = const [],
    this.isFromTrainer = false,
    this.isFavorite = false,
    this.assignerName,
    this.assignerRole,
    this.assignedDate,
    this.isRead = false,
  });

  /// Antrenman süresi (hesaplanmış).
  Duration? get duration {
    if (startTime != null && endTime != null) {
      return endTime!.difference(startTime!);
    }
    return null;
  }

  /// JSON'dan model oluşturma.
  factory WorkoutSessionModel.fromJson(Map<String, dynamic> json) {
    return WorkoutSessionModel(
      id: json['id']?.toString() ?? '',
      title: json['title'] as String? ?? '',
      subtitle: json['subtitle'] as String? ?? json['workout_notes'] as String?,
      imageAsset: json['image_asset'] as String?,
      startTime: json['start_time'] != null
          ? DateTime.parse(json['start_time'] as String)
          : null,
      endTime: json['end_time'] != null
          ? DateTime.parse(json['end_time'] as String)
          : null,
      totalVolume: (json['total_volume'] as num?)?.toDouble() ?? 0,
      estimatedMinutes: json['estimated_minutes'] as int? ?? 30,
      difficulty: json['difficulty'] as String? ?? 'Orta Seviye',
      exercises: json['exercises'] != null
          ? (json['exercises'] as List<dynamic>)
              .map((e) => ExerciseWithSets.fromJson(e as Map<String, dynamic>))
              .toList()
          : [],
      isFromTrainer: json['is_from_trainer'] as bool? ?? false,
      isFavorite: json['is_favorite'] as bool? ?? false,
      assignerName: json['assigner_name'] as String?,
      assignerRole: json['assigner_role'] as String?,
      assignedDate: json['assigned_date'] != null
          ? DateTime.parse(json['assigned_date'] as String)
          : null,
      isRead: json['is_read'] as bool? ?? false,
    );
  }

  /// Modeli JSON'a çevirme.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'subtitle': subtitle,
      'image_asset': imageAsset,
      'start_time': startTime?.toIso8601String(),
      'end_time': endTime?.toIso8601String(),
      'total_volume': totalVolume,
      'estimated_minutes': estimatedMinutes,
      'difficulty': difficulty,
      'exercises': exercises.map((e) => e.toJson()).toList(),
      'is_from_trainer': isFromTrainer,
      'is_favorite': isFavorite,
      'assigner_name': assignerName,
      'assigner_role': assignerRole,
      'assigned_date': assignedDate?.toIso8601String(),
      'is_read': isRead,
    };
  }

  /// Kopya oluşturma.
  WorkoutSessionModel copyWith({
    String? id,
    String? title,
    String? subtitle,
    String? imageAsset,
    DateTime? startTime,
    DateTime? endTime,
    double? totalVolume,
    int? estimatedMinutes,
    String? difficulty,
    List<ExerciseWithSets>? exercises,
    bool? isFromTrainer,
    bool? isFavorite,
    String? assignerName,
    String? assignerRole,
    DateTime? assignedDate,
    bool? isRead,
  }) {
    return WorkoutSessionModel(
      id: id ?? this.id,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      imageAsset: imageAsset ?? this.imageAsset,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      totalVolume: totalVolume ?? this.totalVolume,
      estimatedMinutes: estimatedMinutes ?? this.estimatedMinutes,
      difficulty: difficulty ?? this.difficulty,
      exercises: exercises ?? this.exercises,
      isFromTrainer: isFromTrainer ?? this.isFromTrainer,
      isFavorite: isFavorite ?? this.isFavorite,
      assignerName: assignerName ?? this.assignerName,
      assignerRole: assignerRole ?? this.assignerRole,
      assignedDate: assignedDate ?? this.assignedDate,
      isRead: isRead ?? this.isRead,
    );
  }

  @override
  List<Object?> get props => [
        id,
        title,
        subtitle,
        imageAsset,
        startTime,
        endTime,
        totalVolume,
        estimatedMinutes,
        difficulty,
        exercises,
        isFromTrainer,
        isFavorite,
        assignerName,
        assignerRole,
        assignedDate,
        isRead,
      ];
}
