// ─────────────────────────────────────────────────────
// Just One+ — Badge Models
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import '../../../../app/theme/app_colors.dart';

/// Rozet nadirlik seviyeleri.
enum BadgeRarity {
  common,
  rare,
  epic,
  legendary;

  /// Nadirlik seviyesine göre AppColors rengi döner.
  Color get color {
    switch (this) {
      case BadgeRarity.common:
        return AppColors.primary;
      case BadgeRarity.rare:
        return AppColors.info;
      case BadgeRarity.epic:
        return AppColors.warning;
      case BadgeRarity.legendary:
        return AppColors.success;
    }
  }

  static BadgeRarity fromString(String value) {
    return BadgeRarity.values.firstWhere(
      (e) => e.name.toLowerCase() == value.toLowerCase(),
      orElse: () => BadgeRarity.common,
    );
  }
}

/// Rozet kategorileri.
enum BadgeCategory {
  time,
  streak,
  milestone,
  league,
  social,
  special,
  season;

  static BadgeCategory fromString(String value) {
    return BadgeCategory.values.firstWhere(
      (e) => e.name.toLowerCase() == value.toLowerCase(),
      orElse: () => BadgeCategory.special,
    );
  }
}

/// Temel rozet modeli.
class BadgeModel {
  final String id;
  final String displayName;
  final String description;
  final String iconName;
  final BadgeCategory category;
  final BadgeRarity rarity;
  final String conditionType;
  final Map<String, dynamic> conditionValue;
  final int pointsReward;
  final int sortOrder;
  final bool isRepeatable;
  final bool isActive;

  const BadgeModel({
    required this.id,
    required this.displayName,
    required this.description,
    required this.iconName,
    required this.category,
    required this.rarity,
    required this.conditionType,
    required this.conditionValue,
    required this.pointsReward,
    required this.sortOrder,
    required this.isRepeatable,
    required this.isActive,
  });

  factory BadgeModel.fromJson(Map<String, dynamic> json) {
    return BadgeModel(
      id: json['id'] as String? ?? '',
      displayName: json['display_name'] as String? ?? '',
      description: json['description'] as String? ?? '',
      iconName: json['icon_name'] as String? ?? '',
      category: BadgeCategory.fromString(json['category'] as String? ?? ''),
      rarity: BadgeRarity.fromString(json['rarity'] as String? ?? ''),
      conditionType: json['condition_type'] as String? ?? '',
      conditionValue: json['condition_value'] as Map<String, dynamic>? ?? {},
      pointsReward: (json['points_reward'] as num?)?.toInt() ?? 0,
      sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
      isRepeatable: json['is_repeatable'] as bool? ?? false,
      isActive: json['is_active'] as bool? ?? false,
    );
  }
}

/// Kullanıcının kazandığı rozeti temsil eder.
class UserBadgeModel {
  final String id;
  final String userId;
  final String badgeId;
  final DateTime? earnedAt;
  final String? weekKey;
  final int? seasonId;
  final Map<String, dynamic>? metadata;

  // Join ile gelen BadgeModel (İsteğe bağlı)
  final BadgeModel? badge;

  const UserBadgeModel({
    required this.id,
    required this.userId,
    required this.badgeId,
    this.earnedAt,
    this.weekKey,
    this.seasonId,
    this.metadata,
    this.badge,
  });

  factory UserBadgeModel.fromJson(Map<String, dynamic> json) {
    return UserBadgeModel(
      id: json['id'] as String? ?? '',
      userId: json['user_id'] as String? ?? '',
      badgeId: json['badge_id'] as String? ?? '',
      earnedAt: json['earned_at'] != null ? DateTime.tryParse(json['earned_at'] as String) : null,
      weekKey: json['week_key'] as String?,
      seasonId: (json['season_id'] as num?)?.toInt(),
      metadata: json['metadata'] as Map<String, dynamic>?,
      badge: json['badges'] != null ? BadgeModel.fromJson(json['badges'] as Map<String, dynamic>) : null,
    );
  }
}
