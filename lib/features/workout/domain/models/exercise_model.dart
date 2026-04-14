// ─────────────────────────────────────────────────────
// Just One+ — Egzersiz Modeli
// Domain-Driven Design: Antrenman içindeki tekil egzersiz tanımı.
// ─────────────────────────────────────────────────────

import 'package:equatable/equatable.dart';

/// Bir egzersiz hareketi tanımı.
///
/// Admin panelinden veya Supabase'den beslenecek şekilde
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

  /// Egzersiz görseli URL'i (Supabase Storage veya CDN).
  final String? imageUrl;

  const ExerciseModel({
    required this.id,
    required this.name,
    required this.targetMuscle,
    required this.equipment,
    this.imageUrl,
  });

  /// JSON'dan model oluşturma (Supabase / API response).
  factory ExerciseModel.fromJson(Map<String, dynamic> json) {
    return ExerciseModel(
      id: json['id'] as String,
      name: json['name'] as String,
      targetMuscle: json['target_muscle'] as String,
      equipment: json['equipment'] as String,
      imageUrl: json['image_url'] as String?,
    );
  }

  /// Modeli JSON'a çevirme (API request / cache).
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'target_muscle': targetMuscle,
      'equipment': equipment,
      'image_url': imageUrl,
    };
  }

  /// Kopya oluşturma (immutable update pattern).
  ExerciseModel copyWith({
    String? id,
    String? name,
    String? targetMuscle,
    String? equipment,
    String? imageUrl,
  }) {
    return ExerciseModel(
      id: id ?? this.id,
      name: name ?? this.name,
      targetMuscle: targetMuscle ?? this.targetMuscle,
      equipment: equipment ?? this.equipment,
      imageUrl: imageUrl ?? this.imageUrl,
    );
  }

  @override
  List<Object?> get props => [id, name, targetMuscle, equipment, imageUrl];
}
