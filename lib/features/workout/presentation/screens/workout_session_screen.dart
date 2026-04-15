// ─────────────────────────────────────────────────────
// Just One+ — Workout Session Screen (Planlı Antrenman)
// Önceden tanımlı egzersiz listesiyle seans yönetimi.
// Timer: ValueNotifier izolasyonu — Stopwatch.elapsed ile senkron.
// Wakelock: Antrenman sırasında ekran açık kalır.
// Geri sayım: 3-2-1 overlay, kronometre sayım bittikten sonra başlar.
// Zen Modu: Duraklatma (Pause) overlay.
// Akıllı Interceptor: Tamamlanmamış egzersiz uyarısı.
// Premium Tebrikler: Görkemli bottom sheet.
// ─────────────────────────────────────────────────────

import 'dart:async';
import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../domain/models/workout_session_model.dart';
import '../widgets/data_entry_drawer.dart';
import '../widgets/exercise_list_item.dart';
import '../widgets/workout_timer_header.dart';
import '../widgets/workout_session_bottom_sheet.dart';

/// Planlı Antrenman Oturum Ekranı.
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

  // ── Zen Modu: Pause ──
  bool _isPaused = false;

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

    // Wakelock aç
    WakelockPlus.enable();

    // Stopwatch oluştur (henüz BAŞLATMA)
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
    WakelockPlus.disable();
    super.dispose();
  }

  String _formatDuration(Duration d) {
    final hours = d.inHours.toString().padLeft(2, '0');
    final minutes = (d.inMinutes % 60).toString().padLeft(2, '0');
    final seconds = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$hours:$minutes:$seconds';
  }

  // ═══════════════════════════════════════════════════
  // STATE ACTIONS
  // ═══════════════════════════════════════════════════

  void _toggleComplete(String exerciseId) {
    setState(() {
      if (_completedExerciseIds.contains(exerciseId)) {
        _completedExerciseIds.remove(exerciseId);
      } else {
        _completedExerciseIds.add(exerciseId);
      }
      _allCompleted = _completedExerciseIds.length == _exercises.length;
    });
  }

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

  // ── Pause / Resume ──
  void _pause() {
    _stopwatch.stop();
    setState(() => _isPaused = true);
  }

  void _resume() {
    _stopwatch.start();
    setState(() => _isPaused = false);
  }

  // ── BottomSheet ──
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
        _exerciseData[exerciseId] = result.entryResult!;
      } else if (result.isAlternative) {
        final newExercise = result.alternativeExercise!;
        final oldSets = exerciseWithSets.sets;
        _exercises[index] = ExerciseWithSets(
          exercise: newExercise,
          sets: oldSets,
          restSeconds: exerciseWithSets.restSeconds,
        );
        _exerciseData.remove(exerciseId);
        _completedExerciseIds.remove(exerciseId);
      }
    });
  }

  // ═══════════════════════════════════════════════════
  // TONAJ HESAPLAMA
  // ═══════════════════════════════════════════════════

  double get _totalVolume {
    double total = 0;
    for (final entry in _exerciseData.values) {
      if (entry.type == ExerciseInputType.reps) {
        total += entry.primaryValue * entry.weight;
      }
    }
    return total;
  }

  // ═══════════════════════════════════════════════════
  // AKILLI INTERCEPTOR — Antrenmanı Bitir
  // ═══════════════════════════════════════════════════

  void _onFinishTap() {
    final allDone =
        _completedExerciseIds.length >= _exercises.length;

    if (allDone) {
      // Tümü tamamlandı → direkt Tebrikler
      _showCongratulations();
    } else {
      // Eksik var → Uyarı Modalı
      _showWarningDialog();
    }
  }

  // ── Uyarı Modalı — "Emin misin?" ──
  void _showWarningDialog() {
    _stopwatch.stop(); // Durumu dondur

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ── İkon ──
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: const Color(0xFFE53935).withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.warning_amber_rounded,
                  color: Color(0xFFE53935),
                  size: 28,
                ),
              ),
              const SizedBox(height: 16),

              // ── Başlık ──
              Text(
                'Emin misin?',
                style: GoogleFonts.outfit(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 8),

              // ── Açıklama ──
              Text(
                'Tüm egzersizleri tamamlamadan\nantrenmanı bitiriyorsun.',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: 14,
                  color: Colors.black54,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 24),

              // ── 1. ANTRENMANI BİTİR (Kırmızı Dolgu) ──
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    _showCongratulations();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFE53935),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    'ANTRENMANI BİTİR',
                    style: GoogleFonts.outfit(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // ── 2. ANTRENMANA ARA VER (Kırmızı Outlined) ──
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    _pause();
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFE53935),
                    side: const BorderSide(
                      color: Color(0xFFE53935),
                      width: 1.5,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    'ANTRENMANA ARA VER',
                    style: GoogleFonts.outfit(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // ── 3. KAYDETMEDEN ÇIK (Kırmızı Outlined) ──
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    _timer?.cancel();
                    _stopwatch.stop();
                    context.pop();
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFE53935),
                    side: BorderSide(
                      color: const Color(0xFFE53935).withOpacity(0.4),
                      width: 1.5,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    'KAYDETMEDEN ÇIK',
                    style: GoogleFonts.outfit(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),

              // ── 4. Vazgeç (Gri Text) ──
              TextButton(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  _stopwatch.start(); // Kronometreyi devam ettir
                },
                child: Text(
                  'Vazgeç',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Colors.grey.shade500,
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
  // PREMIUM TEBRİKLER MODALI (BottomSheet)
  // ═══════════════════════════════════════════════════

  void _showCongratulations() {
    _stopwatch.stop();
    _timer?.cancel();

    final elapsed = _formatDuration(_stopwatch.elapsed);
    final completedCount = _completedExerciseIds.length;
    final totalCount = _exercises.length;
    final tonaj = _totalVolume;

    final shareText =
        'Just One+ ile "${widget.workout.title}" antrenmanını tamamladım! '
        'Süre: $elapsed, Tonaj: ${tonaj.toStringAsFixed(0)} Kg, '
        'Tamamlanan: $completedCount/$totalCount 💪🔥';

    showModalBottomSheet(
      context: context,
      isDismissible: false,
      enableDrag: false,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => SafeArea(
        top: false,
        child: Container(
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
          decoration: BoxDecoration(
            color: const Color(0xFF1A1A1A),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: Colors.white.withOpacity(0.06),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFE53935).withOpacity(0.15),
                blurRadius: 40,
                offset: const Offset(0, -8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ── Kupa İkonu ──
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFE53935), Color(0xFFFF7043)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFE53935).withOpacity(0.4),
                      blurRadius: 24,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.emoji_events_rounded,
                  color: Colors.white,
                  size: 36,
                ),
              ),
              const SizedBox(height: 20),

              // ── Başlık ──
              Text(
                'Antrenman Tamamlandı!',
                style: GoogleFonts.outfit(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                widget.workout.title,
                style: GoogleFonts.inter(
                  fontSize: 14,
                  color: Colors.white.withOpacity(0.4),
                ),
              ),
              const SizedBox(height: 24),

              // ── Stat Cards — 3 Sütun ──
              Row(
                children: [
                  _buildStatCard(
                    icon: Icons.timer_outlined,
                    label: 'NET SÜRE',
                    value: elapsed,
                  ),
                  const SizedBox(width: 10),
                  _buildStatCard(
                    icon: Icons.check_circle_outline_rounded,
                    label: 'TAMAMLANAN',
                    value: '$completedCount / $totalCount',
                  ),
                  const SizedBox(width: 10),
                  _buildStatCard(
                    icon: Icons.fitness_center_rounded,
                    label: 'TONAJ',
                    value: '${tonaj.toStringAsFixed(0)} Kg',
                  ),
                ],
              ),
              const SizedBox(height: 28),

              // ── ÖZETİ GÖR (Kırmızı) ──
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    context.pop(); // Ana ekrana dön
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFE53935),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    'ÖZETİ GÖR',
                    style: GoogleFonts.outfit(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // ── PAYLAŞ (Siyah Outlined) ──
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: () => Share.share(shareText),
                  icon: Icon(
                    Icons.share_rounded,
                    size: 18,
                    color: Colors.white.withOpacity(0.7),
                  ),
                  label: Text(
                    'Paylaş',
                    style: GoogleFonts.outfit(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.white.withOpacity(0.7),
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(
                      color: Colors.white.withOpacity(0.12),
                      width: 1.5,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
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

  /// Tebrikler modalındaki stat kartı.
  Widget _buildStatCard({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.06),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: Colors.white.withOpacity(0.06),
            width: 1,
          ),
        ),
        child: Column(
          children: [
            Icon(icon, color: const Color(0xFFE53935), size: 20),
            const SizedBox(height: 6),
            Text(
              value,
              style: GoogleFonts.outfit(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 9,
                fontWeight: FontWeight.w600,
                color: Colors.white.withOpacity(0.35),
                letterSpacing: 1,
              ),
            ),
          ],
        ),
      ),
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
              WorkoutTimerHeader(
                elapsedNotifier: _elapsedNotifier,
                completedCount: _completedExerciseIds.length,
                totalCount: _exercises.length,
                title: widget.workout.title,
              ),
              Expanded(child: _buildExerciseList()),
              _buildFooter(),
            ],
          ),

          // ── Geri Sayım Overlay — 3… 2… 1… ──
          if (_isCountingDown) _buildCountdownOverlay(),

          // ── Zen Modu: Pause Overlay ──
          if (_isPaused) _buildPauseOverlay(),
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
  // ZEN MODU: PAUSE OVERLAY
  // ═══════════════════════════════════════════════════

  Widget _buildPauseOverlay() {
    return Positioned.fill(
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            color: Colors.black.withOpacity(0.75),
            child: SafeArea(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Spacer(),

                  // ── Pause İkonu ──
                  Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withOpacity(0.08),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.12),
                        width: 2,
                      ),
                    ),
                    child: Icon(
                      Icons.pause_rounded,
                      color: Colors.white.withOpacity(0.9),
                      size: 52,
                    ),
                  ),
                  const SizedBox(height: 24),

                  // ── Başlık ──
                  Text(
                    'ANTRENMAN\nDURAKLATILDI',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.outfit(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: 2,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _formatDuration(_stopwatch.elapsed),
                    style: GoogleFonts.outfit(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Colors.white.withOpacity(0.4),
                    ),
                  ),

                  const Spacer(),

                  // ── DEVAM ET Butonu ──
                  Padding(
                    padding: const EdgeInsets.fromLTRB(32, 0, 32, 40),
                    child: SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton.icon(
                        onPressed: _resume,
                        icon: const Icon(
                          Icons.play_arrow_rounded,
                          size: 24,
                        ),
                        label: Text(
                          'DEVAM ET',
                          style: GoogleFonts.outfit(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: Colors.black,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // EGZERSİZ LİSTESİ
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

  List<Widget> _buildListItems() {
    final items = <Widget>[];
    for (int i = 0; i < _exercises.length; i++) {
      final ews = _exercises[i];
      final exerciseId = ews.exercise.id;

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

      if (i < _exercises.length - 1) {
        items.add(RestDivider(seconds: ews.restSeconds));
      }
    }
    return items;
  }

  // ═══════════════════════════════════════════════════
  // FOOTER — Pause + Tümünü Tamamla + Antrenmanı Bitir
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
              // ── Tümünü Tamamla + Duraklat ──
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    // Pause butonu
                    GestureDetector(
                      onTap: _pause,
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          Icons.pause_rounded,
                          color: Colors.white.withOpacity(0.5),
                          size: 20,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Tümünü Tamamla
                    Expanded(
                      child: Text(
                        'Tümünü Tamamla',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: Colors.white.withOpacity(0.6),
                        ),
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
                  onPressed: _onFinishTap,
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
