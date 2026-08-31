// ─────────────────────────────────────────────────────
// Just One+ — Antrenman Serisi Ekranı (Dark Theme)
// Supabase workout_exercises verisi Riverpod ile çekilir.
// Fallback olarak eski mock map formatını da destekler.
// ─── Assigned Mode: Aynı read-only UI, farklı veri kaynağı ───
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/router.dart';
import '../../../../shared/widgets/just_plus_loader_widget.dart';

import '../../data/repositories/workout_repository.dart';
import '../../data/models/workout_exercise_model.dart';
import '../../data/models/assigned_workout_exercise_model.dart';
import '../../domain/models/exercise_model.dart';
import '../../domain/models/workout_session_model.dart';
import '../../domain/models/workout_set_model.dart';
import '../providers/assigned_workout_detail_provider.dart';
import '../../../../shared/widgets/unified_exercise_card.dart';
import 'exercise_detail_screen.dart';

class WorkoutSeriesScreen extends ConsumerWidget {
  final Map<String, dynamic> workout;

  /// Opsiyonel — Assigned mode'da veri kaynağını değiştirir.
  /// UI ağacına dokunulmaz, sadece veriler assigned_workout_exercises'ten gelir.
  final String? assignedWorkoutId;

  /// Kullanıcının kendi oluşturduğu antrenman mı?
  /// true ise → user_workout_exercises tablosu kullanılır.
  final bool isUserWorkout;

  /// Opsiyonel — Shared (deep link) modda pre-fetched egzersiz listesi.
  /// Doluysa Supabase sorgusu atlanır ve bu liste direkt render edilir.
  final List<WorkoutExerciseModel>? sharedExercises;

  const WorkoutSeriesScreen({
    super.key,
    required this.workout,
    this.assignedWorkoutId,
    this.isUserWorkout = false,
    this.sharedExercises,
  });

  bool get _isAssignedMode => assignedWorkoutId != null;
  bool get _isSharedMode => sharedExercises != null;

  String get _name =>
      workout['title'] as String? ??
      workout['name'] as String? ??
      'İsimsiz Antrenman';
  bool get _isRepeatMode => workout['isRepeatMode'] as bool? ?? false;
  String? get _workoutId => _isRepeatMode ? null : workout['id']?.toString();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Assigned modda → assignedWorkoutDetailProvider'dan veri çek
    if (_isAssignedMode) {
      return _buildWithAssignedData(context, ref);
    }

    // Shared modda → pre-fetched exercises direkt render
    if (_isSharedMode) {
      return _buildWithSharedData(context, ref);
    }

    // Normal mod — Supabase ID varsa Riverpod'dan çek, yoksa eski mock data
    if (_workoutId != null && _workoutId!.isNotEmpty) {
      return _buildWithSupabase(context, ref);
    }
    return _buildWithMockData(context, ref);
  }

  // ═══════════════════════════════════════════════════
  // SHARED MODE — Pre-fetched exercises (deep link)
  // Supabase sorgusu yapılmaz, veri doğrudan aktarılır.
  // ═══════════════════════════════════════════════════

  Widget _buildWithSharedData(BuildContext context, WidgetRef ref) {
    final exercises = sharedExercises!;
    final exerciseOnly = exercises.where((e) => e.isExercise).toList();

    if (exercises.isEmpty) {
      return _buildScaffold(
        context, ref,
        exerciseCount: 0,
        body: _buildEmptyState(),
        hasExercises: false,
      );
    }

    // Egzersiz-only indeks haritası oluştur (dinlenme öğeleri atlanır)
    final exerciseIndexMap = <int, int>{};
    int exerciseCounter = 0;
    for (int i = 0; i < exercises.length; i++) {
      if (exercises[i].isExercise) {
        exerciseIndexMap[i] = exerciseCounter;
        exerciseCounter++;
      }
    }

    return _buildScaffold(
      context, ref,
      exerciseCount: exerciseOnly.length,
      body: ListView.builder(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
        itemCount: exercises.length,
        itemBuilder: (context, index) {
          final item = exercises[index];
          if (item.isRest) {
            return _buildRestSeparatorSupabase(item);
          }
          return _buildExerciseCardSupabase(context, item, exerciseIndexMap[index] ?? 0);
        },
      ),
      hasExercises: true,
    );
  }

  // ═══════════════════════════════════════════════════
  // ASSIGNED MODE — Aynı read-only kart UI, farklı veri kaynağı
  // Checkbox YOK — Liste ekranı sadece okuma (read-only) ekranıdır.
  // ═══════════════════════════════════════════════════

  Widget _buildWithAssignedData(BuildContext context, WidgetRef ref) {
    final asyncWorkout = ref.watch(assignedWorkoutDetailProvider(assignedWorkoutId!));

    return asyncWorkout.when(
      loading: () => _buildScaffold(
        context, ref,
        exerciseCount: 0,
        titleOverride: _name,
        body: const JustPlusLoaderWidget(size: 80),
      ),
      error: (e, __) {
        debugPrint('[WorkoutSeries] Assigned provider ERROR: $e');
        return _buildScaffold(
          context, ref,
          exerciseCount: 0,
          titleOverride: _name,
          body: _buildEmptyState(),
        );
      },
      data: (workoutModel) {
        if (workoutModel == null || workoutModel.exercises.isEmpty) {
          debugPrint('[WorkoutSeries] Assigned workout exercises boş veya null');
          return _buildScaffold(
            context, ref,
            exerciseCount: 0,
            titleOverride: workoutModel?.title ?? _name,
            body: _buildEmptyState(),
          );
        }

        debugPrint('[WorkoutSeries] Assigned: ${workoutModel.exercises.length} egzersiz yüklendi');
        return _buildScaffold(
          context, ref,
          exerciseCount: workoutModel.exercises.length,
          titleOverride: workoutModel.title,
          body: ListView.builder(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
            itemCount: workoutModel.exercises.length,
            itemBuilder: (context, index) {
              final exercise = workoutModel.exercises[index];
              return _buildAssignedExerciseCard(context, exercise, index);
            },
          ),
        );
      },
    );
  }

  /// Assigned mode: READ-ONLY egzersiz kartı.
  /// Orijinal _buildExerciseCardSupabase ile BİREBİR AYNI görsel yapı,
  /// sadece veri kaynağı assigned_workout_exercises tablosu.
  /// Subtitle: custom_sets • custom_reps • custom_weight • custom_rest_time
  Widget _buildAssignedExerciseCard(
      BuildContext context, AssignedWorkoutExerciseModel item, int index) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: UnifiedExerciseCard(
        exerciseName: item.exerciseName,
        targetKey: item.exercise?.target ?? '',
        subtitle: UnifiedExerciseCard.formatSubtitle(
          sets: item.customSets,
          reps: item.customReps,
          weight: item.customWeight,
        ),
        imageUrl: item.imageUrl,
        index: index + 1,
        exerciseId: item.exerciseId,
        showInfoButton: true,
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // SUPABASE — Riverpod workoutExercisesProvider
  // isUserWorkout true ise → user_workout_exercises tablosu
  // ═══════════════════════════════════════════════════

  Widget _buildWithSupabase(BuildContext context, WidgetRef ref) {
    final exercisesAsync = isUserWorkout
        ? ref.watch(userWorkoutExercisesProvider(_workoutId!))
        : ref.watch(workoutExercisesProvider(_workoutId!));

    return exercisesAsync.when(
      loading: () => _buildScaffold(
        context, ref,
        exerciseCount: 0,
        body: const JustPlusLoaderWidget(size: 80),
      ),
      error: (_, __) => _buildScaffold(
        context, ref,
        exerciseCount: 0,
        body: _buildEmptyState(),
      ),
      data: (exercises) {
        final exerciseOnly = exercises.where((e) => e.isExercise).toList();
        if (exercises.isEmpty) {
          return _buildScaffold(
            context, ref,
            exerciseCount: 0,
            body: _buildEmptyState(),
          );
        }

        // Egzersiz-only indeks haritası oluştur (dinlenme öğeleri atlanır)
        final exerciseIndexMap = <int, int>{};
        int exerciseCounter = 0;
        for (int i = 0; i < exercises.length; i++) {
          if (exercises[i].isExercise) {
            exerciseIndexMap[i] = exerciseCounter;
            exerciseCounter++;
          }
        }

        return _buildScaffold(
          context, ref,
          exerciseCount: exerciseOnly.length,
          body: ListView.builder(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
            itemCount: exercises.length,
            itemBuilder: (context, index) {
              final item = exercises[index];
              if (item.isRest) {
                return _buildRestSeparatorSupabase(item);
              }
              return _buildExerciseCardSupabase(context, item, exerciseIndexMap[index] ?? 0);
            },
          ),
        );
      },
    );
  }

  Widget _buildExerciseCardSupabase(
      BuildContext context, WorkoutExerciseModel item, int index) {
    final exercise = item.exercise;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: UnifiedExerciseCard(
        exerciseName: exercise?.name ?? 'Egzersiz',
        targetKey: exercise?.target ?? '',
        subtitle: UnifiedExerciseCard.formatSubtitle(
          sets: item.sets,
          reps: item.reps,
          weight: item.weight,
        ),
        imageUrl: exercise?.safeImageUrl,
        index: index + 1,
        exerciseId: exercise?.id,
        showInfoButton: true,
      ),
    );
  }

  Widget _buildRestSeparatorSupabase(WorkoutExerciseModel item) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(child: Divider(color: Colors.grey.shade800, thickness: 0.5)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.timer_outlined, size: 14, color: Colors.grey.shade500),
                const SizedBox(width: 6),
                Text('${item.restSeconds} sn dinlen',
                    style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: Colors.grey.shade500)),
              ],
            ),
          ),
          Expanded(child: Divider(color: Colors.grey.shade800, thickness: 0.5)),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // MOCK DATA FALLBACK — Eski map formatı
  // ═══════════════════════════════════════════════════

  Widget _buildWithMockData(BuildContext context, WidgetRef ref) {
    final exercises = workout['exercises'] as List<dynamic>? ?? [];
    // Tekrarla formatında type field'ı yok, exercise key varlığı ile say
    final exerciseCount = _isRepeatMode
        ? exercises.where((e) => e['exercise'] is Map).length
        : exercises.where((e) => e['type'] == 'exercise').length;

    // Egzersiz-only indeks haritası oluştur (dinlenme/rest öğeleri atlanır)
    final exerciseIndexMap = <int, int>{};
    int exerciseCounter = 0;
    for (int i = 0; i < exercises.length; i++) {
      final item = exercises[i];
      final isExercise = _isRepeatMode
          ? item['exercise'] is Map
          : (item['type'] as String? ?? '') != 'rest';
      if (isExercise) {
        exerciseIndexMap[i] = exerciseCounter;
        exerciseCounter++;
      }
    }

    return _buildScaffold(
      context, ref,
      exerciseCount: exerciseCount,
      body: exercises.isEmpty
          ? _buildEmptyState()
          : ListView.builder(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
              itemCount: exercises.length,
              itemBuilder: (context, index) {
                final item = exercises[index];
                // ── Tekrarla formatı: {exercise: {...}, sets: [...]} ──
                if (item['exercise'] is Map) {
                  return _buildRepeatExerciseCard(context, ref, item, exerciseIndexMap[index] ?? 0);
                }
                // ── CMS/Planlı format: {type: 'exercise'/'rest', ...} ──
                final type = item['type'] as String? ?? '';
                if (type == 'rest') return _buildRestSeparatorMock(item);
                return _buildExerciseCardMock(context, ref, item, exerciseIndexMap[index] ?? 0);
              },
            ),
    );
  }

  Widget _buildExerciseCardMock(
      BuildContext context, WidgetRef ref, Map<String, dynamic> item, int index) {
    final exerciseName = item['exerciseName'] as String? ?? 'Egzersiz';
    final targetKey = item['target'] as String? ?? '';
    final summary = item['summary'] as String? ?? '';

    final catalog = ref.read(exerciseCatalogProvider).valueOrNull ?? [];
    final matchingExercise = catalog
        .where((e) => e.name == exerciseName)
        .toList();

    final imageUrl = ExerciseModel.resolveImageUrlFromMap(item, matchingExercise.isNotEmpty ? matchingExercise.first : null) ?? '';
    final exerciseId = matchingExercise.isNotEmpty ? matchingExercise.first.id : null;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: UnifiedExerciseCard(
        exerciseName: exerciseName,
        targetKey: targetKey,
        subtitle: summary.isNotEmpty ? summary : 'Egzersiz',
        imageUrl: imageUrl.isNotEmpty ? imageUrl : null,
        index: index + 1,
        exerciseId: exerciseId,
        showInfoButton: exerciseId != null,
        onTap: matchingExercise.isNotEmpty
            ? () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ExerciseDetailScreen(
                      exerciseId: matchingExercise.first.id,
                      initialExercise: matchingExercise.first,
                    ),
                  ),
                );
              }
            : null,
      ),
    );
  }

  /// Tekrarla formatındaki egzersiz kartı ({exercise: {...}, sets: [...]})
  Widget _buildRepeatExerciseCard(
      BuildContext context, WidgetRef ref, Map<String, dynamic> item, int index) {
    final exerciseMap = item['exercise'] as Map<String, dynamic>? ?? {};
    final exerciseName = exerciseMap['name'] as String? ?? 'Egzersiz';
    final targetKey = exerciseMap['target'] as String? ?? '';

    // Set/tekrar özeti oluştur
    final setsList = item['sets'] as List<dynamic>? ?? [];
    final setCount = setsList.length;
    final reps = setsList.isNotEmpty ? (setsList.first['reps'] as int? ?? 0) : 0;
    final weight = setsList.isNotEmpty ? (setsList.first['weight'] as num?)?.toDouble() : null;
    final subtitle = UnifiedExerciseCard.formatSubtitle(
      sets: setCount,
      reps: reps,
      weight: weight,
    );

    // Supabase kataloğundan eşleşen egzersizi bul
    final catalog = ref.read(exerciseCatalogProvider).valueOrNull ?? [];
    final matchingExercise = catalog
        .where((e) => e.name == exerciseName)
        .toList();

    final imageUrl = matchingExercise.isNotEmpty
        ? matchingExercise.first.safeImageUrl
        : (exerciseMap['thumbnail_url'] as String? ?? exerciseMap['gif_url'] as String?);
    final exerciseId = matchingExercise.isNotEmpty
        ? matchingExercise.first.id
        : exerciseMap['id'] as String?;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: UnifiedExerciseCard(
        exerciseName: exerciseName,
        targetKey: targetKey,
        subtitle: subtitle,
        imageUrl: imageUrl,
        index: index + 1,
        exerciseId: exerciseId,
        showInfoButton: exerciseId != null,
        onTap: matchingExercise.isNotEmpty
            ? () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ExerciseDetailScreen(
                      exerciseId: matchingExercise.first.id,
                      initialExercise: matchingExercise.first,
                    ),
                  ),
                );
              }
            : null,
      ),
    );
  }

  Widget _buildRestSeparatorMock(Map<String, dynamic> item) {
    final duration = item['duration'] as int? ?? 30;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(child: Divider(color: Colors.grey.shade800, thickness: 0.5)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.timer_outlined, size: 14, color: Colors.grey.shade500),
                const SizedBox(width: 6),
                Text('$duration sn dinlen',
                    style: GoogleFonts.inter(
                        fontSize: 12, fontWeight: FontWeight.w500,
                        color: Colors.grey.shade500)),
              ],
            ),
          ),
          Expanded(child: Divider(color: Colors.grey.shade800, thickness: 0.5)),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // ORTAK SCAFFOLD
  // ═══════════════════════════════════════════════════

  Widget _buildScaffold(BuildContext context, WidgetRef ref,
      {required int exerciseCount, required Widget body, String? titleOverride, bool hasExercises = true}) {
    final displayTitle = titleOverride ?? _name;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: true,
        leading: GestureDetector(
          onTap: () => Navigator.of(context).pop(),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF1C1C1E),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.arrow_back_ios_new_rounded,
                  color: Colors.white, size: 16),
            ),
          ),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(displayTitle,
                style: GoogleFonts.outfit(
                    fontSize: 18, fontWeight: FontWeight.w700,
                    color: Colors.white),
                maxLines: 1, overflow: TextOverflow.ellipsis),
            Text('$exerciseCount egzersiz',
                style: GoogleFonts.inter(
                    fontSize: 12, color: Colors.grey.shade500)),
          ],
        ),
      ),
      body: Stack(
        children: [
          body,
          Positioned(
            left: 0, right: 0, bottom: 0,
            child: _buildFooterCTA(context, ref, hasExercises: hasExercises),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // BOŞ DURUM
  // ═══════════════════════════════════════════════════

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.playlist_remove_rounded,
              size: 64, color: Colors.grey.shade700),
          const SizedBox(height: 16),
          Text('Bu antrenman için\nhareketler henüz eklenmedi.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                  fontSize: 15,
                  color: Colors.grey.shade500,
                  fontWeight: FontWeight.w400,
                  height: 1.5)),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // FOOTER CTA
  // ═══════════════════════════════════════════════════

  Widget _buildFooterCTA(BuildContext context, WidgetRef ref, {bool hasExercises = true}) {
    final isDisabled = !hasExercises;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      decoration: const BoxDecoration(
        color: Colors.black,
        border: Border(
          top: BorderSide(color: Color(0xFF2C2C2E), width: 0.5),
        ),
      ),
      child: SafeArea(
        top: false,
        child: GestureDetector(
          onTap: isDisabled ? null : () => _startSessionFromSeries(context, ref),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            height: 56,
            width: double.infinity,
            decoration: BoxDecoration(
              color: isDisabled ? const Color(0xFF2C2C2E) : Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(
              child: Text(
                isDisabled ? 'EGZERSİZ YÜKLENEMEDİ' : 'ANTRENMANA BAŞLA',
                style: GoogleFonts.outfit(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: isDisabled ? Colors.grey.shade600 : Colors.black,
                  letterSpacing: 1.5,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // SESSION START — Egzersiz Dizilimi ekranından antrenman başlat
  // ═══════════════════════════════════════════════════

  void _startSessionFromSeries(BuildContext context, WidgetRef ref) {
    try {
      // ── ASSIGNED MODE ──
      if (_isAssignedMode) {
        final assignedAsync = ref.read(assignedWorkoutDetailProvider(assignedWorkoutId!));
        final model = assignedAsync.valueOrNull;
        if (model != null && model.exercises.isNotEmpty) {
          final exerciseItems = <ExerciseWithSets>[];
          for (final item in model.exercises) {
            if (item.exercise != null) {
              exerciseItems.add(
                ExerciseWithSets(
                  exercise: item.exercise!,
                  sets: List.generate(
                    item.customSets,
                    (i) => WorkoutSetModel(
                      id: '${item.exercise!.id}-set-${i + 1}',
                      setNumber: i + 1,
                      reps: item.customReps,
                      weight: item.customWeight,
                    ),
                  ),
                  restSeconds: (item.customRestTime != null && item.customRestTime! > 0)
                      ? item.customRestTime!
                      : 90,
                ),
              );
            }
          }
          if (exerciseItems.isNotEmpty) {
            final session = WorkoutSessionModel(
              id: 'assigned-session-${DateTime.now().millisecondsSinceEpoch}',
              title: model.title,
              estimatedMinutes: model.estimatedDuration,
              difficulty: 'Orta Seviye',
              exercises: exerciseItems,
              isFromTrainer: true,
              assignedDate: model.startDate,
            );
            context.push(AppRoutes.workoutSession, extra: session);
            return;
          }
        }
        _showStartError(context);
        return;
      }

      // ── SHARED MODE — Pre-fetched exercises'dan session oluştur ──
      if (_isSharedMode) {
        final allItems = sharedExercises!;
        final hasExercises = allItems.any((e) => e.isExercise && e.exercise != null);
        if (hasExercises) {
          final exerciseItems = <ExerciseWithSets>[];
          for (final model in allItems) {
            if (model.isExercise && model.exercise != null) {
              exerciseItems.add(
                ExerciseWithSets(
                  exercise: model.exercise!,
                  sets: List.generate(
                    model.sets,
                    (i) => WorkoutSetModel(
                      id: '${model.exercise!.id}-set-${i + 1}',
                      setNumber: i + 1,
                      reps: model.reps,
                      weight: model.weight,
                    ),
                  ),
                  restSeconds: model.restSeconds > 0 ? model.restSeconds : 90,
                ),
              );
            } else if (model.isRest && exerciseItems.isNotEmpty) {
              // Rest satırı → önceki egzersizin restSeconds'ını güncelle
              final last = exerciseItems.last;
              final restDuration = model.restSeconds > 0 ? model.restSeconds : 90;
              exerciseItems[exerciseItems.length - 1] = ExerciseWithSets(
                exercise: last.exercise,
                sets: last.sets,
                restSeconds: restDuration,
                supersetGroupId: last.supersetGroupId,
                trainerNote: last.trainerNote,
              );
            }
          }

          final session = WorkoutSessionModel(
            id: 'shared-session-${DateTime.now().millisecondsSinceEpoch}',
            title: _name,
            estimatedMinutes: 30,
            difficulty: 'Orta Seviye',
            exercises: exerciseItems,
          );
          context.push(AppRoutes.workoutSession, extra: session);
          return;
        }
        _showStartError(context);
        return;
      }

      // ── NORMAL / USER WORKOUT MODE ──
      if (_workoutId != null && _workoutId!.isNotEmpty) {
        final exercisesAsync = isUserWorkout
            ? ref.read(userWorkoutExercisesProvider(_workoutId!))
            : ref.read(workoutExercisesProvider(_workoutId!));

        final allItems = exercisesAsync.valueOrNull;
        if (allItems != null && allItems.isNotEmpty) {
          final hasExercises = allItems.any((e) => e.isExercise && e.exercise != null);
          if (hasExercises) {
            final exerciseItems = <ExerciseWithSets>[];
            for (final model in allItems) {
              if (model.isExercise && model.exercise != null) {
                exerciseItems.add(
                  ExerciseWithSets(
                    exercise: model.exercise!,
                    sets: List.generate(
                      model.sets,
                      (i) => WorkoutSetModel(
                        id: '${model.exercise!.id}-set-${i + 1}',
                        setNumber: i + 1,
                        reps: model.reps,
                        weight: model.weight,
                      ),
                    ),
                    restSeconds: model.restSeconds > 0 ? model.restSeconds : 90,
                  ),
                );
              } else if (model.isRest && exerciseItems.isNotEmpty) {
                // Rest satırı → önceki egzersizin restSeconds'ını güncelle
                final last = exerciseItems.last;
                final restDuration = model.restSeconds > 0 ? model.restSeconds : 90;
                exerciseItems[exerciseItems.length - 1] = ExerciseWithSets(
                  exercise: last.exercise,
                  sets: last.sets,
                  restSeconds: restDuration,
                  supersetGroupId: last.supersetGroupId,
                  trainerNote: last.trainerNote,
                );
              }
            }

            final session = WorkoutSessionModel(
              id: 'session-${DateTime.now().millisecondsSinceEpoch}',
              title: _name,
              estimatedMinutes: 30,
              difficulty: 'Orta Seviye',
              exercises: exerciseItems,
            );
            context.push(AppRoutes.workoutSession, extra: session);
            return;
          }
        }
      }

      _showStartError(context);
    } catch (e) {
      debugPrint('[WorkoutSeries] _startSessionFromSeries HATA: $e');
      _showStartError(context);
    }
  }

  void _showStartError(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Egzersiz verileri yüklenemedi. Geri dönüp tekrar deneyin.',
            style: GoogleFonts.inter(fontWeight: FontWeight.w500)),
        backgroundColor: const Color(0xFFE53935),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 3),
      ),
    );
  }
}
