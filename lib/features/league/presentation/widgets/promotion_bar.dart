import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/theme/app_colors.dart';

class PromotionBar extends StatelessWidget {
  final int rank;
  final int totalMembers;
  final int promoteTop;
  final int relegateBottom;

  const PromotionBar({
    super.key,
    required this.rank,
    required this.totalMembers,
    required this.promoteTop,
    required this.relegateBottom,
  });

  @override
  Widget build(BuildContext context) {
    if (totalMembers == 0) return const SizedBox.shrink();


    // Calculate widths based on ratios (total = 100%)
    // Guard: Cohort'taki kişi sayısı eşikten az ise bölge gösterilmez
    final effectivePromoteTop = totalMembers > promoteTop ? promoteTop : 0;
    final effectiveRelegateBottom = totalMembers > relegateBottom ? relegateBottom : 0;
    final promoteRatio = effectivePromoteTop / totalMembers;
    final safeRatio = (totalMembers - effectivePromoteTop - effectiveRelegateBottom) / totalMembers;
    final relegateRatio = effectiveRelegateBottom / totalMembers;

    // Calculate user position percentage (0.0 to 1.0)
    // rank 1 = 0%, rank totalMembers = 100%
    final userPosition = (rank - 1) / (totalMembers > 1 ? (totalMembers - 1) : 1);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Terfi',
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.success,
              ),
            ),
            Text(
              'Güvenli',
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.onBackgroundSubtle,
              ),
            ),
            Text(
              'Düşme',
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.error,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) {
            final totalWidth = constraints.maxWidth;
            return Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.centerLeft,
              children: [
                // Background Track
                Container(
                  height: 12,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    children: [
                      if (promoteRatio > 0)
                        Expanded(
                          flex: (promoteRatio * 1000).toInt(),
                          child: Container(
                            decoration: BoxDecoration(
                              color: AppColors.success.withValues(alpha: 0.3),
                              borderRadius: const BorderRadius.horizontal(left: Radius.circular(6)),
                            ),
                          ),
                        ),
                      if (safeRatio > 0)
                        Expanded(
                          flex: (safeRatio * 1000).toInt(),
                          child: Container(
                            color: AppColors.surfaceHigh,
                          ),
                        ),
                      if (relegateRatio > 0)
                        Expanded(
                          flex: (relegateRatio * 1000).toInt(),
                          child: Container(
                            decoration: BoxDecoration(
                              color: AppColors.error.withValues(alpha: 0.3),
                              borderRadius: const BorderRadius.horizontal(right: Radius.circular(6)),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                // User Marker
                Positioned(
                  left: totalWidth * userPosition - 8, // offset by half marker width
                  child: Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      border: Border.all(
                        color: Colors.black,
                        width: 3,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.5),
                          blurRadius: 4,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}
