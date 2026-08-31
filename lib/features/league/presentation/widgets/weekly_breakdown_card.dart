import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/theme/app_colors.dart';

class WeeklyBreakdownCard extends StatelessWidget {
  final double score;
  final Map<String, double> breakdown;

  const WeeklyBreakdownCard({
    super.key,
    required this.score,
    required this.breakdown,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'Haftalık Puan',
                style: GoogleFonts.outfit(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              Text(
                score.toInt().toString(),
                style: GoogleFonts.outfit(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                  height: 1.0,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _buildRow('Antrenman', Icons.fitness_center_rounded, breakdown['workout'] ?? 0),
          const SizedBox(height: 12),
          _buildRow('Süre', Icons.timer_outlined, breakdown['timer'] ?? 0),
          const SizedBox(height: 12),
          _buildRow('Su', Icons.water_drop_outlined, breakdown['water'] ?? 0),
          const SizedBox(height: 12),
          _buildRow('Ölçüm', Icons.straighten_outlined, breakdown['measurement'] ?? 0),
          const SizedBox(height: 12),
          _buildRow('Seri (Streak)', Icons.local_fire_department_outlined, breakdown['streak'] ?? 0),
          
          if ((breakdown['decay'] ?? 0) > 0) ...[
            const SizedBox(height: 12),
            _buildRow('Hareketsizlik (Decay)', Icons.trending_down_rounded, -(breakdown['decay']!), isNegative: true),
          ],
        ],
      ),
    );
  }

  Widget _buildRow(String label, IconData icon, double value, {bool isNegative = false}) {
    final displayValue = value.toInt();
    if (displayValue == 0 && !isNegative) return const SizedBox.shrink();

    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.surfaceHigh,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            icon,
            size: 16,
            color: isNegative ? AppColors.error : AppColors.onBackgroundMedium,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: AppColors.onBackgroundMedium,
            ),
          ),
        ),
        Text(
          isNegative ? displayValue.toString() : '+$displayValue',
          style: GoogleFonts.outfit(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: isNegative ? AppColors.error : Colors.white,
          ),
        ),
      ],
    );
  }
}
