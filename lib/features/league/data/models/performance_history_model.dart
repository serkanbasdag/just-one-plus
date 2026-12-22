import 'package:flutter/material.dart';
import '../../../../app/theme/app_colors.dart';
import 'league_parsing_helpers.dart';

class PerformanceWeekModel {
  final String weekKey;         // '2026-W33'
  final double totalScore;
  final Map<String, double> breakdown; // {workout: 0, timer: 0, water: 0, ...}
  final String? leagueName;     // 'Momentum' | null
  final int? leagueTier;        // 1-4
  final int? finalRank;
  final int? totalMembers;
  final bool wasPromoted;
  final bool wasRelegated;
  final int? seasonNumber;

  const PerformanceWeekModel({
    required this.weekKey,
    required this.totalScore,
    required this.breakdown,
    this.leagueName,
    this.leagueTier,
    this.finalRank,
    this.totalMembers,
    this.wasPromoted = false,
    this.wasRelegated = false,
    this.seasonNumber,
  });

  factory PerformanceWeekModel.fromJson(Map<String, dynamic> json) {
    final parsedBreakdown = parseBreakdown(json['breakdown']);

    return PerformanceWeekModel(
      weekKey: (json['week_key'] ?? '').toString(),
      totalScore: parseDouble(json['total_score'] ?? json['score']),
      breakdown: parsedBreakdown,
      leagueName: json['league_name']?.toString(),
      leagueTier: parseInt(json['league_tier'] ?? json['tier']),
      finalRank: parseInt(json['final_rank']),
      totalMembers: parseInt(json['total_members'] ?? json['cohort_total']),
      wasPromoted: parseBool(json['was_promoted']),
      wasRelegated: parseBool(json['was_relegated']),
      seasonNumber: parseInt(json['season_number']),
    );
  }

  String get weekLabel {
    if (weekKey.isEmpty) return '';
    final parts = weekKey.split('-W');
    if (parts.length == 2) {
      return 'H${parts[1]}';
    }
    return weekKey;
  }

  Color get leagueColor {
    switch (leagueTier) {
      case 1:
        return const Color(0xFF808080); // Tier 1
      case 2:
        return AppColors.primary; // Tier 2
      case 3:
        return const Color(0xFFE0E0E0); // Tier 3
      case 4:
        return Colors.white; // Tier 4
      default:
        return AppColors.primary;
    }
  }
}

class SeasonChampionBadge {
  final int seasonNumber;
  final String badgeName;
  final DateTime earnedAt;

  const SeasonChampionBadge({
    required this.seasonNumber,
    required this.badgeName,
    required this.earnedAt,
  });

  factory SeasonChampionBadge.fromJson(Map<String, dynamic> json) {
    return SeasonChampionBadge(
      seasonNumber: parseInt(json['season_number']) ?? 0,
      badgeName: (json['badge_name'] ?? '').toString(),
      earnedAt: parseDateTime(json['earned_at']) ?? DateTime.now(),
    );
  }
}
