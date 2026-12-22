// ─────────────────────────────────────────────────────
// Just One+ — League Leaderboard Widget
//
// Lig liderlik tablosu.
// Terfi (yeşil), güvenli (nötr), düşme (kırmızı) bölgeleri
// renk/stil farklılıklarıyla gösterir.
// Current user satırı belirgin şekilde vurgulanır.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../shared/utils/mask_name.dart';
import '../../data/models/league_membership_model.dart';

// ═══════════════════════════════════════════════════
// ZONE ENUM
// ═══════════════════════════════════════════════════

enum _LeagueZone { promotion, safe, relegation }

// ═══════════════════════════════════════════════════
// LEAGUE LEADERBOARD
// ═══════════════════════════════════════════════════

/// Lig liderlik tablosu — terfi/düşme bölgelerini
/// renk ve stil farklılıklarıyla gösterir.
class LeagueLeaderboard extends StatelessWidget {
  final List<LeaderboardEntryModel> entries;
  final int promoteTop;
  final int relegateBottom;

  const LeagueLeaderboard({
    super.key,
    required this.entries,
    required this.promoteTop,
    required this.relegateBottom,
  });

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return SliverToBoxAdapter(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32.0),
            child: Text(
              'Henüz veri yok',
              style: GoogleFonts.inter(
                fontSize: 14,
                color: AppColors.onBackgroundMuted,
              ),
            ),
          ),
        ),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 90),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final entry = entries[index];
            final rank = index + 1;
            final zone = _getZone(rank, entries.length);
            final isLastInZone = _isZoneBoundary(rank, entries.length);

            return _LeaderboardTile(
              entry: entry,
              rank: rank,
              zone: zone,
              isCurrentUser: entry.isCurrent,
              isLast: index == entries.length - 1,
              showZoneDivider: isLastInZone,
            );
          },
          childCount: entries.length,
        ),
      ),
    );
  }

  /// Kullanıcının bulunduğu bölgeyi belirler.
  /// Terfi bölgesi: sıra 1'den promoteTop'a kadar (dahil).
  /// Düşme bölgesi: son relegateBottom kadar kişi.
  /// Guard: Cohort'taki kişi sayısı ilgili eşikten az ise
  /// bölge gösterilmez (küçük cohort koruması).
  _LeagueZone _getZone(int rank, int total) {
    // Terfi bölgesi: yeterli kişi varsa ve sıra terfi hattının üstündeyse
    if (promoteTop > 0 && total > promoteTop && rank <= promoteTop) {
      return _LeagueZone.promotion;
    }
    // Düşme bölgesi: yeterli kişi varsa ve sıra düşme hattının altındaysa
    if (relegateBottom > 0 && total > relegateBottom && rank > (total - relegateBottom)) {
      return _LeagueZone.relegation;
    }
    return _LeagueZone.safe;
  }

  /// Bölge sınırı mı? (zone divider göstermek için)
  /// Divider, terfi/düşme bölgesinin son sırasından sonra gösterilir.
  /// Guard: Cohort'taki kişi sayısı ilgili eşikten az ise divider gösterilmez.
  bool _isZoneBoundary(int rank, int total) {
    // Promotion boundary: terfi eden son kişinin altında
    // Guard: total > promoteTop olmalı (küçük cohort koruması)
    if (rank == promoteTop && promoteTop > 0 && total > promoteTop && promoteTop < total) {
      return true;
    }
    // Relegation boundary: düşme bölgesinin üstünde
    // Guard: total > relegateBottom olmalı (küçük cohort koruması)
    final relegationStart = total - relegateBottom;
    if (rank == relegationStart &&
        relegateBottom > 0 &&
        total > relegateBottom &&
        relegationStart > promoteTop) {
      return true;
    }
    return false;
  }
}

// ═══════════════════════════════════════════════════
// LEADERBOARD TILE
// ═══════════════════════════════════════════════════

class _LeaderboardTile extends StatelessWidget {
  final LeaderboardEntryModel entry;
  final int rank;
  final _LeagueZone zone;
  final bool isCurrentUser;
  final bool isLast;
  final bool showZoneDivider;

  const _LeaderboardTile({
    required this.entry,
    required this.rank,
    required this.zone,
    required this.isCurrentUser,
    required this.isLast,
    required this.showZoneDivider,
  });

  @override
  Widget build(BuildContext context) {
    final displayName = entry.isMasked ? maskName(entry.fullName) : entry.fullName;
    final initials = entry.isMasked ? '?' : _getInitials(entry.fullName);

    return Column(
      children: [
        Container(
          decoration: BoxDecoration(
            color: _getTileBackground(),
            borderRadius: BorderRadius.circular(12),
            border: isCurrentUser
                ? Border.all(
                    color: AppColors.primaryLight.withValues(alpha: 0.6),
                    width: 1.2,
                  )
                : null,
          ),
          padding: isCurrentUser
              ? const EdgeInsets.symmetric(horizontal: 12, vertical: 2)
              : EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 11),
            child: Row(
              children: [
                // ── Sıra numarası ──
                SizedBox(
                  width: 30,
                  child: Text(
                    rank.toString().padLeft(2, '0'),
                    style: GoogleFonts.outfit(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: _rankColor(),
                    ),
                  ),
                ),
                const SizedBox(width: 12),

                // ── Avatar ──
                _buildMonoAvatar(initials),
                const SizedBox(width: 12),

                // ── İsim ──
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          displayName,
                          style: GoogleFonts.outfit(
                            fontSize: 14,
                            fontWeight: rank <= 3 || isCurrentUser
                                ? FontWeight.w600
                                : FontWeight.w500,
                            color: entry.isMasked
                                ? Colors.grey[600]
                                : Colors.white.withValues(
                                    alpha: rank <= 3 || isCurrentUser ? 1.0 : 0.85),
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      // ── "Sen" etiketi — current user için ──
                      if (isCurrentUser) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.primaryLight.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'Sen',
                            style: GoogleFonts.inter(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primaryLight,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),

                // ── Bölge indikatörü ──
                if (zone != _LeagueZone.safe) ...[
                  Icon(
                    zone == _LeagueZone.promotion
                        ? Icons.arrow_upward_rounded
                        : Icons.arrow_downward_rounded,
                    size: 14,
                    color: zone == _LeagueZone.promotion
                        ? const Color(0xFF50C878)
                        : const Color(0xFFE57373),
                  ),
                  const SizedBox(width: 6),
                ],

                // ── Skor ──
                Text(
                  '${entry.score.toInt()}',
                  style: GoogleFonts.outfit(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: isCurrentUser
                        ? Colors.white
                        : Colors.white.withValues(alpha: 0.9),
                  ),
                ),
              ],
            ),
          ),
        ),

        // ── Bölge sınırı divider ──
        if (showZoneDivider && !isLast)
          _buildZoneDivider()
        else if (!isLast && !isCurrentUser)
          Divider(
            height: 1,
            thickness: 0.3,
            color: Colors.white.withValues(alpha: 0.04),
          ),
      ],
    );
  }

  /// Tile arka plan rengi — bölge ve kullanıcıya göre.
  Color _getTileBackground() {
    if (isCurrentUser) {
      return AppColors.primaryLight.withValues(alpha: 0.12);
    }
    switch (zone) {
      case _LeagueZone.promotion:
        return const Color(0xFF50C878).withValues(alpha: 0.04);
      case _LeagueZone.relegation:
        return const Color(0xFFE57373).withValues(alpha: 0.04);
      case _LeagueZone.safe:
        return Colors.transparent;
    }
  }

  /// Sıra numarası rengi.
  Color _rankColor() {
    // Podium renkleri
    switch (rank) {
      case 1:
        return const Color(0xFFCDB46C); // Gold
      case 2:
        return const Color(0xFF9A9A9A); // Silver
      case 3:
        return const Color(0xFF9A7B56); // Bronze
      default:
        break;
    }

    // Bölge renkleri
    switch (zone) {
      case _LeagueZone.promotion:
        return const Color(0xFF50C878).withValues(alpha: 0.8);
      case _LeagueZone.relegation:
        return const Color(0xFFE57373).withValues(alpha: 0.8);
      case _LeagueZone.safe:
        return Colors.grey[700]!;
    }
  }

  /// Bölge sınırı divider.
  Widget _buildZoneDivider() {
    final isPromotionBorder = zone == _LeagueZone.promotion;
    final color = isPromotionBorder
        ? const Color(0xFF50C878).withValues(alpha: 0.3)
        : const Color(0xFFE57373).withValues(alpha: 0.3);
    final label = isPromotionBorder ? 'TERFİ BÖLGESİ ↑' : '↓ DÜŞME BÖLGESİ';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(child: Divider(height: 1, thickness: 0.8, color: color)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.5,
                color: color.withValues(alpha: 0.6),
              ),
            ),
          ),
          Expanded(child: Divider(height: 1, thickness: 0.8, color: color)),
        ],
      ),
    );
  }

  /// Monokrom avatar.
  Widget _buildMonoAvatar(String initials) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isCurrentUser
            ? AppColors.primaryLight.withValues(alpha: 0.1)
            : const Color(0xFF161616),
        border: Border.all(
          color: isCurrentUser ? AppColors.primaryLight : const Color(0xFF2A2A2A),
          width: isCurrentUser ? 1.2 : 0.5,
        ),
      ),
      child: Center(
        child: Text(
          initials,
          style: GoogleFonts.outfit(
            fontSize: 13,
            fontWeight: isCurrentUser ? FontWeight.w700 : FontWeight.w500,
            color: isCurrentUser
                ? AppColors.primaryLight
                : Colors.white.withValues(alpha: 0.75),
            letterSpacing: 0.5,
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════
// INITIALS HELPER
// ═══════════════════════════════════════════════════

String _getInitials(String fullName) {
  final parts = fullName.trim().split(RegExp(r'\s+'));
  if (parts.length >= 2) {
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }
  return parts[0].isNotEmpty ? parts[0][0].toUpperCase() : '?';
}
