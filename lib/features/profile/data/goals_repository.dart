// ─────────────────────────────────────────────────────
// Just One+ — Goals Repository
// Kullanıcı hedeflerini (antrenman, kalori, su)
// Supabase user_stats tablosundan okur/günceller.
// daily_user_metrics senkronizasyonu dahil.
// ─────────────────────────────────────────────────────

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/network/supabase_client_provider.dart';

// ═══════════════════════════════════════════════════
// USER GOALS MODEL
// ═══════════════════════════════════════════════════

/// Kullanıcının kişisel hedeflerini temsil eder.
class UserGoals {
  final int workoutTargetMinutes;
  final int calorieTargetKcal;
  final int waterTargetMl;

  const UserGoals({
    this.workoutTargetMinutes = 60,
    this.calorieTargetKcal = 500,
    this.waterTargetMl = 3000,
  });

  /// Varsayılan hedefler.
  static const defaults = UserGoals();

  UserGoals copyWith({
    int? workoutTargetMinutes,
    int? calorieTargetKcal,
    int? waterTargetMl,
  }) {
    return UserGoals(
      workoutTargetMinutes: workoutTargetMinutes ?? this.workoutTargetMinutes,
      calorieTargetKcal: calorieTargetKcal ?? this.calorieTargetKcal,
      waterTargetMl: waterTargetMl ?? this.waterTargetMl,
    );
  }

  @override
  String toString() =>
      'UserGoals(workout: ${workoutTargetMinutes}dk, cal: ${calorieTargetKcal}kcal, water: ${waterTargetMl}ml)';
}

// ═══════════════════════════════════════════════════
// GOALS REPOSITORY
// ═══════════════════════════════════════════════════

class GoalsRepository {
  final SupabaseClient _client;

  const GoalsRepository(this._client);

  String get _userId => _client.auth.currentUser!.id;

  /// Kullanıcının mevcut hedeflerini çeker.
  Future<UserGoals> fetchGoals() async {
    try {
      final response = await _client
          .from('user_stats')
          .select('workout_target_minutes, calorie_target_kcal, water_target_ml')
          .eq('user_id', _userId)
          .maybeSingle();

      if (response == null) return UserGoals.defaults;

      return UserGoals(
        workoutTargetMinutes:
            (response['workout_target_minutes'] as num?)?.toInt() ?? 60,
        calorieTargetKcal:
            (response['calorie_target_kcal'] as num?)?.toInt() ?? 500,
        waterTargetMl:
            (response['water_target_ml'] as num?)?.toInt() ?? 3000,
      );
    } catch (e) {
      debugPrint('❌ GoalsRepository.fetchGoals error: $e');
      return UserGoals.defaults;
    }
  }

  /// Tüm hedefleri günceller ve bugünün daily_user_metrics'ini senkron eder.
  Future<bool> updateGoals(UserGoals goals) async {
    try {
      // 1. user_stats güncelle
      await _client.from('user_stats').update({
        'workout_target_minutes': goals.workoutTargetMinutes,
        'calorie_target_kcal': goals.calorieTargetKcal,
        'water_target_ml': goals.waterTargetMl,
      }).eq('user_id', _userId);

      // 2. Bugünün daily_user_metrics hedeflerini güncelle
      final now = DateTime.now();
      final todayStr =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

      final waterGoalLiters = goals.waterTargetMl / 1000.0;

      await _client.from('daily_user_metrics').upsert({
        'user_id': _userId,
        'metric_date': todayStr,
        'workout_goal': goals.workoutTargetMinutes,
        'calories_goal': goals.calorieTargetKcal,
        'water_goal': waterGoalLiters,
      }, onConflict: 'user_id,metric_date');

      debugPrint('✅ Goals updated: $goals');
      return true;
    } catch (e) {
      debugPrint('❌ GoalsRepository.updateGoals error: $e');
      return false;
    }
  }
}

// ═══════════════════════════════════════════════════
// RIVERPOD PROVIDER
// ═══════════════════════════════════════════════════

final goalsRepositoryProvider = Provider<GoalsRepository>((ref) {
  final client = ref.read(supabaseClientProvider);
  return GoalsRepository(client);
});
