// ─────────────────────────────────────────────────────
// Just One+ — Activity Log Entry Model
// activity_logs_view (Birleşik VIEW) → Flutter model.
// Timer + Workout tiplerini tek model altında normalize eder.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';

import '../../../timer/domain/models/round_log.dart';

/// Birleşik antrenman günlüğü kaydı.
/// `activity_logs_view` PostgreSQL VIEW'ından gelen veriyi temsil eder.
class ActivityLogEntry {
  final String id;

  /// 'timer' | 'workout'
  final String activityType;

  /// Timer: 'amrap','forTime','emom','tabata'
  /// Workout: 'free','custom','wotd','assigned'
  final String activitySubtype;

  /// Gösterilecek isim (Timer modülleri veya workout adı).
  final String displayName;

  /// Toplam süre (saniye).
  final int totalDurationSeconds;

  /// Timer: round_count, Workout: completed_exercise_count
  final int primaryMetric;

  /// Toplam volüm (kg × tekrar). Yalnızca workout tipi.
  final double totalVolume;

  /// Egzersiz sayısı. Yalnızca workout tipi.
  final int exerciseCount;

  /// Tahmini kalori (süre_dk × 7).
  final int estimatedCalories;

  /// JSONB detay verisi (Timer: config, Workout: exercise_results).
  final Map<String, dynamic> detailData;

  /// JSONB detay log listesi (Timer: round_logs, Workout: exercises_data).
  final List<dynamic> detailLogs;

  /// Zorluk seviyesi. Yalnızca workout tipi.
  final String? difficulty;

  /// RPE (Zorluk değerlendirmesi). Yalnızca workout tipi.
  /// Değerler: 'easy', 'moderate', 'hard', 'exhausted'
  final String? rpeLevel;

  /// Ortalama nabız. Yalnızca workout tipi.
  final int? heartRateAvg;

  /// Antrenman açıklaması/notu. Yalnızca workout tipi.
  final String? workoutNotes;

  /// Antrenman tamamlanma zamanı.
  final DateTime completedAt;

  const ActivityLogEntry({
    required this.id,
    required this.activityType,
    required this.activitySubtype,
    required this.displayName,
    required this.totalDurationSeconds,
    this.primaryMetric = 0,
    this.totalVolume = 0,
    this.exerciseCount = 0,
    this.estimatedCalories = 0,
    this.detailData = const {},
    this.detailLogs = const [],
    this.difficulty,
    this.rpeLevel,
    this.heartRateAvg,
    this.workoutNotes,
    required this.completedAt,
  });

  // ── Computed Helpers ──

  bool get isTimer => activityType == 'timer';
  bool get isWorkout => activityType == 'workout';

  Duration get totalDuration => Duration(seconds: totalDurationSeconds);

  /// Formatted süre: "05:23" veya "01:23:45"
  String get formattedDuration {
    final d = totalDuration;
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    if (d.inHours > 0) {
      return '${d.inHours.toString().padLeft(2, '0')}:$m:$s';
    }
    return '$m:$s';
  }

  /// Süre dakika olarak (kart gösterimi için).
  int get durationMinutes => totalDuration.inMinutes;

  /// Antrenman tipine göre accent rengi.
  Color get typeAccentColor {
    if (isTimer) {
      switch (activitySubtype) {
        case 'amrap':
          return const Color(0xFFFF6B35);
        case 'forTime':
          return const Color(0xFF9C27B0);
        case 'emom':
          return const Color(0xFF2196F3);
        case 'tabata':
          return const Color(0xFF4CAF50);
        default:
          return const Color(0xFF2196F3);
      }
    }
    switch (activitySubtype) {
      case 'free':
        return const Color(0xFFE53935);
      case 'custom':
        return Colors.white;
      case 'wotd':
        return const Color(0xFFFFD600);
      case 'assigned':
        return const Color(0xFF00E5FF);
      default:
        return const Color(0xFFE53935);
    }
  }

  /// Kart üzerinde gösterilecek tip etiketi.
  String get typeDisplayLabel {
    if (isTimer) {
      switch (activitySubtype) {
        case 'amrap':
          return 'AMRAP';
        case 'forTime':
          return 'FOR TIME';
        case 'emom':
          return 'EMOM';
        case 'tabata':
          return 'TABATA';
        default:
          return 'TIMER';
      }
    }
    switch (activitySubtype) {
      case 'free':
        return 'SERBEST';
      case 'custom':
        return 'RUTİNİM';
      case 'wotd':
        return 'WOTD';
      case 'assigned':
        return 'ATANAN';
      default:
        return 'ANTRENMAN';
    }
  }

  /// Tip ikonu.
  IconData get typeIcon {
    if (isTimer) return Icons.timer_outlined;
    switch (activitySubtype) {
      case 'free':
        return Icons.flash_on_rounded;
      case 'custom':
        return Icons.list_alt_rounded;
      case 'wotd':
        return Icons.star_rounded;
      case 'assigned':
        return Icons.school_rounded;
      default:
        return Icons.fitness_center_rounded;
    }
  }

  /// Timer round_logs → `List<RoundLog>` parse.
  List<RoundLog> get parsedRoundLogs {
    if (!isTimer) return [];
    try {
      return detailLogs.map((e) {
        final m = e as Map<String, dynamic>;
        return RoundLog(
          roundIndex: m['round_index'] as int? ?? 0,
          label: m['label'] as String? ?? '',
          blockLabel: m['block_label'] as String?,
          timestamp: Duration(seconds: m['timestamp_seconds'] as int? ?? 0),
          splitTime: Duration(seconds: m['split_seconds'] as int? ?? 0),
          wasSkipped: m['was_skipped'] as bool? ?? false,
        );
      }).toList();
    } catch (_) {
      return [];
    }
  }

  /// Glanceable alt metin — kartın ikinci satırı.
  String get subtitleText {
    final parts = <String>[];

    // Süre
    final mins = durationMinutes;
    if (mins > 0) parts.add('$mins Dk');

    // Metrik
    if (isTimer && primaryMetric > 0) {
      parts.add('$primaryMetric Tur');
    } else if (isWorkout && primaryMetric > 0) {
      parts.add('$primaryMetric/$exerciseCount Egz');
    }

    // Kalori
    if (estimatedCalories > 0) {
      parts.add('~$estimatedCalories kcal');
    }

    return parts.join('  ·  ');
  }

  // ── Serialization ──

  factory ActivityLogEntry.fromJson(Map<String, dynamic> json) {
    // detail_logs parsing — JSONB list veya null olabilir
    List<dynamic> parsedLogs = const [];
    final rawLogs = json['detail_logs'];
    if (rawLogs is List) {
      parsedLogs = rawLogs;
    }

    // detail_data parsing — JSONB map veya null olabilir
    Map<String, dynamic> parsedData = const {};
    final rawData = json['detail_data'];
    if (rawData is Map<String, dynamic>) {
      parsedData = rawData;
    }

    return ActivityLogEntry(
      id: json['id']?.toString() ?? '',
      activityType: json['activity_type'] as String? ?? 'workout',
      activitySubtype: json['activity_subtype'] as String? ?? 'free',
      displayName: json['display_name'] as String? ?? '',
      totalDurationSeconds: (json['total_duration_seconds'] as num?)?.toInt() ?? 0,
      primaryMetric: (json['primary_metric'] as num?)?.toInt() ?? 0,
      totalVolume: (json['total_volume'] as num?)?.toDouble() ?? 0,
      exerciseCount: (json['exercise_count'] as num?)?.toInt() ?? 0,
      estimatedCalories: (json['estimated_calories'] as num?)?.toInt() ?? 0,
      detailData: parsedData,
      detailLogs: parsedLogs,
      difficulty: json['difficulty'] as String?,
      rpeLevel: json['rpe_level'] as String?,
      heartRateAvg: (json['heart_rate_avg'] as num?)?.toInt(),
      workoutNotes: json['workout_notes'] as String?,
      completedAt: DateTime.tryParse(json['completed_at']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}

/// Özet istatistikler — stats bar widget için.
class ActivityLogStats {
  final int totalSessions;
  final int totalDurationSeconds;
  final int totalCalories;

  const ActivityLogStats({
    this.totalSessions = 0,
    this.totalDurationSeconds = 0,
    this.totalCalories = 0,
  });

  Duration get totalDuration => Duration(seconds: totalDurationSeconds);

  String get formattedTotalDuration {
    final d = totalDuration;
    if (d.inHours > 0) {
      return '${d.inHours}sa ${d.inMinutes.remainder(60)}dk';
    }
    return '${d.inMinutes}dk';
  }
}
