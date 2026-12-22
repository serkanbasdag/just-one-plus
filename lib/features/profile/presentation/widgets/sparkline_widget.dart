// ─────────────────────────────────────────────────────
// Just One+ — Mini Sparkline Widget
// Hafif sparkline — detay satırlarında kullanılır.
// Sadece çizgi çizer, eksen/etiket göstermez.
// Diğer ekranlarda da yeniden kullanılabilir.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

/// Mini sparkline widget — detay satırlarında kullanılır.
/// Sadece çizgi çizer, eksen/etiket göstermez.
class MiniSparkline extends StatelessWidget {
  final List<double> values;
  final Color color;
  final double height;
  final double width;

  const MiniSparkline({
    super.key,
    required this.values,
    required this.color,
    this.height = 24,
    this.width = 50,
  });

  @override
  Widget build(BuildContext context) {
    if (values.length < 2) return SizedBox(width: width, height: height);

    // ── NaN / Infinity guard — fl_chart render crash önlenir ──
    final spots = <FlSpot>[];
    for (int i = 0; i < values.length; i++) {
      if (values[i].isFinite) {
        spots.add(FlSpot(i.toDouble(), values[i]));
      }
    }
    if (spots.length < 2) return SizedBox(width: width, height: height);

    // ── Eksen sınırları — boş / tek nokta crash'ini önler ──
    final minY = spots.map((s) => s.y).reduce((a, b) => a < b ? a : b);
    final maxY = spots.map((s) => s.y).reduce((a, b) => a > b ? a : b);
    final yRange = maxY - minY;
    final effectiveMinY = yRange > 0 ? minY - yRange * 0.1 : minY - 1;
    final effectiveMaxY = yRange > 0 ? maxY + yRange * 0.1 : maxY + 1;

    return SizedBox(
      width: width,
      height: height,
      child: LineChart(
        LineChartData(
          minX: spots.first.x,
          maxX: spots.last.x,
          minY: effectiveMinY,
          maxY: effectiveMaxY,
          gridData: const FlGridData(show: false),
          titlesData: const FlTitlesData(show: false),
          borderData: FlBorderData(show: false),
          lineTouchData: const LineTouchData(enabled: false),
          clipData: const FlClipData.all(),
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              curveSmoothness: 0.3,
              color: color,
              barWidth: 1.5,
              isStrokeCapRound: true,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    color.withValues(alpha: 0.15),
                    color.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ],
        ),
        duration: Duration.zero,
      ),
    );
  }
}
