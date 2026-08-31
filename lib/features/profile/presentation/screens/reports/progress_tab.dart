// ─────────────────────────────────────────────────────
// Just One+ — Progress Tab (Raporlarım — Gelişim Sekmesi)
// Kas radar, dinamik 1RM/PR takibi, relative strength,
// kupa dolabı, push/pull denge içgörüsü, volüm trendi.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:fl_chart/fl_chart.dart';

import '../../providers/reports_provider.dart';
import '../../../data/reports/reports_models.dart';
import '../../../../workout/domain/models/muscle_mapper.dart';
import '../../../../workout/presentation/screens/exercise_detail_screen.dart';
import '../../../../../core/extensions/string_extensions.dart';
import 'widgets/muscle_radar_chart.dart';
import 'widgets/calorie_line_chart.dart';
import 'widgets/insight_card.dart';
import '../../../../../core/providers/unit_preference_provider.dart';
import '../../../../../core/utils/unit_converter.dart';

/// Gelişim sekmesi — "Nerelerde güçleniyorsun?"
class ProgressTab extends ConsumerWidget {
  const ProgressTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final muscleAsync = ref.watch(muscleDistributionProvider);
    final volumeAsync = ref.watch(volumeTrendProvider);
    final insightsAsync = ref.watch(insightsProvider);
    final weightUnit = ref.watch(weightUnitProvider);

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 100),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),



          // ── Kas Grubu Radar Chart ──
          muscleAsync.when(
            loading: () => _shimmerCard(300, horizontal: true),
            error: (_, __) => _buildErrorCard('Kas dağılımı yüklenemedi'),
            data: (distribution) =>
                MuscleRadarChart(distribution: distribution),
          ),
          const SizedBox(height: 12),

          // ── Push/Pull Denge İçgörüsü ──
          muscleAsync.when(
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
            data: (distribution) => _PushPullInsight(distribution: distribution),
          ),
          const SizedBox(height: 12),

          // ── İhmal Edilen Kaslar ──
          muscleAsync.when(
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
            data: (distribution) =>
                _buildNeglectedMuscles(distribution),
          ),
          const SizedBox(height: 16),

          // ── 1RM / PR Takibi (Dinamik Seçici) ──
          const _DynamicOneRmSection(),
          const SizedBox(height: 16),

          // ── Kupa Dolabı (Trophy Cabinet) ──
          const _TrophyCabinet(),
          const SizedBox(height: 16),

          // ── Volüm Trendi ──
          volumeAsync.when(
            loading: () => _shimmerCard(200, horizontal: true),
            error: (_, __) => _buildErrorCard('Volüm trendi yüklenemedi'),
            data: (volumes) => TrendLineChart.volume(volumes, weightUnit: weightUnit),
          ),
          const SizedBox(height: 20),

          // ── Gelişim İçgörüleri ──
          insightsAsync.when(
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
            data: (insights) => InsightCard(
              insights: insights
                  .where((i) => i.category == InsightCategory.progress)
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }



  // ═══════════════════════════════════════════════════
  // İHMAL EDİLEN KASLAR
  // ═══════════════════════════════════════════════════

  Widget _buildNeglectedMuscles(MuscleDistribution distribution) {
    if (distribution.muscles.isEmpty) return const SizedBox.shrink();

    const essential = [
      'chest', 'back', 'shoulders', 'biceps', 'triceps',
      'quadriceps', 'hamstrings', 'glutes', 'abs',
    ];

    final worked =
        distribution.muscles.map((m) => m.muscle.toLowerCase()).toSet();
    final neglected =
        essential.where((m) => !worked.contains(m)).toList();

    if (neglected.isEmpty) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFF9500).withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFFF9500).withValues(alpha: 0.15),
          width: 0.5,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('⚠️', style: TextStyle(fontSize: 18)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'İhmal edilen kas grupları',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFFFF9500),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Bu kasları programına eklemeyi düşün.',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w400,
                    color: Colors.white.withValues(alpha: 0.35),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: neglected.map((m) {
                    final name = MuscleMapper.getTurkishName(m);
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        name,
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: Colors.white.withValues(alpha: 0.55),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorCard(String message) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF141414),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.06),
          width: 0.5,
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.error_outline_rounded,
            size: 20,
            color: Colors.white.withValues(alpha: 0.15),
          ),
          const SizedBox(width: 10),
          Text(
            message,
            style: GoogleFonts.inter(
              fontSize: 13,
              color: Colors.white.withValues(alpha: 0.3),
            ),
          ),
        ],
      ),
    );
  }

  Widget _shimmerCard(double height, {bool horizontal = false}) {
    return Container(
      height: height,
      margin: horizontal
          ? const EdgeInsets.symmetric(horizontal: 20)
          : EdgeInsets.zero,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(18),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════
// PUSH / PULL DENGE İÇGÖRÜSÜ
// ═══════════════════════════════════════════════════════

class _PushPullInsight extends StatelessWidget {
  final MuscleDistribution distribution;

  const _PushPullInsight({required this.distribution});

  // Push kasları: chest, shoulders, triceps
  // Pull kasları: back, lats, biceps, rear delts
  static const _pushMuscles = {
    'chest', 'pectorals', 'shoulders', 'delts',
    'anterior deltoid', 'triceps',
  };
  static const _pullMuscles = {
    'back', 'lats', 'latissimus dorsi', 'biceps',
    'rear deltoid', 'posterior deltoid', 'traps', 'trapezius',
    'rhomboids',
  };

  @override
  Widget build(BuildContext context) {
    if (distribution.muscles.isEmpty) return const SizedBox.shrink();

    int pushCount = 0;
    int pullCount = 0;

    for (final m in distribution.muscles) {
      final name = m.muscle.toLowerCase();
      if (_pushMuscles.contains(name)) pushCount += m.count;
      if (_pullMuscles.contains(name)) pullCount += m.count;
    }

    final total = pushCount + pullCount;
    if (total == 0) return const SizedBox.shrink();

    final pushRatio = pushCount / total;
    final pullRatio = pullCount / total;
    final isBalanced = (pushRatio - pullRatio).abs() < 0.15;
    final isPushHeavy = pushRatio > pullRatio;

    final String message;
    final String emoji;
    final Color toneColor;

    if (isBalanced) {
      message = 'İtiş ve çekiş kasların dengeli çalışıyor. Harika iş!';
      emoji = '✅';
      toneColor = const Color(0xFF66BB6A);
    } else if (isPushHeavy) {
      final diff = ((pushRatio - pullRatio) * 100).round();
      message =
          'İtiş kasların, çekiş kaslarına göre %$diff daha fazla çalışmış. Postür için sırt antrenmanlarına ağırlık ver.';
      emoji = '⚖️';
      toneColor = const Color(0xFFFF9500);
    } else {
      final diff = ((pullRatio - pushRatio) * 100).round();
      message =
          'Çekiş kasların, itiş kaslarına göre %$diff daha fazla çalışmış. Göğüs ve omuz antrenmanlarını artırmayı düşün.';
      emoji = '⚖️';
      toneColor = const Color(0xFFFF9500);
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: toneColor.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: toneColor.withValues(alpha: 0.15),
          width: 0.5,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 18)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'İtiş / Çekiş Dengesi',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: toneColor,
                  ),
                ),
                const SizedBox(height: 6),
                // ── Push/Pull bar ──
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: SizedBox(
                    height: 6,
                    child: Row(
                      children: [
                        Expanded(
                          flex: (pushRatio * 100).round().clamp(1, 99),
                          child: Container(color: const Color(0xFFE53935)),
                        ),
                        Expanded(
                          flex: (pullRatio * 100).round().clamp(1, 99),
                          child: Container(color: const Color(0xFF42A5F5)),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'İtiş ${(pushRatio * 100).round()}%',
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFFE53935).withValues(alpha: 0.8),
                      ),
                    ),
                    Text(
                      'Çekiş ${(pullRatio * 100).round()}%',
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF42A5F5).withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  message,
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w400,
                    color: Colors.white.withValues(alpha: 0.45),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════
// DİNAMİK 1RM / PR TAKİBİ (BottomSheet ile Egzersiz Seçimi)
// ═══════════════════════════════════════════════════════

class _DynamicOneRmSection extends ConsumerStatefulWidget {
  const _DynamicOneRmSection();

  @override
  ConsumerState<_DynamicOneRmSection> createState() =>
      _DynamicOneRmSectionState();
}

class _DynamicOneRmSectionState extends ConsumerState<_DynamicOneRmSection> {
  String? _selectedExercise; // null = henüz seçilmedi

  @override
  Widget build(BuildContext context) {
    final prAsync = ref.watch(personalRecordsProvider);
    final measurementAsync = ref.watch(latestMeasurementProvider);
    final weightUnit = ref.watch(weightUnitProvider);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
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
          // ── Başlık ──
          Row(
            children: [
              Text(
                '1RM TAKİBİ',
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Colors.white.withValues(alpha: 0.4),
                  letterSpacing: 1.0,
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFFF2D55).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  'EPLEY',
                  style: GoogleFonts.inter(
                    fontSize: 8,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFFFF2D55),
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // ── Dinamik Hareket Seçici ──
          prAsync.when(
            loading: () => SizedBox(
              height: 200,
              child: Center(
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white.withValues(alpha: 0.3),
                ),
              ),
            ),
            error: (_, __) => _buildEmptyState(
                'PR verisi yüklenemedi', 'Tekrar dene.'),
            data: (allPrs) {
              if (allPrs.isEmpty) {
                return _buildEmptyState(
                  'Henüz PR verisi yok',
                  'Antrenmanlarınızdaki set/tekrar verileri burada görünecek.',
                );
              }

              // Benzersiz egzersiz listesi (en çok kayda sahip üstte)
              final exerciseMap = <String, int>{};
              for (final pr in allPrs) {
                exerciseMap[pr.exerciseName] =
                    (exerciseMap[pr.exerciseName] ?? 0) + 1;
              }
              final sortedExercises = exerciseMap.entries.toList()
                ..sort((a, b) => b.value.compareTo(a.value));
              final exerciseNames =
                  sortedExercises.map((e) => e.key).toList();

              // İlk açılışta en popüler hareketi seç
              final selected =
                  _selectedExercise ?? exerciseNames.first;
              final selectedPrs = allPrs
                  .where((p) => p.exerciseName == selected)
                  .toList();

              // Seçili egzersizin ID'sini bul (RPC trend sorgusu için)
              final selectedId = allPrs
                  .firstWhere((p) => p.exerciseName == selected)
                  .exerciseId;

              // RPC-based trend verisi
              final trendAsync = ref.watch(exerciseTrendProvider(selectedId));

              // Kullanıcı kilosu (Relative Strength için)
              final userWeight =
                  measurementAsync.valueOrNull?.weight;

              return Column(
                children: [
                  // ── Egzersiz Seç Butonu ──
                  GestureDetector(
                    onTap: () => _showExercisePicker(
                        exerciseNames, selected, allPrs),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.04),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.08),
                          width: 0.5,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.fitness_center_rounded,
                              size: 16,
                              color: const Color(0xFFFF2D55)
                                  .withValues(alpha: 0.7)),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              selected.toTitleCase,
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Colors.white.withValues(alpha: 0.85),
                              ),
                            ),
                          ),
                          Text(
                            '${exerciseNames.length} egzersiz',
                            style: GoogleFonts.inter(
                              fontSize: 10,
                              color:
                                  Colors.white.withValues(alpha: 0.3),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(Icons.keyboard_arrow_down_rounded,
                              size: 20,
                              color: Colors.white
                                  .withValues(alpha: 0.3)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ── 1RM Grafiği (RPC trend) ──
                  trendAsync.when(
                    loading: () => SizedBox(
                      height: 180,
                      child: Center(
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white.withValues(alpha: 0.3),
                        ),
                      ),
                    ),
                    error: (_, __) {
                      // Fallback: client-side veri kullan
                      if (selectedPrs.length >= 2) {
                        return _buildOneRmChart(selectedPrs, weightUnit);
                      }
                      return _buildEmptyState(
                        'Trend verisi yüklenemedi',
                        'Lütfen bağlantını kontrol et.',
                      );
                    },
                    data: (trendPrs) {
                      if (trendPrs.length >= 2) {
                        return _buildOneRmChart(trendPrs, weightUnit);
                      }
                      return _buildEmptyState(
                        'Trend için en az 2 kayıt gerekli',
                        '$selected için ${trendPrs.length} kayıt mevcut.',
                      );
                    },
                  ),

                  const SizedBox(height: 14),

                  // ── PR Stats + Relative Strength ──
                  if (trendAsync.valueOrNull?.isNotEmpty == true)
                    _buildPrStats(trendAsync.value!, userWeight, weightUnit)
                  else if (selectedPrs.isNotEmpty)
                    _buildPrStats(selectedPrs, userWeight, weightUnit),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // EGZERSİZ SEÇİCİ BOTTOM SHEET
  // ═══════════════════════════════════════════════════

  void _showExercisePicker(
      List<String> exercises, String current, List<PersonalRecord> allPrs) {
    // Egzersiz adından ID'ye map oluştur (info butonu için)
    final exerciseIdMap = <String, String>{};
    for (final pr in allPrs) {
      if (!exerciseIdMap.containsKey(pr.exerciseName)) {
        exerciseIdMap[pr.exerciseName] = pr.exerciseId;
      }
    }

    HapticFeedback.selectionClick();
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1A1A1A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      isScrollControlled: true,
      builder: (ctx) {
        String searchQuery = '';
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final filtered = searchQuery.isEmpty
                ? exercises
                : exercises
                    .where((e) => e
                        .toLowerCase()
                        .contains(searchQuery.toLowerCase()))
                    .toList();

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
                          'Egzersiz Seç',
                          style: GoogleFonts.outfit(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '${exercises.length} egzersiz',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: Colors.grey[500],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  // ── Arama ──
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: TextField(
                      onChanged: (v) =>
                          setSheetState(() => searchQuery = v),
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        color: Colors.white,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Egzersiz ara...',
                        hintStyle: GoogleFonts.inter(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                        prefixIcon: Icon(Icons.search_rounded,
                            color: Colors.grey[600], size: 20),
                        filled: true,
                        fillColor: Colors.white.withValues(alpha: 0.04),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding:
                            const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Divider(color: Colors.grey[800], height: 1),
                  // ── Liste ──
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight:
                          MediaQuery.of(context).size.height * 0.45,
                    ),
                    child: ListView.builder(
                      shrinkWrap: true,
                      physics: const BouncingScrollPhysics(),
                      itemCount: filtered.length,
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      itemBuilder: (_, i) {
                        final name = filtered[i];
                        final isSelected = name == current;
                        final exId = exerciseIdMap[name];

                        return InkWell(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(
                                () => _selectedExercise = name);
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
                                      ? Icons
                                          .radio_button_checked_rounded
                                      : Icons
                                          .radio_button_off_rounded,
                                  size: 18,
                                  color: isSelected
                                      ? const Color(0xFFFF2D55)
                                      : Colors.grey[600],
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Text(
                                    name.toTitleCase,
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
                                // ── Info (Detay) Butonu ──
                                if (exId != null && exId.length > 10)
                                  GestureDetector(
                                    onTap: () {
                                      Navigator.of(ctx).pop();
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              ExerciseDetailScreen(
                                            exerciseId: exId,
                                          ),
                                        ),
                                      );
                                    },
                                    child: Container(
                                      width: 32,
                                      height: 32,
                                      decoration: BoxDecoration(
                                        color: Colors.white
                                            .withValues(alpha: 0.06),
                                        borderRadius:
                                            BorderRadius.circular(8),
                                      ),
                                      child: Icon(
                                        Icons.info_outline_rounded,
                                        size: 16,
                                        color: Colors.white
                                            .withValues(alpha: 0.35),
                                      ),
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
      },
    );
  }

  // ═══════════════════════════════════════════════════
  // 1RM TREND GRAFİĞİ
  // ═══════════════════════════════════════════════════

  Widget _buildOneRmChart(List<PersonalRecord> prs, String weightUnit) {
    const color = Color(0xFFFF2D55);
    final spots = List.generate(prs.length, (i) {
      return FlSpot(i.toDouble(), prs[i].estimated1RM);
    });

    final values = prs.map((p) => p.estimated1RM).toList();
    final maxY = values.reduce((a, b) => a > b ? a : b);
    final minY = values.reduce((a, b) => a < b ? a : b);
    final pad = ((maxY - minY) * 0.15).clamp(5.0, double.infinity);

    return SizedBox(
      height: 160,
      child: LineChart(
        LineChartData(
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: ((maxY - minY) / 4).clamp(1, 1000),
            getDrawingHorizontalLine: (value) => FlLine(
              color: Colors.white.withValues(alpha: 0.04),
              strokeWidth: 0.5,
            ),
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false)),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 36,
                getTitlesWidget: (value, meta) {
                  if (value == meta.min || value == meta.max) {
                    return const SizedBox.shrink();
                  }
                  return Text(
                    '${value.toInt()}',
                    style: GoogleFonts.inter(
                      fontSize: 9,
                      color: Colors.white.withValues(alpha: 0.25),
                    ),
                  );
                },
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                interval: _bottomInterval(prs.length),
                getTitlesWidget: (value, meta) {
                  final idx = value.toInt();
                  if (idx < 0 || idx >= prs.length) {
                    return const SizedBox.shrink();
                  }
                  final d = prs[idx].date;
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      '${d.day}/${d.month}',
                      style: GoogleFonts.inter(
                        fontSize: 9,
                        color: Colors.white.withValues(alpha: 0.25),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          borderData: FlBorderData(show: false),
          minY: (minY - pad).clamp(0, double.infinity),
          maxY: maxY + pad,
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipColor: (_) => const Color(0xFF2A2A2A),
              tooltipRoundedRadius: 10,
              getTooltipItems: (spots) => spots.map((s) {
                final idx = s.x.toInt().clamp(0, prs.length - 1);
                final pr = prs[idx];
                return LineTooltipItem(
                  '${UnitConverter.kgToDisplay(pr.estimated1RM, weightUnit).toStringAsFixed(1)} ${UnitConverter.weightLabel(weightUnit)}\n',
                  GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                  children: [
                    TextSpan(
                      text: '${UnitConverter.kgToDisplay(pr.weight, weightUnit).toStringAsFixed(1)}${UnitConverter.weightLabel(weightUnit)} × ${pr.reps} rep',
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        fontWeight: FontWeight.w400,
                        color: Colors.white.withValues(alpha: 0.5),
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              curveSmoothness: 0.25,
              color: color,
              barWidth: 2.5,
              isStrokeCapRound: true,
              dotData: FlDotData(
                show: true,
                getDotPainter: (_, __, ___, ____) =>
                    FlDotCirclePainter(
                  radius: 4,
                  color: color,
                  strokeWidth: 2,
                  strokeColor: const Color(0xFF141414),
                ),
              ),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    color.withValues(alpha: 0.2),
                    color.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ],
        ),
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOutCubic,
      ),
    );
  }

  double _bottomInterval(int count) {
    if (count <= 7) return 1;
    if (count <= 14) return 2;
    return (count / 6).roundToDouble();
  }

  // ═══════════════════════════════════════════════════
  // PR STATS + RELATIVE STRENGTH
  // ═══════════════════════════════════════════════════

  Widget _buildPrStats(List<PersonalRecord> prs, double? bodyWeight, String weightUnit) {
    final best = prs.reduce(
        (a, b) => a.estimated1RM > b.estimated1RM ? a : b);
    final latest = prs.last;
    final improvement = prs.length >= 2
        ? ((latest.estimated1RM - prs.first.estimated1RM) /
                prs.first.estimated1RM *
                100)
        : 0.0;

    // Relative Strength
    final relStrength =
        bodyWeight != null && bodyWeight > 0
            ? best.estimated1RM / bodyWeight
            : null;
    final strengthLevel = _getStrengthLevel(relStrength);

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _statChip(
                label: 'PR',
                value: '${UnitConverter.kgToDisplay(best.estimated1RM, weightUnit).toStringAsFixed(1)} ${UnitConverter.weightLabel(weightUnit)}',
                sub: '${UnitConverter.kgToDisplay(best.weight, weightUnit).toStringAsFixed(1)}${UnitConverter.weightLabel(weightUnit)} × ${best.reps}',
                icon: Icons.emoji_events_rounded,
                color: const Color(0xFFFFD700),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _statChip(
                label: 'SON',
                value: '${UnitConverter.kgToDisplay(latest.estimated1RM, weightUnit).toStringAsFixed(1)} ${UnitConverter.weightLabel(weightUnit)}',
                sub: '${UnitConverter.kgToDisplay(latest.weight, weightUnit).toStringAsFixed(1)}${UnitConverter.weightLabel(weightUnit)} × ${latest.reps}',
                icon: Icons.access_time_rounded,
                color: const Color(0xFFFF2D55),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _statChip(
                label: 'GELİŞİM',
                value:
                    '${improvement >= 0 ? "+" : ""}${improvement.toStringAsFixed(1)}%',
                sub: '${prs.length} kayıt',
                icon: improvement >= 0
                    ? Icons.trending_up_rounded
                    : Icons.trending_down_rounded,
                color: improvement >= 0
                    ? const Color(0xFF66BB6A)
                    : const Color(0xFFE53935),
              ),
            ),
          ],
        ),
        // ── Relative Strength Index ──
        if (relStrength != null) ...[
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  strengthLevel.color.withValues(alpha: 0.08),
                  strengthLevel.color.withValues(alpha: 0.02),
                ],
              ),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: strengthLevel.color.withValues(alpha: 0.15),
                width: 0.5,
              ),
            ),
            child: Row(
              children: [
                Icon(Icons.monitor_weight_outlined,
                    size: 16,
                    color: strengthLevel.color.withValues(alpha: 0.7)),
                const SizedBox(width: 10),
                Expanded(
                  child: RichText(
                    text: TextSpan(
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: Colors.white.withValues(alpha: 0.65),
                      ),
                      children: [
                        const TextSpan(text: 'Kendi ağırlığının '),
                        TextSpan(
                          text:
                              '${relStrength.toStringAsFixed(2)}x',
                          style: GoogleFonts.outfit(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: strengthLevel.color,
                          ),
                        ),
                        const TextSpan(text: ' katı'),
                      ],
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: strengthLevel.color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    strengthLevel.label,
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: strengthLevel.color,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _statChip({
    required String label,
    required String value,
    required String sub,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon,
                  size: 10, color: color.withValues(alpha: 0.6)),
              const SizedBox(width: 4),
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 8,
                  fontWeight: FontWeight.w700,
                  color: color.withValues(alpha: 0.7),
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: GoogleFonts.outfit(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          Text(
            sub,
            style: GoogleFonts.inter(
              fontSize: 9,
              color: Colors.white.withValues(alpha: 0.3),
            ),
          ),
        ],
      ),
    );
  }

  _StrengthLevel _getStrengthLevel(double? ratio) {
    if (ratio == null) {
      return const _StrengthLevel('—', Color(0xFF757575));
    }
    if (ratio >= 2.0) {
      return const _StrengthLevel('Elit', Color(0xFFFFD700));
    }
    if (ratio >= 1.5) {
      return const _StrengthLevel('İleri', Color(0xFF66BB6A));
    }
    if (ratio >= 1.0) {
      return const _StrengthLevel('Orta', Color(0xFF42A5F5));
    }
    if (ratio >= 0.5) {
      return const _StrengthLevel('Başlangıç', Color(0xFFFF9500));
    }
    return const _StrengthLevel('Yeni', Color(0xFF757575));
  }

  Widget _buildEmptyState(String title, String subtitle) {
    return Container(
      height: 120,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.02),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.fitness_center_rounded,
                size: 28,
                color: Colors.white.withValues(alpha: 0.08)),
            const SizedBox(height: 8),
            Text(
              title,
              style: GoogleFonts.inter(
                fontSize: 12,
                color: Colors.white.withValues(alpha: 0.25),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 10,
                color: Colors.white.withValues(alpha: 0.15),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════
// KUPA DOLABI (TROPHY CABINET)
// ═══════════════════════════════════════════════════════

class _TrophyCabinet extends ConsumerWidget {
  const _TrophyCabinet();

  // Bileşke hareketler — Kupa Dolabı kapsamı
  static const _compoundLifts = [
    'Bench Press',
    'Squat',
    'Deadlift',
    'Overhead Press',
    'Barbell Row',
  ];

  static const _liftIcons = {
    'Bench Press': Icons.airline_seat_flat_rounded,
    'Squat': Icons.accessibility_new_rounded,
    'Deadlift': Icons.terrain_rounded,
    'Overhead Press': Icons.upload_rounded,
    'Barbell Row': Icons.rowing_rounded,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prAsync = ref.watch(personalRecordsProvider);
    final weightUnit = ref.watch(weightUnitProvider);

    return prAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => _buildEmptyState('Veri yüklenemedi', 'Lütfen bağlantını kontrol et'),
      data: (allPrs) {
        if (allPrs.isEmpty) return const SizedBox.shrink();

        // Her bileşke hareket için en yüksek 1RM'i bul
        final trophies = <_Trophy>[];
        for (final liftName in _compoundLifts) {
          final liftPrs = allPrs.where((p) =>
              p.exerciseName.toLowerCase().contains(
                  liftName.toLowerCase()));
          if (liftPrs.isEmpty) continue;

          final best = liftPrs.reduce(
              (a, b) => a.estimated1RM > b.estimated1RM ? a : b);
          trophies.add(_Trophy(
            name: liftName,
            pr: best,
            icon: _liftIcons[liftName] ??
                Icons.fitness_center_rounded,
          ));
        }

        if (trophies.isEmpty) return const SizedBox.shrink();

        // 1RM'ye göre sırala (en güçlü üstte)
        trophies.sort(
            (a, b) => b.pr.estimated1RM.compareTo(a.pr.estimated1RM));

        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 20),
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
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
              // ── Başlık ──
              Row(
                children: [
                  Text(
                    '🏆',
                    style: GoogleFonts.inter(fontSize: 16),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'KUPA DOLABI',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Colors.white.withValues(alpha: 0.4),
                      letterSpacing: 1.0,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'Tüm Zamanların En İyileri',
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      color: Colors.white.withValues(alpha: 0.25),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // ── Trophy Listesi ──
              ...trophies.asMap().entries.map((entry) {
                final idx = entry.key;
                final trophy = entry.value;
                final medalColor = idx == 0
                    ? const Color(0xFFFFD700) // Altın
                    : idx == 1
                        ? const Color(0xFFC0C0C0) // Gümüş
                        : idx == 2
                            ? const Color(0xFFCD7F32) // Bronz
                            : Colors.white.withValues(alpha: 0.3);
                final medalEmoji = idx == 0
                    ? '🥇'
                    : idx == 1
                        ? '🥈'
                        : idx == 2
                            ? '🥉'
                            : '🏅';

                return Padding(
                  padding: EdgeInsets.only(
                      bottom:
                          idx < trophies.length - 1 ? 12 : 0),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          medalColor.withValues(alpha: 0.08),
                          medalColor.withValues(alpha: 0.02),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: medalColor.withValues(alpha: 0.15),
                        width: 0.5,
                      ),
                    ),
                    child: Row(
                      children: [
                        Text(medalEmoji,
                            style: const TextStyle(fontSize: 22)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              Text(
                                trophy.name,
                                style: GoogleFonts.inter(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white
                                      .withValues(alpha: 0.85),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${UnitConverter.kgToDisplay(trophy.pr.weight, weightUnit).toStringAsFixed(1)}${UnitConverter.weightLabel(weightUnit)} × ${trophy.pr.reps} rep • ${trophy.pr.date.day}/${trophy.pr.date.month}/${trophy.pr.date.year}',
                                style: GoogleFonts.inter(
                                  fontSize: 10,
                                  color: Colors.white
                                      .withValues(alpha: 0.35),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.end,
                          children: [
                            Text(
                              UnitConverter.kgToDisplay(trophy.pr.estimated1RM, weightUnit).toStringAsFixed(1),
                              style: GoogleFonts.outfit(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: medalColor,
                              ),
                            ),
                            Text(
                              '${UnitConverter.weightLabel(weightUnit)} (1RM)',
                              style: GoogleFonts.inter(
                                fontSize: 9,
                                color: Colors.white
                                    .withValues(alpha: 0.3),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }

  Widget _buildEmptyState(String title, String subtitle) {
    return Container(
      height: 120,
      margin: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.02),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.fitness_center_rounded,
                size: 28,
                color: Colors.white.withValues(alpha: 0.08)),
            const SizedBox(height: 8),
            Text(
              title,
              style: GoogleFonts.inter(
                fontSize: 12,
                color: Colors.white.withValues(alpha: 0.25),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 10,
                color: Colors.white.withValues(alpha: 0.15),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════
// VERİ MODELLERİ
// ═══════════════════════════════════════════════════════

class _StrengthLevel {
  final String label;
  final Color color;
  const _StrengthLevel(this.label, this.color);
}

class _Trophy {
  final String name;
  final PersonalRecord pr;
  final IconData icon;
  const _Trophy({
    required this.name,
    required this.pr,
    required this.icon,
  });
}
