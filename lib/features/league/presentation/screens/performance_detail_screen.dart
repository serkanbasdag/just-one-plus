// ─────────────────────────────────────────────────────
// Just One+ — Performans Geçmişi Detay Ekranı
// Bar chart + haftalık detay listesi
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../providers/performance_history_provider.dart';
import '../widgets/season_selector_chip.dart';
import '../../data/models/performance_history_model.dart';

class PerformanceDetailScreen extends ConsumerStatefulWidget {
  const PerformanceDetailScreen({super.key});

  @override
  ConsumerState<PerformanceDetailScreen> createState() => _PerformanceDetailScreenState();
}

class _PerformanceDetailScreenState extends ConsumerState<PerformanceDetailScreen> {
  int? _selectedSeason;

  @override
  Widget build(BuildContext context) {
    final historyAsync = ref.watch(performanceHistoryProvider);
    final seasonsAsync = ref.watch(availableSeasonsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Navigator.canPop(context)
                ? Icons.arrow_back_ios_new_rounded
                : Icons.close,
            color: Colors.white,
            size: 20,
          ),
          onPressed: () {
            if (Navigator.canPop(context)) {
              Navigator.of(context).pop();
            } else {
              GoRouter.of(context).go('/member-home');
            }
          },
        ),
        title: Text(
          'Performans Geçmişi',
          style: GoogleFonts.outfit(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: Center(
              child: seasonsAsync.when(
                data: (seasons) => SeasonSelectorChip(
                  seasons: seasons,
                  selectedSeasonNumber: _selectedSeason,
                  onChanged: (val) => setState(() => _selectedSeason = val),
                ),
                loading: () => const SizedBox.shrink(),
                error: (_, __) => const SizedBox.shrink(),
              ),
            ),
          ),
        ],
      ),
      body: historyAsync.when(
        data: (history) {
          final filtered = _selectedSeason == null
              ? history
              : history.where((w) => w.seasonNumber == _selectedSeason).toList();

          if (filtered.isEmpty) {
            return Center(
              child: Text(
                'Bu sezon için veri bulunamadı.',
                style: GoogleFonts.inter(
                  fontSize: 15,
                  color: AppColors.onBackgroundSubtle,
                ),
              ),
            );
          }

          return Column(
            children: [
              _buildBarChart(filtered),
              const Divider(color: AppColors.border, height: 1),
              Expanded(
                child: ListView.builder(
                  padding: EdgeInsets.zero,
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    // Newest first
                    final item = filtered[filtered.length - 1 - index];
                    return _WeekDetailTile(week: item);
                  },
                ),
              ),
            ],
          );
        },
        loading: () => const Center(
          child: CircularProgressIndicator(strokeWidth: 1.5, color: AppColors.primary),
        ),
        error: (e, _) => Center(
          child: Text(
            'Veri yüklenemedi.',
            style: GoogleFonts.inter(fontSize: 15, color: AppColors.error),
          ),
        ),
      ),
    );
  }

  Widget _buildBarChart(List<PerformanceWeekModel> history) {
    // Son 10 hafta — çok kalabalık olmasın
    final displayHistory = history.length > 10
        ? history.sublist(history.length - 10)
        : history;

    double maxY = 0;
    for (var w in displayHistory) {
      if (w.totalScore > maxY) maxY = w.totalScore;
    }
    if (maxY == 0) maxY = 100;

    return Container(
      height: 220,
      padding: const EdgeInsets.only(top: 24, left: 16, right: 16, bottom: 16),
      color: AppColors.surface,
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: maxY * 1.2, // %20 headroom (terfi/düşme ikonları için)
          barTouchData: BarTouchData(
            enabled: true,
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => AppColors.surfaceHighest,
              tooltipRoundedRadius: 8,
              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                final w = displayHistory[group.x.toInt()];
                return BarTooltipItem(
                  '${w.weekLabel} · ${w.totalScore.toInt()} puan\n${w.leagueName ?? 'Lig Dışı'}',
                  GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                );
              },
            ),
          ),
          titlesData: FlTitlesData(
            show: true,
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (double value, TitleMeta meta) {
                  final index = value.toInt();
                  if (index < 0 || index >= displayHistory.length) {
                    return const SizedBox();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: Text(
                      displayHistory[index].weekLabel,
                      style: AppTextStyles.inter10w500.copyWith(
                        color: AppColors.onBackgroundSubtle,
                      ),
                    ),
                  );
                },
              ),
            ),
            leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (double value, TitleMeta meta) {
                  final index = value.toInt();
                  if (index < 0 || index >= displayHistory.length) {
                    return const SizedBox();
                  }
                  final w = displayHistory[index];
                  if (w.wasPromoted) {
                    return const Icon(Icons.arrow_upward, color: AppColors.success, size: 14);
                  }
                  if (w.wasRelegated) {
                    return const Icon(Icons.arrow_downward, color: AppColors.error, size: 14);
                  }
                  return const SizedBox();
                },
                reservedSize: 20,
              ),
            ),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          gridData: const FlGridData(show: false),
          borderData: FlBorderData(show: false),
          barGroups: List.generate(displayHistory.length, (index) {
            final w = displayHistory[index];
            return BarChartGroupData(
              x: index,
              barRods: [
                BarChartRodData(
                  toY: w.totalScore,
                  color: w.leagueColor,
                  width: 16,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════
// HAFTALIK DETAY SATIRI
// ═══════════════════════════════════════════════════

class _WeekDetailTile extends StatelessWidget {
  final PerformanceWeekModel week;

  const _WeekDetailTile({required this.week});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border.withValues(alpha: 0.3))),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Row(
        children: [
          // Lig renk çubuğu
          Container(
            width: 4,
            height: 40,
            decoration: BoxDecoration(
              color: week.leagueColor,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      week.weekLabel,
                      style: AppTextStyles.inter14w600.copyWith(color: Colors.white),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '·',
                      style: AppTextStyles.inter14w600.copyWith(color: AppColors.onBackgroundSubtle),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        week.leagueName ?? 'Lig Dışı',
                        style: AppTextStyles.inter13w500.copyWith(color: week.leagueColor),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                if (week.finalRank != null && week.totalMembers != null)
                  Text(
                    '${week.finalRank}. / ${week.totalMembers}',
                    style: AppTextStyles.inter12w400.copyWith(color: AppColors.onBackgroundSubtle),
                  ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${week.totalScore.toInt()}',
                style: AppTextStyles.outfit20w700.copyWith(color: Colors.white),
              ),
              const SizedBox(height: 4),
              if (week.wasPromoted)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.arrow_upward, color: AppColors.success, size: 12),
                    const SizedBox(width: 4),
                    Text('Terfi', style: AppTextStyles.inter11w600.copyWith(color: AppColors.success)),
                  ],
                )
              else if (week.wasRelegated)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.arrow_downward, color: AppColors.error, size: 12),
                    const SizedBox(width: 4),
                    Text('Düşme', style: AppTextStyles.inter11w600.copyWith(color: AppColors.error)),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}
