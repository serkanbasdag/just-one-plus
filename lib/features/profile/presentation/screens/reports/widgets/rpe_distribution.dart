// ─────────────────────────────────────────────────────
// Just One+ — RPE Distribution Chart
// fl_chart yatay stacked bar — RPE zorluk dağılımı.
// ─────────────────────────────────────────────────────

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../data/reports/reports_models.dart';

/// RPE zorluk dağılımı yatay çubuk grafiği.
class RpeDistributionChart extends StatelessWidget {
  final List<RpeBreakdown> data;

  const RpeDistributionChart({super.key, required this.data});

  static const _rpeConfig = {
    'easy': ('Kolay', Color(0xFF4CAF50), '😊'),
    'moderate': ('Orta', Color(0xFFFFC107), '💪'),
    'hard': ('Zor', Color(0xFFFF9800), '🔥'),
    'exhausted': ('Tükendim', Color(0xFFE53935), '💀'),
  };

  @override
  Widget build(BuildContext context) {
    // 'none' hariç RPE verilerini al
    final rpeData =
        data.where((r) => r.level != 'none' && _rpeConfig.containsKey(r.level)).toList();
    if (rpeData.isEmpty) return const SizedBox.shrink();

    final total = rpeData.fold(0, (sum, r) => sum + r.count);
    if (total == 0) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(18),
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
          Text(
            'ZORLUK DAĞILIMI',
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Colors.white.withValues(alpha: 0.4),
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 16),

          // ── Stacked bar ──
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: SizedBox(
              height: 24,
              child: Row(
                children: rpeData.map((r) {
                  final config = _rpeConfig[r.level];
                  if (config == null) return const SizedBox.shrink();
                  final ratio = r.count / total;
                  return Expanded(
                    flex: (ratio * 1000).round().clamp(1, 1000),
                    child: Container(
                      color: config.$2,
                      child: ratio > 0.12
                          ? Center(
                              child: Text(
                                '${(ratio * 100).round()}%',
                                style: GoogleFonts.inter(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.black.withValues(alpha: 0.7),
                                ),
                              ),
                            )
                          : null,
                    ),
                  );
                }).toList(),
              ),
            ),
          ),

          const SizedBox(height: 14),

          // ── Legend ──
          Wrap(
            spacing: 16,
            runSpacing: 8,
            children: rpeData.map((r) {
              final config = _rpeConfig[r.level];
              if (config == null) return const SizedBox.shrink();
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: config.$2,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${config.$3} ${config.$1}',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: Colors.white.withValues(alpha: 0.5),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '(${r.count})',
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      color: Colors.white.withValues(alpha: 0.3),
                    ),
                  ),
                ],
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

/// Antrenman tipi dağılımı (Donut Chart).
class SourceDistributionChart extends StatelessWidget {
  final List<SourceBreakdown> data;

  const SourceDistributionChart({super.key, required this.data});

  static const _colors = [
    Color(0xFFFF2D55),
    Color(0xFF007AFF),
    Color(0xFF00E5BF),
    Color(0xFFFF9500),
  ];

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) return const SizedBox.shrink();

    final total = data.fold(0, (sum, s) => sum + s.count);
    if (total == 0) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(18),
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
          Text(
            'ANTRENMAN TİPİ',
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Colors.white.withValues(alpha: 0.4),
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 140,
            child: Row(
              children: [
                // ── Donut ──
                SizedBox(
                  width: 130,
                  height: 130,
                  child: PieChart(
                    PieChartData(
                      sections: data.asMap().entries.map((entry) {
                        final idx = entry.key;
                        final s = entry.value;
                        return PieChartSectionData(
                          value: s.count.toDouble(),
                          color: _colors[idx % _colors.length],
                          radius: 22,
                          showTitle: false,
                        );
                      }).toList(),
                      centerSpaceRadius: 34,
                      sectionsSpace: 2,
                    ),
                  ),
                ),
                const SizedBox(width: 20),
                // ── Legend ──
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: data.asMap().entries.map((entry) {
                      final idx = entry.key;
                      final s = entry.value;
                      final pct = (s.count / total * 100).round();
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: _colors[idx % _colors.length],
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                s.displayName,
                                style: GoogleFonts.inter(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.white.withValues(alpha: 0.55),
                                ),
                              ),
                            ),
                            Text(
                              '$pct%',
                              style: GoogleFonts.outfit(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: Colors.white.withValues(alpha: 0.7),
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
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

/// Haftanın günleri bar chart (Pzt-Paz).
class DowBarChart extends StatelessWidget {
  final List<DowBreakdown> data;

  const DowBarChart({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) return const SizedBox.shrink();

    // 7 gün için map oluştur (eksik günleri 0 ile doldur)
    final dowMap = <int, int>{};
    for (final d in data) {
      dowMap[d.dow] = d.count;
    }

    final maxCount = dowMap.values.isEmpty
        ? 1
        : dowMap.values.reduce((a, b) => a > b ? a : b).clamp(1, 999);

    const dayLabels = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.fromLTRB(12, 18, 12, 8),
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
            padding: const EdgeInsets.only(left: 6, bottom: 14),
            child: Text(
              'HAFTALIK DAĞILIM',
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Colors.white.withValues(alpha: 0.4),
                letterSpacing: 1.0,
              ),
            ),
          ),
          SizedBox(
            height: 140,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: maxCount.toDouble() * 1.2,
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  topTitles:
                      const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles:
                      const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  leftTitles:
                      const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 26,
                      getTitlesWidget: (value, meta) {
                        final idx = value.toInt();
                        if (idx < 0 || idx >= 7) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            dayLabels[idx],
                            style: GoogleFonts.inter(
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                              color: Colors.white.withValues(alpha: 0.35),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                barGroups: List.generate(7, (i) {
                  final count = dowMap[i + 1] ?? 0;
                  final isToday = DateTime.now().weekday == (i + 1);
                  return BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: count.toDouble(),
                        width: 20,
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(6),
                          topRight: Radius.circular(6),
                        ),
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: isToday
                              ? [
                                  const Color(0xFFFF2D55).withValues(alpha: 0.6),
                                  const Color(0xFFFF2D55),
                                ]
                              : [
                                  Colors.white.withValues(alpha: 0.08),
                                  Colors.white.withValues(alpha: 0.2),
                                ],
                        ),
                      ),
                    ],
                  );
                }),
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipColor: (_) => const Color(0xFF2A2A2A),
                    getTooltipItem: (group, groupIdx, rod, rodIdx) {
                      return BarTooltipItem(
                        '${rod.toY.toInt()} seans',
                        GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
