// ─────────────────────────────────────────────────────
// Just One+ — Daily User Metrics Model
// Supabase daily_user_metrics tablosu için Dart modeli.
// Historical Snapshotting: Hedefler günle birlikte mühürlenir.
// ─────────────────────────────────────────────────────

/// Tek bir güne ait kullanıcı aktivite metrikleri.
class DailyUserMetrics {
  final String id;
  final String userId;
  final DateTime metricDate;

  // Antrenman
  final int workoutMinutes;
  final int workoutGoal;

  // Kalori
  final int caloriesBurned;
  final int caloriesGoal;

  // Su
  final double waterLiters;
  final double waterGoal;

  final DateTime createdAt;
  final DateTime updatedAt;

  const DailyUserMetrics({
    required this.id,
    required this.userId,
    required this.metricDate,
    this.workoutMinutes = 0,
    this.workoutGoal = 60,
    this.caloriesBurned = 0,
    this.caloriesGoal = 500,
    this.waterLiters = 0.0,
    this.waterGoal = 3.0,
    required this.createdAt,
    required this.updatedAt,
  });

  // ── Progress Ratios (0.0 – 1.0) ──

  /// Antrenman ilerleme oranı (halka için).
  double get workoutProgress =>
      workoutGoal > 0 ? (workoutMinutes / workoutGoal).clamp(0.0, 1.0) : 0.0;

  /// Kalori ilerleme oranı (halka için).
  double get caloriesProgress =>
      caloriesGoal > 0 ? (caloriesBurned / caloriesGoal).clamp(0.0, 1.0) : 0.0;

  /// Su ilerleme oranı (halka için).
  double get waterProgress =>
      waterGoal > 0 ? (waterLiters / waterGoal).clamp(0.0, 1.0) : 0.0;

  /// Bu gün için herhangi bir veri kaydedilmiş mi?
  bool get hasAnyData =>
      workoutMinutes > 0 || caloriesBurned > 0 || waterLiters > 0;

  // ── JSON Serialization ──

  factory DailyUserMetrics.fromJson(Map<String, dynamic> json) {
    return DailyUserMetrics(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      metricDate: DateTime.parse(json['metric_date'] as String),
      workoutMinutes: (json['workout_minutes'] as num?)?.toInt() ?? 0,
      workoutGoal: (json['workout_goal'] as num?)?.toInt() ?? 60,
      caloriesBurned: (json['calories_burned'] as num?)?.toInt() ?? 0,
      caloriesGoal: (json['calories_goal'] as num?)?.toInt() ?? 500,
      waterLiters: (json['water_liters'] as num?)?.toDouble() ?? 0.0,
      waterGoal: (json['water_goal'] as num?)?.toDouble() ?? 3.0,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'user_id': userId,
      'metric_date': '${metricDate.year}-${metricDate.month.toString().padLeft(2, '0')}-${metricDate.day.toString().padLeft(2, '0')}',
      'workout_minutes': workoutMinutes,
      'workout_goal': workoutGoal,
      'calories_burned': caloriesBurned,
      'calories_goal': caloriesGoal,
      'water_liters': waterLiters,
      'water_goal': waterGoal,
    };
  }

  /// Boş gün — veri yoksa kullanılacak fallback.
  factory DailyUserMetrics.empty(DateTime date) {
    return DailyUserMetrics(
      id: '',
      userId: '',
      metricDate: date,
      workoutMinutes: 0,
      workoutGoal: 60,
      caloriesBurned: 0,
      caloriesGoal: 500,
      waterLiters: 0.0,
      waterGoal: 3.0,
      createdAt: date,
      updatedAt: date,
    );
  }

  @override
  String toString() =>
      'DailyUserMetrics(date: $metricDate, workout: $workoutMinutes/$workoutGoal, '
      'cal: $caloriesBurned/$caloriesGoal, water: $waterLiters/$waterGoal)';
}
