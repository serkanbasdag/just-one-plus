import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../app/router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../data/models/performance_history_model.dart';
import '../providers/performance_history_provider.dart';
import 'season_selector_chip.dart';

class PerformanceTrendCard extends ConsumerStatefulWidget {
  const PerformanceTrendCard({super.key});

  @override
  ConsumerState<PerformanceTrendCard> createState() => _PerformanceTrendCardState();
}

class _PerformanceTrendCardState extends ConsumerState<PerformanceTrendCard> {
  int? _selectedSeason;

  @override
  Widget build(BuildContext context) {
    final historyAsync = ref.watch(performanceHistoryProvider);
    final seasonsAsync = ref.watch(availableSeasonsProvider);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Performans Trendi',
                style: GoogleFonts.outfit(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              seasonsAsync.when(
                data: (seasons) => SeasonSelectorChip(
                  seasons: seasons,
                  selectedSeasonNumber: _selectedSeason,
                  onChanged: (val) => setState(() => _selectedSeason = val),
                ),
                loading: () => const SizedBox.shrink(),
                error: (_, __) => const SizedBox.shrink(),
              ),
            ],
          ),
          const SizedBox(height: 16),
          historyAsync.when(
            data: (history) {
              final filtered = _selectedSeason == null
                  ? history
                  : history.where((w) => w.seasonNumber == _selectedSeason).toList();

              if (filtered.length < 2) {
                return SizedBox(
                  height: 120,
                  child: Center(
                    child: Text(
                      'Trend için daha fazla veriye ihtiyaç var.',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        color: AppColors.onBackgroundSubtle,
                      ),
                    ),
                  ),
                );
              }

              return Column(
                children: [
                  _buildChart(filtered),
                  const SizedBox(height: 16),
                  _buildStatsRow(filtered),
                ],
              );
            },
            loading: () => const SizedBox(
              height: 120,
              child: Center(child: CircularProgressIndicator(strokeWidth: 1.5, color: AppColors.primary)),
            ),
            error: (_, __) => SizedBox(
              height: 120,
              child: Center(
                child: Text(
                  'Veri yüklenemedi.',
                  style: GoogleFonts.inter(fontSize: 13, color: AppColors.error),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => context.push(AppRoutes.performanceDetail),
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, 0),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                'Detayları Gör →',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChart(List<PerformanceWeekModel> history) {
    final spots = <FlSpot>[];
    for (int i = 0; i < history.length; i++) {
      final score = history[i].totalScore;
      if (score.isFinite) {
        spots.add(FlSpot(i.toDouble(), score));
      }
    }

    if (spots.length < 2) return const SizedBox(height: 120);

    final minY = spots.map((s) => s.y).reduce((a, b) => a < b ? a : b);
    final maxY = spots.map((s) => s.y).reduce((a, b) => a > b ? a : b);
    final yRange = maxY - minY;
    final effectiveMinY = yRange > 0 ? minY - yRange * 0.1 : minY - 1;
    final effectiveMaxY = yRange > 0 ? maxY + yRange * 0.1 : maxY + 1;

    final lineColor = history.last.leagueColor;

    return SizedBox(
      height: 120,
      width: double.infinity,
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
              color: lineColor,
              barWidth: 2,
              isStrokeCapRound: true,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    lineColor.withValues(alpha: 0.1),
                    lineColor.withValues(alpha: 0.0),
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

  Widget _buildStatsRow(List<PerformanceWeekModel> history) {
    final scores = history.map((e) => e.totalScore).toList();
    final avg = scores.reduce((a, b) => a + b) / scores.length;
    final max = scores.reduce((a, b) => a > b ? a : b);
    final min = scores.reduce((a, b) => a < b ? a : b);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        _statItem('Ort', avg.toStringAsFixed(0)),
        _statItem('Max', max.toStringAsFixed(0)),
        _statItem('Min', min.toStringAsFixed(0)),
      ],
    );
  }

  Widget _statItem(String label, String value) {
    return Column(
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: AppColors.onBackgroundSubtle,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ],
    );
  }
}
