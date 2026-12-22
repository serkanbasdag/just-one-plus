// ─────────────────────────────────────────────────────
// Just One+ — Trend Line Chart
// fl_chart ile genel amaçlı trend area grafiği.
// Gradient fill + animasyonlu çizim.
// Kalori, volüm, kilo ve dashboard ölçüm kartları için kullanılır.
// ─────────────────────────────────────────────────────

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../data/reports/reports_models.dart';
import '../../../../data/measurement_service.dart';
import '../../../../../../core/utils/unit_converter.dart';

// ═══════════════════════════════════════════════════
// PUBLIC DATA POINT MODELİ
// ═══════════════════════════════════════════════════

/// Grafik veri noktası — tarih + değer çifti.
/// Dashboard ve raporlar genelinde ortak kullanılır.
class ChartDataPoint {
  final DateTime date;
  final double value;

  const ChartDataPoint({required this.date, required this.value});
}

// ═══════════════════════════════════════════════════
// TREND LINE CHART WİDGET
// ═══════════════════════════════════════════════════

/// Genel amaçlı trend çizgi grafiği.
/// Kalori, volüm, kilo trendi ve dashboard analiz kartları için kullanılır.
class TrendLineChart extends StatelessWidget {
  final List<ChartDataPoint> dataPoints;
  final String title;
  final Color lineColor;
  final String unit;
  final bool showDashed; // Hedef çizgisi için
  final double? targetValue;
  final bool compact; // Dashboard kartları için kompakt mod
  final bool showTitle; // Başlık gösterilsin mi
  final bool showContainer; // Dış container decoration

  const TrendLineChart({
    super.key,
    required this.dataPoints,
    required this.title,
    this.lineColor = const Color(0xFF00E5BF),
    this.unit = '',
    this.showDashed = false,
    this.targetValue,
    this.compact = false,
    this.showTitle = true,
    this.showContainer = true,
  });

  // ── FACTORY CONSTRUCTORS ──

  /// Kalori trendi grafiği factory.
  factory TrendLineChart.calories(List<DailyBreakdown> data) {
    return TrendLineChart(
      dataPoints: data
          .map((d) => ChartDataPoint(date: d.date, value: d.calories.toDouble()))
          .toList(),
      title: 'Kalori Trendi',
      lineColor: const Color(0xFF00E5BF),
      unit: 'kcal',
    );
  }

  /// Volüm trendi grafiği factory.
  factory TrendLineChart.volume(List<VolumePoint> data, {String weightUnit = 'kg'}) {
    return TrendLineChart(
      dataPoints: data
          .map((d) => ChartDataPoint(
              date: d.date,
              value: UnitConverter.kgToDisplay(d.volume, weightUnit)))
          .toList(),
      title: 'Volüm Trendi',
      lineColor: Colors.white,
      unit: UnitConverter.weightLabel(weightUnit),
    );
  }

  /// Kilo trendi grafiği factory.
  factory TrendLineChart.weight(List<WeightPoint> data, {double? target, String weightUnit = 'kg'}) {
    return TrendLineChart(
      dataPoints: data
          .map((d) => ChartDataPoint(
              date: d.date,
              value: UnitConverter.kgToDisplay(d.weight, weightUnit)))
          .toList(),
      title: 'Kilo Trendi',
      lineColor: const Color(0xFFFF9500),
      unit: UnitConverter.weightLabel(weightUnit),
      showDashed: target != null,
      targetValue: target != null ? UnitConverter.kgToDisplay(target, weightUnit) : null,
    );
  }

  /// Dashboard AnalysisCard için kompakt mod factory.
  /// MeasurementRecord listesinden grafik oluşturur.
  /// [history] tarih sırasına göre desc sıralıdır (en yeni → en eski).
  /// Grafik kronolojik sıra (eski → yeni) ile çizilir.
  factory TrendLineChart.fromMeasurements({
    required List<MeasurementRecord> history,
    required double Function(MeasurementRecord) valueExtractor,
    required Color lineColor,
    String unit = '',
    double? targetValue,
  }) {
    final reversed = history.reversed.toList(); // Kronolojik sıra (eski → yeni)
    return TrendLineChart(
      dataPoints: reversed
          .map((r) => ChartDataPoint(date: r.date, value: valueExtractor(r)))
          .toList(),
      title: '',
      lineColor: lineColor,
      unit: unit,
      showDashed: targetValue != null,
      targetValue: targetValue,
      compact: true,
      showTitle: false,
      showContainer: false,
    );
  }

  // ── BUILD ──

  @override
  Widget build(BuildContext context) {
    if (dataPoints.isEmpty) return _buildEmptyState();

    return _buildChart();
  }

  Widget _buildChart() {
    // ── NaN / Infinity filtresi — fl_chart bu değerlerde render crash verir ──
    final spots = <FlSpot>[];
    for (int i = 0; i < dataPoints.length; i++) {
      final y = dataPoints[i].value;
      if (!y.isFinite) continue; // NaN ve Infinity atla
      spots.add(FlSpot(i.toDouble(), y));
    }

    // Tüm noktalar filtrelendiyse boş state göster
    if (spots.isEmpty) return _buildEmptyState();

    // ── Y ekseni range hesabı (BUG-2 + BUG-5 fix + minY==maxY crash fix) ──
    final rawMaxY = spots.map((s) => s.y).reduce((a, b) => a > b ? a : b);
    final rawMinY = spots.map((s) => s.y).reduce((a, b) => a < b ? a : b);
    final range = rawMaxY - rawMinY;
    // Tek nokta veya sabit değerde padding'i en az 1 birim yap
    final yPadding = range > 0 ? range * 0.15 : (rawMaxY.abs() * 0.1).clamp(1.0, double.infinity);
    final adjustedMax = rawMaxY + yPadding;
    final adjustedMin = (rawMinY - yPadding).clamp(0.0, double.infinity);

    // Target value'yu Y range'e dahil et
    final safeTarget = (targetValue != null && targetValue!.isFinite) ? targetValue : null;
    var effectiveMax = safeTarget != null && safeTarget > adjustedMax
        ? safeTarget + yPadding
        : adjustedMax;
    var effectiveMin = safeTarget != null && safeTarget < adjustedMin
        ? (safeTarget - yPadding).clamp(0.0, double.infinity)
        : adjustedMin;

    // ── CRITICAL: minY == maxY ise fl_chart render crash verir ──
    if ((effectiveMax - effectiveMin).abs() < 0.01) {
      effectiveMax += 1.0;
      effectiveMin = (effectiveMin - 1.0).clamp(0.0, double.infinity);
    }

    final chartHeight = compact ? 160.0 : 180.0;
    final safeMaxX = spots.last.x.clamp(1.0, double.infinity);

    final chart = SizedBox(
      height: chartHeight,
      child: LineChart(
        LineChartData(
          // ── X ekseni sınırları (BUG-5 fix) ──
          minX: 0,
          maxX: safeMaxX,
          minY: effectiveMin,
          maxY: effectiveMax,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: ((effectiveMax - effectiveMin) / 4)
                .clamp(1, double.infinity),
            getDrawingHorizontalLine: (value) => FlLine(
              color: compact
                  ? Colors.grey[800]!.withValues(alpha: 0.5)
                  : Colors.white.withValues(alpha: 0.04),
              strokeWidth: 0.5,
            ),
          ),
          titlesData: FlTitlesData(
            topTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 40,
                getTitlesWidget: (value, meta) {
                  if (value == meta.min || value == meta.max) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: Text(
                      value.toInt().toString(),
                      style: GoogleFonts.inter(
                        fontSize: 9,
                        color: compact
                            ? Colors.grey[600]
                            : Colors.white.withValues(alpha: 0.25),
                      ),
                    ),
                  );
                },
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                interval: 1,
                getTitlesWidget: (value, meta) {
                  // ── BUG-1 fix: fractional value guard ──
                  if (value != value.roundToDouble()) {
                    return const SizedBox.shrink();
                  }
                  final idx = value.toInt();
                  if (idx < 0 || idx >= dataPoints.length) {
                    return const SizedBox.shrink();
                  }
                  // Akıllı aralık: çok fazla veri varsa sadece belirli aralıkları göster
                  final step = _labelStep();
                  if (step > 1 &&
                      idx % step != 0 &&
                      idx != dataPoints.length - 1) {
                    return const SizedBox.shrink();
                  }
                  // ── BUG-6 fix: DD.MM nokta formatı ──
                  final d = dataPoints[idx].date;
                  final label = '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}';
                  final isLast = idx == dataPoints.length - 1;
                  final isFirst = idx == 0;

                  // Son etiket sağa dayalı, ilk etiket sola dayalı — taşma önlenir
                  return SideTitleWidget(
                    axisSide: meta.axisSide,
                    child: Padding(
                      padding: EdgeInsets.only(
                        top: 8,
                        right: isFirst ? 4 : 0,
                        left: isLast ? 4 : 0,
                      ),
                      child: Text(
                        label,
                        textAlign: isLast
                            ? TextAlign.right
                            : isFirst
                                ? TextAlign.left
                                : TextAlign.center,
                        style: GoogleFonts.inter(
                          fontSize: 9,
                          color: compact
                              ? Colors.grey[600]
                              : Colors.white.withValues(alpha: 0.25),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          borderData: FlBorderData(show: false),
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipColor: (_) => const Color(0xFF2A2A2A),
              getTooltipItems: (spots) => spots.map((s) {
                // Hedef çizgisi tooltip'ini atla
                if (targetValue != null &&
                    s.barIndex == 1) {
                  return null;
                }
                return LineTooltipItem(
                  '${s.y.toStringAsFixed(unit == 'kcal' ? 0 : 1)} $unit',
                  GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: lineColor,
                  ),
                );
              }).toList(),
            ),
          ),
          lineBarsData: [
            // ── Ana çizgi ──
            LineChartBarData(
              spots: spots,
              isCurved: dataPoints.length > 1,
              curveSmoothness: 0.25,
              preventCurveOverShooting: true,
              color: lineColor,
              barWidth: compact ? 2.0 : 2.5,
              isStrokeCapRound: true,
              dotData: FlDotData(
                show: dataPoints.length <= 14,
                getDotPainter: (spot, percent, bar, index) {
                  return FlDotCirclePainter(
                    radius: compact ? 3 : 3,
                    color: lineColor,
                    strokeWidth: 1.5,
                    strokeColor: compact ? Colors.grey[900]! : Colors.black,
                  );
                },
              ),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    lineColor.withValues(alpha: compact ? 0.15 : 0.2),
                    lineColor.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
            // ── Hedef çizgisi (opsiyonel) ──
            if (safeTarget != null)
              LineChartBarData(
                spots: [
                  FlSpot(0, safeTarget),
                  FlSpot(safeMaxX, safeTarget),
                ],
                isCurved: false,
                color: compact
                    ? Colors.green[400]!.withValues(alpha: 0.5)
                    : Colors.white.withValues(alpha: 0.3),
                barWidth: 1,
                dashArray: [6, 4],
                dotData: const FlDotData(show: false),
              ),
          ],
        ),
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeInOutCubic,
      ),
    );

    // Compact mod: container olmadan sadece chart döner
    if (!showContainer) return chart;

    // Normal mod: container içinde chart + başlık
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.fromLTRB(0, 18, 14, 8),
      clipBehavior: Clip.hardEdge,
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
          if (showTitle && title.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 18, bottom: 14),
              child: Text(
                title,
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Colors.white.withValues(alpha: 0.4),
                  letterSpacing: 1.0,
                ),
              ),
            ),
          chart,
        ],
      ),
    );
  }

  /// X ekseni etiket adımını hesaplar.
  /// Çok fazla veri noktası olduğunda etiketlerin üst üste binmesini önler.
  int _labelStep() {
    final count = dataPoints.length;
    if (count <= 7) return 1;
    if (count <= 14) return 2;
    if (count <= 30) return 5;
    return (count / 6).ceil();
  }

  Widget _buildEmptyState() {
    final height = compact ? 120.0 : 180.0;

    if (!showContainer) {
      return SizedBox(
        height: height,
        child: Center(
          child: Text(
            'Henüz yeterli veri yok',
            style: GoogleFonts.inter(
              fontSize: 12,
              color: Colors.grey[600],
            ),
          ),
        ),
      );
    }

    return Container(
      height: height,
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
              Icons.show_chart_rounded,
              size: 32,
              color: Colors.white.withValues(alpha: 0.1),
            ),
            const SizedBox(height: 8),
            Text(
              'Henüz yeterli veri yok',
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
