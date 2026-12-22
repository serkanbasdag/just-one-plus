// ─────────────────────────────────────────────────────
// Just One+ — Antrenman Set Modeli
// Domain-Driven Design: Bir egzersizin tekil set verisi.
// Ghost Data (önceki performans) + RPE + DropSet desteği.
// ─────────────────────────────────────────────────────

import 'package:equatable/equatable.dart';

/// Bir egzersiz seti.
///
/// Ghost Data: `previousWeight` ve `previousReps` alanları,
/// kullanıcıya önceki antrenmanındaki performansını gösterir.
/// RPE (Rate of Perceived Exertion): 1-10 arası zorluk derecesi.
class WorkoutSetModel extends Equatable {
  /// Benzersiz tanımlayıcı.
  final String id;

  /// Set numarası (1, 2, 3...).
  final int setNumber;

  /// ── Ghost Data ──
  /// Önceki antrenmandaki ağırlık (kg).
  final double? previousWeight;

  /// Önceki antrenmandaki tekrar sayısı.
  final int? previousReps;

  /// ── Mevcut Performans ──
  /// Mevcut ağırlık (kg).
  final double? weight;

  /// Mevcut tekrar sayısı.
  final int? reps;

  /// Algılanan Zorluk Derecesi (1-10).
  /// 1 = Çok kolay, 10 = Maksimum efor.
  final int? rpe;

  /// Set tamamlandı mı?
  final bool isCompleted;

  /// Drop set mi? (Ağırlık düşürülerek devam edilen set)
  final bool isDropSet;

  const WorkoutSetModel({
    required this.id,
    required this.setNumber,
    this.previousWeight,
    this.previousReps,
    this.weight,
    this.reps,
    this.rpe,
    this.isCompleted = false,
    this.isDropSet = false,
  });

  /// JSON'dan model oluşturma.
  factory WorkoutSetModel.fromJson(Map<String, dynamic> json) {
    return WorkoutSetModel(
      id: json['id'] as String,
      setNumber: json['set_number'] as int,
      previousWeight: (json['previous_weight'] as num?)?.toDouble(),
      previousReps: json['previous_reps'] as int?,
      weight: (json['weight'] as num?)?.toDouble(),
      reps: json['reps'] as int?,
      rpe: json['rpe'] as int?,
      isCompleted: json['is_completed'] as bool? ?? false,
      isDropSet: json['is_drop_set'] as bool? ?? false,
    );
  }

  /// Modeli JSON'a çevirme.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'set_number': setNumber,
      'previous_weight': previousWeight,
      'previous_reps': previousReps,
      'weight': weight,
      'reps': reps,
      'rpe': rpe,
      'is_completed': isCompleted,
      'is_drop_set': isDropSet,
    };
  }

  /// Kopya oluşturma (immutable update pattern).
  WorkoutSetModel copyWith({
    String? id,
    int? setNumber,
    double? previousWeight,
    int? previousReps,
    double? weight,
    int? reps,
    int? rpe,
    bool? isCompleted,
    bool? isDropSet,
  }) {
    return WorkoutSetModel(
      id: id ?? this.id,
      setNumber: setNumber ?? this.setNumber,
      previousWeight: previousWeight ?? this.previousWeight,
      previousReps: previousReps ?? this.previousReps,
      weight: weight ?? this.weight,
      reps: reps ?? this.reps,
      rpe: rpe ?? this.rpe,
      isCompleted: isCompleted ?? this.isCompleted,
      isDropSet: isDropSet ?? this.isDropSet,
    );
  }

  @override
  List<Object?> get props => [
        id,
        setNumber,
        previousWeight,
        previousReps,
        weight,
        reps,
        rpe,
        isCompleted,
        isDropSet,
      ];
}
