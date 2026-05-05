// ─────────────────────────────────────────────────────
// Just One+ — Egzersiz Modeli
// Domain-Driven Design: Antrenman içindeki tekil egzersiz tanımı.
// Faz 10.0: GitHub hasaneyldrm/exercises-dataset şemasına tam uyumlu.
// ─────────────────────────────────────────────────────

import 'package:equatable/equatable.dart';

/// Bir egzersiz hareketi tanımı.
///
/// GitHub exercises-dataset (1.324 egzersiz) ve Supabase mimarisine
/// tam uyumlu evrensel veri modeli.
///
/// [target] birincil hedef kası (İngilizce evrensel anahtar) temsil eder.
/// [synergists] ikincil yardımcı kasları tutar.
/// Bu veriler [MuscleMapper] aracılığıyla anatomik görsele dönüştürülür.
class ExerciseModel extends Equatable {
  /// Benzersiz tanımlayıcı (UUID veya Supabase id).
  final String id;

  /// Egzersiz adı — İngilizce (ör: "Bench Press", "Squat").
  final String name;

  /// Çoklu dil destekli talimatlar.
  /// Repo formatı: {'en': ['Step 1...', 'Step 2...'], 'tr': ['Adım 1...', 'Adım 2...']}
  final Map<String, List<String>> instructions;

  /// Birincil hedef kas — evrensel İngilizce anahtar.
  /// Repo'dan gelen değer (ör: "pectorals", "lats", "glutes", "biceps").
  final String target;

  /// İkincil (yardımcı) çalışan kas grupları — Mavi ile gösterilir.
  /// Repo'dan gelen liste (ör: ["triceps", "delts"]).
  final List<String> synergists;

  /// Kullanılan ekipman (ör: "barbell", "dumbbell", "body weight").
  final String equipment;

  /// Egzersiz tipi — iş mantığı için kritik (Set/Tekrar mı, Süre mi?).
  /// Değerler: "Kuvvet", "Kardiyo", "İzometrik", "Esneklik".
  final String exerciseType;

  /// Statik kapak görseli URL'i (.jpg — kütüphane kartlarında kullanılır).
  final String? thumbnailUrl;

  /// Animasyon GIF URL'i (.gif — detay sayfasında tıkla-oynat).
  final String? gifUrl;

  /// Panelden girilecek manuel alternatif egzersiz ID'leri.
  final List<String> alternativeExerciseIds;

  const ExerciseModel({
    required this.id,
    required this.name,
    required this.target,
    required this.equipment,
    this.instructions = const {},
    this.synergists = const [],
    this.exerciseType = 'Kuvvet',
    this.thumbnailUrl,
    this.gifUrl,
    this.alternativeExerciseIds = const [],
  });

  /// JSON'dan model oluşturma (GitHub repo / Supabase response uyumlu).
  factory ExerciseModel.fromJson(Map<String, dynamic> json) {
    // instructions: Supabase text[] kolonları VEYA eski Map formatı desteği
    Map<String, List<String>> parsedInstructions = {};

    // ── 1) Supabase ayrı kolon formatı: instructions_tr text[], instructions_en text[] ──
    final rawTr = json['instructions_tr'];
    final rawEn = json['instructions_en'];

    if (rawTr != null && rawTr is List && rawTr.isNotEmpty) {
      parsedInstructions['tr'] = List<String>.from(rawTr);
    }
    if (rawEn != null && rawEn is List && rawEn.isNotEmpty) {
      parsedInstructions['en'] = List<String>.from(rawEn);
    }

    // ── 2) Fallback: eski Map formatı { 'en': [...], 'tr': [...] } ──
    if (parsedInstructions.isEmpty) {
      final rawInstructions = json['instructions'];
      if (rawInstructions is Map) {
        parsedInstructions = rawInstructions.map((key, value) {
          if (value is List) {
            return MapEntry(
                key as String, value.map((e) => e as String).toList());
          } else if (value is String) {
            return MapEntry(key as String, [value]);
          }
          return MapEntry(key as String, <String>[]);
        });
      } else if (rawInstructions is String && rawInstructions.isNotEmpty) {
        parsedInstructions = {
          'tr': [rawInstructions]
        };
      }
    }

    return ExerciseModel(
      id: json['id']?.toString() ?? '',
      name: json['name'] as String? ?? '',
      target: json['target'] as String? ?? '',
      equipment: json['equipment'] as String? ?? '',
      exerciseType: json['exercise_type'] as String? ?? 'Kuvvet',
      instructions: parsedInstructions,
      synergists: json['secondary_muscles'] != null
          ? List<String>.from(json['secondary_muscles'] as Iterable)
          : const [],
      thumbnailUrl: json['thumbnail_url'] as String?
          ?? json['image'] as String?
          ?? json['image_url'] as String?
          ?? json['thumbnailUrl'] as String?
          ?? json['photo_url'] as String?
          ?? json['url'] as String?,
      gifUrl: json['gif_url'] as String? ?? json['gifUrl'] as String?,
      alternativeExerciseIds: json['alternative_exercise_ids'] != null
          ? List<String>.from(json['alternative_exercise_ids'] as Iterable)
          : const [],
    );
  }

  /// Modeli JSON'a çevirme (API request / cache).
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'target': target,
      'equipment': equipment,
      'exercise_type': exerciseType,
      'instructions': instructions.map((key, value) => MapEntry(key, value)),
      'secondary_muscles': synergists,
      'thumbnail_url': thumbnailUrl,
      'gif_url': gifUrl,
      'alternative_exercise_ids': alternativeExerciseIds,
    };
  }

  // ═══════════════════════════════════════════════════
  // GLOBAL IMAGE URL RESOLUTION
  // ═══════════════════════════════════════════════════

  /// Güvenli görsel URL'i — thumbnailUrl → gifUrl fallback zinciri.
  /// Uygulamanın HER YERİNDE egzersiz görseli gösterilirken bu getter
  /// kullanılmalıdır. Tüm null/empty kontrolleri tek noktada yapılır.
  String? get safeImageUrl {
    if (thumbnailUrl != null && thumbnailUrl!.isNotEmpty) return thumbnailUrl;
    if (gifUrl != null && gifUrl!.isNotEmpty) return gifUrl;
    return null;
  }

  /// Map verisindeki (mock/local) tüm olası görsel anahtarlarını kontrol eder.
  /// Hiçbiri yoksa [catalogExercise]'in safeImageUrl'ine fallback yapar.
  static String? resolveImageUrlFromMap(
    Map<String, dynamic> map, [
    ExerciseModel? catalogExercise,
  ]) {
    final candidates = [
      map['thumbnail_url'] as String?,
      map['gif_url'] as String?,
      map['thumbnailUrl'] as String?,
      map['gifUrl'] as String?,
      map['image'] as String?,
      map['image_url'] as String?,
      map['imageUrl'] as String?,
      map['cover_image'] as String?,
      map['url'] as String?,
      map['photo_url'] as String?,
      map['mediaUrl'] as String?,
      map['media_url'] as String?,
      map['photo'] as String?,
      map['exerciseBase_image'] as String?,
    ];

    for (final url in candidates) {
      if (url != null && url.isNotEmpty) return url;
    }

    if (catalogExercise != null) return catalogExercise.safeImageUrl;
    return null;
  }

  /// Belirli dildeki talimatları döndürür. Fallback: en → tr → boş.
  List<String> getInstructions([String locale = 'tr']) {
    return instructions[locale] ??
        instructions['en'] ??
        instructions.values.firstOrNull ??
        [];
  }

  /// Kopya oluşturma (immutable update pattern).
  ExerciseModel copyWith({
    String? id,
    String? name,
    String? target,
    String? equipment,
    String? exerciseType,
    Map<String, List<String>>? instructions,
    List<String>? synergists,
    String? thumbnailUrl,
    String? gifUrl,
    List<String>? alternativeExerciseIds,
  }) {
    return ExerciseModel(
      id: id ?? this.id,
      name: name ?? this.name,
      target: target ?? this.target,
      equipment: equipment ?? this.equipment,
      exerciseType: exerciseType ?? this.exerciseType,
      instructions: instructions ?? this.instructions,
      synergists: synergists ?? this.synergists,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      gifUrl: gifUrl ?? this.gifUrl,
      alternativeExerciseIds:
          alternativeExerciseIds ?? this.alternativeExerciseIds,
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        target,
        equipment,
        exerciseType,
        instructions,
        synergists,
        thumbnailUrl,
        gifUrl,
        alternativeExerciseIds,
      ];
}
