// ─────────────────────────────────────────────────────
// Just One+ — Aktif Antrenman Kokpiti (v3 — White Card UI)
// Beyaz egzersiz kartları, swipe-to-delete,
// smart data drawer ile stepper veri girişi.
// ─────────────────────────────────────────────────────

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../app/theme/app_colors.dart';
import '../../domain/models/exercise_model.dart';
import '../../data/local_workout_repository.dart';
import '../widgets/exercise_selection_sheet.dart';
import '../widgets/data_entry_drawer.dart';

/// Aktif Antrenman Kokpiti — Beyaz kart tabanlı performans ekranı.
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

  // ── Toplam ağırlık ──
  double _totalVolume = 0;

  // ── Antrenman bilgileri ──
  String _workoutName = '${_dayName()} Antrenmanı';
  String _workoutNote = '';

  // ── Müzik çalar state ──
  bool _isMusicPlaying = false;

  // ── Offline/Sync ──
  final LocalWorkoutRepository _localRepo = LocalWorkoutRepository();
  bool get _isOnline => _localRepo.isOnline;

  // ── Eklenen egzersizler (boş başlar) ──
  final List<_ExerciseEntry> _exercises = [];

  static String _dayName() {
    const days = ['Pazartesi', 'Salı', 'Çarşamba', 'Perşembe', 'Cuma', 'Cumartesi', 'Pazar'];
    return days[DateTime.now().weekday - 1];
  }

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

  // ── Egzersiz ekleme ──
  Future<void> _addExercise() async {
    final selected = await showExerciseSelectionSheet(context);
    if (selected != null && mounted) {
      final entry = _ExerciseEntry(exercise: selected);

      // Direkt drawer aç
      if (!mounted) return;
      final result = await showDataEntryDrawer(
        context,
        exerciseName: selected.name,
      );

      if (result != null) {
        entry.data = result;
      }

      setState(() {
        _exercises.add(entry);
        _recalculateVolume();
      });
    }
  }

  // ── Data drawer aç (düzenle/kopyala) ──
  Future<void> _openDataDrawer(int index) async {
    final entry = _exercises[index];
    final result = await showDataEntryDrawer(
      context,
      exerciseName: entry.exercise.name,
      currentData: entry.data,
    );

    if (result != null && mounted) {
      setState(() {
        entry.data = result;
        _recalculateVolume();
      });
    }
  }

  // ── Kopyala (aynı hareketten bir tane daha ekle) ──
  Future<void> _duplicateExercise(int index) async {
    final entry = _exercises[index];
    final newEntry = _ExerciseEntry(exercise: entry.exercise);

    // Data drawer aç
    if (!mounted) return;
    final result = await showDataEntryDrawer(
      context,
      exerciseName: entry.exercise.name,
      currentData: entry.data,
    );

    if (result != null && mounted) {
      newEntry.data = result;
      setState(() {
        _exercises.insert(index + 1, newEntry);
        _recalculateVolume();
      });
    }
  }

  // ── Silme ──
  void _removeExercise(int index) {
    setState(() {
      _exercises.removeAt(index);
      _recalculateVolume();
    });
  }

  // ── Tonaj hesapla ──
  void _recalculateVolume() {
    _totalVolume = 0;
    for (final entry in _exercises) {
      if (entry.data != null &&
          entry.data!.type == ExerciseInputType.reps) {
        _totalVolume += entry.data!.primaryValue * entry.data!.weight;
      }
    }
  }

  // ── Antrenmanı bitir ──
  void _finishWorkout() {
    _stopwatch.stop();
    _timer.cancel();

    final shareText =
        'Just One+ ile harika bir antrenman tamamladım! '
        'Süre: $_elapsedTime, Tonaj: ${_totalVolume.toStringAsFixed(0)} Kg';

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
            _summaryRow('Süre', _elapsedTime),
            const SizedBox(height: 8),
            _summaryRow(
              'Toplam Tonaj',
              '${_totalVolume.toStringAsFixed(0)} Kg',
            ),
            const SizedBox(height: 8),
            _summaryRow('Hareket', '${_exercises.length}'),
          ],
        ),
        actions: [
          // Paylaş butonu
          SizedBox(
            width: double.infinity,
            height: 44,
            child: OutlinedButton.icon(
              onPressed: () => Share.share(shareText),
              icon: const Icon(Icons.share_rounded, size: 18),
              label: Text(
                'Paylaş',
                style: GoogleFonts.outfit(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: BorderSide(
                  color: AppColors.primary.withOpacity(0.3),
                  width: 1,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          // Tamam butonu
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

  Widget _summaryRow(String label, String value) {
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

  // ═══════════════════════════════════════════════════
  // BUILD
  // ═══════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Column(
        children: [
          _buildStickyHeader(),
          Expanded(
            child: _exercises.isEmpty
                ? _buildEmptyState()
                : _buildExerciseList(),
          ),
          _buildFooter(),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // STICKY HEADER — Başlık + Kronometre + Ağırlık
  // ═══════════════════════════════════════════════════

  Widget _buildStickyHeader() {
    return Container(
      color: AppColors.surface,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            children: [
              // ── Üst: Antrenman Başlığı + Edit ──
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      _workoutName,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: _showEditDrawer,
                    child: Icon(
                      Icons.edit_outlined,
                      color: AppColors.primary.withOpacity(0.45),
                      size: 16,
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Sync ikonu
                  Icon(
                    _isOnline
                        ? Icons.cloud_done_outlined
                        : Icons.cloud_off_outlined,
                    color: _isOnline
                        ? AppColors.primary.withOpacity(0.45)
                        : Colors.red.withOpacity(0.6),
                    size: 16,
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // ── Alt: Kronometre (sol) + Ağırlık (sağ) ──
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Kronometre
                  Column(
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

                  // Ağırlık
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'AĞIRLIK',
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
            ],
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // ANTRENMAN BİLGİLERİ DRAWER
  // ═══════════════════════════════════════════════════

  void _showEditDrawer() {
    final nameController = TextEditingController(text: _workoutName);
    final noteController = TextEditingController(text: _workoutNote);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(ctx).viewInsets.bottom,
        ),
        child: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Tutamaç
              Center(
                child: Container(
                  margin: const EdgeInsets.only(top: 12, bottom: 20),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Text(
                'Antrenman Bilgileri',
                style: GoogleFonts.outfit(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 24),

              // İsim alanı
              Text(
                'Antrenman İsmi',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: Colors.black54,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: nameController,
                style: GoogleFonts.outfit(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.black,
                ),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: Colors.black,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Açıklama alanı
              Text(
                'Açıklama',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: Colors.black54,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: noteController,
                maxLines: 4,
                style: GoogleFonts.inter(
                  fontSize: 14,
                  color: Colors.black87,
                ),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: Colors.white,
                  hintText: 'Antrenman hakkında notlarını yaz...',
                  hintStyle: GoogleFonts.inter(
                    fontSize: 14,
                    color: Colors.black26,
                  ),
                  contentPadding: const EdgeInsets.all(16),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: Colors.black,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Kaydet
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: () {
                    setState(() {
                      _workoutName = nameController.text.trim().isEmpty
                          ? '${_dayName()} Antrenmanı'
                          : nameController.text.trim();
                      _workoutNote = noteController.text;
                    });
                    Navigator.of(ctx).pop();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.black,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    'Kaydet',
                    style: GoogleFonts.outfit(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // EMPTY STATE
  // ═══════════════════════════════════════════════════

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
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
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // EGZERSİZ LİSTESİ — Beyaz kartlar
  // ═══════════════════════════════════════════════════

  Widget _buildExerciseList() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Now Playing müzik çalar
          _buildNowPlayingBar(),
          const SizedBox(height: 16),

          // Egzersiz kartları
          ...List.generate(_exercises.length, (i) {
            final entry = _exercises[i];
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _buildDismissibleCard(entry, i),
            );
          }),
          const SizedBox(height: 12),
          _buildAddExerciseButton(),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // NOW PLAYING BAR — Kompakt müzik kontrolü
  // ═══════════════════════════════════════════════════

  Widget _buildNowPlayingBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF0C0C0C),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.primary.withOpacity(0.08),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          // Albüm kapağı placeholder
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.surfaceHigh,
              borderRadius: BorderRadius.circular(8),
              gradient: LinearGradient(
                colors: [
                  AppColors.primary.withOpacity(0.3),
                  AppColors.primary.withOpacity(0.1),
                ],
              ),
            ),
            child: Icon(
              Icons.music_note_rounded,
              color: AppColors.primary.withOpacity(0.6),
              size: 20,
            ),
          ),
          const SizedBox(width: 12),

          // Şarkı bilgisi
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Workout Mix',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  'Spotify',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    color: AppColors.primary.withOpacity(0.45),
                  ),
                ),
              ],
            ),
          ),

          // Play/Pause
          GestureDetector(
            onTap: () => setState(() => _isMusicPlaying = !_isMusicPlaying),
            child: Icon(
              _isMusicPlaying
                  ? Icons.pause_rounded
                  : Icons.play_arrow_rounded,
              color: Colors.white,
              size: 28,
            ),
          ),
          const SizedBox(width: 12),

          // Next
          GestureDetector(
            onTap: () {},
            child: Icon(
              Icons.skip_next_rounded,
              color: AppColors.primary.withOpacity(0.6),
              size: 24,
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // DISMISSIBLE CARD — Sağa kaydırarak silme
  // ═══════════════════════════════════════════════════

  Widget _buildDismissibleCard(_ExerciseEntry entry, int index) {
    return Dismissible(
      key: ValueKey('${entry.exercise.id}_$index'),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => _removeExercise(index),
      background: Container(
        decoration: BoxDecoration(
          color: Colors.red.shade600,
          borderRadius: BorderRadius.circular(12),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        child: const Icon(
          Icons.delete_outline_rounded,
          color: Colors.white,
          size: 28,
        ),
      ),
      child: _buildWhiteCard(entry, index),
    );
  }

  // ═══════════════════════════════════════════════════
  // BEYAZ KART — Premium egzersiz kartı
  // ═══════════════════════════════════════════════════

  Widget _buildWhiteCard(_ExerciseEntry entry, int index) {
    final exercise = entry.exercise;
    final data = entry.data;

    return GestureDetector(
      onTap: () => _openDataDrawer(index),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.white.withOpacity(0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // ── Sol: Egzersiz görseli placeholder ──
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.06),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.fitness_center_rounded,
                color: Colors.black.withOpacity(0.4),
                size: 22,
              ),
            ),
            const SizedBox(width: 14),

            // ── Orta: İsim + Özet bilgi ──
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    exercise.name,
                    style: GoogleFonts.outfit(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Colors.black,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    data?.summaryText ?? 'Veri girmek için dokun',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: data != null
                          ? FontWeight.w600
                          : FontWeight.w400,
                      color: data != null
                          ? Colors.black.withOpacity(0.7)
                          : Colors.black.withOpacity(0.35),
                    ),
                  ),
                ],
              ),
            ),

            // ── Sağ: Kopyala ikonu ──
            GestureDetector(
              onTap: () => _duplicateExercise(index),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.copy_rounded,
                  color: Colors.black.withOpacity(0.4),
                  size: 18,
                ),
              ),
            ),
          ],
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
// VERİ MODELİ — Ekran-local mutable state
// ═══════════════════════════════════════════════════

class _ExerciseEntry {
  final ExerciseModel exercise;
  ExerciseEntryResult? data;

  _ExerciseEntry({required this.exercise, this.data});
}
