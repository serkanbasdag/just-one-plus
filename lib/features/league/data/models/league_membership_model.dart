// ─────────────────────────────────────────────────────
// Just One+ — League Membership Models
// ─────────────────────────────────────────────────────

import 'league_parsing_helpers.dart';

/// Kullanıcının bir haftadaki lig üyeliğini temsil eder.
class LeagueMembershipModel {
  final dynamic id;
  final String userId;
  final String? cohortId;
  final int leagueId;
  final String weekKey;
  final DateTime? joinedAt;
  final int? finalRank;
  final double? finalScore;
  final bool? promoted;
  final bool? relegated;

  const LeagueMembershipModel({
    required this.id,
    required this.userId,
    this.cohortId,
    required this.leagueId,
    required this.weekKey,
    this.joinedAt,
    this.finalRank,
    this.finalScore,
    this.promoted,
    this.relegated,
  });

  factory LeagueMembershipModel.fromJson(Map<String, dynamic> json) {
    return LeagueMembershipModel(
      id: json['id'] ?? 0,
      userId: (json['user_id'] ?? '').toString(),
      cohortId: json['cohort_id']?.toString(),
      leagueId: parseInt(json['league_id']) ?? 0,
      weekKey: (json['week_key'] ?? '').toString(),
      joinedAt: parseDateTime(json['joined_at']),
      finalRank: parseInt(json['final_rank']),
      finalScore: parseDoubleNullable(json['final_score']),
      promoted: parseBoolNullable(json['promoted']),
      relegated: parseBoolNullable(json['relegated']),
    );
  }
}

/// Kullanıcının haftalık skorunu temsil eder.
class WeeklyScoreModel {
  final int id;
  final String userId;
  final String weekKey;
  final double totalScore;
  final Map<String, double> breakdown;
  final double decayApplied;
  final DateTime? lastActivity;

  const WeeklyScoreModel({
    required this.id,
    required this.userId,
    required this.weekKey,
    required this.totalScore,
    required this.breakdown,
    required this.decayApplied,
    this.lastActivity,
  });

  factory WeeklyScoreModel.fromJson(Map<String, dynamic> json) {
    final parsedBreakdown = parseBreakdown(json['breakdown']);

    return WeeklyScoreModel(
      id: parseInt(json['id']) ?? 0,
      userId: (json['user_id'] ?? '').toString(),
      weekKey: (json['week_key'] ?? '').toString(),
      totalScore: parseDouble(json['total_score'] ?? json['score']),
      breakdown: parsedBreakdown,
      decayApplied: parseDouble(json['decay_applied']),
      lastActivity: parseDateTime(json['last_activity']),
    );
  }
}

/// Lig liderlik tablosundaki bir kullanıcı girişini temsil eder.
class LeaderboardEntryModel {
  final String userId;
  final String fullName;
  final bool isMasked;
  final double score;
  final int rank;
  final Map<String, double> breakdown;
  final bool isCurrent;

  const LeaderboardEntryModel({
    required this.userId,
    required this.fullName,
    required this.isMasked,
    required this.score,
    required this.rank,
    required this.breakdown,
    required this.isCurrent,
  });

  factory LeaderboardEntryModel.fromJson(Map<String, dynamic> json) {
    final parsedBreakdown = parseBreakdown(json['breakdown']);

    return LeaderboardEntryModel(
      userId: (json['user_id'] ?? '').toString(),
      fullName: (json['full_name'] ?? json['name'] ?? 'Anonim').toString(),
      isMasked: parseBool(json['is_masked']),
      score: parseDouble(json['score'] ?? json['total_score'] ?? json['final_score']),
      rank: parseInt(json['rank']) ?? 0,
      breakdown: parsedBreakdown,
      isCurrent: parseBool(json['is_current'] ?? json['is_me']),
    );
  }
}
