// ─────────────────────────────────────────────────────
// Just One+ — Workout Summary Screen (Post-Workout Özet)
// Dark Mode premium tasarım. Dinamik anatomi haritası,
// pill mekan seçici ve tamamlanan egzersiz listesi.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/router.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/presentation/widgets/cached_image.dart';
import '../../domain/models/muscle_mapper.dart';
import '../../domain/models/workout_session_model.dart';
import '../widgets/anatomy_atlas_widget.dart';
import '../widgets/data_entry_drawer.dart';
import 'exercise_detail_screen.dart';
import 'package:flutter_body_atlas/flutter_body_atlas.dart';

/// Özet ekranına aktarılan veri paketi.
class WorkoutSummaryData {
  final WorkoutSessionModel workout;
  final Duration elapsed;
  final Set<String> completedExerciseIds;
  final Map<String, ExerciseEntryResult> exerciseData;
  final bool isFromHistory;

  const WorkoutSummaryData({
    required this.workout,
    required this.elapsed,
    required this.completedExerciseIds,
    required this.exerciseData,
    this.isFromHistory = false,
  });
}

class WorkoutSummaryScreen extends StatefulWidget {
  final WorkoutSummaryData data;

  const WorkoutSummaryScreen({super.key, required this.data});

  @override
  State<WorkoutSummaryScreen> createState() => _WorkoutSummaryScreenState();
}

class _WorkoutSummaryScreenState extends State<WorkoutSummaryScreen> {
  String _selectedLocation = 'Kulüpte';
  bool _showBackAtlas = false;

  WorkoutSummaryData get _d => widget.data;

  // ── Tamamlanan egzersizler ──
  List<ExerciseWithSets> get _completedExercises {
    return _d.workout.exercises
        .where((ews) => _d.completedExerciseIds.contains(ews.exercise.id))
        .toList();
  }

  // ── Kas grubu yüzdeleri ──
  Map<String, double> get _musclePercentages {
    final completed = _completedExercises;
    if (completed.isEmpty) return {};

    final counts = <String, int>{};
    for (final ews in completed) {
      final muscle = ews.exercise.targetMuscle;
      counts[muscle] = (counts[muscle] ?? 0) + 1;
    }

    final total = completed.length;
    return counts.map((k, v) => MapEntry(k, (v / total) * 100));
  }

  // ── Toplam ağırlık ──
  double get _totalWeight {
    double total = 0;
    for (final entry in _d.exerciseData.values) {
      if (entry.type == ExerciseInputType.reps) {
        total += entry.primaryValue * entry.weight;
      }
    }
    return total;
  }

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top;

    return Scaffold(
      backgroundColor: Colors.black,
      // ── Sticky Tekrarla Butonu (sadece geçmiş modunda) ──
      bottomNavigationBar: _d.isFromHistory
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      final workoutMap = _d.workout.toJson();
                      workoutMap['coverImage'] = _d.workout.imageAsset;
                      context.push(AppRoutes.workoutDetail, extra: workoutMap);
                    },
                    icon: const Icon(Icons.replay_rounded, size: 20),
                    label: Text(
                      'ANTRENMANI TEKRARLA',
                      style: GoogleFonts.outfit(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.0,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.black,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ),
            )
          : null,
      body: Stack(
        children: [
          SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(height: topPad),
                // ── Wallet Card ──
                _buildWalletCard(),
                _buildShareButton(),
                _buildMuscleSection(),
                _buildExercisesList(),
                const SizedBox(height: 60),
              ],
            ),
          ),
          // ── Floating Close Button ──
          Positioned(
            top: topPad + 8,
            left: 8,
            child: GestureDetector(
              onTap: () {
                if (_d.isFromHistory) {
                  context.pop(); // Activity Log'a dön
                } else {
                  context.go(AppRoutes.memberHome);
                }
              },
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.55),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                    Icons.close_rounded, color: Colors.white, size: 18),
              ),
            ),
          ),
          // ── Floating Title ──
          Positioned(
            top: topPad + 14,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: Center(
                child: Text(
                  'Özet',
                  style: GoogleFonts.outfit(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // WALLET CARD — Tüm üst elemanları kapsayan premium kart
  // ═══════════════════════════════════════════════════

  Widget _buildWalletCard() {
    final hasImage = _d.workout.imageAsset != null;
    final now = DateTime.now();
    final dateStr =
        DateFormat('d MMMM EEEE, HH:mm', 'tr_TR').format(now).toUpperCase();

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.grey[900],
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.4),
            blurRadius: 20,
            spreadRadius: 2,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // ── Kapak Görseli ──
          if (hasImage)
            SizedBox(
              width: double.infinity,
              height: 200,
              child: Image.asset(
                _d.workout.imageAsset!,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  color: const Color(0xFF1A1A1A),
                  child: Center(
                    child: Icon(Icons.fitness_center_rounded,
                        size: 48, color: Colors.white.withOpacity(0.15)),
                  ),
                ),
              ),
            )
          else
            SizedBox(
              width: double.infinity,
              height: 180,
              child: Image.asset(
                'assets/images/bg1.jpg',
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  color: const Color(0xFF1A1A1A),
                  child: Center(
                    child: Icon(Icons.fitness_center_rounded,
                        size: 48, color: Colors.white.withOpacity(0.15)),
                  ),
                ),
              ),
            ),

          // ── Antrenman Adı + Tarih (Centered) ──
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  _d.workout.title,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.outfit(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  dateStr,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Colors.white.withOpacity(0.4),
                    letterSpacing: 1,
                  ),
                ),
              ],
            ),
          ),

          // ── İstatistikler ──
          _buildStatsCard(),

          // ── Mekan Seçici Pill'ler ──
          _buildLocationPills(),

          const SizedBox(height: 20),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // İSTATİSTİK KARTI — Dark Glassmorphism
  // ═══════════════════════════════════════════════════

  Widget _buildStatsCard() {
    final minutes = _d.elapsed.inMinutes;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(vertical: 20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.06),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          _buildStatItem('KALORİ', '-', Colors.white),
          _verticalDivider(),
          _buildStatItem('SÜRE (DK)', '$minutes', const Color(0xFFE53935)),
          _verticalDivider(),
          _buildStatItem('PUAN', '0', Colors.white),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value, Color valueColor) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: GoogleFonts.outfit(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: valueColor,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: Colors.white.withOpacity(0.35),
              letterSpacing: 1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _verticalDivider() {
    return Container(
      width: 1,
      height: 36,
      color: Colors.white.withOpacity(0.08),
    );
  }

  // ═══════════════════════════════════════════════════
  // MEKAN SEÇİMİ — Pill Butonlar
  // ═══════════════════════════════════════════════════

  Widget _buildLocationPills() {
    const locations = [
      {'label': 'Kulüpte', 'icon': Icons.fitness_center_rounded},
      {'label': 'Evde', 'icon': Icons.home_rounded},
      {'label': 'Dışarıda', 'icon': Icons.park_rounded},
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Row(
        children: locations.map((loc) {
          final label = loc['label'] as String;
          final icon = loc['icon'] as IconData;
          final isSelected = _selectedLocation == label;

          return Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _selectedLocation = label),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 4),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected
                      ? const Color(0xFFE53935)
                      : const Color(0xFF1A1A1A),
                  borderRadius: BorderRadius.circular(12),
                  border: isSelected
                      ? null
                      : Border.all(color: Colors.white.withOpacity(0.06)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      icon,
                      size: 15,
                      color: isSelected
                          ? Colors.white
                          : Colors.white.withOpacity(0.4),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      label,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isSelected
                            ? Colors.white
                            : Colors.white.withOpacity(0.5),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // PAYLAŞ BUTONU
  // ═══════════════════════════════════════════════════

  Widget _buildShareButton() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: SizedBox(
        width: double.infinity,
        height: 46,
        child: ElevatedButton.icon(
          onPressed: () {
            final elapsed = _formatDuration(_d.elapsed);
            Share.share(
              'Just One+ ile "${_d.workout.title}" antrenmanını tamamladım! '
              'Süre: $elapsed, Ağırlık: ${_totalWeight.toStringAsFixed(0)} Kg',
            );
          },
          icon: const Icon(Icons.ios_share_rounded, size: 16),
          label: Text(
            'PAYLAŞ',
            style: GoogleFonts.outfit(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
            ),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: Colors.black,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ),
    );
  }



  // ═══════════════════════════════════════════════════
  // ÇALIŞTIRILAN BÖLGELER — Anatomi + Yüzde Kartları
  // ═══════════════════════════════════════════════════

  Widget _buildMuscleSection() {
    final percentages = _musclePercentages;
    if (percentages.isEmpty) return const SizedBox.shrink();

    // ── Tüm egzersizlerden topluca kas verisi topla ──
    final allPrimary = <String>{};
    final allSecondary = <String>{};
    for (final ews in _completedExercises) {
      allPrimary.addAll(ews.exercise.primaryMuscles);
      allSecondary.addAll(ews.exercise.secondaryMuscles);
    }
    // Birincil zaten içindeyse ikincilden çıkar
    allSecondary.removeAll(allPrimary);

    // ── Color mapping: kırmızı (primary) + mavi (secondary) ──
    final colorMapping = AtlasCmsMapping.buildColorMapping(allPrimary.toList());
    for (final key in allSecondary) {
      final infos = AtlasCmsMapping.cmsToAtlas[key.toLowerCase()];
      if (infos != null) {
        for (final info in infos) {
          colorMapping.putIfAbsent(info, () => MuscleMapper.secondaryColor);
        }
      }
    }

    // ── Arka kas kontrolü ──
    const backMuscles = {
      'back', 'lats', 'upper_back', 'lower_back', 'rhomboids',
      'traps', 'rear_delts', 'triceps', 'hamstrings', 'glutes', 'calves',
    };
    final allMuscles = {...allPrimary, ...allSecondary};
    final hasBackMuscles = allMuscles.any((m) => backMuscles.contains(m));

    final atlasView = _showBackAtlas
        ? AtlasAsset.musclesBack
        : AtlasAsset.musclesFront;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 28),
        _sectionTitle('ÇALIŞTIRILAN BÖLGELER'),

        Container(
          width: double.infinity,
          margin: const EdgeInsets.symmetric(horizontal: 20),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xFF1A1A1A),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withOpacity(0.06)),
          ),
          child: Column(
            children: [
              // ── Atlas Görseli ──
              SizedBox(
                height: 280,
                child: RepaintBoundary(
                  child: IgnorePointer(
                    child: BodyAtlasView<MuscleInfo>(
                      view: atlasView,
                      resolver: const MuscleResolver(),
                      colorMapping: colorMapping,
                    ),
                  ),
                ),
              ),

              // ── Ön/Arka Toggle (sadece arka kas varsa) ──
              if (hasBackMuscles) ...[
                const SizedBox(height: 12),
                GestureDetector(
                  onTap: () => setState(() => _showBackAtlas = !_showBackAtlas),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.06),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _showBackAtlas
                              ? Icons.accessibility_new_rounded
                              : Icons.sync_alt_rounded,
                          size: 14,
                          color: Colors.white.withOpacity(0.5),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _showBackAtlas ? 'Ön Görünüm' : 'Arka Görünüm',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: Colors.white.withOpacity(0.5),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 16),

              // ── Yüzde Kartları ──
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: percentages.entries.map((entry) {
                  return Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE53935).withOpacity(0.12),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: const Color(0xFFE53935).withOpacity(0.2),
                      ),
                    ),
                    child: Text(
                      '${entry.key} %${entry.value.toStringAsFixed(0)}',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFFE53935),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════
  // EGZERSİZLER — Tamamlanan Liste (Dark Card + Navigate)
  // ═══════════════════════════════════════════════════

  Widget _buildExercisesList() {
    final completed = _completedExercises;
    if (completed.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 28),
        _sectionTitle('EGZERSİZLER'),
        ...completed.map((ews) {
          final data = _d.exerciseData[ews.exercise.id];
          return GestureDetector(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) =>
                      ExerciseDetailScreen(exercise: ews.exercise),
                ),
              );
            },
            child: Container(
              margin: const EdgeInsets.fromLTRB(20, 0, 20, 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF1A1A1A),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white.withOpacity(0.06)),
              ),
              child: Row(
                children: [
                  // ── Görsel / İkon ──
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.06),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ews.exercise.imageUrl != null
                        ? CachedImage(
                            imageUrl: ews.exercise.imageUrl!,
                            width: 46,
                            height: 46,
                            fit: BoxFit.cover,
                            borderRadius: BorderRadius.circular(12),
                            errorWidget: Icon(
                              Icons.fitness_center_rounded,
                              color: Colors.white.withOpacity(0.2),
                              size: 20,
                            ),
                          )
                        : Icon(
                            Icons.fitness_center_rounded,
                            color: Colors.white.withOpacity(0.2),
                            size: 20,
                          ),
                  ),
                  const SizedBox(width: 14),

                  // ── Egzersiz Adı + Kas Grubu Pill + Değer ──
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ews.exercise.name,
                          style: GoogleFonts.outfit(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 5),
                        Row(
                          children: [
                            // ── Kas Grubu Pill ──
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white12,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                ews.exercise.targetMuscle,
                                style: GoogleFonts.inter(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.grey[400],
                                ),
                              ),
                            ),
                            if (data != null) ...[
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  data.summaryText,
                                  style: GoogleFonts.inter(
                                    fontSize: 12,
                                    color: Colors.white.withOpacity(0.4),
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),

                  // ── Check + Chevron ──
                  Container(
                    width: 28,
                    height: 28,
                    decoration: const BoxDecoration(
                      color: Color(0xFFE53935),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: Colors.white.withOpacity(0.2),
                    size: 20,
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  // ═══════════════════════════════════════════════════
  // YARDIMCI
  // ═══════════════════════════════════════════════════

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 0, 22, 12),
      child: Text(
        title,
        style: GoogleFonts.inter(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: Colors.white.withOpacity(0.3),
          letterSpacing: 1.5,
        ),
      ),
    );
  }

  String _formatDuration(Duration d) {
    final hours = d.inHours.toString().padLeft(2, '0');
    final minutes = (d.inMinutes % 60).toString().padLeft(2, '0');
    final seconds = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$hours:$minutes:$seconds';
  }
}

