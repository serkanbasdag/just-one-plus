// ─────────────────────────────────────────────────────
// Just One+ — Report Hero Cards
// Üst bölümdeki kompakt metrik kartları.
// Toplam Seans, Süre, Kalori, Volüm — yatay scroll.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../data/reports/reports_models.dart';
import '../../../../../../core/utils/unit_converter.dart';

/// Hero metrik kartları — 4 yatay kompakt kart.
class ReportHeroCards extends StatelessWidget {
  final ActivityReport report;
  final String weightUnit;

  const ReportHeroCards({super.key, required this.report, required this.weightUnit});

  @override
  Widget build(BuildContext context) {
    final cards = [
      _HeroData(
        icon: Icons.fitness_center_rounded,
        value: '${report.totalSessions}',
        label: 'SEANS',
        color: const Color(0xFFFF2D55),
        change: report.sessionChangePercent,
      ),
      _HeroData(
        icon: Icons.timer_outlined,
        value: _formatDuration(report.totalDurationMinutes),
        label: 'SÜRE',
        color: const Color(0xFFFF9500),
      ),
      _HeroData(
        icon: Icons.local_fire_department_rounded,
        value: _formatNumber(report.totalCalories),
        label: 'KALORİ',
        color: const Color(0xFF00E5BF),
        change: report.calorieChangePercent,
      ),
      _HeroData(
        icon: Icons.speed_rounded,
        value: _formatVolume(report.totalVolumeKg),
        label: 'VOLÜM',
        color: Colors.white,
      ),
    ];

    return SizedBox(
      height: 100,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: cards.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) => _buildCard(cards[index]),
      ),
    );
  }

  Widget _buildCard(_HeroData data) {
    return Container(
      width: 140,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF141414),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.06),
          width: 0.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(data.icon, size: 14, color: data.color.withValues(alpha: 0.7)),
              const SizedBox(width: 6),
              Text(
                data.label,
                style: GoogleFonts.inter(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: Colors.white.withValues(alpha: 0.4),
                  letterSpacing: 1.0,
                ),
              ),
            ],
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.bottomLeft,
                  child: Text(
                    data.value,
                    style: GoogleFonts.outfit(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      height: 1.0,
                    ),
                  ),
                ),
              ),
              if (data.change != null && data.change! != 0) ...[
                const SizedBox(width: 6),
                _buildChangeBadge(data.change!),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildChangeBadge(double change) {
    final isPositive = change > 0;
    final color = isPositive ? const Color(0xFF00E5BF) : const Color(0xFFFF3B30);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      margin: const EdgeInsets.only(bottom: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        '${isPositive ? '+' : ''}${change.toStringAsFixed(0)}%',
        style: GoogleFonts.inter(
          fontSize: 9,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }

  String _formatDuration(int minutes) {
    if (minutes >= 60) {
      final h = minutes ~/ 60;
      final m = minutes % 60;
      return m > 0 ? '${h}sa ${m}dk' : '${h}sa';
    }
    return '${minutes}dk';
  }

  String _formatNumber(int n) {
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}k';
    return '$n';
  }

  String _formatVolume(double kg) {
    return UnitConverter.formatVolume(kg, weightUnit);
  }
}

class _HeroData {
  final IconData icon;
  final String value;
  final String label;
  final Color color;
  final double? change;

  const _HeroData({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
    this.change,
  });
}
