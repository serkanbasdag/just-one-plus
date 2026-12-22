// ─────────────────────────────────────────────────────
// Just One+ — Ölçüm Dashboard Ekranı
// Premium dark mode, fl_chart grafikler, analiz kartları,
// detaylı ölçüm grupları, tarih seçici, silme desteği.
//
// Faz 2A: Tam reactive yapı (measurementHistoryProvider).
// Faz 2B: TrendLineChart DRY birleştirmesi.
// BUG-1: X ekseni tarih fix.
// BUG-2: Grid overflow fix.
// BUG-5: Tek veri noktası fix.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../data/measurement_service.dart';
import '../../data/reports/reports_repository.dart';
import '../providers/reports_provider.dart';
import 'reports/widgets/calorie_line_chart.dart';
import '../widgets/sparkline_widget.dart';
import '../../../../core/providers/unit_preference_provider.dart';
import '../../../../core/utils/unit_converter.dart';
import '../../../league/data/repositories/league_repository.dart';

class MeasurementDashboardScreen extends ConsumerStatefulWidget {
  const MeasurementDashboardScreen({super.key});

  @override
  ConsumerState<MeasurementDashboardScreen> createState() =>
      _MeasurementDashboardScreenState();
}

class _MeasurementDashboardScreenState
    extends ConsumerState<MeasurementDashboardScreen> {
  // Global Filtre: Güncel (hedef) ve Referans (temel) ölçüm ID'leri
  String? _currentId;
  String? _referenceId;

  @override
  Widget build(BuildContext context) {
    // ── Reactive veri akışı ──
    final historyAsync = ref.watch(measurementHistoryProvider);
    final targetWeightAsync = ref.watch(targetWeightProvider);
    final weightUnit = ref.watch(weightUnitProvider);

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
            onTap: () async {
              await context.push('/measurements/add');
              // Provider zaten invalidate edilmiş — reactive UI otomatik güncellenir
            },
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
      body: historyAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(
            color: Color(0xFF4CAF50),
            strokeWidth: 2.5,
          ),
        ),
        error: (error, _) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline_rounded,
                  size: 48, color: Colors.grey[700]),
              const SizedBox(height: 16),
              Text(
                'Veriler yüklenirken bir hata oluştu',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  color: Colors.grey[500],
                ),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => ref.invalidate(measurementHistoryProvider),
                child: Text(
                  'Tekrar Dene',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF4CAF50),
                  ),
                ),
              ),
            ],
          ),
        ),
        data: (history) {
          if (history.isEmpty) return _buildEmptyState();
          
          // ── ID → Index çözümleme (ID-bazlı state) ──
          int currentIndex = 0;
          if (_currentId != null) {
            final idx = history.indexWhere((r) => r.id == _currentId);
            currentIndex = idx >= 0 ? idx : 0;
          }
          // ID'yi senkronize et (silinmiş veya ilk yüklemede)
          final effectiveCurrentId = history[currentIndex].id;
          if (_currentId != effectiveCurrentId) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) setState(() => _currentId = effectiveCurrentId);
            });
          }
          
          int? referenceIndex;
          if (history.length >= 2) {
            if (_referenceId != null) {
              final idx = history.indexWhere((r) => r.id == _referenceId);
              // Referans, güncel'den eski olmalı (index > currentIndex)
              referenceIndex = (idx >= 0 && idx > currentIndex) ? idx : currentIndex + 1;
            } else {
              referenceIndex = currentIndex + 1;
            }
            // Bounds kontrolü
            if (referenceIndex >= history.length) {
              referenceIndex = history.length - 1;
            }
            if (referenceIndex <= currentIndex && history.length > currentIndex + 1) {
              referenceIndex = currentIndex + 1;
            } else if (referenceIndex <= currentIndex) {
              referenceIndex = null; // Tek eleman kaldı
            }
          }
          
          final effectiveReferenceId = referenceIndex != null ? history[referenceIndex].id : null;
          if (_referenceId != effectiveReferenceId) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) setState(() => _referenceId = effectiveReferenceId);
            });
          }
          
          // Filtrelenmiş liste
          final filteredHistory = referenceIndex != null
              ? history.sublist(currentIndex, referenceIndex + 1)
              : [history[currentIndex]];
          
          final current = history[currentIndex];
          final reference = referenceIndex != null ? history[referenceIndex] : null;
          final targetWeight = targetWeightAsync.valueOrNull;
          
          return _buildContent(
            history, filteredHistory, current, reference, targetWeight, weightUnit,
          );
        },
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // ANA İÇERİK
  // ═══════════════════════════════════════════════════

  Widget _buildContent(
    List<MeasurementRecord> history,
    List<MeasurementRecord> filteredHistory,
    MeasurementRecord current,
    MeasurementRecord? reference,
    double? targetWeight,
    String weightUnit,
  ) {
    final wLabel = UnitConverter.weightLabel(weightUnit);
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Tarih Seçici ──
          _buildDualDateSelector(history),
          const SizedBox(height: 24),

          // ── Bölüm: Vücut Analizi ──
          _buildSectionTitle('VÜCUT ANALİZİ'),
          const SizedBox(height: 14),

          // ── Analiz Kartları ──
          _AnalysisCard(
            title: 'Ağırlık',
            value: UnitConverter.kgToDisplay(current.weight, weightUnit).toStringAsFixed(1),
            unit: wLabel,
            trendPercent: _calculateFilteredTrend(current, reference, (r) => r.weight),
            chartColor: const Color(0xFFE53935),
            filteredHistory: filteredHistory,
            fullHistory: history,
            valueExtractor: (r) => UnitConverter.kgToDisplay(r.weight, weightUnit),
            valueUnit: wLabel,
            invertTrend: false,
            targetValue: targetWeight != null ? UnitConverter.kgToDisplay(targetWeight, weightUnit) : null,
            onSetTarget: targetWeight == null ? () => _showSetTargetDialog() : null,
          ),
          const SizedBox(height: 10),
          _AnalysisCard(
            title: 'BMI',
            value: '${current.bmi}',
            unit: '',
            trendPercent: _calculateFilteredTrend(current, reference, (r) => r.bmi),
            chartColor: const Color(0xFF42A5F5),
            filteredHistory: filteredHistory,
            fullHistory: history,
            valueExtractor: (r) => r.bmi,
            valueUnit: '',
            invertTrend: false,
          ),
          const SizedBox(height: 10),
          _AnalysisCard(
            title: 'BMR',
            value: '${current.bmr}',
            unit: 'kcal',
            trendPercent: _calculateFilteredTrend(current, reference, (r) => r.bmr.toDouble()),
            chartColor: const Color(0xFF66BB6A),
            filteredHistory: filteredHistory,
            fullHistory: history,
            valueExtractor: (r) => r.bmr.toDouble(),
            valueUnit: 'kcal',
            invertTrend: true,
          ),


          // ── Koşullu Bilimsel Metrikler (FEAT-2) ──

          // WHR kartı (bel + kalça verisi varsa)
          if (current.whr != null) ...[
            const SizedBox(height: 10),
            _AnalysisCard(
              title: 'WHR (Bel/Kalça)',
              value: current.whr!.toStringAsFixed(2),
              unit: '',
              trendPercent: _calculateFilteredDetailTrend(current, reference, (r) => r.whr) ?? 0.0,
              chartColor: const Color(0xFFFF9500),
              filteredHistory: filteredHistory,
              fullHistory: history,
              valueExtractor: (r) => r.whr ?? 0,
              valueUnit: '',
              invertTrend: false,
            ),
          ],

          // Body Fat % kartı (boyun + bel verisi varsa)
          if (current.estimatedBodyFat != null) ...[
            const SizedBox(height: 10),
            _AnalysisCard(
              title: 'Yağ Oranı',
              value: '${current.estimatedBodyFat}',
              unit: '%',
              trendPercent: _calculateFilteredDetailTrend(current, reference, (r) => r.estimatedBodyFat?.toDouble()) ?? 0.0,
              chartColor: const Color(0xFFFF6B6B),
              filteredHistory: filteredHistory,
              fullHistory: history,
              valueExtractor: (r) => r.estimatedBodyFat?.toDouble() ?? 0,
              valueUnit: '%',
              invertTrend: false,
            ),
          ],

          // LBM kartı (body fat varsa türetilebilir)
          if (current.leanBodyMass != null) ...[
            const SizedBox(height: 10),
            _AnalysisCard(
              title: 'Yağsız Kütle (LBM)',
              value: UnitConverter.kgToDisplay(current.leanBodyMass!, weightUnit).toStringAsFixed(1),
              unit: wLabel,
              trendPercent: _calculateFilteredDetailTrend(current, reference, (r) => r.leanBodyMass) ?? 0.0,
              chartColor: const Color(0xFF7C4DFF),
              filteredHistory: filteredHistory,
              fullHistory: history,
              valueExtractor: (r) => UnitConverter.kgToDisplay(r.leanBodyMass ?? r.weight, weightUnit),
              valueUnit: wLabel,
              invertTrend: true,
            ),
          ],

          const SizedBox(height: 24),

          // ── Bölüm: Detaylı Ölçümler ──
          ..._buildDetailedMeasurements(history, current, reference, weightUnit),

          // ── Ölçümü Sil Butonu ──
          const SizedBox(height: 24),
          Center(
            child: GestureDetector(
              onTap: () => _showDeleteDialog(current),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.delete_outline,
                        size: 18, color: Colors.red[400]),
                    const SizedBox(width: 6),
                    Text(
                      'Bu Ölçümü Sil',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: Colors.red[400],
                        decoration: TextDecoration.underline,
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
    );
  }

  // ═══════════════════════════════════════════════════
  // DETAYLI ÖLÇÜMLER
  // ═══════════════════════════════════════════════════

  List<Widget> _buildDetailedMeasurements(
    List<MeasurementRecord> history,
    MeasurementRecord current,
    MeasurementRecord? reference,
    String weightUnit,
  ) {
    final lengthUnit = UnitConverter.lengthLabel(weightUnit);
    final isImperial = weightUnit == 'lbs';
    double convert(double cm) => isImperial ? UnitConverter.cmToInch(cm) : cm;

    final upperBody = <_DetailField>[];
    final torso = <_DetailField>[];
    final lowerBody = <_DetailField>[];

    // ── Üst Vücut ──
    if (current.neckCm != null) {
      upperBody.add(_DetailField(
        label: 'Boyun',
        value: convert(current.neckCm!),
        icon: Icons.circle,
        color: const Color(0xFF42A5F5),
        extractor: (r) => r.neckCm != null ? convert(r.neckCm!) : null,
        unitOverride: lengthUnit,
      ));
    }
    if (current.chestCm != null) {
      upperBody.add(_DetailField(
        label: 'Göğüs',
        value: convert(current.chestCm!),
        icon: Icons.circle,
        color: const Color(0xFF66BB6A),
        extractor: (r) => r.chestCm != null ? convert(r.chestCm!) : null,
        unitOverride: lengthUnit,
      ));
    }
    if (current.shoulderCm != null) {
      upperBody.add(_DetailField(
        label: 'Omuz',
        value: convert(current.shoulderCm!),
        icon: Icons.circle,
        color: const Color(0xFFFF9500),
        extractor: (r) => r.shoulderCm != null ? convert(r.shoulderCm!) : null,
        unitOverride: lengthUnit,
      ));
    }
    // Bilateral: Kol
    if (current.rightArmCm != null || current.leftArmCm != null) {
      upperBody.add(_DetailField(
        label: 'Kol',
        value: convert(current.rightArmCm ?? current.leftArmCm!),
        icon: Icons.circle,
        color: const Color(0xFFE53935),
        extractor: (r) => r.rightArmCm != null ? convert(r.rightArmCm!) : null,
        rightValue: current.rightArmCm != null ? convert(current.rightArmCm!) : null,
        leftValue: current.leftArmCm != null ? convert(current.leftArmCm!) : null,
        isBilateral: true,
        unitOverride: lengthUnit,
      ));
    }
    // Bilateral: Bilek
    if (current.rightWristCm != null || current.leftWristCm != null) {
      upperBody.add(_DetailField(
        label: 'Bilek',
        value: convert(current.rightWristCm ?? current.leftWristCm!),
        icon: Icons.circle,
        color: const Color(0xFF9E9E9E),
        extractor: (r) => r.rightWristCm != null ? convert(r.rightWristCm!) : null,
        rightValue: current.rightWristCm != null ? convert(current.rightWristCm!) : null,
        leftValue: current.leftWristCm != null ? convert(current.leftWristCm!) : null,
        isBilateral: true,
        unitOverride: lengthUnit,
      ));
    }

    // ── Gövde ──
    if (current.waistCm != null) {
      torso.add(_DetailField(
        label: 'Bel',
        value: convert(current.waistCm!),
        icon: Icons.circle,
        color: const Color(0xFFE53935),
        extractor: (r) => r.waistCm != null ? convert(r.waistCm!) : null,
        unitOverride: lengthUnit,
      ));
    }
    if (current.hipCm != null) {
      torso.add(_DetailField(
        label: 'Kalça',
        value: convert(current.hipCm!),
        icon: Icons.circle,
        color: const Color(0xFFFFCA28),
        extractor: (r) => r.hipCm != null ? convert(r.hipCm!) : null,
        unitOverride: lengthUnit,
      ));
    }
    // WHR (Bel/Kalça Oranı)
    if (current.waistCm != null && current.hipCm != null && current.hipCm! > 0) {
      final whr = current.waistCm! / current.hipCm!;
      final isHealthy = current.gender == 'female' ? whr < 0.85 : whr < 0.90;
      torso.add(_DetailField(
        label: 'Bel/Kalça',
        value: double.parse(whr.toStringAsFixed(2)),
        icon: isHealthy ? Icons.check_circle : Icons.warning_rounded,
        color: isHealthy ? const Color(0xFF66BB6A) : const Color(0xFFFF9500),
        extractor: (r) {
          if (r.waistCm != null && r.hipCm != null && r.hipCm! > 0) {
            return r.waistCm! / r.hipCm!;
          }
          return null;
        },
        unitOverride: '',
        isComputed: true,
      ));
    }

    // ── Alt Vücut ──
    if (current.rightThighCm != null || current.leftThighCm != null) {
      lowerBody.add(_DetailField(
        label: 'Üst Bacak',
        value: convert(current.rightThighCm ?? current.leftThighCm!),
        icon: Icons.circle,
        color: const Color(0xFF7C4DFF),
        extractor: (r) => r.rightThighCm != null ? convert(r.rightThighCm!) : null,
        rightValue: current.rightThighCm != null ? convert(current.rightThighCm!) : null,
        leftValue: current.leftThighCm != null ? convert(current.leftThighCm!) : null,
        isBilateral: true,
        unitOverride: lengthUnit,
      ));
    }
    if (current.rightCalfCm != null || current.leftCalfCm != null) {
      lowerBody.add(_DetailField(
        label: 'Kalf',
        value: convert(current.rightCalfCm ?? current.leftCalfCm!),
        icon: Icons.circle,
        color: const Color(0xFF26C6DA),
        extractor: (r) => r.rightCalfCm != null ? convert(r.rightCalfCm!) : null,
        rightValue: current.rightCalfCm != null ? convert(current.rightCalfCm!) : null,
        leftValue: current.leftCalfCm != null ? convert(current.leftCalfCm!) : null,
        isBilateral: true,
        unitOverride: lengthUnit,
      ));
    }

    // Hiçbir detaylı ölçüm yoksa gösterme
    if (upperBody.isEmpty && torso.isEmpty && lowerBody.isEmpty) {
      return [];
    }

    final widgets = <Widget>[
      _buildSectionTitle('DETAYLI ÖLÇÜMLER'),
      const SizedBox(height: 14),
    ];

    if (upperBody.isNotEmpty) {
      widgets.add(_buildMeasurementGroup(
        title: 'ÜST VÜCUT',
        icon: Icons.fitness_center_rounded,
        fields: upperBody,
        history: history,
        current: current,
        reference: reference,
      ));
      widgets.add(const SizedBox(height: 10));
    }

    if (torso.isNotEmpty) {
      widgets.add(_buildMeasurementGroup(
        title: 'GÖVDE',
        icon: Icons.accessibility_new_rounded,
        fields: torso,
        history: history,
        current: current,
        reference: reference,
      ));
      widgets.add(const SizedBox(height: 10));
    }

    if (lowerBody.isNotEmpty) {
      widgets.add(_buildMeasurementGroup(
        title: 'ALT VÜCUT',
        icon: Icons.directions_run_rounded,
        fields: lowerBody,
        history: history,
        current: current,
        reference: reference,
      ));
    }

    return widgets;
  }

  Widget _buildMeasurementGroup({
    required String title,
    required IconData icon,
    required List<_DetailField> fields,
    required List<MeasurementRecord> history,
    required MeasurementRecord current,
    MeasurementRecord? reference,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey[900],
        borderRadius: BorderRadius.circular(16),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(
          dividerColor: Colors.transparent,
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
        ),
        child: ExpansionTile(
          shape: const Border(),
          collapsedShape: const Border(),
          tilePadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          initiallyExpanded: true,
          leading: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: Colors.grey[800],
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 16, color: Colors.white70),
          ),
          title: Row(
            children: [
              Text(
                title,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Colors.grey[500],
                  letterSpacing: 1.0,
                ),
              ),
              const Spacer(),
              Text(
                '${fields.length} ölçüm',
                style: GoogleFonts.inter(
                  fontSize: 10,
                  fontWeight: FontWeight.w400,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
          iconColor: Colors.grey[600],
          collapsedIconColor: Colors.grey[600],
          children: fields.map((f) => _buildDetailRow(f, history, current, reference)).toList(),
        ),
      ),
    );
  }

  Widget _buildDetailRow(_DetailField field, List<MeasurementRecord> history, MeasurementRecord current, MeasurementRecord? reference) {
    final unit = field.unitOverride ?? UnitConverter.lengthLabel(ref.watch(weightUnitProvider));
    final trend = _calculateFilteredDetailTrend(current, reference, field.extractor);

    // ── FEAT-1: Sparkline verisi oluştur ──
    // Null veri noktalarını atlamadan, zaman çizelgesini koruyarak enterpolasyon yap
    final rawValues = history.reversed
        .map((r) => field.extractor(r))
        .toList();
    final sparklineData = _interpolateNulls(rawValues);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.05),
          width: 0.5,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              // ── Renkli İkon ──
              Icon(field.icon, size: 8, color: field.color),
              const SizedBox(width: 10),

              // ── Label ──
              Text(
                field.label,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: Colors.white.withValues(alpha: 0.6),
                ),
              ),

              // ── FEAT-1: Mini Sparkline ──
              if (sparklineData.length >= 2) ...[
                const SizedBox(width: 8),
                MiniSparkline(
                  values: sparklineData,
                  color: field.color,
                ),
              ],

              const Spacer(),

              // ── Değer(ler) ──
              if (field.isBilateral) ...[
                _buildBilateralValue(field, unit),
              ] else ...[
                Text(
                  field.isComputed
                      ? field.value.toStringAsFixed(2)
                      : '${field.value.toStringAsFixed(1)} $unit',
                  style: GoogleFonts.outfit(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                ),
              ],

              // ── Trend Badge ──
              if (trend != null && trend != 0.0) ...[
                const SizedBox(width: 10),
                _buildTrendBadge(trend),
              ],
            ],
          ),

          // ── Bilateral Simetri Farkı ──
          if (field.isBilateral &&
              field.rightValue != null &&
              field.leftValue != null) ...[
            const SizedBox(height: 6),
            _buildSymmetryBar(field),
          ],
        ],
      ),
    );
  }

  /// Null değerleri enterpolasyon ile doldurur.
  /// Zaman çizelgesinin bozulmamasını sağlar.
  List<double> _interpolateNulls(List<double?> rawValues) {
    if (rawValues.isEmpty) return [];

    // Sadece null olmayan değer sayısını kontrol et
    final nonNullCount = rawValues.where((v) => v != null).length;
    if (nonNullCount < 2) {
      // Tek veya sıfır veri noktası — sparkline çizilemez
      return rawValues.whereType<double>().toList();
    }

    final result = List<double>.filled(rawValues.length, 0);
    // İlk olarak, bilinen değerleri yerleştir
    for (int i = 0; i < rawValues.length; i++) {
      if (rawValues[i] != null) {
        result[i] = rawValues[i]!;
      }
    }

    // Null boşlukları lineer enterpolasyon ile doldur
    for (int i = 0; i < rawValues.length; i++) {
      if (rawValues[i] != null) continue;

      // Sol ve sağdaki en yakın non-null değerleri bul
      int leftIdx = -1;
      int rightIdx = -1;
      for (int j = i - 1; j >= 0; j--) {
        if (rawValues[j] != null) { leftIdx = j; break; }
      }
      for (int j = i + 1; j < rawValues.length; j++) {
        if (rawValues[j] != null) { rightIdx = j; break; }
      }

      if (leftIdx >= 0 && rightIdx >= 0) {
        // Lineer enterpolasyon
        final t = (i - leftIdx) / (rightIdx - leftIdx);
        result[i] = rawValues[leftIdx]! + t * (rawValues[rightIdx]! - rawValues[leftIdx]!);
      } else if (leftIdx >= 0) {
        result[i] = rawValues[leftIdx]!;
      } else if (rightIdx >= 0) {
        result[i] = rawValues[rightIdx]!;
      }
    }

    return result;
  }

  Widget _buildBilateralValue(_DetailField field, String unit) {
    final right = field.rightValue;
    final left = field.leftValue;

    if (right != null && left != null) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('R ', style: GoogleFonts.inter(fontSize: 9, fontWeight: FontWeight.w600, color: Colors.grey[500])),
          Text(right.toStringAsFixed(1), style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white.withValues(alpha: 0.9))),
          Text(' / ', style: GoogleFonts.inter(fontSize: 12, color: Colors.grey[600])),
          Text('L ', style: GoogleFonts.inter(fontSize: 9, fontWeight: FontWeight.w600, color: Colors.grey[500])),
          Text(left.toStringAsFixed(1), style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white.withValues(alpha: 0.9))),
          Text(' $unit', style: GoogleFonts.inter(fontSize: 11, color: Colors.grey[500])),
        ],
      );
    }

    // Tek taraf dolu
    final value = right ?? left!;
    final side = right != null ? 'R' : 'L';
    return Text(
      '$side: ${value.toStringAsFixed(1)} $unit',
      style: GoogleFonts.outfit(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: Colors.white.withValues(alpha: 0.9),
      ),
    );
  }

  Widget _buildSymmetryBar(_DetailField field) {
    final diff = (field.rightValue! - field.leftValue!).abs();
    final avg = (field.rightValue! + field.leftValue!) / 2;
    final pct = avg > 0 ? (diff / avg * 100) : 0.0;
    final isBalanced = pct < 3.0;

    return Row(
      children: [
        Icon(
          isBalanced ? Icons.balance_rounded : Icons.swap_horiz_rounded,
          size: 12,
          color: isBalanced
              ? const Color(0xFF66BB6A).withValues(alpha: 0.7)
              : const Color(0xFFFF9500).withValues(alpha: 0.7),
        ),
        const SizedBox(width: 6),
        Text(
          isBalanced
              ? 'Simetrik (%${pct.toStringAsFixed(1)} fark)'
              : '%${pct.toStringAsFixed(1)} simetri farkı',
          style: GoogleFonts.inter(
            fontSize: 10,
            fontWeight: FontWeight.w500,
            color: isBalanced
                ? const Color(0xFF66BB6A).withValues(alpha: 0.7)
                : const Color(0xFFFF9500).withValues(alpha: 0.7),
          ),
        ),
      ],
    );
  }

  Widget _buildTrendBadge(double trend) {
    final isPositive = trend >= 0;
    final color = isPositive ? Colors.red[400]! : Colors.green[400]!;
    final icon = isPositive
        ? Icons.trending_up_rounded
        : Icons.trending_down_rounded;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 10, color: color),
          const SizedBox(width: 2),
          Text(
            '${isPositive ? "+" : ""}${trend.toStringAsFixed(1)}%',
            style: GoogleFonts.inter(
              fontSize: 9,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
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

  Widget _buildDualDateSelector(List<MeasurementRecord> history) {
    final bool canSelectRef = history.length > 1;

    int currentIndex = history.indexWhere((r) => r.id == _currentId);
    if (currentIndex < 0) currentIndex = 0;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.grey[900],
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          // Sol Dropdown: Güncel
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '📍 Güncel',
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey[500],
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 4),
                DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _currentId ?? history.first.id,
                    isExpanded: true,
                    isDense: true,
                    dropdownColor: Colors.grey[900],
                    icon: Icon(Icons.keyboard_arrow_down_rounded,
                        color: Colors.grey[500], size: 18),
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                    items: history.map((record) {
                      return DropdownMenuItem<String>(
                        value: record.id,
                        child: Text(record.formattedDate),
                      );
                    }).toList(),
                    onChanged: (newId) {
                      if (newId != null) {
                        HapticFeedback.selectionClick();
                        setState(() {
                          _currentId = newId;
                          final newIdx = history.indexWhere((r) => r.id == newId);
                          final refIdx = history.indexWhere((r) => r.id == _referenceId);
                          if (refIdx >= 0 && refIdx <= newIdx && history.length > newIdx + 1) {
                            _referenceId = history[newIdx + 1].id;
                          } else if (history.length <= newIdx + 1) {
                            _referenceId = null;
                          }
                        });
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          // Sağ Dropdown: Referans
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '📌 Referans',
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey[500],
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 4),
                DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _referenceId,
                    isExpanded: true,
                    isDense: true,
                    dropdownColor: Colors.grey[900],
                    icon: Icon(Icons.keyboard_arrow_down_rounded,
                        color: canSelectRef ? Colors.grey[500] : Colors.grey[700], size: 18),
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: canSelectRef ? Colors.white : Colors.grey[700],
                    ),
                    hint: Text(
                      canSelectRef ? 'Seçiniz' : '-',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey[700],
                      ),
                    ),
                    items: history
                        .asMap()
                        .entries
                        .where((e) => e.key > currentIndex)
                        .map((e) {
                      return DropdownMenuItem<String>(
                        value: e.value.id,
                        child: Text(e.value.formattedDate),
                      );
                    }).toList(),
                    onChanged: canSelectRef
                        ? (newId) {
                            if (newId != null) {
                              HapticFeedback.selectionClick();
                              setState(() => _referenceId = newId);
                            }
                          }
                        : null,
                  ),
                ),
              ],
            ),
          ),
        ],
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

  double _calculateFilteredTrend(
    MeasurementRecord current,
    MeasurementRecord? reference,
    double Function(MeasurementRecord) extractor,
  ) {
    if (reference == null) return 0.0;
    final currentVal = extractor(current);
    final referenceVal = extractor(reference);
    if (referenceVal == 0) return 0.0;
    return ((currentVal - referenceVal) / referenceVal) * 100;
  }

  double? _calculateFilteredDetailTrend(
    MeasurementRecord current,
    MeasurementRecord? reference,
    double? Function(MeasurementRecord) extractor,
  ) {
    if (reference == null) return null;
    final currentVal = extractor(current);
    final referenceVal = extractor(reference);
    if (currentVal == null || referenceVal == null || referenceVal == 0) return null;
    return ((currentVal - referenceVal) / referenceVal) * 100;
  }

  // ═══════════════════════════════════════════════════
  // SİLME ONAY DİALOG
  // ═══════════════════════════════════════════════════

  void _showDeleteDialog(MeasurementRecord record) {
    HapticFeedback.mediumImpact();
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
          '${record.formattedDate} tarihli ölçüm kaydını '
          'kalıcı olarak silmek istediğinize emin misiniz?',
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
              _deleteMeasurement(record.id);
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

  Future<void> _deleteMeasurement(String measurementId) async {
    final success = await ref
        .read(measurementServiceProvider)
        .deleteMeasurement(measurementId);

    if (!mounted) return;

    if (success) {
      // Provider'ları invalidate et → reactive UI otomatik güncellenir
      ref.invalidate(weightTrendProvider);
      ref.invalidate(targetWeightProvider);
      ref.invalidate(measurementHistoryProvider);
      ref.invalidate(insightsProvider);
      // Lig/gamification senkronizasyonu
      ref.invalidate(leagueStatusProvider);
      ref.invalidate(weeklyScoreProvider);

      setState(() {
        if (_currentId == measurementId) _currentId = null;
        if (_referenceId == measurementId) _referenceId = null;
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
    }
  }

  // ═══════════════════════════════════════════════════
  // HEDEF KİLO BELİRLEME DİALOG (FEAT-3)
  // ═══════════════════════════════════════════════════

  void _showSetTargetDialog() {
    final controller = TextEditingController();
    HapticFeedback.mediumImpact();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.grey[900],
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: Text(
          'Hedef Kilo Belirle',
          style: GoogleFonts.outfit(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Hedef kilonuz grafiğinizde referans çizgisi olarak gösterilecektir.',
              style: GoogleFonts.inter(
                fontSize: 13,
                color: Colors.grey[400],
                height: 1.5,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: GoogleFonts.outfit(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
              decoration: InputDecoration(
                hintText: '75.0',
                hintStyle: GoogleFonts.outfit(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Colors.grey[700],
                ),
                suffixText: 'kg',
                suffixStyle: GoogleFonts.inter(
                  fontSize: 14,
                  color: Colors.grey[500],
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey[700]!),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFF4CAF50)),
                ),
                contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 14),
              ),
            ),
          ],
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
            onPressed: () async {
              final text = controller.text.replaceAll(',', '.');
              final value = double.tryParse(text);
              if (value == null || value <= 0) return;

              Navigator.of(ctx).pop();

              await ref
                  .read(reportsRepositoryProvider)
                  .setTargetWeight(value);

              if (!mounted) return;
              ref.invalidate(targetWeightProvider);
            },
            child: Text(
              'Kaydet',
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF4CAF50),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════
// DETAY FIELD MODELİ
// ═══════════════════════════════════════════════════

class _DetailField {
  final String label;
  final double value;
  final IconData icon;
  final Color color;
  final double? Function(MeasurementRecord) extractor;
  final bool isBilateral;
  final double? rightValue;
  final double? leftValue;
  final String? unitOverride;
  final bool isComputed;

  const _DetailField({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.extractor,
    this.isBilateral = false,
    this.rightValue,
    this.leftValue,
    this.unitOverride,
    this.isComputed = false,
  });
}

// ═══════════════════════════════════════════════════
// ANALİZ KARTI — Genişletilebilir + TrendLineChart
// ═══════════════════════════════════════════════════

class _AnalysisCard extends StatefulWidget {
  final String title;
  final String value;
  final String unit;
  final double trendPercent;
  final Color chartColor;
  final List<MeasurementRecord> filteredHistory;
  final List<MeasurementRecord> fullHistory;
  final double Function(MeasurementRecord) valueExtractor;
  final String valueUnit;
  final bool invertTrend;
  final double? targetValue;
  final VoidCallback? onSetTarget;

  const _AnalysisCard({
    required this.title,
    required this.value,
    required this.unit,
    required this.trendPercent,
    required this.chartColor,
    required this.filteredHistory,
    required this.fullHistory,
    required this.valueExtractor,
    required this.valueUnit,
    this.invertTrend = false,
    this.targetValue,
    this.onSetTarget,
  });

  @override
  State<_AnalysisCard> createState() => _AnalysisCardState();
}

class _AnalysisCardState extends State<_AnalysisCard> {
  bool _isExpanded = false;

  void _showViewAllBottomSheet(BuildContext context) {
    HapticFeedback.selectionClick();
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1A1A1A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.3,
        maxChildSize: 0.85,
        expand: false,
        builder: (_, scrollController) => SafeArea(
          child: Column(
            children: [
              // Handle
              Container(
                width: 36, height: 4,
                margin: const EdgeInsets.only(top: 12, bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.grey[700],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              // Title
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Text(
                      '${widget.title} Geçmişi',
                      style: GoogleFonts.outfit(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${widget.filteredHistory.length} kayıt',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        color: Colors.grey[500],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Divider(color: Colors.grey[800], height: 1),
              // Scrollable list
              Expanded(
                child: ListView.builder(
                  controller: scrollController,
                  physics: const BouncingScrollPhysics(),
                  itemCount: widget.filteredHistory.length,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemBuilder: (_, i) {
                    final record = widget.filteredHistory[i];
                    final currentValue = widget.valueExtractor(record);
                    
                    // CRITICAL FIX 3: Use fullHistory for boundary trend calculation
                    // Find this record's position in the full history
                    final fullIdx = widget.fullHistory.indexWhere((r) => r.id == record.id);
                    double? changePct;
                    if (fullIdx >= 0 && fullIdx < widget.fullHistory.length - 1) {
                      final prevValue = widget.valueExtractor(widget.fullHistory[fullIdx + 1]);
                      if (prevValue > 0) {
                        changePct = ((currentValue - prevValue) / prevValue) * 100;
                      }
                    }
                    
                    return _buildDetailedHistoryRow(record, currentValue, changePct);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailedHistoryRow(
    MeasurementRecord record, double value, double? changePct,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Row(
        children: [
          Icon(Icons.calendar_today_rounded, size: 14, color: Colors.grey[600]),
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
            '${value.toStringAsFixed(1)}'
            '${widget.valueUnit.isNotEmpty ? " ${widget.valueUnit}" : ""}',
            style: GoogleFonts.outfit(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Colors.white.withValues(alpha: 0.9),
            ),
          ),
          if (changePct != null && changePct.abs() > 0.05) ...[  
            const SizedBox(width: 10),
            _buildMiniTrendBadge(changePct),
          ],
        ],
      ),
    );
  }

  Widget _buildMiniTrendBadge(double trend) {
    final isPositive = trend >= 0;
    final Color color;
    if (widget.invertTrend) {
      color = isPositive ? Colors.green[400]! : Colors.red[400]!;
    } else {
      color = isPositive ? Colors.red[400]! : Colors.green[400]!;
    }
    final icon = isPositive ? Icons.trending_up_rounded : Icons.trending_down_rounded;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 10, color: color),
          const SizedBox(width: 2),
          Text(
            '${isPositive ? "+" : ""}${trend.toStringAsFixed(1)}%',
            style: GoogleFonts.inter(
              fontSize: 9,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isPositive = widget.trendPercent >= 0;
    final Color trendColor;
    if (widget.invertTrend) {
      // BMR, LBM: increase = green (good), decrease = red (bad)
      trendColor = isPositive ? Colors.green[400]! : Colors.red[400]!;
    } else {
      // Weight, BMI, BF%, WHR: increase = red (bad), decrease = green (good)
      trendColor = isPositive ? Colors.red[400]! : Colors.green[400]!;
    }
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
                          color: trendColor.withValues(alpha: 0.12),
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

          // ── Çizgi Grafik (DRY — TrendLineChart kullanımı) ──
          SizedBox(
            height: 160,
            child: TrendLineChart.fromMeasurements(
              history: widget.filteredHistory,
              valueExtractor: widget.valueExtractor,
              lineColor: widget.chartColor,
              unit: widget.valueUnit,
              targetValue: widget.targetValue,
            ),
          ),

          // ── Hedef Kilo Yoksa "Hedef Belirle" Butonu (FEAT-3) ──
          if (widget.targetValue == null && widget.onSetTarget != null) ...[
            const SizedBox(height: 12),
            GestureDetector(
              onTap: widget.onSetTarget,
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  border:
                      Border.all(color: Colors.grey[700]!, width: 0.5),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.flag_rounded,
                        size: 14, color: Colors.grey[500]),
                    const SizedBox(width: 6),
                    Text(
                      'Hedef Kilo Belirle',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: Colors.grey[500],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],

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
          ...widget.filteredHistory.take(3).map((record) => _buildHistoryRow(record)),
          
          if (widget.filteredHistory.length > 3) ...[  
            const SizedBox(height: 8),
            Center(
              child: TextButton.icon(
                onPressed: () => _showViewAllBottomSheet(context),
                icon: Icon(Icons.expand_more_rounded, size: 18, color: Colors.grey[400]),
                label: Text(
                  'Tümünü Gör (${widget.filteredHistory.length})',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey[400],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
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
              color: Colors.white.withValues(alpha: 0.9),
            ),
          ),
        ],
      ),
    );
  }
}
