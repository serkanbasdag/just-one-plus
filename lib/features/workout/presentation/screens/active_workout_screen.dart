// ─────────────────────────────────────────────────────
// Just One+ — Aktif Antrenman Kokpiti (Revize)
// Boş başlayan serbest antrenman akışı.
// Egzersiz seçim kütüphanesinden hareket eklenir.
// Kompakt kart + genişletilebilir set tablosu.
// ─────────────────────────────────────────────────────

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../domain/models/exercise_model.dart';
import '../widgets/exercise_selection_sheet.dart';

/// Aktif Antrenman Kokpiti — Performans izleme ekranı.
class ActiveWorkoutScreen extends StatefulWidget {
  const ActiveWorkoutScreen({super.key});

  @override
  State<ActiveWorkoutScreen> createState() => _ActiveWorkoutScreenState();
}

class _ActiveWorkoutScreenState extends State<ActiveWorkoutScreen> {
  // ── Kronometre ──
  late final Stopwatch _stopwatch;
  late final Timer _timer;
  String _elapsedTime = '00:00:00';

  // ── Toplam tonaj ──
  double _totalVolume = 0;

  // ── Eklenen egzersizler (boş başlar) ──
  final List<_ExerciseEntry> _exercises = [];

  @override
  void initState() {
    super.initState();
    _stopwatch = Stopwatch()..start();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() {
          _elapsedTime = _formatDuration(_stopwatch.elapsed);
        });
      }
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    _stopwatch.stop();
    // TextField controller'ları temizle
    for (final entry in _exercises) {
      for (final set in entry.sets) {
        set.weightController.dispose();
        set.repsController.dispose();
        set.rpeController.dispose();
      }
    }
    super.dispose();
  }

  String _formatDuration(Duration d) {
    final hours = d.inHours.toString().padLeft(2, '0');
    final minutes = (d.inMinutes % 60).toString().padLeft(2, '0');
    final seconds = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$hours:$minutes:$seconds';
  }

  // ── Egzersiz ekleme ──
  Future<void> _addExercise() async {
    final selected = await showExerciseSelectionSheet(context);
    if (selected != null && mounted) {
      setState(() {
        _exercises.add(_ExerciseEntry(
          exercise: selected,
          sets: [
            _SetRowData(setNumber: 1),
          ],
        ));
      });
    }
  }

  // ── Set ekleme ──
  void _addSetToExercise(int exerciseIndex) {
    setState(() {
      final entry = _exercises[exerciseIndex];
      entry.sets.add(_SetRowData(setNumber: entry.sets.length + 1));
    });
  }

  // ── Set onaylama + tonaj hesabı ──
  void _toggleSetCompletion(int exerciseIndex, int setIndex) {
    setState(() {
      final set = _exercises[exerciseIndex].sets[setIndex];
      set.isCompleted = !set.isCompleted;
      _recalculateVolume();
    });
  }

  void _recalculateVolume() {
    _totalVolume = 0;
    for (final entry in _exercises) {
      for (final set in entry.sets) {
        if (set.isCompleted) {
          final w = double.tryParse(set.weightController.text) ?? 0;
          final r = int.tryParse(set.repsController.text) ?? 0;
          _totalVolume += w * r;
        }
      }
    }
  }

  // ── Antrenmanı bitir ──
  void _finishWorkout() {
    _stopwatch.stop();
    _timer.cancel();

    final completedSets = _exercises.fold<int>(
      0,
      (sum, e) => sum + e.sets.where((s) => s.isCompleted).length,
    );
    final totalSets = _exercises.fold<int>(
      0,
      (sum, e) => sum + e.sets.length,
    );

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceHighest,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Antrenman Tamamlandı! 💪',
          style: GoogleFonts.outfit(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildSummaryRow('Süre', _elapsedTime),
            const SizedBox(height: 8),
            _buildSummaryRow(
              'Toplam Tonaj',
              '${_totalVolume.toStringAsFixed(0)} Kg',
            ),
            const SizedBox(height: 8),
            _buildSummaryRow('Egzersiz', '${_exercises.length}'),
            const SizedBox(height: 8),
            _buildSummaryRow('Set', '$completedSets/$totalSets'),
          ],
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                context.pop();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                'Tamam',
                style: GoogleFonts.outfit(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(color: AppColors.primary, fontSize: 14),
        ),
        Text(
          value,
          style: GoogleFonts.outfit(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Column(
        children: [
          // ── Sticky Header ──
          _buildStickyHeader(),

          // ── Scrollable Body ──
          Expanded(
            child: _exercises.isEmpty
                ? _buildEmptyState()
                : SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildWorkoutTitle(),
                        const SizedBox(height: 20),
                        ..._buildExerciseCards(),
                        const SizedBox(height: 20),
                        _buildAddExerciseButton(),
                      ],
                    ),
                  ),
          ),

          // ── Footer — Antrenmanı Bitir ──
          _buildFooter(),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // STICKY HEADER — Büyük Kronometre + Tonaj
  // ═══════════════════════════════════════════════════

  Widget _buildStickyHeader() {
    return Container(
      color: AppColors.surface,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
          child: Row(
            children: [
              // ── Geri butonu ──
              GestureDetector(
                onTap: () => context.pop(),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceHigh,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.arrow_back_ios_new_rounded,
                    color: AppColors.primary,
                    size: 18,
                  ),
                ),
              ),
              const SizedBox(width: 20),

              // ── Kronometre ──
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SÜRE',
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary.withOpacity(0.4),
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _elapsedTime,
                      style: GoogleFonts.outfit(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: 2,
                      ),
                    ),
                  ],
                ),
              ),

              // ── Tonaj ──
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'TONAJ',
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary.withOpacity(0.4),
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${_totalVolume.toStringAsFixed(0)} Kg',
                    style: GoogleFonts.outfit(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // EMPTY STATE — Hiç egzersiz eklenmediğinde
  // ═══════════════════════════════════════════════════

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.fitness_center_rounded,
            size: 64,
            color: AppColors.primary.withOpacity(0.15),
          ),
          const SizedBox(height: 20),
          Text(
            'İlk egzersizini ekleyerek\nbaşla',
            textAlign: TextAlign.center,
            style: GoogleFonts.outfit(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: AppColors.primary.withOpacity(0.35),
              height: 1.4,
            ),
          ),
          const SizedBox(height: 32),
          _buildAddExerciseButton(),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // ANTRENMAN BAŞLIĞI
  // ═══════════════════════════════════════════════════

  Widget _buildWorkoutTitle() {
    return Row(
      children: [
        Text(
          'Serbest Antrenman',
          style: GoogleFonts.outfit(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: Colors.white,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(width: 10),
        GestureDetector(
          onTap: () {},
          child: Icon(
            Icons.edit_outlined,
            color: AppColors.primary.withOpacity(0.4),
            size: 18,
          ),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════
  // EGZERSİZ KARTLARI — Kompakt + Genişletilebilir
  // ═══════════════════════════════════════════════════

  List<Widget> _buildExerciseCards() {
    return List.generate(_exercises.length, (i) {
      final entry = _exercises[i];
      return Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: _ExerciseExpandableCard(
          entry: entry,
          exerciseIndex: i,
          onAddSet: () => _addSetToExercise(i),
          onToggleSet: (setIdx) => _toggleSetCompletion(i, setIdx),
        ),
      );
    });
  }

  // ═══════════════════════════════════════════════════
  // + EGZERSİZ EKLE BUTONU
  // ═══════════════════════════════════════════════════

  Widget _buildAddExerciseButton() {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: _exercises.isEmpty ? 40 : 0,
      ),
      child: SizedBox(
        width: double.infinity,
        height: 52,
        child: OutlinedButton.icon(
          onPressed: _addExercise,
          icon: const Icon(Icons.add_rounded, size: 20),
          label: Text(
            'Egzersiz Ekle',
            style: GoogleFonts.outfit(
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.primary,
            side: BorderSide(
              color: AppColors.primary.withOpacity(0.3),
              width: 1.5,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // FOOTER — Antrenmanı Bitir
  // ═══════════════════════════════════════════════════

  Widget _buildFooter() {
    return Container(
      color: const Color(0xFF1A1A1A),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: _finishWorkout,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: Colors.black,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                'Antrenmanı Bitir',
                style: GoogleFonts.outfit(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.3,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════
// GENİŞLEYEBİLİR EGZERSİZ KARTI
// ═══════════════════════════════════════════════════

class _ExerciseExpandableCard extends StatefulWidget {
  final _ExerciseEntry entry;
  final int exerciseIndex;
  final VoidCallback onAddSet;
  final ValueChanged<int> onToggleSet;

  const _ExerciseExpandableCard({
    required this.entry,
    required this.exerciseIndex,
    required this.onAddSet,
    required this.onToggleSet,
  });

  @override
  State<_ExerciseExpandableCard> createState() =>
      _ExerciseExpandableCardState();
}

class _ExerciseExpandableCardState extends State<_ExerciseExpandableCard> {
  bool _isExpanded = true; // İlk eklediğinde açık gelsin

  @override
  Widget build(BuildContext context) {
    final exercise = widget.entry.exercise;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.primary.withOpacity(0.08),
          width: 1,
        ),
      ),
      child: Column(
        children: [
          // ── Kompakt Başlık (her zaman görünür) ──
          GestureDetector(
            onTap: () => setState(() => _isExpanded = !_isExpanded),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  // ── Sol: İkon ──
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceHigh,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.fitness_center_rounded,
                      color: AppColors.primary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 14),

                  // ── Orta: İsim + bilgi ──
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          exercise.name,
                          style: GoogleFonts.outfit(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${exercise.targetMuscle} • ${widget.entry.sets.length} set',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: AppColors.primary.withOpacity(0.5),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // ── Sağ: Expand/Collapse ──
                  AnimatedRotation(
                    turns: _isExpanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: AppColors.primary.withOpacity(0.4),
                      size: 24,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Genişletilebilir Set Tablosu ──
          AnimatedCrossFade(
            firstChild: const SizedBox.shrink(),
            secondChild: _buildSetTable(),
            crossFadeState: _isExpanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 250),
          ),
        ],
      ),
    );
  }

  Widget _buildSetTable() {
    return Column(
      children: [
        Divider(
          color: AppColors.primary.withOpacity(0.08),
          height: 1,
        ),

        // ── Tablo başlıkları ──
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Row(
            children: [
              _header('SET', flex: 1),
              _header('GEÇMİŞ', flex: 2),
              _header('KG', flex: 2),
              _header('TEKRAR', flex: 2),
              _header('RPE', flex: 1),
              const SizedBox(width: 40),
            ],
          ),
        ),

        // ── Set satırları ──
        ...List.generate(
          widget.entry.sets.length,
          (i) => _buildSetRow(i),
        ),

        // ── + Set Ekle ──
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: GestureDetector(
            onTap: widget.onAddSet,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.add_rounded,
                  color: AppColors.primary.withOpacity(0.5),
                  size: 18,
                ),
                const SizedBox(width: 4),
                Text(
                  'Set Ekle',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.primary.withOpacity(0.5),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _header(String label, {required int flex}) {
    return Expanded(
      flex: flex,
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: GoogleFonts.inter(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: AppColors.primary.withOpacity(0.35),
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildSetRow(int index) {
    final set = widget.entry.sets[index];
    final done = set.isCompleted;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      color: done ? AppColors.primary.withOpacity(0.05) : Colors.transparent,
      child: Row(
        children: [
          // Set numarası
          Expanded(
            flex: 1,
            child: Text(
              '${set.setNumber}',
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: done ? AppColors.primary : Colors.white,
              ),
            ),
          ),

          // Ghost data
          Expanded(
            flex: 2,
            child: Text(
              '—',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 12,
                fontStyle: FontStyle.italic,
                color: AppColors.primary.withOpacity(0.35),
              ),
            ),
          ),

          // Kg input
          Expanded(flex: 2, child: _miniInput(set.weightController, 'Kg')),

          // Rep input
          Expanded(flex: 2, child: _miniInput(set.repsController, 'Rep')),

          // RPE input
          Expanded(flex: 1, child: _miniInput(set.rpeController, '')),

          // Onay
          GestureDetector(
            onTap: () => widget.onToggleSet(index),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: done ? AppColors.primary : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: done
                      ? AppColors.primary
                      : AppColors.primary.withOpacity(0.2),
                  width: 1.5,
                ),
              ),
              child: Icon(
                Icons.check_rounded,
                size: 18,
                color: done
                    ? Colors.black
                    : AppColors.primary.withOpacity(0.2),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniInput(TextEditingController controller, String hint) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: TextField(
        controller: controller,
        textAlign: TextAlign.center,
        keyboardType: TextInputType.number,
        style: GoogleFonts.outfit(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: GoogleFonts.inter(
            fontSize: 12,
            color: AppColors.primary.withOpacity(0.2),
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 8),
          isDense: true,
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════
// VERİ MODELLERİ (Ekran-local mutable state)
// ═══════════════════════════════════════════════════

/// Bir egzersiz ve ona ait setlerin ekran-local yönetimi.
class _ExerciseEntry {
  final ExerciseModel exercise;
  final List<_SetRowData> sets;

  _ExerciseEntry({
    required this.exercise,
    required this.sets,
  });
}

/// Tek bir set satırının mutable veri modeli.
class _SetRowData {
  final int setNumber;
  bool isCompleted;

  final TextEditingController weightController;
  final TextEditingController repsController;
  final TextEditingController rpeController;

  _SetRowData({
    required this.setNumber,
    this.isCompleted = false,
  })  : weightController = TextEditingController(),
        repsController = TextEditingController(),
        rpeController = TextEditingController();
}
