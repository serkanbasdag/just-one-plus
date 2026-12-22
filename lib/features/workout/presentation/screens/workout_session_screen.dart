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

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../app/theme/app_text_styles.dart';
import 'package:go_router/go_router.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/extensions/string_extensions.dart';
import '../../../../core/presentation/widgets/cached_image.dart';

import '../../domain/models/workout_session_model.dart';
import '../widgets/data_entry_drawer.dart';
import '../widgets/exercise_list_item.dart';
import '../widgets/workout_timer_header.dart';
import '../widgets/workout_session_bottom_sheet.dart';
import 'workout_summary_screen.dart';

import '../../../../core/services/workout_draft_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/unit_preference_provider.dart';
import '../providers/rest_timer_provider.dart';
import '../widgets/rest_timer_panel.dart';

/// Planlı Antrenman Oturum Ekranı.
class WorkoutSessionScreen extends ConsumerStatefulWidget {
  final WorkoutSessionModel workout;

  const WorkoutSessionScreen({
    super.key,
    required this.workout,
  });

  @override
  ConsumerState<WorkoutSessionScreen> createState() => _WorkoutSessionScreenState();
}

class _WorkoutSessionScreenState extends ConsumerState<WorkoutSessionScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  // ── Geri sayım state ──
  bool _isCountingDown = true;
  int _countdownValue = 3;
  Timer? _countdownTimer;
  late final AnimationController _countdownAnimController;
  late final Animation<double> _countdownScaleAnim;

  // ── Inline Pause ──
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


  // ── Atlanan Egzersizler ──
  final Set<String> _skippedExerciseIds = {};

  // ── Auto-Save Draft ──
  Timer? _autoSaveTimer;
  final _draftService = WorkoutDraftService();

  // ── Draft Restore Offset ──
  /// Draft'tan restore edilen süre offset'i.
  /// Toplam süre: _elapsedOffset + _stopwatch.elapsed
  Duration _elapsedOffset = Duration.zero;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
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

    // ── Draft varsa restore et (countdown'ı atla) ──
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkAndRestoreDraft());
  }

  /// Geri sayım bittiğinde gerçek kronometreyi başlat.
  void _startRealTimer() {
    // Guard: çift çağrıyı önle (race condition koruması)
    if (!_isCountingDown) return;
    setState(() => _isCountingDown = false);
    _stopwatch.start();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        _elapsedNotifier.value = _formatDuration(_elapsedOffset + _stopwatch.elapsed);
      }
    });

    // ── Auto-Save: 30sn periyodik draft kayıt ──
    _autoSaveTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _saveDraft(),
    );
  }

  /// Draft'tan state restore — planlı antrenman recovery.
  ///
  /// İşlem sırası:
  /// 1. Draft'ı SharedPreferences'tan oku
  /// 2. completedExerciseIds, exerciseData, skippedExerciseIds restore et
  /// 3. _elapsedOffset'i set et (süre kaybı önlenir)
  /// 4. Countdown'ı atla, direkt kronometre başlat
  /// 5. Draft'ı temizle (artık state'te yaşıyor)
  Future<void> _checkAndRestoreDraft() async {
    try {
      final draft = await _draftService.loadDraft();
      if (draft == null || !mounted) return;
      if (draft.type != DraftType.planned) return;
      if (draft.isExpired) {
        await _draftService.clearDraft();
        return;
      }

      // ── Süre offset'i restore ──
      _elapsedOffset = Duration(seconds: draft.elapsedSeconds);

      // ── Tamamlanan egzersizler restore ──
      final completedIds = draft.data['completedExerciseIds'] as List<dynamic>?;
      if (completedIds != null) {
        _completedExerciseIds.addAll(completedIds.cast<String>());
      }

      // ── Atlanan egzersizler restore ──
      final skippedIds = draft.data['skippedExerciseIds'] as List<dynamic>?;
      if (skippedIds != null) {
        _skippedExerciseIds.addAll(skippedIds.cast<String>());
      }

      // ── Egzersiz verileri restore ──
      final exerciseDataMap = draft.data['exerciseData'] as Map<String, dynamic>?;
      if (exerciseDataMap != null) {
        for (final entry in exerciseDataMap.entries) {
          final dataMap = entry.value as Map<String, dynamic>;
          _exerciseData[entry.key] = ExerciseEntryResult(
            type: ExerciseInputType.values[dataMap['type'] as int? ?? 0],
            sets: dataMap['sets'] as int? ?? 3,
            primaryValue: dataMap['primaryValue'] as int? ?? 12,
            weight: (dataMap['weight'] as num?)?.toDouble() ?? 20,
          );
        }
      }

      // ── Tümünü Tamamla state'i güncelle ──
      final activeCount = _exercises.length - _skippedExerciseIds.length;
      _allCompleted = activeCount > 0 && _completedExerciseIds.length >= activeCount;

      // ── Draft'ı temizle (artık state'te yaşıyor) ──
      await _draftService.clearDraft();

      // ── Countdown'ı atla, direkt timer'ı başlat ──
      _countdownTimer?.cancel();
      if (_isCountingDown) {
        _startRealTimer();
      }

      if (mounted) setState(() {});
      debugPrint('✅ [DraftRestore] Planned workout restored '
          '(elapsed: ${_elapsedOffset.inSeconds}s, '
          'completed: ${_completedExerciseIds.length}, '
          'skipped: ${_skippedExerciseIds.length})');
    } catch (e) {
      debugPrint('⚠️ [DraftRestore] Error: $e');
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _countdownTimer?.cancel();
    _countdownAnimController.dispose();
    _timer?.cancel();
    _stopwatch.stop();
    _elapsedNotifier.dispose();
    _autoSaveTimer?.cancel();
    WakelockPlus.disable();
    super.dispose();
  }

  // ── Auto-Save Helper ──
  Future<void> _saveDraft() async {
    try {
      if (_isCountingDown || !mounted) return;
      final exerciseDataMap = <String, Map<String, dynamic>>{};
      for (final entry in _exerciseData.entries) {
        exerciseDataMap[entry.key] = {
          'type': entry.value.type.index,
          'sets': entry.value.sets,
          'primaryValue': entry.value.primaryValue,
          'weight': entry.value.weight,
        };
      }
      await _draftService.saveWorkoutDraft(
        type: DraftType.planned,
        workoutName: widget.workout.title,
        elapsedSeconds: (_elapsedOffset + _stopwatch.elapsed).inSeconds,
        workoutJson: widget.workout.toJson(),
        exerciseData: exerciseDataMap,
        completedExerciseIds: _completedExerciseIds,
        skippedExerciseIds: _skippedExerciseIds,
      );
    } catch (e) {
      debugPrint('⚠️ [AutoSave] Draft save error (swallowed): $e');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Arka plandan dönüşte dinlenme sayacını gerçek zamana senkronize et
      ref.read(restTimerProvider.notifier).syncAfterResume();
    }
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
        ref.read(restTimerProvider.notifier).stop();
      } else {
        _completedExerciseIds.add(exerciseId);

        // Dinlenme zamanlayıcısı — son egzersiz değilse otomatik başlat (minimized)
        final index =
            _exercises.indexWhere((e) => e.exercise.id == exerciseId);
        final isLastExercise = index == _exercises.length - 1;
        if (!isLastExercise && index >= 0) {
          final restSeconds = _exercises[index].restSeconds;
          if (restSeconds > 0) {
            ref.read(restTimerProvider.notifier).start(
              expanded: false,
              durationSeconds: restSeconds,
            );
          }
        }
      }
      final activeCount = _exercises.length - _skippedExerciseIds.length;
      _allCompleted = activeCount > 0 && _completedExerciseIds.length >= activeCount;
    });
    _saveDraft(); // Event-driven: set tamamlandığında kaydet
  }

  void _toggleAllComplete(bool value) {
    setState(() {
      _allCompleted = value;
      if (value) {
        for (final ews in _exercises) {
          // Atlanan egzersizleri tamamlananlar listesine ekleme
          if (!_skippedExerciseIds.contains(ews.exercise.id)) {
            _completedExerciseIds.add(ews.exercise.id);
          }
        }
        ref.read(restTimerProvider.notifier).stop();
      } else {
        _completedExerciseIds.clear();
        ref.read(restTimerProvider.notifier).stop();
      }
    });
  }

  // ── Inline Pause / Resume ──
  void _pause() {
    _stopwatch.stop();
    setState(() => _isPaused = true);
  }

  void _resume() {
    _stopwatch.start();
    setState(() => _isPaused = false);
  }

  void _togglePause() {
    if (_isPaused) {
      _resume();
    } else {
      _pause();
    }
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
      weightUnit: ref.read(weightUnitProvider),
      distanceUnit: ref.read(distanceUnitProvider),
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
    final activeCount = _exercises.length - _skippedExerciseIds.length;
    final allDone =
        activeCount > 0 && _completedExerciseIds.length >= activeCount;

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
    if (!_isPaused) _pause(); // Inline pause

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
                  color: const Color(0xFFE53935).withValues(alpha: 0.1),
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
                style: AppTextStyles.outfit22w800.copyWith(
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 8),

              // ── Açıklama ──
              Text(
                'Tüm egzersizleri tamamlamadan\nantrenmanı bitiriyorsun.',
                textAlign: TextAlign.center,
                style: AppTextStyles.inter14w400.copyWith(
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
                    style: AppTextStyles.outfit14w700,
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
                    if (!_isPaused) _pause();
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
                    style: AppTextStyles.outfit14w700,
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
                    // ── State'i tamamen temizle, backend'e hiçbir şey gönderme ──
                    _timer?.cancel();
                    _stopwatch.stop();
                    ref.read(restTimerProvider.notifier).stop();
                    _completedExerciseIds.clear();
                    _exerciseData.clear();
                    _draftService.clearDraft(); // Kaydetmeden çıkış → draft temizle
                    if (!mounted) return; // Guard: disposed context crash önlendi
                    context.pop();
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFE53935),
                    side: BorderSide(
                      color: const Color(0xFFE53935).withValues(alpha: 0.4),
                      width: 1.5,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    'KAYDETMEDEN ÇIK',
                    style: AppTextStyles.outfit14w700,
                  ),
                ),
              ),
              const SizedBox(height: 6),

              // ── 4. Vazgeç (Gri Text) ──
              TextButton(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  _resume();
                },
                child: Text(
                  'Vazgeç',
                  style: AppTextStyles.inter14w500.copyWith(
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
    // NOT: clearDraft() burada ÇAĞIRILMAZ — Summary ekranında
    // kullanıcı "Kaydet" diyene kadar draft yaşar.
    _stopwatch.stop();
    _timer?.cancel();
    _autoSaveTimer?.cancel(); // Auto-save'i durdur — artık gerek yok
    ref.read(restTimerProvider.notifier).stop();

    final elapsed = _formatDuration(_elapsedOffset + _stopwatch.elapsed);
    // ── Atlanan egzersizleri filtrele ──
    final filteredCompletedIds = Set<String>.from(_completedExerciseIds)
      ..removeAll(_skippedExerciseIds);
    final filteredExerciseData = Map<String, ExerciseEntryResult>.from(_exerciseData)
      ..removeWhere((key, _) => _skippedExerciseIds.contains(key));
    final completedCount = filteredCompletedIds.length;
    final totalCount = _exercises.length;
    final tonaj = _totalVolume;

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
              color: Colors.white.withValues(alpha: 0.06),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFE53935).withValues(alpha: 0.15),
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
                      color: const Color(0xFFE53935).withValues(alpha: 0.4),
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
                style: AppTextStyles.outfit24w800,
              ),
              const SizedBox(height: 4),
              Text(
                widget.workout.title,
                style: AppTextStyles.inter14w400.copyWith(
                  color: Colors.white.withValues(alpha: 0.4),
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
                    label: 'AĞIRLIK',
                    value: '${tonaj.toStringAsFixed(0)} Kg',
                  ),
                ],
              ),
              const SizedBox(height: 28),

              // ── ANTRENMANI BİTİR (Kırmızı) ──
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    if (!mounted) return; // Guard: disposed context crash önlendi
                    // Özet ekranına yönlendir (atlanan egzersizler filtrelenmiş)
                    context.pushReplacement(
                      '/workout-summary',
                      extra: WorkoutSummaryData(
                        workout: widget.workout,
                        elapsed: _elapsedOffset + _stopwatch.elapsed,
                        completedExerciseIds: filteredCompletedIds,
                        exerciseData: filteredExerciseData,
                        skippedExerciseIds: Set<String>.from(_skippedExerciseIds),
                      ),
                    );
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
                    style: AppTextStyles.outfit16w700,
                  ),
                ),
              ),
              // ── ANTRENMANA DÖN ──
              SizedBox(
                width: double.infinity,
                height: 48,
                child: TextButton(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    // Timer & state'i yeniden başlat
                    _stopwatch.start();
                    _timer = Timer.periodic(
                      const Duration(seconds: 1),
                      (_) {
                        if (mounted) {
                          _elapsedNotifier.value = _formatDuration(
                            _elapsedOffset + _stopwatch.elapsed,
                          );
                        }
                      },
                    );
                    _autoSaveTimer = Timer.periodic(
                      const Duration(seconds: 30),
                      (_) => _saveDraft(),
                    );
                  },
                  child: Text(
                    'Antrenmana Dön',
                    style: AppTextStyles.inter14w500.copyWith(
                      color: Colors.white.withValues(alpha: 0.5),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),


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
          color: Colors.white.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.06),
            width: 1,
          ),
        ),
        child: Column(
          children: [
            Icon(icon, color: const Color(0xFFE53935), size: 20),
            const SizedBox(height: 6),
            Text(
              value,
              style: AppTextStyles.outfit16w700.copyWith(
                fontWeight: FontWeight.w800,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: AppTextStyles.inter10w600.copyWith(
                fontSize: 9,
                color: Colors.white.withValues(alpha: 0.35),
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
    final restState = ref.watch(restTimerProvider);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          // Panel expanded ise → sadece küçült, sayfadan çıkma
          if (restState.isRunning && restState.isExpanded) {
            ref.read(restTimerProvider.notifier).minimize();
            return;
          }
          if (!_isPaused && !_isCountingDown) {
            _pause();
          }
        }
      },
      child: Scaffold(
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
                  isPaused: _isPaused,
                  onTogglePause: _togglePause,
                ),
                Expanded(child: _buildExerciseList()),
                _buildFooter(),
              ],
            ),

            // ── Dinlenme Zamanlayıcısı Paneli ──
            const RestTimerPanel(bottomPadding: 0),

            // ── Geri Sayım Overlay — 3… 2… 1… ──
            if (_isCountingDown) _buildCountdownOverlay(),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // GERİ SAYIM OVERLAY
  // ═══════════════════════════════════════════════════

  Widget _buildCountdownOverlay() {
    return Container(
      color: Colors.black.withValues(alpha: 0.92),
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
                  color: const Color(0xFFE53935).withValues(alpha: 0.3),
                  blurRadius: 40,
                  spreadRadius: 8,
                ),
              ],
            ),
            child: Center(
              child: Text(
                '$_countdownValue',
                style: AppTextStyles.outfit28w800.copyWith(
                  fontSize: 64,
                  fontWeight: FontWeight.w900,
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
      final isSkipped = _skippedExerciseIds.contains(exerciseId);

      if (isSkipped) {
        // ── Atlanmış Egzersiz Kartı ──
        items.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 2),
            child: _buildSkippedCard(ews, exerciseId),
          ),
        );
      } else {
        // ── Normal Egzersiz Kartı — Sağa kaydırarak atlama ──
        items.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 2),
            child: Dismissible(
              key: ValueKey('skip_$exerciseId'),
              direction: DismissDirection.startToEnd,
              confirmDismiss: (_) async {
                HapticFeedback.mediumImpact();
                setState(() {
                  _skippedExerciseIds.add(exerciseId);
                  _completedExerciseIds.remove(exerciseId);
                  ref.read(restTimerProvider.notifier).stop();
                  final activeCount = _exercises.length - _skippedExerciseIds.length;
                  _allCompleted = activeCount > 0 && _completedExerciseIds.length >= activeCount;
                });
                return false;
              },
              background: Container(
                decoration: BoxDecoration(
                  color: AppColors.info,
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.only(left: 24),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.skip_next_rounded, color: Colors.white, size: 28),
                    const SizedBox(width: 8),
                    Text(
                      'Atla',
                      style: AppTextStyles.outfit16w700,
                    ),
                  ],
                ),
              ),
              child: ExerciseListItem(
                exerciseWithSets: ews,
                isCompleted: _completedExerciseIds.contains(exerciseId),
                entryData: _exerciseData[exerciseId],
                onToggleComplete: () => _toggleComplete(exerciseId),
                onTapBody: () => _openBottomSheet(i),
              ),
            ),
          ),
        );
      }

      if (i < _exercises.length - 1) {
        items.add(RestDivider(seconds: ews.restSeconds));
      }
    }
    return items;
  }

  // ═══════════════════════════════════════════════════
  // ATLANMIŞ EGZERSİZ KARTI — Geri Alınabilir (Undo)
  // ═══════════════════════════════════════════════════

  Widget _buildSkippedCard(ExerciseWithSets ews, String exerciseId) {
    final exercise = ews.exercise;
    final hasImage = exercise.safeImageUrl != null;

    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        setState(() {
          _skippedExerciseIds.remove(exerciseId);
          final activeCount = _exercises.length - _skippedExerciseIds.length;
          _allCompleted = activeCount > 0 && _completedExerciseIds.length >= activeCount;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
        decoration: BoxDecoration(
          color: AppColors.info.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: AppColors.info.withValues(alpha: 0.2),
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            // ── Sol: Egzersiz görseli (soluk) ──
            Opacity(
              opacity: 0.35,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  width: 44,
                  height: 44,
                  color: Colors.black.withValues(alpha: 0.05),
                  child: hasImage
                      ? CachedImage(
                          imageUrl: exercise.safeImageUrl!,
                          width: 44,
                          height: 44,
                          fit: BoxFit.cover,
                        )
                      : Icon(
                          Icons.fitness_center_rounded,
                          color: Colors.black.withValues(alpha: 0.25),
                          size: 18,
                        ),
                ),
              ),
            ),
            const SizedBox(width: 10),

            // ── Orta: İsim (çizgili) + "Atlandı" badge ──
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    exercise.name.toTitleCase,
                    style: AppTextStyles.outfit14w700.copyWith(
                      fontSize: 14.5,
                      color: Colors.white.withValues(alpha: 0.35),
                      decoration: TextDecoration.lineThrough,
                      decorationColor: Colors.white.withValues(alpha: 0.25),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.info.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'Atlandı',
                      style: AppTextStyles.inter11w600.copyWith(
                        color: AppColors.info,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ── Sağ: Geri al ikonu ──
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.undo_rounded,
                color: AppColors.info.withValues(alpha: 0.7),
                size: 18,
              ),
            ),
          ],
        ),
      ),
    );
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
              // ── Tümünü Tamamla ──
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Tümünü Tamamla
                    Expanded(
                      child: Text(
                        'Tümünü Tamamla',
                        style: AppTextStyles.inter14w500.copyWith(
                          color: Colors.white.withValues(alpha: 0.6),
                        ),
                      ),
                    ),
                    CupertinoSwitch(
                      value: _allCompleted,
                      onChanged: _toggleAllComplete,
                      activeTrackColor: const Color(0xFFE53935),
                    ),
                  ],
                ),
              ),

              // ── Split Butonlar ──
              Row(
                children: [
                  // ── Sol: Dinlenme Başlat ──
                  Expanded(
                    child: SizedBox(
                      height: 52,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          HapticFeedback.lightImpact();
                          final restState = ref.read(restTimerProvider);
                          if (restState.isRunning) {
                            ref.read(restTimerProvider.notifier).expand();
                          } else {
                            ref.read(restTimerProvider.notifier).start(expanded: true);
                          }
                        },
                        icon: const Icon(Icons.bedtime_rounded, size: 18),
                        label: Text(
                          'Dinlenme',
                          style: AppTextStyles.outfit15w700,
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF26A69A),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  // ── Sağ: Antrenmanı Bitir ──
                  Expanded(
                    child: SizedBox(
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
                          'Bitir',
                          style: AppTextStyles.outfit15w700,
                        ),
                      ),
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
}
