// ─────────────────────────────────────────────────────
// Just One+ — League Status Model
// ─────────────────────────────────────────────────────

import 'league_model.dart';
import 'league_parsing_helpers.dart';

/// RPC 'get_user_league_status' sonucundan dönen durumu temsil eder.
class LeagueStatusModel {
  final String status; // 'placement', 'active', 'no_membership'
  final LeagueModel? league;
  final int? rank;
  final int? totalMembers;
  final double score;
  final Map<String, double> breakdown;
  final String? weekKey;
  final int? seasonNumber;
  final int? seasonWeeksElapsed;
  final bool isInPromotionZone;
  final bool isInRelegationZone;
  final DateTime? placementStartDate;
  final int? daysRemaining;

  const LeagueStatusModel({
    required this.status,
    this.league,
    this.rank,
    this.totalMembers,
    required this.score,
    required this.breakdown,
    this.weekKey,
    this.seasonNumber,
    this.seasonWeeksElapsed,
    required this.isInPromotionZone,
    required this.isInRelegationZone,
    this.placementStartDate,
    this.daysRemaining,
  });

  factory LeagueStatusModel.fromJson(Map<String, dynamic> json) {
    final parsedBreakdown = parseBreakdown(json['breakdown']);

    // League nesnesini çözümle (nested veya flat JSON desteği)
    LeagueModel? parsedLeague;
    if (json['league'] is Map) {
      parsedLeague = LeagueModel.fromJson(
        Map<String, dynamic>.from(json['league'] as Map),
      );
    } else if (json['league_id'] != null ||
        json['league_name'] != null ||
        json['tier'] != null ||
        json['league_tier'] != null) {
      // Flat JSON yapısı döndüğünde doğrudan root JSON'dan parse et
      parsedLeague = LeagueModel.fromJson(json);
    }

    final placementDate = parseDateTime(
      json['placement_start_date'] ??
          json['placement_start'] ??
          json['placementStartDate'],
    );

    return LeagueStatusModel(
      status: (json['status'] ?? 'no_membership').toString(),
      league: parsedLeague,
      rank: parseInt(
        json['rank'] ?? json['cohort_rank'] ?? json['cohortRank'],
      ),
      totalMembers: parseInt(
        json['total_members'] ?? json['cohort_total'] ?? json['cohortTotal'],
      ),
      score: parseDouble(
        json['score'] ??
            json['current_score'] ??
            json['total_score'] ??
            json['final_score'],
      ),
      breakdown: parsedBreakdown,
      weekKey: (json['week_key'] ?? json['weekKey'])?.toString(),
      seasonNumber: parseInt(
        json['season_number'] ?? json['seasonNumber'],
      ),
      seasonWeeksElapsed: parseInt(
        json['season_weeks_elapsed'] ?? json['seasonWeeksElapsed'],
      ),
      isInPromotionZone: parseBool(
        json['is_in_promotion_zone'] ?? json['isInPromotionZone'],
      ),
      isInRelegationZone: parseBool(
        json['is_in_relegation_zone'] ?? json['isInRelegationZone'],
      ),
      placementStartDate: placementDate,
      daysRemaining: parseInt(
        json['days_remaining'] ?? json['daysRemaining'],
      ),
    );
  }
}
