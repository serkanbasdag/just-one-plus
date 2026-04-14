// ─────────────────────────────────────────────────────
// Just One+ — Egzersiz Modeli
// Domain-Driven Design: Antrenman içindeki tekil egzersiz tanımı.
// CMS (Web Panel) uyumlu — tüm alanlar veritabanından beslenecek.
// ─────────────────────────────────────────────────────

import 'package:equatable/equatable.dart';

/// Bir egzersiz hareketi tanımı.
///
/// Web Admin panelinden veya Supabase'den beslenecek şekilde
/// JSON serileştirmeye hazır yapıdadır.
class ExerciseModel extends Equatable {
  /// Benzersiz tanımlayıcı (UUID veya Supabase id).
  final String id;

  /// Egzersiz adı (ör: "Bench Press", "Squat").
  final String name;

  /// Hedef kas grubu (ör: "Göğüs", "Bacak", "Sırt").
  final String targetMuscle;

  /// Kullanılan ekipman (ör: "Barbell", "Dumbbell", "Bodyweight").
  final String equipment;

  /// Egzersiz tipi (ör: "Kuvvet", "Kardiyo", "Esneklik").
  final String exerciseType;

  /// Nasıl yapılır açıklaması (CMS'den gelir).
  final String instructions;

  /// Egzersiz görseli URL'i (Supabase Storage veya CDN).
  final String? imageUrl;

  /// Egzersiz videosunun URL'i (Supabase Storage veya CDN).
  final String? videoUrl;

  /// Hedef bölgenin anatomik kas görseli URL'i.
  final String? anatomicalImageUrl;

  const ExerciseModel({
    required this.id,
    required this.name,
    required this.targetMuscle,
    required this.equipment,
    this.exerciseType = 'Kuvvet',
    this.instructions = '',
    this.imageUrl,
    this.videoUrl,
    this.anatomicalImageUrl,
  });

  /// JSON'dan model oluşturma (Supabase / API response).
  factory ExerciseModel.fromJson(Map<String, dynamic> json) {
    return ExerciseModel(
      id: json['id'] as String,
      name: json['name'] as String,
      targetMuscle: json['target_muscle'] as String,
      equipment: json['equipment'] as String,
      exerciseType: json['exercise_type'] as String? ?? 'Kuvvet',
      instructions: json['instructions'] as String? ?? '',
      imageUrl: json['image_url'] as String?,
      videoUrl: json['video_url'] as String?,
      anatomicalImageUrl: json['anatomical_image_url'] as String?,
    );
  }

  /// Modeli JSON'a çevirme (API request / cache).
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'target_muscle': targetMuscle,
      'equipment': equipment,
      'exercise_type': exerciseType,
      'instructions': instructions,
      'image_url': imageUrl,
      'video_url': videoUrl,
      'anatomical_image_url': anatomicalImageUrl,
    };
  }

  /// Kopya oluşturma (immutable update pattern).
  ExerciseModel copyWith({
    String? id,
    String? name,
    String? targetMuscle,
    String? equipment,
    String? exerciseType,
    String? instructions,
    String? imageUrl,
    String? videoUrl,
    String? anatomicalImageUrl,
  }) {
    return ExerciseModel(
      id: id ?? this.id,
      name: name ?? this.name,
      targetMuscle: targetMuscle ?? this.targetMuscle,
      equipment: equipment ?? this.equipment,
      exerciseType: exerciseType ?? this.exerciseType,
      instructions: instructions ?? this.instructions,
      imageUrl: imageUrl ?? this.imageUrl,
      videoUrl: videoUrl ?? this.videoUrl,
      anatomicalImageUrl: anatomicalImageUrl ?? this.anatomicalImageUrl,
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        targetMuscle,
        equipment,
        exerciseType,
        instructions,
        imageUrl,
        videoUrl,
        anatomicalImageUrl,
      ];
}
