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
import 'package:table_calendar/table_calendar.dart';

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
          color: _neonCyan.withOpacity(0.08),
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
                            color: _neonCyan.withOpacity(0.08),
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
    final yMax = ((maxVal / 1000).ceil() * 1000).toDouble();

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
        // ── Line Chart (Trend) ──
        _buildMonthlyLineChart(monthly),
        const SizedBox(height: 20),
        // ── Takvim ──
        _buildCalendar(monthly),
      ],
    );
  }

  Widget _buildMonthlyLineChart(List<MonthlyDayData> monthly) {
    final maxVal = monthly.map((d) => d.consumed).reduce((a, b) => a > b ? a : b);
    final yMax = ((maxVal / 1000).ceil() * 1000).toDouble();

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
                    _neonCyan.withOpacity(0.20),
                    _neonCyan.withOpacity(0.02),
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
              color: Colors.white.withOpacity(0.12),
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

  Widget _buildCalendar(List<MonthlyDayData> monthly) {
    // Hedef başarılı günleri Map'e çevir
    final successDays = <DateTime, bool>{};
    for (final day in monthly) {
      final normalized = DateTime.utc(day.date.year, day.date.month, day.date.day);
      successDays[normalized] = day.targetReached;
    }

    final now = DateTime.now();
    final focusedDay = DateTime(now.year, now.month, now.day);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: _chartBoxDecoration(),
      child: TableCalendar(
        firstDay: DateTime.utc(2025, 1, 1),
        lastDay: DateTime.utc(2027, 12, 31),
        focusedDay: focusedDay,
        headerStyle: HeaderStyle(
          formatButtonVisible: false,
          titleCentered: true,
          titleTextStyle: GoogleFonts.outfit(
            color: Colors.white,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
          leftChevronIcon: const Icon(
            Icons.chevron_left_rounded,
            color: Colors.white54,
            size: 22,
          ),
          rightChevronIcon: const Icon(
            Icons.chevron_right_rounded,
            color: Colors.white54,
            size: 22,
          ),
          headerPadding: const EdgeInsets.only(bottom: 8),
        ),
        daysOfWeekStyle: DaysOfWeekStyle(
          weekdayStyle: GoogleFonts.inter(
            color: Colors.white30,
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
          weekendStyle: GoogleFonts.inter(
            color: Colors.white.withOpacity(0.20),
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
        calendarStyle: CalendarStyle(
          outsideDaysVisible: false,
          defaultTextStyle: GoogleFonts.inter(
            color: Colors.white60,
            fontSize: 13,
          ),
          weekendTextStyle: GoogleFonts.inter(
            color: Colors.white.withOpacity(0.40),
            fontSize: 13,
          ),
          todayDecoration: BoxDecoration(
            color: _neonCyan.withOpacity(0.15),
            shape: BoxShape.circle,
          ),
          todayTextStyle: GoogleFonts.inter(
            color: _neonCyan,
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
          cellMargin: const EdgeInsets.all(4),
        ),
        calendarBuilders: CalendarBuilders(
          markerBuilder: (context, day, events) {
            final normalized = DateTime.utc(day.year, day.month, day.day);
            final reached = successDays[normalized];
            if (reached == null) return null;
            return Positioned(
              bottom: 4,
              child: Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: reached ? _neonCyan : Colors.grey[600],
                  shape: BoxShape.circle,
                ),
              ),
            );
          },
        ),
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
    final yMax = ((maxVal / 1000).ceil() * 1000).toDouble();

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
                emoji: '🔥',
                title: 'Ateş Serisi',
                value: '${_data.streakDays} Gün',
                accent: const Color(0xFFFF6B35),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildGamifiedCard(
                emoji: '📈',
                title: 'Ortalama',
                value: '${_data.averageMl} ml/gün',
                accent: _neonCyan,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildGamifiedCard(
                emoji: '💧',
                title: 'Toplam Tüketim',
                value: '${_data.totalLitres} Litre',
                accent: const Color(0xFF40C4FF),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildGamifiedCard(
                emoji: '🏆',
                title: 'Rekor Gün',
                value: '${(_data.recordMl / 1000).toStringAsFixed(1)} Litre',
                accent: const Color(0xFFFFD700),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildGamifiedCard({
    required String emoji,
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
          color: accent.withOpacity(0.12),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: accent.withOpacity(0.04),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Emoji ──
          Text(emoji, style: const TextStyle(fontSize: 22)),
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
        color: _neonCyan.withOpacity(0.06),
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
        color: Colors.white.withOpacity(0.04),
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
            color: Colors.white.withOpacity(0.03),
          ),
        ),
      ],
    );
  }
}
