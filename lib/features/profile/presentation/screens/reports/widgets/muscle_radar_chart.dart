// ─────────────────────────────────────────────────────
// Just One+ — Muscle Radar Chart
// fl_chart RadarChart ile kas grubu dağılımı.
// Spider web stili, premium dark tema uyumlu.
// ─────────────────────────────────────────────────────

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../../workout/domain/models/muscle_mapper.dart';
import '../../../../data/reports/reports_models.dart';

/// Kas grubu radar grafiği.
class MuscleRadarChart extends StatelessWidget {
  final MuscleDistribution distribution;

  const MuscleRadarChart({super.key, required this.distribution});

  @override
  Widget build(BuildContext context) {
    if (distribution.muscles.isEmpty) return _buildEmptyState();

    // En çok çalışılan 8 kas grubunu al (radar için optimal eksen sayısı)
    final topMuscles = distribution.topMuscles(8);
    if (topMuscles.isEmpty) return _buildEmptyState();

    final maxCount =
        topMuscles.map((m) => m.count).reduce((a, b) => a > b ? a : b);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
      decoration: BoxDecoration(
        color: const Color(0xFF141414),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.06),
          width: 0.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 2, bottom: 16),
            child: Text(
              'KAS DAĞILIMI',
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Colors.white.withValues(alpha: 0.4),
                letterSpacing: 1.0,
              ),
            ),
          ),
          SizedBox(
            height: 260,
            child: RadarChart(
              RadarChartData(
                radarShape: RadarShape.polygon,
                borderData: FlBorderData(show: false),
                radarBorderData:
                    BorderSide(color: Colors.white.withValues(alpha: 0.08), width: 0.5),
                gridBorderData:
                    BorderSide(color: Colors.white.withValues(alpha: 0.04), width: 0.5),
                ticksTextStyle: const TextStyle(fontSize: 0),
                tickBorderData:
                    BorderSide(color: Colors.white.withValues(alpha: 0.04), width: 0.5),
                tickCount: 4,
                titlePositionPercentageOffset: 0.2,
                getTitle: (index, angle) {
                  if (index >= topMuscles.length) {
                    return const RadarChartTitle(text: '');
                  }
                  final name =
                      MuscleMapper.getTurkishName(topMuscles[index].muscle);
                  return RadarChartTitle(
                    text: name,
                    angle: 0,
                    positionPercentageOffset: 0.06,
                  );
                },
                titleTextStyle: GoogleFonts.inter(
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                  color: Colors.white.withValues(alpha: 0.55),
                ),
                dataSets: [
                  RadarDataSet(
                    fillColor: const Color(0xFFFF2D55).withValues(alpha: 0.2),
                    borderColor: const Color(0xFFFF2D55),
                    borderWidth: 2,
                    entryRadius: 3,
                    dataEntries: topMuscles.map((m) {
                      return RadarEntry(
                        value: maxCount > 0 ? m.count / maxCount * 100 : 0,
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          // ── Top 5 ranking ──
          ...distribution.topMuscles(5).asMap().entries.map((entry) {
            final idx = entry.key;
            final m = entry.value;
            final name = MuscleMapper.getTurkishName(m.muscle);
            final ratio = maxCount > 0 ? m.count / maxCount : 0.0;

            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  SizedBox(
                    width: 16,
                    child: Text(
                      '${idx + 1}',
                      style: GoogleFonts.outfit(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Colors.white.withValues(alpha: 0.3),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              name,
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: Colors.white.withValues(alpha: 0.75),
                              ),
                            ),
                            Text(
                              '${m.count} seans',
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                fontWeight: FontWeight.w400,
                                color: Colors.white.withValues(alpha: 0.35),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(2),
                          child: LinearProgressIndicator(
                            value: ratio,
                            minHeight: 3,
                            backgroundColor: Colors.white.withValues(alpha: 0.06),
                            valueColor: AlwaysStoppedAnimation(
                              Color.lerp(
                                const Color(0xFFFF2D55),
                                const Color(0xFFFF9500),
                                idx / 4,
                              )!,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      height: 200,
      margin: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: const Color(0xFF141414),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.06),
          width: 0.5,
        ),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.radar_rounded,
              size: 32,
              color: Colors.white.withValues(alpha: 0.1),
            ),
            const SizedBox(height: 8),
            Text(
              'Kas verisi henüz yok',
              style: GoogleFonts.inter(
                fontSize: 12,
                color: Colors.white.withValues(alpha: 0.25),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
