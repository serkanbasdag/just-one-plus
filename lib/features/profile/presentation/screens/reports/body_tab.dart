// ─────────────────────────────────────────────────────
// Just One+ — Body Tab (Raporlarım — Vücut Sekmesi)
// Kilo trendi, BMI göstergesi, interaktif ölçüm geçmişi.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../providers/reports_provider.dart';
import '../../../data/reports/reports_models.dart';
import '../../../data/measurement_service.dart';
import 'widgets/calorie_line_chart.dart';
import 'widgets/bmi_gauge_widget.dart';
import 'widgets/insight_card.dart';
import 'widgets/body_fat_gauge_widget.dart';
import '../../../../../core/utils/tdee_calculator.dart';
import '../../../../home/presentation/widgets/dashboard_stat_card.dart'
    show showStatInfoModal;
import '../../../../../core/providers/unit_preference_provider.dart';
import '../../../../../core/utils/unit_converter.dart';



/// Vücut sekmesi — "Vücudun nasıl değişiyor?"
class BodyTab extends ConsumerStatefulWidget {
  const BodyTab({super.key});

  @override
  ConsumerState<BodyTab> createState() => _BodyTabState();
}

class _BodyTabState extends ConsumerState<BodyTab> {
  int _selectedMeasurementIndex = 0;

  @override
  Widget build(BuildContext context) {
    final weightAsync = ref.watch(weightTrendProvider);
    final targetAsync = ref.watch(targetWeightProvider);
    final historyAsync = ref.watch(measurementHistoryProvider);
    final insightsAsync = ref.watch(insightsProvider);
    final weightUnit = ref.watch(weightUnitProvider);
    // TDEE için haftalık antrenman gün sayısı — valueOrNull ile
    // body tab'ı bloklamadan aktivite verisinden çekiyoruz
    final activityReport = ref.watch(activityReportProvider).valueOrNull;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 100),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),

          // ── Kilo Trendi ──
          weightAsync.when(
            loading: () => _shimmerCard(200),
            error: (_, __) => _buildErrorCard('Kilo verisi yüklenemedi'),
            data: (weights) {
              final target = targetAsync.valueOrNull;
              if (weights.isEmpty) return _buildNoDataCard('Kilo verisi yok', 'Ölçüm ekranından kilo kaydı ekle.');
              return TrendLineChart.weight(weights, target: target, weightUnit: weightUnit);
            },
          ),
          const SizedBox(height: 16),

          // ── BMI + BMR + Ölçümler (historyAsync üzerinden) ──
          historyAsync.when(
            loading: () => _shimmerCard(120),
            error: (_, __) => _buildErrorCard('Ölçüm geçmişi yüklenemedi'),
            data: (history) {
              if (history.isEmpty) return const SizedBox.shrink();

              // Güvenlik: index sınırını aşma
              final safeIndex = _selectedMeasurementIndex.clamp(0, history.length - 1);
              final selected = history[safeIndex];

              // ── NaN / Infinity guard — render crash önlenir ──
              final safeBmi = selected.bmi.isFinite ? selected.bmi : 0.0;
              final safeBmr = selected.bmr.toDouble().isFinite
                  ? selected.bmr.toDouble()
                  : 0.0;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── BMI + BMR yan yana (eşit yükseklik) ──
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // ── BMI Gauge ──
                          Expanded(
                            child: BmiGaugeWidget(
                              bmi: safeBmi,
                              onInfoTap: () => showStatInfoModal(
                                context,
                                title: 'BMI Nedir?',
                                icon: Icons.monitor_weight_outlined,
                                description:
                                    'BMI (Vücut Kitle İndeksi), kilonun boyunun karesine bölünmesiyle hesaplanır.\n\n'
                                    'Formül: BMI = Kilo (kg) ÷ Boy² (m)\n\n'
                                    '• 18.5 altı → Zayıf\n'
                                    '• 18.5 – 24.9 → Normal\n'
                                    '• 25.0 – 29.9 → Kilolu\n'
                                    '• 30.0 üstü → Obez\n\n'
                                    'BMI genel bir göstergedir; kas kütlesi yüksek kişilerde yanıltıcı olabilir.',
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          // ── BMR Kart ──
                          Expanded(child: _buildBmrCard(safeBmr)),
                        ],
                      ),
                    ),
                  ),

                  // ── TDEE Kartı ──
                  _buildTdeeCard(
                    safeBmr.toInt(),
                    weeklyDays: activityReport?.avgSessionsPerWeek,
                  ),

                  // ── Body Fat % + WHR kartları ──
                  if (selected.estimatedBodyFat != null || selected.whr != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                      child: IntrinsicHeight(
                        child: Row(
                          children: [
                            if (selected.estimatedBodyFat != null &&
                                selected.estimatedBodyFat!.isFinite)
                              Expanded(
                                child: BodyFatGaugeWidget(
                                  bodyFatPercent: selected.estimatedBodyFat!,
                                  gender: selected.gender,
                                ),
                              ),
                            if (selected.estimatedBodyFat != null &&
                                selected.estimatedBodyFat!.isFinite &&
                                selected.whr != null &&
                                selected.whr!.isFinite)
                              const SizedBox(width: 12),
                            if (selected.whr != null && selected.whr!.isFinite)
                              Expanded(child: _buildWhrCard(selected.whr!, selected.whrRiskCategory ?? '')),
                          ],
                        ),
                      ),
                    ),

                  const SizedBox(height: 16),

                  // ── İnteraktif Ölçüm Geçmişi ──
                  _buildMeasurementSummary(selected, history, safeIndex, weightUnit),
                ],
              );
            },
          ),
          const SizedBox(height: 20),

          // ── Vücut İçgörüleri ──
          insightsAsync.when(
            loading: () => const SizedBox.shrink(),
            error: (_, __) => _buildErrorCard('İçgörüler yüklenemedi'),
            data: (insights) => InsightCard(
              insights: insights
                  .where((i) => i.category == InsightCategory.body)
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // BMR KART
  // ═══════════════════════════════════════════════════

  Widget _buildBmrCard(double bmr) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF141414),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.06),
          width: 0.5,
        ),
      ),
      child: Stack(
        children: [
          // ── Info İkonu (sağ üst köşe) ──
          Positioned(
            top: 0,
            right: 0,
            child: GestureDetector(
              onTap: () => showStatInfoModal(
                context,
                title: 'BMR Nedir?',
                icon: Icons.local_fire_department_rounded,
                description:
                    'BMR (Bazal Metabolizma Hızı), vücudunun hiçbir şey yapmadan — sadece yaşamak için — harcadığı günlük kalori miktarıdır.\n\n'
                    'Nefes alma, kalp atışı, hücre yenilenmesi gibi temel fonksiyonlar bu kaloriye dahildir.\n\n'
                    'Hesaplama: Mifflin-St Jeor formülü kullanılır.\n'
                    '• Erkek: 10×kg + 6.25×cm − 5×yaş + 5\n'
                    '• Kadın: 10×kg + 6.25×cm − 5×yaş − 161\n\n'
                    'BMR değeriniz günlük kalori ihtiyacınızın (TDEE) temelini oluşturur.',
              ),
              child: Icon(
                Icons.info_outline_rounded,
                size: 16,
                color: Colors.white.withValues(alpha: 0.2),
              ),
            ),
          ),
          SizedBox(
            width: double.infinity,
            child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'BMR',
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Colors.white.withValues(alpha: 0.4),
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 16),
          Icon(
            Icons.local_fire_department_rounded,
            size: 28,
            color: const Color(0xFFFF9500).withValues(alpha: 0.5),
          ),
          const SizedBox(height: 10),
          Text(
            bmr.toStringAsFixed(0),
            style: GoogleFonts.outfit(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'kcal/gün',
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w400,
              color: Colors.white.withValues(alpha: 0.3),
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
  // İNTERAKTİF ÖLÇÜM GEÇMİŞİ
  // ═══════════════════════════════════════════════════

  Widget _buildMeasurementSummary(
    MeasurementRecord selected,
    List<MeasurementRecord> history,
    int currentIndex,
    String weightUnit,
  ) {
    final String lenLabel = UnitConverter.lengthLabel(weightUnit);

    // ── Üst Vücut ──
    final upperBody = <_MeasField>[];
    if (selected.neckCm != null) {
      upperBody.add(_MeasField('Boyun', UnitConverter.cmToDisplay(selected.neckCm!, weightUnit), lenLabel));
    }
    if (selected.chestCm != null) {
      upperBody.add(_MeasField('Göğüs', UnitConverter.cmToDisplay(selected.chestCm!, weightUnit), lenLabel));
    }
    if (selected.shoulderCm != null) {
      upperBody.add(_MeasField('Omuz', UnitConverter.cmToDisplay(selected.shoulderCm!, weightUnit), lenLabel));
    }
    if (selected.rightArmCm != null) {
      upperBody.add(_MeasField('Sağ Kol', UnitConverter.cmToDisplay(selected.rightArmCm!, weightUnit), lenLabel));
    }
    if (selected.leftArmCm != null) {
      upperBody.add(_MeasField('Sol Kol', UnitConverter.cmToDisplay(selected.leftArmCm!, weightUnit), lenLabel));
    }
    if (selected.rightWristCm != null) {
      upperBody.add(_MeasField('Sağ Bilek', UnitConverter.cmToDisplay(selected.rightWristCm!, weightUnit), lenLabel));
    }
    if (selected.leftWristCm != null) {
      upperBody.add(_MeasField('Sol Bilek', UnitConverter.cmToDisplay(selected.leftWristCm!, weightUnit), lenLabel));
    }

    // ── Gövde ──
    final torso = <_MeasField>[];
    if (selected.waistCm != null) {
      torso.add(_MeasField('Bel', UnitConverter.cmToDisplay(selected.waistCm!, weightUnit), lenLabel));
    }
    if (selected.hipCm != null) {
      torso.add(_MeasField('Kalça', UnitConverter.cmToDisplay(selected.hipCm!, weightUnit), lenLabel));
    }

    // ── Alt Vücut ──
    final lowerBody = <_MeasField>[];
    if (selected.rightThighCm != null) {
      lowerBody.add(_MeasField('Sağ Bacak', UnitConverter.cmToDisplay(selected.rightThighCm!, weightUnit), lenLabel));
    }
    if (selected.leftThighCm != null) {
      lowerBody.add(_MeasField('Sol Bacak', UnitConverter.cmToDisplay(selected.leftThighCm!, weightUnit), lenLabel));
    }
    if (selected.rightCalfCm != null) {
      lowerBody.add(_MeasField('Sağ Kalf', UnitConverter.cmToDisplay(selected.rightCalfCm!, weightUnit), lenLabel));
    }
    if (selected.leftCalfCm != null) {
      lowerBody.add(_MeasField('Sol Kalf', UnitConverter.cmToDisplay(selected.leftCalfCm!, weightUnit), lenLabel));
    }

    if (upperBody.isEmpty && torso.isEmpty && lowerBody.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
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
          // ── Başlık + Tarih Seçici ──
          Row(
            children: [
              Text(
                'ÖLÇÜM GEÇMİŞİ',
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Colors.white.withValues(alpha: 0.4),
                  letterSpacing: 1.0,
                ),
              ),
              const Spacer(),
              // ── Tarih Dropdown ──
              GestureDetector(
                onTap: () => _showDatePicker(history, weightUnit),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.08),
                      width: 0.5,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.calendar_today_rounded,
                        size: 12,
                        color: Colors.white.withValues(alpha: 0.5),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        selected.shortDate,
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.white.withValues(alpha: 0.7),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 16,
                        color: Colors.white.withValues(alpha: 0.4),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          if (upperBody.isNotEmpty) ...[
            const SizedBox(height: 16),
            _buildGroupLabel('ÜST VÜCUT'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: upperBody.map((f) => _buildMeasChip(f)).toList(),
            ),
          ],
          if (torso.isNotEmpty) ...[
            const SizedBox(height: 14),
            _buildGroupLabel('GÖVDE'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: torso.map((f) => _buildMeasChip(f)).toList(),
            ),
          ],
          if (lowerBody.isNotEmpty) ...[
            const SizedBox(height: 14),
            _buildGroupLabel('ALT VÜCUT'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: lowerBody.map((f) => _buildMeasChip(f)).toList(),
            ),
          ],
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // TARİH SEÇİCİ BOTTOM SHEET
  // ═══════════════════════════════════════════════════

  void _showDatePicker(List<MeasurementRecord> history, String weightUnit) {
    HapticFeedback.selectionClick();
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1A1A1A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ── Handle ──
              Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(top: 12, bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.grey[700],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              // ── Başlık ──
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Text(
                      'Ölçüm Tarihi Seçin',
                      style: GoogleFonts.outfit(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${history.length} kayıt',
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
              // ── Tarih Listesi ──
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.4,
                ),
                child: ListView.builder(
                  shrinkWrap: true,
                  physics: const BouncingScrollPhysics(),
                  itemCount: history.length,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemBuilder: (_, i) {
                    final record = history[i];
                    final isSelected = i == _selectedMeasurementIndex;

                    return InkWell(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _selectedMeasurementIndex = i);
                        Navigator.of(ctx).pop();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 14),
                        color: isSelected
                            ? Colors.white.withValues(alpha: 0.05)
                            : Colors.transparent,
                        child: Row(
                          children: [
                            Icon(
                              isSelected
                                  ? Icons.radio_button_checked_rounded
                                  : Icons.radio_button_off_rounded,
                              size: 18,
                              color: isSelected
                                  ? const Color(0xFF4CAF50)
                                  : Colors.grey[600],
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Text(
                                record.formattedDate,
                                style: GoogleFonts.inter(
                                  fontSize: 14,
                                  fontWeight: isSelected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: isSelected
                                      ? Colors.white
                                      : Colors.grey[400],
                                ),
                              ),
                            ),
                            Text(
                              '${UnitConverter.formatWeightCompact(record.weight, weightUnit)} ${UnitConverter.weightLabel(weightUnit)}',
                              style: GoogleFonts.outfit(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Colors.white.withValues(alpha: 0.6),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  // ═══════════════════════════════════════════════════
  // YARDIMCI WIDGET'LAR
  // ═══════════════════════════════════════════════════

  Widget _buildGroupLabel(String text) {
    return Text(
      text,
      style: GoogleFonts.inter(
        fontSize: 9,
        fontWeight: FontWeight.w700,
        color: Colors.white.withValues(alpha: 0.25),
        letterSpacing: 1.2,
      ),
    );
  }

  Widget _buildMeasChip(_MeasField field) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.06),
          width: 0.5,
        ),
      ),
      child: Column(
        children: [
          Text(
            field.label,
            style: GoogleFonts.inter(
              fontSize: 10,
              fontWeight: FontWeight.w500,
              color: Colors.white.withValues(alpha: 0.35),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${field.value.isFinite ? field.value.toStringAsFixed(1) : '—'} ${field.unit}',
            style: GoogleFonts.outfit(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Colors.white.withValues(alpha: 0.8),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoDataCard(String title, String subtitle) {
    return Container(
      height: 160,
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
              Icons.straighten_rounded,
              size: 32,
              color: Colors.white.withValues(alpha: 0.1),
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: GoogleFonts.outfit(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.white.withValues(alpha: 0.3),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: GoogleFonts.inter(
                fontSize: 11,
                color: Colors.white.withValues(alpha: 0.2),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _shimmerCard(double height) {
    return Container(
      height: height,
      margin: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(18),
      ),
    );
  }

  Widget _buildErrorCard(String message) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFE53935).withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFFE53935).withValues(alpha: 0.15),
          width: 0.5,
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.error_outline_rounded,
            size: 18,
            color: const Color(0xFFE53935).withValues(alpha: 0.6),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: GoogleFonts.inter(
                fontSize: 12,
                color: Colors.white.withValues(alpha: 0.5),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWhrCard(double whr, String riskCategory) {
    // NaN / Infinity koruması
    final safeWhr = whr.isFinite ? whr : 0.0;
    final riskColor = riskCategory == 'Düşük Risk'
        ? const Color(0xFF66BB6A)
        : riskCategory == 'Orta Risk'
            ? const Color(0xFFFF9500)
            : const Color(0xFFE53935);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF141414),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.06),
          width: 0.5,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(Icons.straighten_rounded, size: 14,
                  color: riskColor.withValues(alpha: 0.7)),
              const SizedBox(width: 6),
              Text('BEL/KALÇA', style: GoogleFonts.inter(
                fontSize: 9, fontWeight: FontWeight.w600,
                color: Colors.white.withValues(alpha: 0.35),
                letterSpacing: 0.8,
              )),
            ],
          ),
          const SizedBox(height: 16),
          Text(safeWhr.toStringAsFixed(2), style: GoogleFonts.outfit(
            fontSize: 28, fontWeight: FontWeight.w700, color: riskColor,
          )),
          const SizedBox(height: 4),
          Text('WHR', style: GoogleFonts.inter(
            fontSize: 10, color: Colors.white.withValues(alpha: 0.3),
          )),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: riskColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(riskCategory, style: GoogleFonts.inter(
              fontSize: 10, fontWeight: FontWeight.w600, color: riskColor,
            )),
          ),
        ],
      ),
    );
  }

  Widget _buildTdeeCard(int bmr, {int? weeklyDays}) {
    final days = weeklyDays ?? 3; // Fallback: orta aktif
    final tdee = TdeeCalculator.calculate(bmr, days);
    final label = TdeeCalculator.activityLabel(days);

    return Container(
      margin: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF141414),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.06), width: 0.5,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(
              color: const Color(0xFFFF9500).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.local_fire_department_rounded,
                size: 20, color: const Color(0xFFFF9500).withValues(alpha: 0.7)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Günlük Kalori İhtiyacı (TDEE)', style: GoogleFonts.inter(
                  fontSize: 11, fontWeight: FontWeight.w500,
                  color: Colors.white.withValues(alpha: 0.5),
                )),
                const SizedBox(height: 2),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text('$tdee', style: GoogleFonts.outfit(
                      fontSize: 22, fontWeight: FontWeight.w700,
                      color: Colors.white,
                    )),
                    const SizedBox(width: 4),
                    Text('kcal/gün', style: GoogleFonts.inter(
                      fontSize: 11, color: Colors.white.withValues(alpha: 0.3),
                    )),
                  ],
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFFF9500).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(label, style: GoogleFonts.inter(
              fontSize: 9, fontWeight: FontWeight.w600,
              color: const Color(0xFFFF9500).withValues(alpha: 0.8),
            )),
          ),
        ],
      ),
    );
  }
}


class _MeasField {
  final String label;
  final double value;
  final String unit;

  const _MeasField(this.label, this.value, this.unit);
}
