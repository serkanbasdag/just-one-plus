// ─────────────────────────────────────────────────────
// Just One+ — League & Season Models
// ─────────────────────────────────────────────────────

import 'league_parsing_helpers.dart';

/// Lig tanımlaması (örneğin: Bronz, Gümüş, Altın).
class LeagueModel {
  final int id;
  final String name;
  final String displayName;
  final int tier;
  final String colorHex;
  final String iconName;
  final int promoteTop;
  final int relegateBottom;

  const LeagueModel({
    required this.id,
    required this.name,
    required this.displayName,
    required this.tier,
    required this.colorHex,
    required this.iconName,
    required this.promoteTop,
    required this.relegateBottom,
  });

  factory LeagueModel.fromJson(Map<String, dynamic> json) {
    return LeagueModel(
      id: parseInt(json['league_id'] ?? json['id']) ?? 0,
      name: (json['league_name'] ?? json['name'] ?? '').toString(),
      displayName: (json['league_display_name'] ??
              json['display_name'] ??
              json['league_name'] ??
              json['name'] ??
              '')
          .toString(),
      tier: parseInt(json['tier'] ?? json['league_tier']) ?? 1,
      colorHex: (json['color_hex'] ?? json['league_color_hex'] ?? '#38EF7D').toString(),
      iconName: (json['icon_name'] ?? json['league_icon_name'] ?? 'shield').toString(),
      promoteTop: parseInt(json['promote_top'] ?? json['promoteTop']) ?? 0,
      relegateBottom: parseInt(json['relegate_bottom'] ?? json['relegateBottom']) ?? 0,
    );
  }
}

/// Sezon modeli.
class SeasonModel {
  final int id;
  final int seasonNumber;
  final String startWeekKey;
  final String endWeekKey;
  final bool isActive;
  final int weeksElapsed;

  const SeasonModel({
    required this.id,
    required this.seasonNumber,
    required this.startWeekKey,
    required this.endWeekKey,
    required this.isActive,
    required this.weeksElapsed,
  });

  factory SeasonModel.fromJson(Map<String, dynamic> json) {
    return SeasonModel(
      id: parseInt(json['season_id'] ?? json['id']) ?? 0,
      seasonNumber: parseInt(json['season_number'] ?? json['seasonNumber']) ?? 0,
      startWeekKey: (json['start_week_key'] ?? json['startWeekKey'] ?? '').toString(),
      endWeekKey: (json['end_week_key'] ?? json['endWeekKey'] ?? '').toString(),
      isActive: parseBool(json['is_active'] ?? json['isActive'], defaultValue: false),
      weeksElapsed: parseInt(json['weeks_elapsed'] ?? json['weeksElapsed']) ?? 0,
    );
  }
}
