// ─────────────────────────────────────────────────────
// Just One+ — Timer Session Model
// Supabase ↔ Flutter serializasyon katmanı.
// ─────────────────────────────────────────────────────

import '../../domain/models/timer_mode.dart';
import '../../domain/models/round_log.dart';

/// Tamamlanmış bir timer oturumu.
class TimerSession {
  final String id;
  final String userId;
  final String moduleType;    // 'amrap','forTime','emom','tabata'
  final Map<String, dynamic> config;
  final int totalDurationSeconds;
  final int roundCount;
  final double avgRoundSeconds;
  final List<RoundLog> roundLogs;
  final DateTime createdAt;

  // ── Timer Summary Alanları ──
  final String? workoutName;      // Kullanıcının verdiği antrenman ismi
  final String? workoutNote;      // Kullanıcının notu
  final int? estimatedCalories;   // Tahmini veya girilen kalori
  final String? rpeLevel;         // 'easy','moderate','hard','exhausted'
  final int? heartRateAvg;        // Ortalama nabız (bpm)

  const TimerSession({
    required this.id,
    required this.userId,
    required this.moduleType,
    required this.config,
    required this.totalDurationSeconds,
    this.roundCount = 0,
    this.avgRoundSeconds = 0,
    this.roundLogs = const [],
    required this.createdAt,
    this.workoutName,
    this.workoutNote,
    this.estimatedCalories,
    this.rpeLevel,
    this.heartRateAvg,
  });

  /// Supabase JSON → TimerSession
  factory TimerSession.fromJson(Map<String, dynamic> json) {
    final logsRaw = json['round_logs'] as List<dynamic>? ?? [];
    final logs = logsRaw.map((e) {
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

    return TimerSession(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      moduleType: json['module_type'] as String,
      config: json['config'] as Map<String, dynamic>? ?? {},
      totalDurationSeconds: json['total_duration_seconds'] as int? ?? 0,
      roundCount: json['round_count'] as int? ?? 0,
      avgRoundSeconds: (json['avg_round_seconds'] as num?)?.toDouble() ?? 0,
      roundLogs: logs,
      createdAt: DateTime.parse(json['created_at'] as String),
      workoutName: json['workout_name'] as String?,
      workoutNote: json['workout_note'] as String?,
      estimatedCalories: json['estimated_calories'] as int?,
      rpeLevel: json['rpe_level'] as String?,
      heartRateAvg: json['heart_rate_avg'] as int?,
    );
  }

  /// TimerSession → Supabase INSERT JSON
  Map<String, dynamic> toInsertJson() => {
    'user_id': userId,
    'module_type': moduleType,
    'config': config,
    'total_duration_seconds': totalDurationSeconds,
    'round_count': roundCount,
    'avg_round_seconds': avgRoundSeconds,
    'round_logs': roundLogs.map((log) => {
      'round_index': log.roundIndex,
      'label': log.label,
      'block_label': log.blockLabel,
      'timestamp_seconds': log.timestamp.inSeconds,
      'split_seconds': log.splitTime.inSeconds,
      'was_skipped': log.wasSkipped,
    }).toList(),
    'created_at': createdAt.toUtc().toIso8601String(),
    'workout_name': workoutName,
    'workout_note': workoutNote,
    'estimated_calories': estimatedCalories ?? 0,
    'rpe_level': rpeLevel,
    'heart_rate_avg': heartRateAvg,
  };

  /// Toplam süre Duration olarak
  Duration get totalDuration => Duration(seconds: totalDurationSeconds);

  /// TimerMode enum karşılığı
  TimerMode? get timerMode => TimerMode.values.cast<TimerMode?>().firstWhere(
    (m) => m?.name == moduleType,
    orElse: () => null,
  );

  /// Formatted toplam süre
  String get formattedDuration {
    final d = totalDuration;
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    if (d.inHours > 0) {
      return '${d.inHours.toString().padLeft(2, '0')}:$m:$s';
    }
    return '$m:$s';
  }
}

/// Kümülatif istatistikler
class TimerOverallStats {
  final int totalSessions;
  final int totalDurationSeconds;

  const TimerOverallStats({
    this.totalSessions = 0,
    this.totalDurationSeconds = 0,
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
