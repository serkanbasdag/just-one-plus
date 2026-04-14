// ─────────────────────────────────────────────────────
// Just One+ — Aktif Antrenman Kokpiti
// Canlı kronometre, ghost data tablosu, RPE girişi.
// Premium Pure Black/Silver performans ekranı.
// ─────────────────────────────────────────────────────

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../data/mock_workout_data.dart';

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

  // ── Mock set verileri (düzenlenebilir) ──
  final List<_SetRowData> _sets = [
    _SetRowData(
      setNumber: 1,
      ghostWeight: 100,
      ghostReps: 8,
      isCompleted: false,
    ),
    _SetRowData(
      setNumber: 2,
      ghostWeight: 100,
      ghostReps: 8,
      isCompleted: false,
    ),
    _SetRowData(
      setNumber: 3,
      ghostWeight: 95,
      ghostReps: 10,
      isCompleted: false,
    ),
  ];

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
    super.dispose();
  }

  String _formatDuration(Duration d) {
    final hours = d.inHours.toString().padLeft(2, '0');
    final minutes = (d.inMinutes % 60).toString().padLeft(2, '0');
    final seconds = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$hours:$minutes:$seconds';
  }

  void _toggleSetCompletion(int index) {
    setState(() {
      final set = _sets[index];
      set.isCompleted = !set.isCompleted;

      // Tonaj hesapla
      _totalVolume = 0;
      for (final s in _sets) {
        if (s.isCompleted) {
          final w = double.tryParse(s.weightController.text) ?? 0;
          final r = int.tryParse(s.repsController.text) ?? 0;
          _totalVolume += w * r;
        }
      }
    });
  }

  void _addSet() {
    setState(() {
      _sets.add(_SetRowData(
        setNumber: _sets.length + 1,
        ghostWeight: null,
        ghostReps: null,
        isCompleted: false,
      ));
    });
  }

  void _finishWorkout() {
    _stopwatch.stop();
    _timer.cancel();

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
            _buildSummaryRow('Toplam Tonaj', '${_totalVolume.toStringAsFixed(0)} Kg'),
            const SizedBox(height: 8),
            _buildSummaryRow('Tamamlanan Set', '${_sets.where((s) => s.isCompleted).length}/${_sets.length}'),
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
          style: GoogleFonts.inter(
            color: AppColors.primary,
            fontSize: 14,
          ),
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
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildWorkoutTitle(),
                  const SizedBox(height: 24),
                  _buildExerciseCard(),
                  const SizedBox(height: 16),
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
  // STICKY HEADER — Kronometre + Tonaj
  // ═══════════════════════════════════════════════════

  Widget _buildStickyHeader() {
    return Container(
      color: AppColors.surface,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // ── Sol: Geri + Kronometre ──
              Row(
                children: [
                  GestureDetector(
                    onTap: () => context.pop(),
                    child: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      color: AppColors.primary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Icon(
                    Icons.timer_outlined,
                    color: AppColors.primary.withOpacity(0.7),
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _elapsedTime,
                    style: GoogleFonts.outfit(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      letterSpacing: 1.5,
                    ),
                  ),
                ],
              ),

              // ── Sağ: Toplam Tonaj ──
              Row(
                children: [
                  Icon(
                    Icons.fitness_center_rounded,
                    color: AppColors.primary.withOpacity(0.7),
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${_totalVolume.toStringAsFixed(0)} Kg',
                    style: GoogleFonts.outfit(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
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
  // ANTRENMAN BAŞLIĞI — İsim + Düzenle
  // ═══════════════════════════════════════════════════

  Widget _buildWorkoutTitle() {
    return Row(
      children: [
        Text(
          'Salı Antrenmanı',
          style: GoogleFonts.outfit(
            fontSize: 26,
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
            color: AppColors.primary.withOpacity(0.5),
            size: 18,
          ),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════
  // EGZERSİZ KARTI — Tablo + Set satırları
  // ═══════════════════════════════════════════════════

  Widget _buildExerciseCard() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.primary.withOpacity(0.08),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Egzersiz başlığı ──
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceHigh,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.fitness_center_rounded,
                    color: AppColors.primary,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      MockWorkoutData.exercises[0].name,
                      style: GoogleFonts.outfit(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      '${MockWorkoutData.exercises[0].targetMuscle} • ${MockWorkoutData.exercises[0].equipment}',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: AppColors.primary.withOpacity(0.6),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // ── Tablo başlıkları ──
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                _tableHeader('SET', flex: 1),
                _tableHeader('GEÇMİŞ', flex: 2),
                _tableHeader('KG', flex: 2),
                _tableHeader('TEKRAR', flex: 2),
                _tableHeader('RPE', flex: 1),
                const SizedBox(width: 36), // Onay butonu alanı
              ],
            ),
          ),
          const SizedBox(height: 4),

          // ── Set satırları ──
          ...List.generate(_sets.length, (i) => _buildSetRow(i)),

          // ── + Set Ekle ──
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: GestureDetector(
              onTap: _addSet,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.add_rounded,
                    color: AppColors.primary.withOpacity(0.6),
                    size: 18,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Set Ekle',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AppColors.primary.withOpacity(0.6),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tableHeader(String label, {required int flex}) {
    return Expanded(
      flex: flex,
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: GoogleFonts.inter(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: AppColors.primary.withOpacity(0.4),
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildSetRow(int index) {
    final set = _sets[index];
    final isCompleted = set.isCompleted;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: isCompleted
            ? AppColors.primary.withOpacity(0.05)
            : Colors.transparent,
      ),
      child: Row(
        children: [
          // ── Set numarası ──
          Expanded(
            flex: 1,
            child: Text(
              '${set.setNumber}',
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: isCompleted
                    ? AppColors.primary
                    : Colors.white,
              ),
            ),
          ),

          // ── Geçmiş (Ghost Data) ──
          Expanded(
            flex: 2,
            child: Text(
              set.ghostWeight != null
                  ? '${set.ghostWeight!.toStringAsFixed(0)}kg × ${set.ghostReps}'
                  : '—',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w400,
                fontStyle: FontStyle.italic,
                color: AppColors.primary.withOpacity(0.5),
              ),
            ),
          ),

          // ── Kg input ──
          Expanded(
            flex: 2,
            child: _buildMiniInput(set.weightController, 'Kg'),
          ),

          // ── Tekrar input ──
          Expanded(
            flex: 2,
            child: _buildMiniInput(set.repsController, 'Rep'),
          ),

          // ── RPE input ──
          Expanded(
            flex: 1,
            child: _buildMiniInput(set.rpeController, ''),
          ),

          // ── Onay butonu ──
          GestureDetector(
            onTap: () => _toggleSetCompletion(index),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: isCompleted
                    ? AppColors.primary
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isCompleted
                      ? AppColors.primary
                      : AppColors.primary.withOpacity(0.25),
                  width: 1.5,
                ),
              ),
              child: Icon(
                Icons.check_rounded,
                size: 18,
                color: isCompleted
                    ? Colors.black
                    : AppColors.primary.withOpacity(0.3),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniInput(TextEditingController controller, String hint) {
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
            color: AppColors.primary.withOpacity(0.25),
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 8),
          isDense: true,
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // + EGZERSİZ EKLE BUTONU
  // ═══════════════════════════════════════════════════

  Widget _buildAddExerciseButton() {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: OutlinedButton.icon(
        onPressed: () {},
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
// SET ROW DATA — Her satırın mutable veri modeli
// ═══════════════════════════════════════════════════

class _SetRowData {
  final int setNumber;
  final double? ghostWeight;
  final int? ghostReps;
  bool isCompleted;

  final TextEditingController weightController;
  final TextEditingController repsController;
  final TextEditingController rpeController;

  _SetRowData({
    required this.setNumber,
    this.ghostWeight,
    this.ghostReps,
    this.isCompleted = false,
  })  : weightController = TextEditingController(),
        repsController = TextEditingController(),
        rpeController = TextEditingController();
}
