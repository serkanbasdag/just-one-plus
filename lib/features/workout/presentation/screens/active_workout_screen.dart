// ─────────────────────────────────────────────────────
// Just One+ — Aktif Antrenman Kokpiti (v3 — White Card UI)
// Beyaz egzersiz kartları, swipe-to-delete,
// smart data drawer ile stepper veri girişi.
// ─────────────────────────────────────────────────────

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../app/theme/app_text_styles.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/router.dart';
import '../../../../core/extensions/string_extensions.dart';
import '../../domain/models/exercise_model.dart';
import '../../domain/models/workout_session_model.dart';
import '../../domain/models/workout_set_model.dart';
import '../../data/local_workout_repository.dart';
import '../screens/workout_summary_screen.dart';
import '../widgets/exercise_selection_sheet.dart';
import '../widgets/data_entry_drawer.dart';
import '../providers/rest_timer_provider.dart';
import '../widgets/rest_timer_panel.dart';
import '../../../../core/services/workout_draft_service.dart';
import '../../../../core/providers/unit_preference_provider.dart';
import '../../../../core/utils/unit_converter.dart';

/// Aktif Antrenman Kokpiti — Beyaz kart tabanlı performans ekranı.
class ActiveWorkoutScreen extends ConsumerStatefulWidget {
  const ActiveWorkoutScreen({super.key});

  @override
  ConsumerState<ActiveWorkoutScreen> createState() => _ActiveWorkoutScreenState();
}

class _ActiveWorkoutScreenState extends ConsumerState<ActiveWorkoutScreen> {
  // ── Kronometre (Timestamp tabanlı) ──
  DateTime _workoutStartTime = DateTime.now();
  Duration _totalPausedDuration = Duration.zero;
  DateTime? _pauseStartTime;
  late final Timer _timer;
  String _elapsedTime = '00:00:00';

  // ── Pause/Resume ──
  bool _isPaused = false;

  // ── Toplam ağırlık ──
  double _totalVolume = 0;

  // ── Antrenman bilgileri ──
  String _workoutName = '${_dayName()} Antrenmanı';
  String _workoutNote = '';

  // ── Müzik çalar state ──
  // ── Offline/Sync ──
  final LocalWorkoutRepository _localRepo = LocalWorkoutRepository();
  bool get _isOnline => _localRepo.isOnline;

  // ── Eklenen egzersizler (boş başlar) ──
  final List<_ExerciseEntry> _exercises = [];

  // ── Auto-Save Draft ──
  Timer? _autoSaveTimer;
  final _draftService = WorkoutDraftService();

  static String _dayName() {
    const days = ['Pazartesi', 'Salı', 'Çarşamba', 'Perşembe', 'Cuma', 'Cumartesi', 'Pazar'];
    return days[DateTime.now().weekday - 1];
  }

  /// Geçen süreyi hesaplar (paused durum dahil).
  Duration get _currentElapsed {
    final total = DateTime.now().difference(_workoutStartTime);
    final paused = _totalPausedDuration +
        (_isPaused && _pauseStartTime != null
            ? DateTime.now().difference(_pauseStartTime!)
            : Duration.zero);
    final elapsed = total - paused;
    return elapsed.isNegative ? Duration.zero : elapsed;
  }

  @override
  void initState() {
    super.initState();
    _workoutStartTime = DateTime.now();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && !_isPaused) {
        setState(() {
          _elapsedTime = _formatDuration(_currentElapsed);
        });
      }
    });
    // ── Draft varsa restore et ──
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkAndRestoreDraft());
    // ── Auto-Save: 30sn periyodik draft kayıt ──
    _autoSaveTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _saveDraft(),
    );
  }

  @override
  void dispose() {
    _autoSaveTimer?.cancel();
    _autoSaveTimer = null;
    _timer.cancel();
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
        weightUnit: ref.read(weightUnitProvider),
        distanceUnit: ref.read(distanceUnitProvider),
      );

      // İptal koruması: Kaydet'e basılmadıysa egzersizi ekleme
      if (result == null) return;

      entry.data = result;
      setState(() {
        _exercises.add(entry);
        _recalculateVolume();
      });
      _saveDraft(); // Event-driven: egzersiz eklendiğinde kaydet
    }
  }

  // ── Data drawer aç (düzenle/kopyala) ──
  Future<void> _openDataDrawer(int index) async {
    final entry = _exercises[index];
    final result = await showDataEntryDrawer(
      context,
      exerciseName: entry.exercise.name,
      currentData: entry.data,
      weightUnit: ref.read(weightUnitProvider),
      distanceUnit: ref.read(distanceUnitProvider),
    );

    if (result != null && mounted) {
      setState(() {
        entry.data = result;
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
      if (entry.data != null && !entry.isSkipped &&
          entry.data!.type == ExerciseInputType.reps) {
        _totalVolume += entry.data!.sets * entry.data!.primaryValue * entry.data!.weight;
      }
    }
  }

  // ── Auto-Save Helper ──
  Future<void> _saveDraft() async {
    try {
      if (!mounted) return;
      final exercisesList = _exercises.map((e) => {
        'exerciseId': e.exercise.id,
        'exerciseName': e.exercise.name,
        'thumbnailUrl': e.exercise.thumbnailUrl,
        'isSkipped': e.isSkipped,
        if (e.data != null) 'data': {
          'type': e.data!.type.index,
          'sets': e.data!.sets,
          'primaryValue': e.data!.primaryValue,
          'weight': e.data!.weight,
        },
      }).toList();
      await _draftService.saveWorkoutDraft(
        type: DraftType.free,
        workoutName: _workoutName,
        elapsedSeconds: _currentElapsed.inSeconds,
        exercises: exercisesList,
        workoutNote: _workoutNote,
        startTime: _workoutStartTime,
        totalPausedMs: _totalPausedDuration.inMilliseconds +
            (_isPaused && _pauseStartTime != null
                ? DateTime.now().difference(_pauseStartTime!).inMilliseconds
                : 0),
        isPaused: _isPaused,
      );
    } catch (e) {
      debugPrint('⚠️ [AutoSave] Draft save error (swallowed): $e');
    }
  }

  // ── Draft'tan Restore ──
  Future<void> _checkAndRestoreDraft() async {
    try {
      final draft = await _draftService.loadDraft();
      if (draft == null || !mounted) return;
      if (draft.type != DraftType.free) return;
      if (draft.isExpired) {
        await _draftService.clearDraft();
        return;
      }

      // ── Zamanlama restore ──
      final startTimeStr = draft.data['startTime'] as String?;
      final totalPausedMs = draft.data['totalPausedMs'] as int? ?? 0;
      final wasPaused = draft.data['isPaused'] as bool? ?? false;

      if (startTimeStr != null) {
        _workoutStartTime = DateTime.parse(startTimeStr);
        _totalPausedDuration = Duration(milliseconds: totalPausedMs);

        if (wasPaused) {
          // Pause durumunda kill edilmiş — paused olarak devam et
          _isPaused = true;
          _pauseStartTime = DateTime.now();
          _elapsedTime = _formatDuration(
            Duration(seconds: draft.elapsedSeconds),
          );
        } else {
          // Çalışır durumdayken kill edilmiş — süre devam eder
          _elapsedTime = _formatDuration(_currentElapsed);
        }
      } else {
        // Eski format draft (startTime yok) — elapsedSeconds'tan restore
        _workoutStartTime = DateTime.now().subtract(
          Duration(seconds: draft.elapsedSeconds),
        );
        _totalPausedDuration = Duration.zero;
        _elapsedTime = _formatDuration(_currentElapsed);
      }

      // ── Antrenman bilgileri restore ──
      _workoutName = draft.displayName;
      final note = draft.data['workoutNote'] as String?;
      if (note != null) _workoutNote = note;

      // ── Egzersiz listesi restore ──
      final exercisesList = draft.data['exercises'] as List<dynamic>?;
      if (exercisesList != null) {
        for (final exJson in exercisesList) {
          final map = exJson as Map<String, dynamic>;
          final model = ExerciseModel(
            id: map['exerciseId'] as String? ?? '',
            name: map['exerciseName'] as String? ?? '',
            target: '',
            equipment: '',
            thumbnailUrl: map['thumbnailUrl'] as String?,
          );
          final entry = _ExerciseEntry(exercise: model);
          entry.isSkipped = map['isSkipped'] as bool? ?? false;

          final dataMap = map['data'] as Map<String, dynamic>?;
          if (dataMap != null) {
            entry.data = ExerciseEntryResult(
              type: ExerciseInputType.values[dataMap['type'] as int? ?? 0],
              sets: dataMap['sets'] as int? ?? 3,
              primaryValue: dataMap['primaryValue'] as int? ?? 12,
              weight: (dataMap['weight'] as num?)?.toDouble() ?? 20,
            );
          }
          _exercises.add(entry);
        }
        _recalculateVolume();
      }

      // ── Draft'ı temizle (artık state'te yaşıyor) ──
      await _draftService.clearDraft();

      if (mounted) setState(() {});
    } catch (e) {
      debugPrint('⚠️ [DraftRestore] Error: $e');
    }
  }

  void _finishWorkout() {
    // NOT: clearDraft() burada ÇAĞIRILMAZ — Summary ekranında
    // kullanıcı "Kaydet" diyene kadar draft yaşar.
    ref.read(restTimerProvider.notifier).stop();
    _timer.cancel();

    // ── Tüm egzersizleri (atlanan dahil) WorkoutSessionModel'e dönüştür ──
    final exercisesWithSets = _exercises.map((entry) {
      final ex = entry.exercise;
      final data = entry.data;

      // ExerciseEntryResult → WorkoutSetModel listesi
      final sets = <WorkoutSetModel>[];
      if (data != null && !entry.isSkipped) {
        for (int i = 0; i < data.sets; i++) {
          sets.add(WorkoutSetModel(
            id: '${ex.id}_set_${i + 1}',
            setNumber: i + 1,
            weight: data.weight,
            reps: data.primaryValue,
            isCompleted: true,
          ));
        }
      }

      return ExerciseWithSets(
        exercise: ex,
        sets: sets,
        restSeconds: 0,
      );
    }).toList();

    final elapsed = _currentElapsed;

    final session = WorkoutSessionModel(
      id: 'free_${DateTime.now().millisecondsSinceEpoch}',
      title: _workoutName.isNotEmpty ? _workoutName : 'Serbest Antrenman',
      subtitle: _workoutNote,
      totalVolume: _totalVolume,
      estimatedMinutes: elapsed.inMinutes,
      difficulty: 'Serbest',
      exercises: exercisesWithSets,
      isFromTrainer: false,
      startTime: _workoutStartTime,
      endTime: DateTime.now(),
    );

    // ── Tamamlanan egzersiz ID'leri (atlananlar hariç, sadece aktif + data'sı olanlar) ──
    final completedIds = <String>{};
    final exerciseData = <String, ExerciseEntryResult>{};
    final skippedIds = <String>{};
    for (final entry in _exercises) {
      if (entry.isSkipped) {
        skippedIds.add(entry.exercise.id);
      } else if (entry.data != null) {
        completedIds.add(entry.exercise.id);
        exerciseData[entry.exercise.id] = entry.data!;
      }
    }

    final summaryData = WorkoutSummaryData(
      workout: session,
      elapsed: elapsed,
      completedExerciseIds: completedIds,
      exerciseData: exerciseData,
      skippedExerciseIds: skippedIds,
    );

    // ── WorkoutSummaryScreen'e yönlendir (pushReplacement) ──
    if (mounted) {
      context.pushReplacement(AppRoutes.workoutSummary, extra: summaryData);
    }
  }

  // ═══════════════════════════════════════════════════
  // ANTRENMANI BİTİR — ONAY MODALI
  // ═══════════════════════════════════════════════════

  void _onFinishTap() {
    if (_exercises.isEmpty) {
      // Egzersiz yokken doğrudan çık
      _showFinishConfirmDialog();
      return;
    }
    _showFinishConfirmDialog();
  }

  void _showFinishConfirmDialog() {
    if (!_isPaused) _pause();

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
                'Antrenmanını bitirmek\nistediğine emin misin?',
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
                    _finishWorkout();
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

              // ── 2. KAYDETMEDEN ÇIK (Kırmızı Outlined) ──
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    _timer.cancel();
                    ref.read(restTimerProvider.notifier).stop();
                    _exercises.clear();
                    _draftService.clearDraft();
                    if (!mounted) return;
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

              // ── 3. Vazgeç (Gri Text) ──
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
  // PAUSE / RESUME / DİNLENME SAYACI
  // ═══════════════════════════════════════════════════

  void _togglePause() {
    if (_isPaused) {
      _resume();
    } else {
      _pause();
    }
  }

  void _pause() {
    _pauseStartTime = DateTime.now();
    setState(() => _isPaused = true);
  }

  void _resume() {
    // ── Duraklatma süresini biriktir ──
    if (_pauseStartTime != null) {
      _totalPausedDuration += DateTime.now().difference(_pauseStartTime!);
      _pauseStartTime = null;
    }
    setState(() => _isPaused = false);
  }

  // ═══════════════════════════════════════════════════
  // BUILD
  // ═══════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    final weightUnit = ref.watch(weightUnitProvider);
    final distanceUnit = ref.watch(distanceUnitProvider);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          // Panel expanded ise → sadece küçült, sayfadan çıkma
          final restState = ref.read(restTimerProvider);
          if (restState.isRunning && restState.isExpanded) {
            ref.read(restTimerProvider.notifier).minimize();
            return;
          }
          _showFinishConfirmDialog();
        }
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            Column(
              children: [
                _buildStickyHeader(weightUnit),
                Expanded(
                  child: _exercises.isEmpty
                      ? _buildEmptyState()
                      : _buildExerciseList(weightUnit, distanceUnit),
                ),
                _buildFooter(),
              ],
            ),
            // ── Dinlenme Zamanlayıcısı Paneli ──
            const RestTimerPanel(bottomPadding: 0),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // STICKY HEADER — Başlık + Kronometre + Ağırlık
  // ═══════════════════════════════════════════════════

  Widget _buildStickyHeader(String weightUnit) {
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
                      style: AppTextStyles.outfit18w700,
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: _showEditDrawer,
                    child: Icon(
                      Icons.edit_outlined,
                      color: AppColors.primary.withValues(alpha: 0.45),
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
                        ? AppColors.primary.withValues(alpha: 0.45)
                        : Colors.red.withValues(alpha: 0.6),
                    size: 16,
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // ── Alt: Kronometre (sol) + Dinlenme/Ağırlık (sağ) ──
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Kronometre — Tıklanabilir Pause/Resume
                  Expanded(
                    flex: 3,
                    child: GestureDetector(
                      onTap: _togglePause,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                'SÜRE',
                                style: AppTextStyles.inter10w600.copyWith(
                                  color: AppColors.primary.withValues(alpha: 0.4),
                                ),
                              ),
                              if (_isPaused) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFE53935).withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    'DURAKLADI',
                                    style: AppTextStyles.inter11w600.copyWith(
                                      fontSize: 8,
                                      fontWeight: FontWeight.w700,
                                      color: const Color(0xFFE53935),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 2),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Row(
                              children: [
                                Icon(
                                  _isPaused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                                  color: _isPaused
                                      ? const Color(0xFFE53935)
                                      : Colors.white.withValues(alpha: 0.3),
                                  size: 20,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  _elapsedTime,
                                  style: AppTextStyles.outfit22w800.copyWith(
                                    color: _isPaused
                                        ? Colors.white.withValues(alpha: 0.5)
                                        : Colors.white,
                                    letterSpacing: 2,
                                    height: 1.0,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Ağırlık — flex:3
                  Expanded(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          'AĞIRLIK',
                          style: AppTextStyles.inter10w600.copyWith(
                            color: AppColors.primary.withValues(alpha: 0.4),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          UnitConverter.formatVolume(_totalVolume, weightUnit),
                          style: AppTextStyles.outfit22w800,
                        ),
                      ],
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
  // ANTRENMAN BİLGİLERİ DRAWER
  // ═══════════════════════════════════════════════════

  void _showEditDrawer() {
    showModalBottomSheet<Map<String, String>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _WorkoutEditSheet(
        initialName: _workoutName,
        initialNote: _workoutNote,
      ),
    ).then((result) {
      if (result == null) return;
      // setState'i bir sonraki frame'e ertele —
      // pop() ile .then() aynı micro-task'te çalışır,
      // sheet widget ağacı henüz temizlenmemiş olabilir.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() {
            _workoutName = result['name']!.isEmpty
                ? '${_dayName()} Antrenmanı'
                : result['name']!;
            _workoutNote = result['note']!;
          });
        }
      });
    });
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
              color: AppColors.primary.withValues(alpha: 0.15),
            ),
            const SizedBox(height: 20),
            Text(
              'İlk egzersizini ekleyerek\nbaşla',
              textAlign: TextAlign.center,
              style: AppTextStyles.outfit20w600.copyWith(
                color: AppColors.primary.withValues(alpha: 0.35),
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

  Widget _buildExerciseList(String weightUnit, String distanceUnit) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          // Egzersiz kartları
          ...List.generate(_exercises.length, (i) {
            final entry = _exercises[i];
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _buildDismissibleCard(entry, i, weightUnit, distanceUnit),
            );
          }),
          const SizedBox(height: 12),
          _buildAddExerciseButton(),
        ],
      ),
    );
  }


  // ═══════════════════════════════════════════════════
  // DISMISSIBLE CARD — Sağa kaydırarak silme
  // ═══════════════════════════════════════════════════

  Widget _buildDismissibleCard(_ExerciseEntry entry, int index, String weightUnit, String distanceUnit) {
    // ── Atlanmış Egzersiz ──
    if (entry.isSkipped) {
      return _buildSkippedCard(entry, index);
    }

    return Dismissible(
      key: ValueKey('${entry.exercise.id}_$index'),
      direction: DismissDirection.horizontal,
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          // Sağa kaydırma → Atla
          HapticFeedback.mediumImpact();
          setState(() {
            entry.isSkipped = true;
            _recalculateVolume();
          });
          return false;
        } else {
          // Sola kaydırma → Sil
          return true;
        }
      },
      onDismissed: (_) => _removeExercise(index),
      // Sağa → Skip arka planı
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
      // Sola → Sil arka planı
      secondaryBackground: Container(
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
      child: _buildWhiteCard(entry, index, weightUnit, distanceUnit),
    );
  }

  // ═══════════════════════════════════════════════════
  // ATLANMIŞ EGZERSİZ KARTI — Geri Alınabilir (Undo)
  // ═══════════════════════════════════════════════════

  Widget _buildSkippedCard(_ExerciseEntry entry, int index) {
    final exercise = entry.exercise;

    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        setState(() {
          entry.isSkipped = false;
          _recalculateVolume();
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.all(16),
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
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: exercise.safeImageUrl != null
                      ? CachedNetworkImage(
                          memCacheWidth: 600, fadeInDuration: Duration.zero, fadeOutDuration: Duration.zero, placeholderFadeInDuration: Duration.zero,
                          imageUrl: exercise.safeImageUrl!,
                          width: 52,
                          height: 52,
                          fit: BoxFit.cover,
                          errorWidget: (_, __, ___) => Icon(
                            Icons.fitness_center_rounded,
                            color: Colors.black.withValues(alpha: 0.4),
                            size: 22,
                          ),
                        )
                      : Icon(
                          Icons.fitness_center_rounded,
                          color: Colors.black.withValues(alpha: 0.4),
                          size: 22,
                        ),
                ),
              ),
            ),
            const SizedBox(width: 14),

            // ── Orta: İsim (çizgili) + "Atlandı" badge ──
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    exercise.name.toTitleCase,
                    style: AppTextStyles.outfit16w700.copyWith(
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
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(10),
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
  // BEYAZ KART — Premium egzersiz kartı
  // ═══════════════════════════════════════════════════

  Widget _buildWhiteCard(_ExerciseEntry entry, int index, String weightUnit, String distanceUnit) {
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
              color: Colors.white.withValues(alpha: 0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // ── Sol: Egzersiz görseli ──
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: exercise.safeImageUrl != null
                    ? CachedNetworkImage(
                        memCacheWidth: 600, fadeInDuration: Duration.zero, fadeOutDuration: Duration.zero, placeholderFadeInDuration: Duration.zero,
                        imageUrl: exercise.safeImageUrl!,
                        width: 52,
                        height: 52,
                        fit: BoxFit.cover,
                        placeholder: (_, __) => Icon(
                          Icons.fitness_center_rounded,
                          color: Colors.black.withValues(alpha: 0.4),
                          size: 22,
                        ),
                        errorWidget: (_, __, ___) => Icon(
                          Icons.fitness_center_rounded,
                          color: Colors.black.withValues(alpha: 0.4),
                          size: 22,
                        ),
                      )
                    : Icon(
                        Icons.fitness_center_rounded,
                        color: Colors.black.withValues(alpha: 0.4),
                        size: 22,
                      ),
              ),
            ),
            const SizedBox(width: 14),

            // ── Orta: İsim + Özet bilgi ──
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    exercise.name.toTitleCase,
                    style: AppTextStyles.outfit16w700.copyWith(
                      color: Colors.black,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    data != null ? _getSummaryText(data, weightUnit, distanceUnit) : 'Veri girmek için dokun',
                    style: AppTextStyles.inter13w500.copyWith(
                      fontWeight: data != null
                          ? FontWeight.w600
                          : FontWeight.w400,
                      color: data != null
                          ? Colors.black.withValues(alpha: 0.7)
                          : Colors.black.withValues(alpha: 0.35),
                    ),
                  ),
                ],
              ),
            ),

            // ── Sağ: Düzenle ikonu ──
            GestureDetector(
              onTap: () => _openDataDrawer(index),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.edit_rounded,
                  color: Colors.black.withValues(alpha: 0.4),
                  size: 18,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getSummaryText(ExerciseEntryResult data, String weightUnit, String distanceUnit) {
    switch (data.type) {
      case ExerciseInputType.reps:
        final weightStr = UnitConverter.formatWeightCompact(data.weight, weightUnit);
        return '${data.sets} set × ${data.primaryValue} tekrar | $weightStr ${UnitConverter.weightLabel(weightUnit)}';
      case ExerciseInputType.duration:
        final min = data.primaryValue ~/ 60;
        final sec = data.primaryValue % 60;
        return '${data.sets} set × ${min.toString().padLeft(2, '0')}:${sec.toString().padLeft(2, '0')}';
      case ExerciseInputType.distance:
        return '${data.sets} set × ${UnitConverter.formatDistance(data.primaryValue.toDouble(), distanceUnit)}';
    }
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
          style: AppTextStyles.outfit15w600,
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          side: BorderSide(
            color: AppColors.primary.withValues(alpha: 0.3),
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
          child: Row(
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
  bool isSkipped = false;

  _ExerciseEntry({required this.exercise});
}

// ═══════════════════════════════════════════════════
// ANTRENMAN BİLGİLERİ EDIT SHEET
// Controller lifecycle'ı framework tarafından yönetilir:
// initState → create, dispose → cleanup (animasyon sonrası).
// ═══════════════════════════════════════════════════

class _WorkoutEditSheet extends StatefulWidget {
  final String initialName;
  final String initialNote;

  const _WorkoutEditSheet({
    required this.initialName,
    required this.initialNote,
  });

  @override
  State<_WorkoutEditSheet> createState() => _WorkoutEditSheetState();
}

class _WorkoutEditSheetState extends State<_WorkoutEditSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _noteController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName);
    _noteController = TextEditingController(text: widget.initialNote);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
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
                  color: Colors.black.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Text(
              'Antrenman Bilgileri',
              style: AppTextStyles.outfit22w700.copyWith(
                color: Colors.black,
              ),
            ),
            const SizedBox(height: 24),

            // İsim alanı
            Text(
              'Antrenman İsmi',
              style: AppTextStyles.inter12w500.copyWith(
                color: Colors.black54,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _nameController,
              style: AppTextStyles.outfit16w600.copyWith(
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
              style: AppTextStyles.inter12w500.copyWith(
                color: Colors.black54,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _noteController,
              maxLines: 4,
              style: AppTextStyles.inter14w400.copyWith(
                color: Colors.black87,
              ),
              decoration: InputDecoration(
                filled: true,
                fillColor: Colors.white,
                hintText: 'Antrenman hakkında notlarını yaz...',
                hintStyle: AppTextStyles.inter14w400.copyWith(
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
                  final name = _nameController.text.trim();
                  final note = _noteController.text;

                  // Klavyeyi kapat — MediaQuery.viewInsets değişiminin
                  // pop animasyonuyla çakışmasını önler.
                  FocusManager.instance.primaryFocus?.unfocus();

                  // Sonucu pop ile döndür. Controller'lar burada
                  // dispose edilMEZ — framework, widget ağaçtan
                  // kaldırıldıktan sonra dispose() çağıracak.
                  Navigator.of(context).pop(<String, String>{
                    'name': name,
                    'note': note,
                  });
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
                  style: AppTextStyles.outfit16w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
