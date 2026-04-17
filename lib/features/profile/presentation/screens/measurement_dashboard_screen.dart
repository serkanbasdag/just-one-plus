// ─────────────────────────────────────────────────────
// Just One+ — Ölçüm Dashboard Ekranı
// Premium dark mode, fl_chart grafikler, analiz kartları,
// tarih seçici, sticky buton ile form ekranına geçiş.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import 'package:fl_chart/fl_chart.dart';

import '../../../../app/theme/app_colors.dart';
import '../../data/measurement_service.dart';

class MeasurementDashboardScreen extends ConsumerStatefulWidget {
  const MeasurementDashboardScreen({super.key});

  @override
  ConsumerState<MeasurementDashboardScreen> createState() =>
      _MeasurementDashboardScreenState();
}

class _MeasurementDashboardScreenState
    extends ConsumerState<MeasurementDashboardScreen> {
  List<MeasurementRecord> _history = [];
  bool _isLoading = true;
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final data = await ref
        .read(measurementServiceProvider)
        .getMeasurementHistory();
    if (!mounted) return;
    setState(() {
      _history = data;
      _isLoading = false;
    });
  }

  MeasurementRecord? get _selected =>
      _history.isNotEmpty ? _history[_selectedIndex] : null;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: Colors.white, size: 20),
        ),
        title: Text(
          'Ölçümlerim',
          style: GoogleFonts.outfit(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: GestureDetector(
            onTap: () => context.push('/measurements/add'),
            child: Container(
              width: double.infinity,
              height: 56,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.add_rounded,
                      color: Colors.black, size: 22),
                  const SizedBox(width: 8),
                  Text(
                    'Yeni Ölçüm Ekle',
                    style: GoogleFonts.outfit(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Colors.black,
                      letterSpacing: 0.3,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                color: Color(0xFF4CAF50),
                strokeWidth: 2.5,
              ),
            )
          : _history.isEmpty
              ? _buildEmptyState()
              : SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ── Tarih Seçici ──
                      _buildDateSelector(),
                      const SizedBox(height: 24),

                      // ── Bölüm Başlığı ──
                      _buildSectionTitle('VÜCUT ANALİZİ'),
                      const SizedBox(height: 14),

                      // ── Analiz Kartları ──
                      _AnalysisCard(
                        title: 'Ağırlık',
                        value: '${_selected!.weight}',
                        unit: 'Kg',
                        trendPercent: _calculateTrend((r) => r.weight),
                        chartColor: const Color(0xFFE53935),
                        history: _history,
                        valueExtractor: (r) => r.weight,
                        valueUnit: 'Kg',
                      ),
                      const SizedBox(height: 10),
                      _AnalysisCard(
                        title: 'BMI',
                        value: '${_selected!.bmi}',
                        unit: '',
                        trendPercent: _calculateTrend((r) => r.bmi),
                        chartColor: const Color(0xFF42A5F5),
                        history: _history,
                        valueExtractor: (r) => r.bmi,
                        valueUnit: '',
                      ),
                      const SizedBox(height: 10),
                      _AnalysisCard(
                        title: 'BMR',
                        value: '${_selected!.bmr}',
                        unit: 'kcal',
                        trendPercent: _calculateTrend(
                            (r) => r.bmr.toDouble()),
                        chartColor: const Color(0xFF66BB6A),
                        history: _history,
                        valueExtractor: (r) => r.bmr.toDouble(),
                        valueUnit: 'kcal',
                      ),
                      const SizedBox(height: 24),

                      // ── Ölçümü Sil Butonu ──
                      Center(
                        child: GestureDetector(
                          onTap: () => _showDeleteDialog(),
                          child: Padding(
                            padding:
                                const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.delete_outline,
                                    size: 18, color: Colors.red[400]),
                                const SizedBox(width: 6),
                                Text(
                                  'Ölçümü Sil',
                                  style: GoogleFonts.inter(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.red[400],
                                    decoration:
                                        TextDecoration.underline,
                                    decorationColor: Colors.red[400],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }

  // ═══════════════════════════════════════════════════
  // EMPTY STATE
  // ═══════════════════════════════════════════════════

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.straighten_rounded,
              size: 64, color: Colors.grey[700]),
          const SizedBox(height: 16),
          Text(
            'Henüz ölçüm kaydı yok',
            style: GoogleFonts.outfit(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.grey[500],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'İlk ölçümünüzü ekleyerek vücut analizinizi başlatın.',
            style: GoogleFonts.inter(
              fontSize: 13,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // TARİH SEÇİCİ
  // ═══════════════════════════════════════════════════

  Widget _buildDateSelector() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.grey[900],
        borderRadius: BorderRadius.circular(14),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          value: _selectedIndex,
          isExpanded: true,
          dropdownColor: Colors.grey[900],
          icon: Icon(Icons.keyboard_arrow_down_rounded,
              color: Colors.grey[500]),
          style: GoogleFonts.inter(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
          items: List.generate(_history.length, (i) {
            return DropdownMenuItem<int>(
              value: i,
              child: Row(
                children: [
                  Icon(Icons.calendar_today_rounded,
                      size: 16, color: Colors.grey[500]),
                  const SizedBox(width: 10),
                  Text(_history[i].formattedDate),
                ],
              ),
            );
          }),
          onChanged: (val) {
            if (val != null) setState(() => _selectedIndex = val);
          },
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // SECTION TITLE
  // ═══════════════════════════════════════════════════

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: GoogleFonts.outfit(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: Colors.grey[600],
        letterSpacing: 1.5,
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // TREND HESAPLAMA
  // ═══════════════════════════════════════════════════

  double _calculateTrend(double Function(MeasurementRecord) extractor) {
    if (_history.length < 2 || _selectedIndex >= _history.length - 1) {
      return 0.0;
    }
    final current = extractor(_history[_selectedIndex]);
    final previous = extractor(_history[_selectedIndex + 1]);
    if (previous == 0) return 0.0;
    return ((current - previous) / previous) * 100;
  }

  // ═══════════════════════════════════════════════════
  // SİLME ONAY DİALOG
  // ═══════════════════════════════════════════════════

  void _showDeleteDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.grey[900],
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: Text(
          'Ölçümü Sil',
          style: GoogleFonts.outfit(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        content: Text(
          'Seçili ölçüm kaydını kalıcı olarak silmek '
          'istediğinize emin misiniz?',
          style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w400,
            color: Colors.grey[400],
            height: 1.5,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              'İptal',
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.grey[500],
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              _deleteMeasurement();
            },
            child: Text(
              'Sil',
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: Colors.red[400],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteMeasurement() async {
    setState(() => _isLoading = true);

    final success = await ref
        .read(measurementServiceProvider)
        .deleteMeasurement('mock-id-$_selectedIndex');

    if (!mounted) return;

    if (success) {
      // State'i güncelle: ölçümü listeden çıkar
      setState(() {
        _history.removeAt(_selectedIndex);
        if (_selectedIndex >= _history.length && _history.isNotEmpty) {
          _selectedIndex = _history.length - 1;
        }
        _isLoading = false;
      });

      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle_rounded,
                  color: Color(0xFF4CAF50), size: 18),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Ölçüm başarıyla silindi',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          backgroundColor: Colors.grey[850],
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          duration: const Duration(seconds: 2),
          elevation: 0,
        ),
      );
    } else {
      setState(() => _isLoading = false);
    }
  }
}

// ═══════════════════════════════════════════════════
// ANALİZ KARTI — Genişletilebilir + Grafik
// ═══════════════════════════════════════════════════

class _AnalysisCard extends StatefulWidget {
  final String title;
  final String value;
  final String unit;
  final double trendPercent;
  final Color chartColor;
  final List<MeasurementRecord> history;
  final double Function(MeasurementRecord) valueExtractor;
  final String valueUnit;

  const _AnalysisCard({
    required this.title,
    required this.value,
    required this.unit,
    required this.trendPercent,
    required this.chartColor,
    required this.history,
    required this.valueExtractor,
    required this.valueUnit,
  });

  @override
  State<_AnalysisCard> createState() => _AnalysisCardState();
}

class _AnalysisCardState extends State<_AnalysisCard> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    final isPositive = widget.trendPercent >= 0;
    final trendColor = isPositive ? Colors.red[400]! : Colors.green[400]!;
    final trendText =
        '${isPositive ? "+" : ""}${widget.trendPercent.toStringAsFixed(1)}%';
    final trendIcon = isPositive
        ? Icons.trending_up_rounded
        : Icons.trending_down_rounded;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      decoration: BoxDecoration(
        color: Colors.grey[900],
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          // ── Kart Başlık Satırı ──
          InkWell(
            onTap: () => setState(() => _isExpanded = !_isExpanded),
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: 18, vertical: 16),
              child: Row(
                children: [
                  // SOL: Başlık + Değer
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.title,
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey[500],
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          crossAxisAlignment:
                              CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              widget.value,
                              style: const TextStyle(
                                fontFamily: 'Hanzel Wide',
                                fontStyle: FontStyle.italic,
                                fontWeight: FontWeight.bold,
                                fontSize: 28,
                                color: Colors.white,
                                height: 1.0,
                              ),
                            ),
                            if (widget.unit.isNotEmpty) ...[
                              const SizedBox(width: 6),
                              Text(
                                widget.unit,
                                style: GoogleFonts.inter(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.grey[500],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                  // SAĞ: Trend + Genişletme Oku
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: trendColor.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(trendIcon,
                                size: 14, color: trendColor),
                            const SizedBox(width: 4),
                            Text(
                              trendText,
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: trendColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      AnimatedRotation(
                        turns: _isExpanded ? 0.5 : 0.0,
                        duration: const Duration(milliseconds: 250),
                        child: Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: Colors.grey[600],
                          size: 24,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // ── Genişletilmiş Alan ──
          AnimatedCrossFade(
            firstChild: const SizedBox.shrink(),
            secondChild: _buildExpandedContent(),
            crossFadeState: _isExpanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 300),
          ),
        ],
      ),
    );
  }

  Widget _buildExpandedContent() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Divider(color: Colors.grey[800], height: 1),
          const SizedBox(height: 16),

          // ── Çizgi Grafik ──
          SizedBox(
            height: 160,
            child: _buildLineChart(),
          ),
          const SizedBox(height: 20),

          // ── Ölçüm Tarihleri Başlığı ──
          Text(
            'ÖLÇÜM TARİHLERİ',
            style: GoogleFonts.outfit(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: Colors.grey[600],
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 10),

          // ── Tarih Satırları ──
          ...widget.history.map((record) => _buildHistoryRow(record)),
        ],
      ),
    );
  }

  Widget _buildLineChart() {
    final reversedHistory = widget.history.reversed.toList();
    final spots = List.generate(reversedHistory.length, (i) {
      return FlSpot(
          i.toDouble(), widget.valueExtractor(reversedHistory[i]));
    });

    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: _calculateInterval(),
          getDrawingHorizontalLine: (value) => FlLine(
            color: Colors.grey[800]!,
            strokeWidth: 0.5,
          ),
        ),
        titlesData: FlTitlesData(
          show: true,
          topTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              getTitlesWidget: (value, meta) => Text(
                value.toStringAsFixed(0),
                style: GoogleFonts.inter(
                  fontSize: 10,
                  color: Colors.grey[600],
                ),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                final idx = value.toInt();
                if (idx < 0 || idx >= reversedHistory.length) {
                  return const SizedBox.shrink();
                }
                final d = reversedHistory[idx].date;
                return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    '${d.day.toString().padLeft(2, '0')}/'
                    '${d.month.toString().padLeft(2, '0')}',
                    style: GoogleFonts.inter(
                      fontSize: 9,
                      color: Colors.grey[600],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            curveSmoothness: 0.3,
            color: widget.chartColor,
            barWidth: 2.5,
            isStrokeCapRound: true,
            dotData: FlDotData(
              show: true,
              getDotPainter: (spot, _, __, ___) =>
                  FlDotCirclePainter(
                radius: 4,
                color: widget.chartColor,
                strokeWidth: 2,
                strokeColor: Colors.grey[900]!,
              ),
            ),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  widget.chartColor.withOpacity(0.25),
                  widget.chartColor.withOpacity(0.0),
                ],
              ),
            ),
          ),
        ],
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => Colors.grey[850]!,
            tooltipRoundedRadius: 10,
            getTooltipItems: (spots) => spots.map((spot) {
              return LineTooltipItem(
                '${spot.y.toStringAsFixed(1)} ${widget.valueUnit}',
                GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  double _calculateInterval() {
    final values =
        widget.history.map(widget.valueExtractor).toList();
    if (values.isEmpty) return 1;
    final range = values.reduce((a, b) => a > b ? a : b) -
        values.reduce((a, b) => a < b ? a : b);
    if (range <= 0) return 1;
    return (range / 4).ceilToDouble();
  }

  Widget _buildHistoryRow(MeasurementRecord record) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(Icons.calendar_today_rounded,
              size: 14, color: Colors.grey[600]),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              record.formattedDate,
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: Colors.grey[400],
              ),
            ),
          ),
          Text(
            '${widget.valueExtractor(record).toStringAsFixed(1)}'
            '${widget.valueUnit.isNotEmpty ? " ${widget.valueUnit}" : ""}',
            style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Colors.white.withOpacity(0.9),
            ),
          ),
        ],
      ),
    );
  }
}
