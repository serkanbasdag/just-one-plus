// ─────────────────────────────────────────────────────
// Just One+ — Timer Block Card
// AMRAP multi-block ve TABATA setleri için reusable kart.
// Sıra numarası, silme butonu, içindeki picker tile'lar.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/theme/app_colors.dart';

/// Blok kartı — içeriği (children) dışarıdan alır.
class TimerBlockCard extends StatelessWidget {
  final int blockIndex;
  final int totalBlocks;
  final Color accentColor;
  final VoidCallback? onDelete;
  final List<Widget> children;
  final String? title;

  const TimerBlockCard({
    super.key,
    required this.blockIndex,
    required this.totalBlocks,
    required this.accentColor,
    required this.children,
    this.onDelete,
    this.title,
  });

  @override
  Widget build(BuildContext context) {
    final canDelete = totalBlocks > 1;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.15),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: accentColor.withValues(alpha: 0.05),
            blurRadius: 16,
            spreadRadius: 0,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Üst çubuk — numara + başlık + silme
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 8, 0),
            child: Row(
              children: [
                // Sıra numarası badge
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Center(
                    child: Text(
                      '${blockIndex + 1}',
                      style: GoogleFonts.outfit(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: accentColor,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  title ?? 'Blok ${blockIndex + 1}',
                  style: GoogleFonts.outfit(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Colors.white.withValues(alpha: 0.8),
                  ),
                ),
                const Spacer(),
                if (canDelete)
                  IconButton(
                    onPressed: onDelete,
                    icon: Icon(
                      Icons.close_rounded,
                      color: Colors.white.withValues(alpha: 0.4),
                      size: 20,
                    ),
                    splashRadius: 20,
                    tooltip: 'Bloğu Sil',
                  ),
              ],
            ),
          ),
          // İçerik
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Column(
              children: children,
            ),
          ),
        ],
      ),
    );
  }
}
