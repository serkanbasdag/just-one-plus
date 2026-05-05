// ─────────────────────────────────────────────────────
// Just One+ — Workout Session Bottom Sheet
// İki sekmeli modal: "Değer Gir" + "Alternatif Seç"
// KAYDET → pop + lokal state güncelleme
// Alternatif seçimi → pop + egzersiz swap
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/extensions/string_extensions.dart';

import '../../../../core/presentation/widgets/cached_image.dart';

import '../../domain/models/exercise_model.dart';
import '../../domain/models/workout_session_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/workout_repository.dart';
import '../widgets/data_entry_drawer.dart';

/// BottomSheet sonucu — ya değer girişi ya da alternatif seçimi.
class WorkoutSessionSheetResult {
  /// Girilen veri (Değer Gir sekmesi).
  final ExerciseEntryResult? entryResult;

  /// Seçilen alternatif egzersiz (Alternatif Seç sekmesi).
  final ExerciseModel? alternativeExercise;

  const WorkoutSessionSheetResult({
    this.entryResult,
    this.alternativeExercise,
  });

  bool get isAlternative => alternativeExercise != null;
  bool get isEntry => entryResult != null;
}

/// Workout session bottom sheet'ini açar.
///
/// [exerciseWithSets] mevcut egzersiz bilgisi.
/// [currentData] daha önce girilmiş veri (opsiyonel).
/// Pop edildiğinde [WorkoutSessionSheetResult] döner.
Future<WorkoutSessionSheetResult?> showWorkoutSessionBottomSheet(
  BuildContext context, {
  required ExerciseWithSets exerciseWithSets,
  ExerciseEntryResult? currentData,
}) {
  return showModalBottomSheet<WorkoutSessionSheetResult>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _WorkoutSessionSheet(
      exerciseWithSets: exerciseWithSets,
      initialData: currentData,
    ),
  );
}

class _WorkoutSessionSheet extends ConsumerStatefulWidget {
  final ExerciseWithSets exerciseWithSets;
  final ExerciseEntryResult? initialData;

  const _WorkoutSessionSheet({
    required this.exerciseWithSets,
    this.initialData,
  });

  @override
  ConsumerState<_WorkoutSessionSheet> createState() => _WorkoutSessionSheetState();
}

class _WorkoutSessionSheetState extends ConsumerState<_WorkoutSessionSheet>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  // ── Değer Gir state'leri ──
  late int _sets;
  late int _reps;
  late double _weight;

  ExerciseModel get _exercise => widget.exerciseWithSets.exercise;

  /// Aynı kas grubunu hedefleyen alternatif egzersizler.
  List<ExerciseModel> get _alternatives {
    final catalog = ref.read(exerciseCatalogProvider).valueOrNull ?? [];
    return catalog
        .where((e) =>
            e.target == _exercise.target &&
            e.id != _exercise.id)
        .toList();
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _sets = widget.initialData?.sets ?? widget.exerciseWithSets.sets.length;
    _reps = widget.initialData?.primaryValue ?? 12;
    _weight = widget.initialData?.weight ?? 20;
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _save() {
    Navigator.of(context).pop(
      WorkoutSessionSheetResult(
        entryResult: ExerciseEntryResult(
          type: ExerciseInputType.reps,
          sets: _sets,
          primaryValue: _reps,
          weight: _weight,
        ),
      ),
    );
  }

  void _selectAlternative(ExerciseModel exercise) {
    Navigator.of(context).pop(
      WorkoutSessionSheetResult(
        alternativeExercise: exercise,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Tutamaç ──
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 10, bottom: 6),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            // ── Üst Bar: Başlık + Kapat ──
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 2, 14, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _exercise.name.toTitleCase,
                      style: GoogleFonts.outfit(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Colors.black,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.06),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.close_rounded,
                        color: Colors.black.withOpacity(0.5),
                        size: 18,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),

            // ── Tab Bar ──
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(12),
              ),
              child: TabBar(
                controller: _tabController,
                indicator: BoxDecoration(
                  color: Colors.black,
                  borderRadius: BorderRadius.circular(12),
                ),
                indicatorSize: TabBarIndicatorSize.tab,
                dividerHeight: 0,
                labelColor: Colors.white,
                unselectedLabelColor: Colors.black54,
                labelStyle: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
                unselectedLabelStyle: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
                tabs: const [
                  Tab(text: 'Değer Gir'),
                  Tab(text: 'Alternatif Seç'),
                ],
              ),
            ),
            const SizedBox(height: 4),

            // ── Tab İçerikleri (sabit yükseklik) ──
            SizedBox(
              height: 370,
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildValueEntryTab(),
                  _buildAlternativeTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // SEKME 1: DEĞER GİR
  // ═══════════════════════════════════════════════════

  Widget _buildValueEntryTab() {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Column(
        children: [
          // ── Set Sayısı Stepper ──
          _buildStepperRow(
            label: 'SET SAYISI',
            displayValue: '$_sets',
            onDecrement: () {
              setState(() => _sets = (_sets - 1).clamp(1, 20));
            },
            onIncrement: () {
              setState(() => _sets = (_sets + 1).clamp(1, 20));
            },
          ),
          const SizedBox(height: 16),

          // ── Tekrar Stepper ──
          _buildStepperRow(
            label: 'TEKRAR SAYISI',
            displayValue: '$_reps',
            onDecrement: () {
              setState(() => _reps = (_reps - 1).clamp(1, 100));
            },
            onIncrement: () {
              setState(() => _reps = (_reps + 1).clamp(1, 100));
            },
          ),
          const SizedBox(height: 16),

          // ── Ağırlık Stepper ──
          _buildStepperRow(
            label: 'AĞIRLIK (KG)',
            displayValue: _weight.toStringAsFixed(1),
            onDecrement: () {
              setState(() => _weight = (_weight - 2.5).clamp(0, 500));
            },
            onIncrement: () {
              setState(() => _weight = (_weight + 2.5).clamp(0, 500));
            },
          ),
          const SizedBox(height: 20),

          // ── KAYDET Butonu ──
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: _save,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.black,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: Text(
                'KAYDET',
                style: GoogleFonts.outfit(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // SEKME 2: ALTERNATİF SEÇ
  // ═══════════════════════════════════════════════════

  Widget _buildAlternativeTab() {
    final alts = _alternatives;

    if (alts.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(40),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.swap_horiz_rounded,
                size: 48,
                color: Colors.grey.shade300,
              ),
              const SizedBox(height: 12),
              Text(
                'Alternatif egzersiz bulunamadı',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  color: Colors.grey.shade400,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      shrinkWrap: true,
      itemCount: alts.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (_, i) {
        final alt = alts[i];
        final hasImage = alt.safeImageUrl != null;

        return GestureDetector(
          onTap: () => _selectAlternative(alt),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Row(
              children: [
                // Görsel
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    width: 44,
                    height: 44,
                    color: Colors.black.withOpacity(0.05),
                    child: hasImage
                        ? CachedImage(
                            imageUrl: alt.safeImageUrl!,
                            width: 44,
                            height: 44,
                            fit: BoxFit.cover,
                            errorWidget: Icon(
                              Icons.fitness_center_rounded,
                              color: Colors.black.withOpacity(0.2),
                              size: 18,
                            ),
                          )
                        : Icon(
                            Icons.fitness_center_rounded,
                            color: Colors.black.withOpacity(0.2),
                            size: 18,
                          ),
                  ),
                ),
                const SizedBox(width: 12),

                // İsim + Ekipman
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        alt.name,
                        style: GoogleFonts.outfit(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Colors.black,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        alt.equipment,
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: Colors.grey.shade500,
                        ),
                      ),
                    ],
                  ),
                ),

                // Swap ikonu
                Icon(
                  Icons.swap_horiz_rounded,
                  color: Colors.grey.shade400,
                  size: 22,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ═══════════════════════════════════════════════════
  // GENERİK STEPPER ROW
  // ═══════════════════════════════════════════════════

  Widget _buildStepperRow({
    required String label,
    required String displayValue,
    required VoidCallback onDecrement,
    required VoidCallback onIncrement,
  }) {
    return Column(
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: Colors.black.withOpacity(0.4),
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // (-) butonu
            GestureDetector(
              onTap: onDecrement,
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.red.shade600,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.red.shade600.withOpacity(0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.remove_rounded,
                  color: Colors.white,
                  size: 24,
                ),
              ),
            ),
            const SizedBox(width: 24),

            // Değer
            SizedBox(
              width: 100,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  displayValue,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.outfit(
                    fontSize: 40,
                    fontWeight: FontWeight.w800,
                    color: Colors.black,
                    letterSpacing: -1,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 24),

            // (+) butonu
            GestureDetector(
              onTap: onIncrement,
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.black,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.add_rounded,
                  color: Colors.white,
                  size: 24,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
