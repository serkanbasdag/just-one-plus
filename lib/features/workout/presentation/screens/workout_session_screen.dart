// ─────────────────────────────────────────────────────
// Just One+ — Workout Session Screen (Planlı Antrenman)
// Önceden tanımlı egzersiz listesiyle seans yönetimi.
// Timer: ValueNotifier izolasyonu — Stopwatch.elapsed ile senkron.
// Wakelock: Antrenman sırasında ekran açık kalır.
// Geri sayım: 3-2-1 overlay, kronometre sayım bittikten sonra başlar.
// ─────────────────────────────────────────────────────

import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../../../app/theme/app_colors.dart';
import '../../domain/models/workout_session_model.dart';
import '../widgets/data_entry_drawer.dart';
import '../widgets/exercise_list_item.dart';
import '../widgets/workout_timer_header.dart';
import '../widgets/workout_session_bottom_sheet.dart';

/// Planlı Antrenman Oturum Ekranı.
///
/// [workout] parametresi ile hazır egzersiz listesi alır.
/// Timer → [ValueNotifier] ile izole edilmiştir.
class WorkoutSessionScreen extends StatefulWidget {
  final WorkoutSessionModel workout;

  const WorkoutSessionScreen({
    super.key,
    required this.workout,
  });

  @override
  State<WorkoutSessionScreen> createState() => _WorkoutSessionScreenState();
}

class _WorkoutSessionScreenState extends State<WorkoutSessionScreen>
    with SingleTickerProviderStateMixin {
  // ── Geri sayım state ──
  bool _isCountingDown = true;
  int _countdownValue = 3;
  Timer? _countdownTimer;
  late final AnimationController _countdownAnimController;
  late final Animation<double> _countdownScaleAnim;

  // ── Kronometre — Stopwatch.elapsed ile senkron ──
  late final Stopwatch _stopwatch;
  Timer? _timer;

  /// Timer değeri — sadece header rebuild eder.
  final ValueNotifier<String> _elapsedNotifier =
      ValueNotifier<String>('00:00:00');

  // ── Tamamlanan egzersizler ──
  final Set<String> _completedExerciseIds = {};

  // ── Girilen veriler (exerciseId → result) ──
  final Map<String, ExerciseEntryResult> _exerciseData = {};

  // ── Egzersizler (alternatif swap için mutable kopya) ──
  late final List<ExerciseWithSets> _exercises;

  // ── Tümünü Tamamla switch'i ──
  bool _allCompleted = false;

  @override
  void initState() {
    super.initState();
    _exercises = List.from(widget.workout.exercises);

    // Wakelock aç — ekran kapanmaz
    WakelockPlus.enable();

    // Stopwatch oluştur (henüz BAŞLATMA — geri sayım bitince başlayacak)
    _stopwatch = Stopwatch();

    // Geri sayım animasyonu
    _countdownAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _countdownScaleAnim = Tween<double>(begin: 0.5, end: 1.2).animate(
      CurvedAnimation(
        parent: _countdownAnimController,
        curve: Curves.elasticOut,
      ),
    );
    _countdownAnimController.forward();

    // Geri sayımı başlat
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_countdownValue <= 1) {
        _countdownTimer?.cancel();
        _startRealTimer();
      } else {
        setState(() => _countdownValue--);
        _countdownAnimController
          ..reset()
          ..forward();
      }
    });
  }

  /// Geri sayım bittiğinde gerçek kronometreyi başlat.
  void _startRealTimer() {
    setState(() => _isCountingDown = false);

    _stopwatch.start();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        _elapsedNotifier.value = _formatDuration(_stopwatch.elapsed);
      }
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _countdownAnimController.dispose();
    _timer?.cancel();
    _stopwatch.stop();
    _elapsedNotifier.dispose();

    // Wakelock'u kapat
    WakelockPlus.disable();
    super.dispose();
  }

  /// Süreyi doğrudan Stopwatch.elapsed'den formatlar —
  /// arka plana atılıp geri dönüldüğünde sapma yaşanmaz.
  String _formatDuration(Duration d) {
    final hours = d.inHours.toString().padLeft(2, '0');
    final minutes = (d.inMinutes % 60).toString().padLeft(2, '0');
    final seconds = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$hours:$minutes:$seconds';
  }

  // ── Check/Uncheck — anında, onay sorulmaz ──
  void _toggleComplete(String exerciseId) {
    setState(() {
      if (_completedExerciseIds.contains(exerciseId)) {
        _completedExerciseIds.remove(exerciseId);
      } else {
        _completedExerciseIds.add(exerciseId);
      }
      // Switch state'ini güncelle
      _allCompleted =
          _completedExerciseIds.length == _exercises.length;
    });
  }

  // ── Tümünü Tamamla ──
  void _toggleAllComplete(bool value) {
    setState(() {
      _allCompleted = value;
      if (value) {
        for (final ews in _exercises) {
          _completedExerciseIds.add(ews.exercise.id);
        }
      } else {
        _completedExerciseIds.clear();
      }
    });
  }

  // ── BottomSheet aç — Değer Gir / Alternatif Seç ──
  Future<void> _openBottomSheet(int index) async {
    final exerciseWithSets = _exercises[index];
    final exerciseId = exerciseWithSets.exercise.id;
    final currentData = _exerciseData[exerciseId];

    final result = await showWorkoutSessionBottomSheet(
      context,
      exerciseWithSets: exerciseWithSets,
      currentData: currentData,
    );

    if (result == null || !mounted) return;

    setState(() {
      if (result.isEntry) {
        // KAYDET → değerleri güncelle
        _exerciseData[exerciseId] = result.entryResult!;
      } else if (result.isAlternative) {
        // ALTERNATİF SEÇ → eski egzersizi yenisiyle değiştir
        final newExercise = result.alternativeExercise!;
        final oldSets = exerciseWithSets.sets;
        _exercises[index] = ExerciseWithSets(
          exercise: newExercise,
          sets: oldSets,
          restSeconds: exerciseWithSets.restSeconds,
        );

        // Eski verilerini temizle, yeni ID için sıfırla
        _exerciseData.remove(exerciseId);
        _completedExerciseIds.remove(exerciseId);
      }
    });
  }

  // ── Antrenmanı Bitir ──
  void _finishWorkout() {
    _stopwatch.stop();
    _timer?.cancel();

    final elapsed = _formatDuration(_stopwatch.elapsed);
    final completedCount = _completedExerciseIds.length;
    final totalCount = _exercises.length;

    // Toplam tonaj hesapla
    double totalVolume = 0;
    for (final entry in _exerciseData.values) {
      if (entry.type == ExerciseInputType.reps) {
        totalVolume += entry.primaryValue * entry.weight;
      }
    }

    final shareText =
        'Just One+ ile "${widget.workout.title}" antrenmanını tamamladım! '
        'Süre: $elapsed, Tonaj: ${totalVolume.toStringAsFixed(0)} Kg, '
        'Tamamlanan: $completedCount/$totalCount 💪';

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceHighest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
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
            _summaryRow('Süre', elapsed),
            const SizedBox(height: 8),
            _summaryRow(
              'Toplam Tonaj',
              '${totalVolume.toStringAsFixed(0)} Kg',
            ),
            const SizedBox(height: 8),
            _summaryRow('Tamamlanan', '$completedCount / $totalCount'),
          ],
        ),
        actions: [
          // Paylaş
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
          // Tamam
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

  // ═══════════════════════════════════════════════════
  // BUILD
  // ═══════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // ── Ana İçerik ──
          Column(
            children: [
              // ── Timer Header ──
              WorkoutTimerHeader(
                elapsedNotifier: _elapsedNotifier,
                completedCount: _completedExerciseIds.length,
                totalCount: _exercises.length,
                title: widget.workout.title,
              ),

              // ── Egzersiz Listesi ──
              Expanded(
                child: _buildExerciseList(),
              ),

              // ── Footer — Tümünü Tamamla + Antrenmanı Bitir ──
              _buildFooter(),
            ],
          ),

          // ── Geri Sayım Overlay — 3… 2… 1… ──
          if (_isCountingDown) _buildCountdownOverlay(),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // GERİ SAYIM OVERLAY
  // ═══════════════════════════════════════════════════

  Widget _buildCountdownOverlay() {
    return Container(
      color: Colors.black.withOpacity(0.92),
      child: Center(
        child: ScaleTransition(
          scale: _countdownScaleAnim,
          child: Container(
            width: 140,
            height: 140,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.transparent,
              border: Border.all(
                color: const Color(0xFFE53935),
                width: 5,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFE53935).withOpacity(0.3),
                  blurRadius: 40,
                  spreadRadius: 8,
                ),
              ],
            ),
            child: Center(
              child: Text(
                '$_countdownValue',
                style: GoogleFonts.outfit(
                  fontSize: 64,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  height: 1.0,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // EGZERSİZ LİSTESİ + DİNLENME AYIRICI
  // ═══════════════════════════════════════════════════

  Widget _buildExerciseList() {
    final items = _buildListItems();
    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      itemCount: items.length,
      itemBuilder: (_, i) => items[i],
    );
  }

  /// ListView'e render edilecek item listesi oluşturur.
  /// Egzersizler arasına dinlenme ayırıcıları ekler.
  List<Widget> _buildListItems() {
    final items = <Widget>[];

    for (int i = 0; i < _exercises.length; i++) {
      final ews = _exercises[i];
      final exerciseId = ews.exercise.id;

      // Egzersiz kartı
      items.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 2),
          child: ExerciseListItem(
            exerciseWithSets: ews,
            isCompleted: _completedExerciseIds.contains(exerciseId),
            entryData: _exerciseData[exerciseId],
            onToggleComplete: () => _toggleComplete(exerciseId),
            onTapBody: () => _openBottomSheet(i),
          ),
        ),
      );

      // Dinlenme ayırıcısı (son egzersiz hariç)
      if (i < _exercises.length - 1) {
        items.add(RestDivider(seconds: ews.restSeconds));
      }
    }

    return items;
  }

  // ═══════════════════════════════════════════════════
  // FOOTER — Tümünü Tamamla + Antrenmanı Bitir
  // ═══════════════════════════════════════════════════

  Widget _buildFooter() {
    return Container(
      color: const Color(0xFF1A1A1A),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ── Tümünü Tamamla Switch ──
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Tümünü Tamamla',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: Colors.white.withOpacity(0.6),
                      ),
                    ),
                    CupertinoSwitch(
                      value: _allCompleted,
                      onChanged: _toggleAllComplete,
                      activeColor: const Color(0xFFE53935),
                    ),
                  ],
                ),
              ),

              // ── Antrenmanı Bitir Butonu ──
              SizedBox(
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
            ],
          ),
        ),
      ),
    );
  }
}
