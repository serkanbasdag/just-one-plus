// ─────────────────────────────────────────────────────
// Just One+ — Water Report Screen
// Faz 9.21: Tam Sayfa Su Analiz Dashboard'u
// fl_chart + table_calendar + Premium Dark Theme
// ─────────────────────────────────────────────────────

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';


import '../../../../app/theme/app_colors.dart';
import '../../services/water_service.dart';

// ── Sabitler ──
const _neonCyan = Color(0xFF00E5FF);
const _neonCyanDark = Color(0xFF00BCD4);

class WaterReportScreen extends ConsumerStatefulWidget {
  const WaterReportScreen({super.key});

  @override
  ConsumerState<WaterReportScreen> createState() => _WaterReportScreenState();
}

class _WaterReportScreenState extends ConsumerState<WaterReportScreen> {
  // ── State ──
  bool _isLoading = true;
  int _selectedTab = 0; // 0: Haftalık, 1: Aylık, 2: Yıllık
  late WaterReportData _data;

  @override
  void initState() {
    super.initState();
    _data = const WaterReportData(
      weeklyStats: [],
      monthlyDaily: [],
      yearlyStats: [],
      streakDays: 0,
      averageMl: 0,
      totalLitres: 0,
      recordMl: 0,
    );
    _loadData();
  }

  Future<void> _loadData() async {
    final service = ref.read(waterServiceProvider);
    final data = await service.getWaterReportStats();
    if (!mounted) return;
    setState(() {
      _data = data;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: Colors.white, size: 20),
          onPressed: () => context.pop(),
        ),
        title: Text(
          'Su Analiz Raporu',
          style: GoogleFonts.outfit(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                color: _neonCyan,
                strokeWidth: 2,
              ),
            )
          : SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [
                  const SizedBox(height: 16),

                  // ── 1) Segmented Tab ──
                  _buildSegmentedControl(),

                  const SizedBox(height: 24),

                  // ── 2) Dinamik Görselleştirme ──
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 400),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    child: _buildVisualization(),
                  ),

                  const SizedBox(height: 28),

                  // ── 3) Oyunlaştırılmış İstatistik Kartları ──
                  _buildStatGrid(),

                  const SizedBox(height: 32),
                ],
              ),
            ),
    );
  }

  // ═══════════════════════════════════════════════════
  // 1) SEGMENTED CONTROL — iOS Stili Tab
  // ═══════════════════════════════════════════════════

  Widget _buildSegmentedControl() {
    const tabs = ['Haftalık', 'Aylık', 'Yıllık'];

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: _neonCyan.withValues(alpha: 0.08),
          width: 1,
        ),
      ),
      child: Row(
        children: List.generate(tabs.length, (i) {
          final isSelected = _selectedTab == i;
          return Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _selectedTab = i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeInOut,
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.surfaceHighest
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(11),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: _neonCyan.withValues(alpha: 0.08),
                            blurRadius: 12,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Center(
                  child: Text(
                    tabs[i],
                    style: GoogleFonts.outfit(
                      fontSize: 13,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: isSelected
                          ? Colors.white
                          : AppColors.onBackgroundMuted,
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // 2) DİNAMİK GÖRSELLEŞTİRME ALANI
  // ═══════════════════════════════════════════════════

  Widget _buildVisualization() {
    switch (_selectedTab) {
      case 0:
        return _buildWeeklyChart(key: const ValueKey('weekly'));
      case 1:
        return _buildMonthlyView(key: const ValueKey('monthly'));
      case 2:
        return _buildYearlyChart(key: const ValueKey('yearly'));
      default:
        return const SizedBox.shrink();
    }
  }

  // ─────────────────────────────────────────────────
  // 2a) HAFTALIK — BarChart
  // ─────────────────────────────────────────────────

  Widget _buildWeeklyChart({Key? key}) {
    final stats = _data.weeklyStats;
    if (stats.isEmpty) return _buildEmptyState(key: key);

    final maxVal = stats.map((s) => s.consumed).reduce((a, b) => a > b ? a : b);
    // maxVal=0 olduğunda fl_chart gri kutu çizer — minimum 3000 garanti
    final yMax = maxVal > 0
        ? ((maxVal / 1000).ceil() * 1000).toDouble()
        : 3000.0;

    return Container(
      key: key,
      height: 260,
      padding: const EdgeInsets.fromLTRB(8, 20, 16, 8),
      decoration: _chartBoxDecoration(),
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: yMax,
          minY: 0,
          barTouchData: _barTouchData(stats),
          titlesData: _barTitlesData(stats, yMax),
          gridData: _gridData(yMax),
          borderData: FlBorderData(show: false),
          barGroups: List.generate(stats.length, (i) {
            final stat = stats[i];
            return _buildBarGroup(i, stat.consumed.toDouble(), stat.targetReached, yMax);
          }),
        ),
        swapAnimationDuration: const Duration(milliseconds: 600),
        swapAnimationCurve: Curves.easeOutCubic,
      ),
    );
  }

  // ─────────────────────────────────────────────────
  // 2b) AYLIK — LineChart + TableCalendar
  // ─────────────────────────────────────────────────

  Widget _buildMonthlyView({Key? key}) {
    final monthly = _data.monthlyDaily;
    if (monthly.isEmpty) return _buildEmptyState(key: key);

    return Column(
      key: key,
      children: [
        // ── Line Chart (30 Günlük Trend) ──
        _buildMonthlyLineChart(monthly),
      ],
    );
  }

  Widget _buildMonthlyLineChart(List<MonthlyDayData> monthly) {
    final maxVal = monthly.map((d) => d.consumed).reduce((a, b) => a > b ? a : b);
    // maxVal=0 olduğunda fl_chart gri kutu çizer — minimum 3000 garanti
    final yMax = maxVal > 0
        ? ((maxVal / 1000).ceil() * 1000).toDouble()
        : 3000.0;

    final spots = List.generate(monthly.length, (i) {
      return FlSpot(i.toDouble(), monthly[i].consumed.toDouble());
    });

    return Container(
      height: 200,
      padding: const EdgeInsets.fromLTRB(8, 20, 16, 8),
      decoration: _chartBoxDecoration(),
      child: LineChart(
        LineChartData(
          minY: 0,
          maxY: yMax,
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              curveSmoothness: 0.3,
              color: _neonCyan,
              barWidth: 2.5,
              isStrokeCapRound: true,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    _neonCyan.withValues(alpha: 0.20),
                    _neonCyan.withValues(alpha: 0.02),
                  ],
                ),
              ),
            ),
            // ── Hedef çizgisi ──
            LineChartBarData(
              spots: List.generate(
                monthly.length,
                (i) => FlSpot(i.toDouble(), 3000),
              ),
              isCurved: false,
              color: Colors.white.withValues(alpha: 0.12),
              barWidth: 1,
              dotData: const FlDotData(show: false),
              dashArray: [6, 4],
            ),
          ],
          titlesData: FlTitlesData(
            show: true,
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                interval: 7,
                getTitlesWidget: (value, meta) {
                  final idx = value.toInt();
                  if (idx < 0 || idx >= monthly.length) {
                    return const SizedBox.shrink();
                  }
                  final d = monthly[idx].date;
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      '${d.day}/${d.month}',
                      style: GoogleFonts.inter(
                        color: Colors.white38,
                        fontSize: 9,
                      ),
                    ),
                  );
                },
              ),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 36,
                interval: yMax / 4,
                getTitlesWidget: (value, meta) {
                  if (value == 0) return const SizedBox.shrink();
                  return Text(
                    '${(value / 1000).toStringAsFixed(1)}L',
                    style: GoogleFonts.inter(
                      color: Colors.white24,
                      fontSize: 9,
                    ),
                  );
                },
              ),
            ),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          gridData: _gridData(yMax),
          borderData: FlBorderData(show: false),
          lineTouchData: LineTouchData(
            enabled: true,
            touchTooltipData: LineTouchTooltipData(
              tooltipRoundedRadius: 10,
              tooltipPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              getTooltipItems: (spots) {
                return spots.map((spot) {
                  if (spot.barIndex != 0) return null;
                  return LineTooltipItem(
                    '${spot.y.toInt()} ml',
                    GoogleFonts.inter(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  );
                }).toList();
              },
            ),
          ),
        ),
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeOutCubic,
      ),
    );
  }



  // ─────────────────────────────────────────────────
  // 2c) YILLIK — BarChart (12 ay)
  // ─────────────────────────────────────────────────

  Widget _buildYearlyChart({Key? key}) {
    final stats = _data.yearlyStats;
    if (stats.isEmpty) return _buildEmptyState(key: key);

    final maxVal = stats.map((s) => s.consumed).reduce((a, b) => a > b ? a : b);
    // maxVal=0 olduğunda fl_chart gri kutu çizer — minimum 3000 garanti
    final yMax = maxVal > 0
        ? ((maxVal / 1000).ceil() * 1000).toDouble()
        : 3000.0;

    return Container(
      key: key,
      height: 260,
      padding: const EdgeInsets.fromLTRB(8, 20, 16, 8),
      decoration: _chartBoxDecoration(),
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: yMax,
          minY: 0,
          barTouchData: _barTouchData(stats),
          titlesData: _barTitlesData(stats, yMax),
          gridData: _gridData(yMax),
          borderData: FlBorderData(show: false),
          barGroups: List.generate(stats.length, (i) {
            final stat = stats[i];
            return _buildBarGroup(
              i, stat.consumed.toDouble(), stat.targetReached, yMax,
              width: 14,
            );
          }),
        ),
        swapAnimationDuration: const Duration(milliseconds: 600),
        swapAnimationCurve: Curves.easeOutCubic,
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // 3) OYUNLAŞTIRILMIŞ İSTATİSTİK KARTLARI (2x2)
  // ═══════════════════════════════════════════════════

  Widget _buildStatGrid() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildGamifiedCard(
                icon: Icons.local_fire_department_outlined,
                title: 'Ateş Serisi',
                value: '${_data.streakDays} Gün',
                accent: Colors.white.withValues(alpha: 0.12),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildGamifiedCard(
                icon: Icons.trending_up_rounded,
                title: 'Ortalama',
                value: '${_data.averageMl} ml/gün',
                accent: _neonCyan.withValues(alpha: 0.15),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildGamifiedCard(
                icon: Icons.water_drop_outlined,
                title: 'Toplam Tüketim',
                value: '${_data.totalLitres} Litre',
                accent: Colors.white.withValues(alpha: 0.10),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildGamifiedCard(
                icon: Icons.emoji_events_outlined,
                title: 'Rekor Gün',
                value: '${(_data.recordMl / 1000).toStringAsFixed(1)} Litre',
                accent: Colors.white.withValues(alpha: 0.10),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildGamifiedCard({
    required IconData icon,
    required String title,
    required String value,
    required Color accent,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[900],
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: accent,
          width: 0.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Minimalist İkon (emoji yerine) ──
          Icon(icon, size: 22, color: Colors.white.withValues(alpha: 0.45)),
          const SizedBox(height: 10),
          // ── Başlık ──
          Text(
            title,
            style: GoogleFonts.inter(
              fontSize: 11,
              color: Colors.white54,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          // ── Değer ──
          Text(
            value,
            style: GoogleFonts.outfit(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // YARDIMCI BİLEŞENLER
  // ═══════════════════════════════════════════════════

  BoxDecoration _chartBoxDecoration() {
    return BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        color: _neonCyan.withValues(alpha: 0.06),
        width: 1,
      ),
    );
  }

  Widget _buildEmptyState({Key? key}) {
    return Container(
      key: key,
      height: 200,
      decoration: _chartBoxDecoration(),
      child: Center(
        child: Text(
          'Henüz veri yok',
          style: GoogleFonts.inter(color: Colors.white38, fontSize: 14),
        ),
      ),
    );
  }

  BarTouchData _barTouchData(List<DailyWaterStat> stats) {
    return BarTouchData(
      enabled: true,
      touchTooltipData: BarTouchTooltipData(
        tooltipRoundedRadius: 10,
        tooltipPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        getTooltipItem: (group, groupIndex, rod, rodIndex) {
          final stat = stats[group.x.toInt()];
          return BarTooltipItem(
            '${stat.consumed} ml',
            GoogleFonts.inter(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          );
        },
      ),
    );
  }

  FlTitlesData _barTitlesData(List<DailyWaterStat> stats, double yMax) {
    return FlTitlesData(
      show: true,
      bottomTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          reservedSize: 32,
          getTitlesWidget: (value, meta) {
            final idx = value.toInt();
            if (idx < 0 || idx >= stats.length) {
              return const SizedBox.shrink();
            }
            return Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                stats[idx].dayLabel,
                style: GoogleFonts.inter(
                  color: Colors.white54,
                  fontSize: stats.length > 7 ? 9 : 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
            );
          },
        ),
      ),
      leftTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          reservedSize: 38,
          interval: yMax / 4,
          getTitlesWidget: (value, meta) {
            if (value == 0) return const SizedBox.shrink();
            return Text(
              '${(value / 1000).toStringAsFixed(1)}L',
              style: GoogleFonts.inter(color: Colors.white24, fontSize: 9),
            );
          },
        ),
      ),
      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
    );
  }

  FlGridData _gridData(double yMax) {
    return FlGridData(
      show: true,
      drawVerticalLine: false,
      horizontalInterval: yMax / 4,
      getDrawingHorizontalLine: (value) => FlLine(
        color: Colors.white.withValues(alpha: 0.04),
        strokeWidth: 1,
      ),
    );
  }

  BarChartGroupData _buildBarGroup(
    int x,
    double toY,
    bool isReached,
    double yMax, {
    double width = 22,
  }) {
    return BarChartGroupData(
      x: x,
      barRods: [
        BarChartRodData(
          toY: toY,
          width: width,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
          gradient: isReached
              ? const LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [_neonCyanDark, _neonCyan],
                )
              : LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [Colors.grey[700]!, Colors.grey[500]!],
                ),
          backDrawRodData: BackgroundBarChartRodData(
            show: true,
            toY: yMax,
            color: Colors.white.withValues(alpha: 0.03),
          ),
        ),
      ],
    );
  }
}
