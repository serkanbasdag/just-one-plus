// ─────────────────────────────────────────────────────
// Just One+ — Activity Tab (Raporlarım — Aktivite Sekmesi)
// Toplam istatistikler, haftalık dağılım, kalori trendi,
// RPE/tip dağılımları ve akıllı içgörüler.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../data/reports/reports_models.dart';
import '../../providers/reports_provider.dart';
import 'widgets/report_hero_cards.dart';
import 'widgets/calorie_line_chart.dart';
import 'widgets/rpe_distribution.dart';
import 'widgets/insight_card.dart';
import 'widgets/consistency_heatmap.dart';
import '../../../../../core/providers/unit_preference_provider.dart';

/// Aktivite sekmesi — "Ne kadar çalıştın?"
class ActivityTab extends ConsumerWidget {
  const ActivityTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reportAsync = ref.watch(activityReportProvider);
    final insightsAsync = ref.watch(insightsProvider);
    final weightUnit = ref.watch(weightUnitProvider);

    return reportAsync.when(
      loading: () => const _ShimmerLoading(),
      error: (_, __) => _buildError(),
      data: (report) {
        if (report.totalSessions == 0) return _buildEmptyState();

        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 16),

              // ── Hero Metrik Kartları ──
              ReportHeroCards(report: report, weightUnit: weightUnit),
              const SizedBox(height: 20),

              const ConsistencyHeatmap(monthsToShow: 3),
              const SizedBox(height: 16),

              // ── Haftalık Dağılım (Day-of-week bar) ──
              DowBarChart(data: report.dowBreakdown),
              const SizedBox(height: 16),

              // ── Kalori Trendi ──
              TrendLineChart.calories(report.dailyBreakdown),
              const SizedBox(height: 16),

              // ── RPE + Tip Dağılımları (yan yana veya alt alta) ──
              RpeDistributionChart(data: report.rpeBreakdown),
              const SizedBox(height: 16),

              SourceDistributionChart(data: report.sourceBreakdown),
              const SizedBox(height: 20),

              // ── Akıllı İçgörüler ──
              insightsAsync.when(
                loading: () => const SizedBox.shrink(),
                error: (_, __) => const SizedBox.shrink(),
                data: (insights) => InsightCard(
                  insights: insights
                      .where((i) => i.category == InsightCategory.activity)
                      .toList(),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.fitness_center_rounded,
              size: 56,
              color: Colors.white.withValues(alpha: 0.08),
            ),
            const SizedBox(height: 16),
            Text(
              'Henüz antrenman kaydın yok',
              style: GoogleFonts.outfit(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.white.withValues(alpha: 0.3),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'İlk antrenmanını tamamladığında\nburada detaylı raporlarını göreceksin.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 13,
                color: Colors.white.withValues(alpha: 0.2),
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline_rounded,
              size: 40,
              color: Colors.white.withValues(alpha: 0.15),
            ),
            const SizedBox(height: 12),
            Text(
              'Veriler yüklenemedi',
              style: GoogleFonts.inter(
                fontSize: 14,
                color: Colors.white.withValues(alpha: 0.3),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shimmer loading placeholder.
class _ShimmerLoading extends StatelessWidget {
  const _ShimmerLoading();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Column(
        children: List.generate(4, (i) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Container(
              height: i == 0 ? 100 : 180,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(18),
              ),
            ),
          );
        }),
      ),
    );
  }
}
