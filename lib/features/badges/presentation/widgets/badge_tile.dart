import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/theme/app_colors.dart';
import '../../data/models/badge_model.dart';
import 'package:intl/intl.dart';

class BadgeTile extends StatelessWidget {
  final BadgeModel badge;
  final UserBadgeModel? userBadge;
  final VoidCallback onTap;

  const BadgeTile({
    super.key,
    required this.badge,
    this.userBadge,
    required this.onTap,
  });

  bool get _isEarned => userBadge != null;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surfaceHighest,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: _isEarned 
                ? badge.rarity.color.withValues(alpha: 0.3) 
                : AppColors.border,
            width: 1,
          ),
          boxShadow: _isEarned ? [
            BoxShadow(
              color: badge.rarity.color.withValues(alpha: 0.1),
              blurRadius: 12,
              spreadRadius: 2,
            ),
          ] : null,
        ),
        child: Opacity(
          opacity: _isEarned ? 1.0 : 0.3,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Badge Icon Area
              Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          badge.rarity.color.withValues(alpha: 0.2),
                          Colors.transparent,
                        ],
                      ),
                    ),
                    child: Center(
                      child: _buildIcon(),
                    ),
                  ),
                  if (!_isEarned)
                    const Positioned(
                      child: Icon(
                        Icons.lock_outline_rounded,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              
              // Badge Name
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  badge.displayName,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.outfit(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                    height: 1.2,
                  ),
                ),
              ),
              
              const SizedBox(height: 4),
              
              // Earned Date or Lock Hint
              Text(
                _isEarned && userBadge?.earnedAt != null
                    ? DateFormat('dd.MM.yyyy').format(userBadge!.earnedAt!)
                    : 'Kilitli',
                style: GoogleFonts.inter(
                  fontSize: 10,
                  fontWeight: FontWeight.w400,
                  color: AppColors.onBackgroundMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIcon() {
    // Basic mapping from string to IconData, could be expanded
    IconData iconData = Icons.emoji_events_rounded;
    
    switch (badge.iconName.toLowerCase()) {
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
      default:
        iconData = Icons.emoji_events_rounded;
    }

    return Icon(
      iconData,
      color: badge.rarity.color,
      size: 32,
    );
  }
}
