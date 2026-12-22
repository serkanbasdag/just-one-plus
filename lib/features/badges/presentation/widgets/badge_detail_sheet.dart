import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../data/models/badge_model.dart';

class BadgeDetailSheet extends StatelessWidget {
  final BadgeModel badge;
  final UserBadgeModel? userBadge;

  const BadgeDetailSheet({
    super.key,
    required this.badge,
    this.userBadge,
  });

  bool get _isEarned => userBadge != null;

  static void show(BuildContext context, {required BadgeModel badge, UserBadgeModel? userBadge}) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => BadgeDetailSheet(badge: badge, userBadge: userBadge),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(
        color: AppColors.surfaceHighest,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Drag handle
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.onBackgroundMuted.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 32),

            // Big Icon
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: badge.rarity.color.withValues(alpha: 0.1),
                border: Border.all(
                  color: badge.rarity.color.withValues(alpha: 0.3),
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: badge.rarity.color.withValues(alpha: 0.2),
                    blurRadius: 24,
                    spreadRadius: 4,
                  ),
                ],
              ),
              child: Center(
                child: _buildIcon(badge.iconName, badge.rarity.color, 64),
              ),
            ),
            const SizedBox(height: 24),

            // Badge Name
            Text(
              badge.displayName,
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),

            // Rarity and Category Labels
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildLabel(
                  _getRarityText(badge.rarity),
                  badge.rarity.color,
                ),
                const SizedBox(width: 8),
                _buildLabel(
                  _getCategoryText(badge.category),
                  Colors.grey[400]!,
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Description
            Text(
              badge.description,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 15,
                fontWeight: FontWeight.w400,
                color: AppColors.onBackgroundMedium,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 32),

            // Reward and Status Row
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border, width: 0.5),
              ),
              child: Row(
                children: [
                  // Reward
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Ödül',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: AppColors.onBackgroundMuted,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(
                              Icons.stars_rounded,
                              color: AppColors.primary,
                              size: 16,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '+${badge.pointsReward} Puan',
                              style: GoogleFonts.outfit(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  
                  // Status
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          'Durum',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: AppColors.onBackgroundMuted,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _isEarned && userBadge?.earnedAt != null
                              ? DateFormat('dd MMM yyyy').format(userBadge!.earnedAt!)
                              : 'Henüz kazanılmadı',
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: _isEarned ? AppColors.success : AppColors.onBackgroundSubtle,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Action Button (Share if earned, Close if not)
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  if (_isEarned) {
                    // TODO: Implement Share functionality
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: _isEarned ? AppColors.primary : AppColors.surfaceHigh,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text(
                  _isEarned ? 'Paylaş' : 'Kapat',
                  style: GoogleFonts.outfit(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildLabel(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: color.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Text(
        text.toUpperCase(),
        style: GoogleFonts.inter(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: color,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildIcon(String iconName, Color color, double size) {
    IconData iconData = Icons.emoji_events_rounded;
    switch (iconName.toLowerCase()) {
      case 'local_fire_department':
        iconData = Icons.local_fire_department_rounded;
        break;
      case 'timer':
        iconData = Icons.timer_rounded;
        break;
      case 'stars':
        iconData = Icons.stars_rounded;
        break;
      case 'fitness_center':
        iconData = Icons.fitness_center_rounded;
        break;
      case 'bolt':
        iconData = Icons.bolt_rounded;
        break;
      case 'workspace_premium':
        iconData = Icons.workspace_premium_rounded;
        break;
      case 'directions_run':
        iconData = Icons.directions_run_rounded;
        break;
    }
    return Icon(iconData, color: color, size: size);
  }

  String _getRarityText(BadgeRarity rarity) {
    switch (rarity) {
      case BadgeRarity.common: return 'Yaygın';
      case BadgeRarity.rare: return 'Nadir';
      case BadgeRarity.epic: return 'Destansı';
      case BadgeRarity.legendary: return 'Efsanevi';
    }
  }

  String _getCategoryText(BadgeCategory category) {
    switch (category) {
      case BadgeCategory.time: return 'Zaman';
      case BadgeCategory.streak: return 'Seri';
      case BadgeCategory.milestone: return 'Kilometre Taşı';
      case BadgeCategory.league: return 'Lig';
      case BadgeCategory.social: return 'Sosyal';
      case BadgeCategory.special: return 'Özel';
      case BadgeCategory.season: return 'Sezon';
    }
  }
}
