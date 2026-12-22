import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/theme/app_colors.dart';
import '../../data/models/league_status_model.dart';

class LeagueHeaderCard extends StatelessWidget {
  final LeagueStatusModel status;

  const LeagueHeaderCard({
    super.key,
    required this.status,
  });

  @override
  Widget build(BuildContext context) {
    final league = status.league;
    if (league == null) return const SizedBox.shrink();

    // Parse the colorHex to Color, fallback to primary
    Color leagueColor;
    try {
      leagueColor = Color(int.parse(league.colorHex.replaceFirst('#', '0xFF')));
    } catch (e) {
      leagueColor = AppColors.primary;
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceHigh,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: leagueColor.withValues(alpha: 0.3),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: leagueColor.withValues(alpha: 0.05),
            blurRadius: 20,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Row(
        children: [
          // League Icon / Badge placeholder
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.surface,
              border: Border.all(
                color: leagueColor.withValues(alpha: 0.5),
                width: 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: leagueColor.withValues(alpha: 0.2),
                  blurRadius: 10,
                ),
              ],
            ),
            child: Icon(
              Icons.shield_outlined,
              color: leagueColor,
              size: 32,
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  league.displayName,
                  style: GoogleFonts.outfit(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 4),
                if (status.rank != null && status.totalMembers != null)
                  Text(
                    'Sıralama: #${status.rank} / ${status.totalMembers}',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppColors.onBackgroundMedium,
                    ),
                  ),
                const SizedBox(height: 8),
                if (status.seasonNumber != null && status.seasonWeeksElapsed != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: AppColors.border,
                        width: 0.5,
                      ),
                    ),
                    child: Text(
                      'Sezon ${status.seasonNumber} — Hafta ${status.seasonWeeksElapsed}/12',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.onBackgroundSubtle,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
