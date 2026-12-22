// ─────────────────────────────────────────────────────
// Just One+ — Workout Summary Screen (Post-Workout Özet)
// Dark Mode premium tasarım. Dinamik anatomi haritası,
// pill mekan seçici ve tamamlanan egzersiz listesi.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../app/theme/app_colors.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../app/router.dart';
import '../../../profile/presentation/providers/reports_provider.dart';
import '../../../../features/home/presentation/providers/daily_metrics_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../../../core/extensions/string_extensions.dart';
import '../../../../core/services/workout_draft_service.dart';
import '../../../../core/utils/input_validator.dart';
import '../../../../core/providers/unit_preference_provider.dart';
import '../../../../core/utils/unit_converter.dart';

import '../../../../core/presentation/widgets/cached_image.dart';
import '../../domain/models/workout_session_model.dart';
import '../widgets/anatomy_atlas_widget.dart';
import '../widgets/data_entry_drawer.dart';
import '../../data/repositories/workout_session_repository.dart';
import '../../../profile/data/profile_stats_repository.dart';
import 'exercise_detail_screen.dart';
import '../../../../shared/widgets/unified_exercise_card.dart';
import '../../../../shared/widgets/delete_confirmation_dialog.dart';
import '../providers/activity_log_provider.dart';
import '../../../league/data/repositories/league_repository.dart';

/// Özet ekranına aktarılan veri paketi.
class WorkoutSummaryData {
  final WorkoutSessionModel workout;
  final Duration elapsed;
  final Set<String> completedExerciseIds;
  final Map<String, ExerciseEntryResult> exerciseData;
  final bool isFromHistory;

  /// Atlanan egzersiz ID'leri.
  final Set<String> skippedExerciseIds;

  /// ── Geçmiş modunda kaydedilmiş değerler ──
  final RpeLevel? savedRpe;
  final int? savedCalories;
  final int? savedHeartRate;
  final DateTime? completedAt;

  const WorkoutSummaryData({
    required this.workout,
    required this.elapsed,
    required this.completedExerciseIds,
    required this.exerciseData,
    this.isFromHistory = false,
    this.skippedExerciseIds = const {},
    this.savedRpe,
    this.savedCalories,
    this.savedHeartRate,
    this.completedAt,
  });
}

class WorkoutSummaryScreen extends ConsumerStatefulWidget {
  final WorkoutSummaryData data;

  const WorkoutSummaryScreen({super.key, required this.data});

  @override
  ConsumerState<WorkoutSummaryScreen> createState() => _WorkoutSummaryScreenState();
}

class _WorkoutSummaryScreenState extends ConsumerState<WorkoutSummaryScreen> {
  String _selectedLocation = 'Kulüpte';
  bool _sessionSaved = false;
  RpeLevel? _selectedRpe;
  final _calorieCtrl = TextEditingController();
  final _heartRateCtrl = TextEditingController();
  int? _estimatedCalories;
  final _draftService = WorkoutDraftService();
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    if (widget.data.isFromHistory) {
      // Geçmiş modunda kaydedilmiş değerleri yükle
      _selectedRpe = widget.data.savedRpe;
      if (widget.data.savedCalories != null) {
        _calorieCtrl.text = widget.data.savedCalories.toString();
        _estimatedCalories = widget.data.savedCalories;
      }
      if (widget.data.savedHeartRate != null) {
        _heartRateCtrl.text = widget.data.savedHeartRate.toString();
      }
    } else {
      // Provider'dan weight anında okunur (cached), race condition yok
      _recalcCalories();
    }
  }

  @override
  void dispose() {
    _calorieCtrl.dispose();
    _heartRateCtrl.dispose();
    super.dispose();
  }

  /// Kullanıcı kilosunu provider'dan senkron okur (fallback 70 kg).
  double get _userWeight {
    final weightAsync = ref.read(userWeightProvider);
    return weightAsync.valueOrNull ?? 70.0;
  }

  /// Nabız veya ilk açılışta kaloriyi hesapla.
  /// NOT: RPE artık kalori hesabını etkilemez.
  void _recalcCalories() {
    final heartRate = int.tryParse(_heartRateCtrl.text.trim());
    final cal = calculateSmartCalories(
      durationMinutes: _d.elapsed.inMinutes,
      weightKg: _userWeight,
      heartRateAvg: heartRate,
    );
    if (mounted) setState(() => _estimatedCalories = cal);
  }

  /// Tamamlanan workout'u RPE + kalori + nabız ile Supabase'e kaydet.
  /// Hata fırlatırsa caller'a iletir (silent failure önlemi).
  Future<void> _persistWorkoutSession() async {
    if (_sessionSaved) return;

    final userCal = int.tryParse(_calorieCtrl.text.trim());
    final heartRate = int.tryParse(_heartRateCtrl.text.trim());

    final repo = ref.read(workoutSessionRepositoryProvider);
    await repo.saveSession(
      workout: _d.workout,
      elapsed: _d.elapsed,
      completedExerciseIds: _d.completedExerciseIds,
      exerciseData: _d.exerciseData,
      sourceType: _determineSourceType(),
      weightKg: _userWeight,
      rpeLevel: _selectedRpe,
      userCalories: userCal,
      heartRateAvg: heartRate,
      location: _locationToKey(_selectedLocation),
      skippedExerciseIds: _d.skippedExerciseIds,
    );

    // ✅ Sadece başarılı kayıt sonrası flag'le
    _sessionSaved = true;

    // Rapor provider'larını invalidate et — yeni antrenman verisi yansısın
    ref.invalidate(activityReportProvider);
    ref.invalidate(personalRecordsProvider);
    ref.invalidate(volumeTrendProvider);
    ref.invalidate(muscleDistributionProvider);
    ref.invalidate(insightsProvider);
    ref.invalidate(weeklyMetricsProvider);
  }

  /// X butonu ve PopScope'dan çağrılan çıkış akışı.
  /// _isNavigating guard → re-entrant çağrıları engeller (OOM fix).
  bool _isNavigating = false;

  void _handleClose() {
    // ── Guard: Zaten navigasyon başladıysa tekrar girme ──
    if (_isNavigating) return;

    if (_d.isFromHistory) {
      _isNavigating = true;
      context.pop();
      return;
    }

    // Zaten kaydedildiyse — onay sormadan direkt çık
    if (_sessionSaved) {
      _draftService.clearDraft();
      _isNavigating = true;
      if (!mounted) return;
      context.go(AppRoutes.memberHome);
      return;
    }

    // Yeni antrenman — onay dialog'u göster
    _showExitConfirmDialog();
  }

  /// Özet ekranından çıkış onayı — 3 butonlu premium dialog.
  /// Referans: active_workout_screen.dart → _showFinishConfirmDialog()
  void _showExitConfirmDialog() {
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
                'Antrenmanını kaydetmeden\nçıkmak istediğine emin misin?',
                textAlign: TextAlign.center,
                style: AppTextStyles.inter14w400.copyWith(
                  color: Colors.black54,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 24),

              // ── 1. KAYDET VE ÇIK (Yeşil Dolgu) ──
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () async {
                    Navigator.of(ctx).pop();
                    try {
                      await _persistWorkoutSession();
                      _draftService.clearDraft();
                      _isNavigating = true;
                      if (!mounted) return;
                      context.go(AppRoutes.memberHome);
                    } catch (e) {
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Antrenman kaydedilemedi. (Hata: $e)',
                            style: AppTextStyles.inter14w600,
                          ),
                          backgroundColor: const Color(0xFFE53935),
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                          duration: const Duration(seconds: 4),
                          elevation: 0,
                        ),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2ECC71),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    'KAYDET VE ÇIK',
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
                    _draftService.clearDraft();
                    _isNavigating = true;
                    if (!mounted) return;
                    context.go(AppRoutes.memberHome);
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
                onPressed: () => Navigator.of(ctx).pop(),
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


  /// Antrenman kaynağını belirle.
  String _determineSourceType() {
    if (_d.workout.isFromTrainer) return 'assigned';
    // TODO: WotD ve custom ayrımı için ek metadata gerekebilir
    return 'free';
  }

  WorkoutSummaryData get _d => widget.data;

  /// Türkçe lokasyon etiketini DB anahtarına çevirir.
  static String _locationToKey(String label) => switch (label) {
        'Kulüpte' => 'gym',
        'Evde' => 'home',
        'Dışarıda' => 'outdoor',
        _ => 'gym',
      };

  // ── Tamamlanan egzersizler ──
  List<ExerciseWithSets> get _completedExercises {
    return _d.workout.exercises
        .where((ews) => _d.completedExerciseIds.contains(ews.exercise.id))
        .toList();
  }

  // ── Atlanan egzersizler ──
  List<ExerciseWithSets> get _skippedExercises {
    // Yeni akış: explicit skippedExerciseIds varsa kullan
    if (_d.skippedExerciseIds.isNotEmpty) {
      return _d.workout.exercises
          .where((ews) => _d.skippedExerciseIds.contains(ews.exercise.id))
          .toList();
    }
    // Fallback: eski davranış (backward compat — completedIds'de olmayan)
    return _d.workout.exercises
        .where((ews) => !_d.completedExerciseIds.contains(ews.exercise.id))
        .toList();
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

    return PopScope(
      canPop: _d.isFromHistory || _sessionSaved,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _handleClose();
      },
      child: Scaffold(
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
                      final workoutMap = Map<String, dynamic>.from(_d.workout.toJson());
                      workoutMap['coverImage'] = _d.workout.imageAsset;
                      workoutMap['isRepeatMode'] = true;
                      context.push(AppRoutes.workoutDetail, extra: workoutMap);
                    },
                    icon: const Icon(Icons.replay_rounded, size: 20),
                    label: Text(
                      'ANTRENMANI TEKRARLA',
                      style: AppTextStyles.outfit14w700,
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
                // ── Hayalet Sil Butonu (sadece history modunda) ──
                if (_d.isFromHistory) _buildDeleteTextButton(),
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
              onTap: _handleClose,
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.55),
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
                  style: AppTextStyles.outfit18w700,
                ),
              ),
            ),
          ),
        ],
      ),
    ), // Scaffold
    ); // PopScope
  }

  // ═══════════════════════════════════════════════════
  // WALLET CARD — Tüm üst elemanları kapsayan premium kart
  // ═══════════════════════════════════════════════════

  Widget _buildWalletCard() {
    final hasImage = _d.workout.imageAsset != null;
    final displayDate = _d.isFromHistory && _d.completedAt != null
        ? _d.completedAt!
        : DateTime.now();
    final dateStr =
        DateFormat('d MMMM EEEE, HH:mm', 'tr_TR').format(displayDate).toUpperCase();

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 48, 16, 0),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.grey[900],
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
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
                        size: 48, color: Colors.white.withValues(alpha: 0.15)),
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
                        size: 48, color: Colors.white.withValues(alpha: 0.15)),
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
                  style: AppTextStyles.outfit24w800,
                ),
                // ── Açıklama (varsa) ──
                if (_d.workout.subtitle != null &&
                    _d.workout.subtitle!.trim().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    _d.workout.subtitle!,
                    textAlign: TextAlign.center,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.inter14w400.copyWith(
                      color: Colors.white.withValues(alpha: 0.45),
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
                const SizedBox(height: 6),
                Text(
                  dateStr,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.inter11w600.copyWith(
                    color: Colors.white.withValues(alpha: 0.4),
                  ),
                ),
              ],
            ),
          ),

          // ── İstatistikler ──
          _buildStatsCard(),

          // ── Mekan Seçici Pill'ler ──
          _buildLocationPills(),

          // ── RPE Zorluk Seçimi + Opsiyonel Girişler ──
          const SizedBox(height: 20),
          _buildRpeSection(),
          _d.isFromHistory
              ? _buildReadOnlyInputs()
              : _buildOptionalInputs(),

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
    // Geçmiş modunda savedCalories'i önceliklendir
    final int? displayCal;
    if (_d.isFromHistory && _d.savedCalories != null) {
      displayCal = _d.savedCalories;
    } else {
      final userCalText = _calorieCtrl.text.trim();
      final userCal = int.tryParse(userCalText);
      displayCal = userCal != null && userCal > 0
          ? userCal
          : _estimatedCalories;
    }
    final calText = displayCal != null ? '$displayCal' : '-';

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(vertical: 20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          _buildStatItem('KALORİ', calText, const Color(0xFF00E5BF)),
          _verticalDivider(),
          _buildStatItem('SÜRE (DK)', '$minutes', const Color(0xFFE53935)),
          _verticalDivider(),
          _buildStatItem(
            'AĞIRLIK (${UnitConverter.weightLabel(ref.watch(weightUnitProvider)).toUpperCase()})',
            _totalWeight > 0
                ? UnitConverter.kgToDisplay(_totalWeight, ref.watch(weightUnitProvider)).toStringAsFixed(0)
                : '-',
            Colors.white,
          ),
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
            style: AppTextStyles.outfit28w800.copyWith(
              color: valueColor,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: AppTextStyles.inter10w600.copyWith(
              color: Colors.white.withValues(alpha: 0.35),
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
      color: Colors.white.withValues(alpha: 0.08),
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
                      : Border.all(color: Colors.white.withValues(alpha: 0.06)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      icon,
                      size: 15,
                      color: isSelected
                          ? Colors.white
                          : Colors.white.withValues(alpha: 0.4),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      label,
                      style: AppTextStyles.inter12w600.copyWith(
                        color: isSelected
                            ? Colors.white
                            : Colors.white.withValues(alpha: 0.5),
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
  // RPE ZORLUK SEÇİMİ — Premium Chip Tasarımı
  // ═══════════════════════════════════════════════════

  Widget _buildRpeSection() {
    final isReadOnly = _d.isFromHistory;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isReadOnly ? 'ZORLUK DEĞERLENDİRMESİ' : 'NASIL HİSSETTİN?',
            style: AppTextStyles.inter10w700.copyWith(
              color: Colors.white.withValues(alpha: 0.3),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: RpeLevel.values.map((rpe) {
              final isSelected = _selectedRpe == rpe;
              return Expanded(
                child: GestureDetector(
                  onTap: isReadOnly
                      ? null
                      : () {
                          HapticFeedback.selectionClick();
                          setState(() => _selectedRpe = rpe);
                          // RPE artık kalori hesabını etkilemez
                        },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      gradient: isSelected
                          ? LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                _rpeColor(rpe).withValues(alpha: 0.25),
                                _rpeColor(rpe).withValues(alpha: 0.08),
                              ],
                            )
                          : null,
                      color: isSelected ? null : const Color(0xFF1A1A1A),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected
                            ? _rpeColor(rpe).withValues(alpha: 0.6)
                            : Colors.white.withValues(alpha: 0.06),
                        width: isSelected ? 1.5 : 0.5,
                      ),
                    ),
                    child: Opacity(
                      opacity: isReadOnly && !isSelected ? 0.3 : 1.0,
                      child: Column(
                        children: [
                          Text(
                            rpe.emoji,
                            style: const TextStyle(fontSize: 20),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            rpe.label,
                            textAlign: TextAlign.center,
                            style: AppTextStyles.inter10w600.copyWith(
                              color: isSelected
                                  ? Colors.white
                                  : Colors.white.withValues(alpha: 0.4),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Color _rpeColor(RpeLevel rpe) => switch (rpe) {
    RpeLevel.easy => const Color(0xFF4CAF50),
    RpeLevel.moderate => const Color(0xFFFFC107),
    RpeLevel.hard => const Color(0xFFFF9800),
    RpeLevel.exhausted => const Color(0xFFE53935),
  };

  // ═══════════════════════════════════════════════════
  // OPSİYONEL GİRİŞLER — Kalori & Nabız
  // ═══════════════════════════════════════════════════

  Widget _buildOptionalInputs() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: Row(
        children: [
          // ── Kalori ──
          Expanded(
            child: _buildMiniInput(
              controller: _calorieCtrl,
              label: 'Kalori (opsiyonel)',
              hint: _estimatedCalories?.toString() ?? '—',
              icon: Icons.local_fire_department_rounded,
              iconColor: const Color(0xFF00E5BF),
              suffix: 'kcal',
            ),
          ),
          const SizedBox(width: 10),
          // ── Nabız ──
          Expanded(
            child: _buildMiniInput(
              controller: _heartRateCtrl,
              label: 'Nabız (opsiyonel)',
              hint: '—',
              icon: Icons.favorite_rounded,
              iconColor: const Color(0xFFE53935),
              suffix: 'bpm',
              extraFormatters: [const MaxValueInputFormatter(300)],
              onValueChanged: (_) => _recalcCalories(),
            ),
          ),
        ],
      ),
    );
  }

  /// Geçmiş modunda kalori ve nabız değerlerini read-only Text olarak gösterir.
  Widget _buildReadOnlyInputs() {
    final calText = _d.savedCalories != null ? '${_d.savedCalories}' : '—';
    final hrText = _d.savedHeartRate != null ? '${_d.savedHeartRate}' : '—';

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: Row(
        children: [
          Expanded(
            child: _buildReadOnlyMetric(
              label: 'Kalori',
              value: calText,
              icon: Icons.local_fire_department_rounded,
              iconColor: const Color(0xFF00E5BF),
              suffix: 'kcal',
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _buildReadOnlyMetric(
              label: 'Ort. Nabız',
              value: hrText,
              icon: Icons.favorite_rounded,
              iconColor: const Color(0xFFE53935),
              suffix: 'bpm',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReadOnlyMetric({
    required String label,
    required String value,
    required IconData icon,
    required Color iconColor,
    required String suffix,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A1A),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: iconColor),
              const SizedBox(width: 6),
              Text(
                label,
                style: AppTextStyles.inter10w600.copyWith(
                  color: Colors.white.withValues(alpha: 0.3),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Text(
                value,
                style: AppTextStyles.outfit20w700.copyWith(
                  color: value == '—'
                      ? Colors.white.withValues(alpha: 0.12)
                      : Colors.white,
                ),
              ),
              const Spacer(),
              Text(
                suffix,
                style: AppTextStyles.inter11w500.copyWith(
                  color: Colors.white.withValues(alpha: 0.3),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMiniInput({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    required Color iconColor,
    required String suffix,
    List<TextInputFormatter>? extraFormatters,
    ValueChanged<String>? onValueChanged,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A1A),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: iconColor),
              const SizedBox(width: 6),
              Text(
                label,
                style: AppTextStyles.inter10w600.copyWith(
                  color: Colors.white.withValues(alpha: 0.3),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(4),
                    ...?extraFormatters,
                  ],
                  onChanged: (v) {
                    setState(() {});
                    onValueChanged?.call(v);
                  },
                  style: AppTextStyles.outfit20w700,
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    hintText: hint,
                    hintStyle: AppTextStyles.outfit20w700.copyWith(
                      color: Colors.white.withValues(alpha: 0.12),
                    ),
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
              Text(
                suffix,
                style: AppTextStyles.inter11w500.copyWith(
                  color: Colors.white.withValues(alpha: 0.3),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // PAYLAŞ BUTONU
  // ═══════════════════════════════════════════════════

  Widget _buildShareButton() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Column(
        children: [
          // ── Kaydet & Paylaş satırı ──
          if (!_d.isFromHistory && !_sessionSaved)
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: _isSaving
                    ? null // Kayıt devam ederken butonu devre dışı bırak
                    : () async {
                        setState(() => _isSaving = true);
                        try {
                          await _persistWorkoutSession();
                          _draftService.clearDraft();
                          if (mounted) {
                            setState(() => _isSaving = false);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Antrenman kaydedildi ✓',
                                  style: AppTextStyles.inter14w600,
                                ),
                                backgroundColor: Colors.grey[850],
                                behavior: SnackBarBehavior.floating,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                                duration: const Duration(seconds: 2),
                                elevation: 0,
                              ),
                            );
                          }
                        } catch (e) {
                          if (mounted) {
                            setState(() => _isSaving = false);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Antrenman kaydedilemedi. (Hata: $e)',
                                  style: AppTextStyles.inter14w600,
                                ),
                                backgroundColor: const Color(0xFFE53935),
                                behavior: SnackBarBehavior.floating,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                                duration: const Duration(seconds: 4),
                                elevation: 0,
                              ),
                            );
                          }
                        }
                      },
                icon: _isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.black54,
                        ),
                      )
                    : const Icon(Icons.check_circle_rounded, size: 18),
                label: Text(
                  _isSaving ? 'KAYDEDİLİYOR...' : 'KAYDET',
                  style: AppTextStyles.outfit13w700,
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.black,
                  disabledBackgroundColor: Colors.white.withValues(alpha: 0.6),
                  disabledForegroundColor: Colors.black54,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          if (!_d.isFromHistory && !_sessionSaved)
            const SizedBox(height: 10),
          Builder(
            builder: (shareContext) {
              return SizedBox(
                width: double.infinity,
                height: 46,
                child: OutlinedButton.icon(
                  onPressed: () {
                    // Kaydedilmediyse önce kaydet (fire-and-forget — hata sessizce loglanır)
                    if (!_sessionSaved && !_d.isFromHistory) {
                      _persistWorkoutSession().catchError((e) {
                        debugPrint('[Share] Background save error: $e');
                      });
                      _draftService.clearDraft();
                    }
                    final elapsed = _formatDuration(_d.elapsed);
                    final RenderBox? box =
                        shareContext.findRenderObject() as RenderBox?;
                    final Rect? origin = box != null
                        ? (box.localToGlobal(Offset.zero) & box.size)
                        : null;
                    final wUnit = ref.read(weightUnitProvider);
                    Share.share(
                      'Just One+ ile "${_d.workout.title}" antrenmanını tamamladım! '
                      'Süre: $elapsed, Ağırlık: ${UnitConverter.kgToDisplay(_totalWeight, wUnit).toStringAsFixed(0)} ${UnitConverter.weightLabel(wUnit).toUpperCase()}',
                      sharePositionOrigin: origin,
                    );

                    // 🏅 Paylaşım rozeti kontrolü (fire-and-forget)
                    try { Supabase.instance.client.rpc('award_share_badge').then((_) {}, onError: (_) {}); } catch (_) {}
                  },
                  icon: const Icon(Icons.ios_share_rounded, size: 16),
                  label: Text(
                    'PAYLAŞ',
                    style: AppTextStyles.outfit13w700,
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white.withValues(alpha: 0.6),
                    side: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }


  // ═══════════════════════════════════════════════════
  // ANTRENMAN SİL (History Ghost Button)
  // ═══════════════════════════════════════════════════

  Widget _buildDeleteTextButton() {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Center(
        child: TextButton(
          onPressed: _deleteWorkoutSession,
          style: TextButton.styleFrom(
            foregroundColor: const Color(0xFFE53935),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          ),
          child: Text('Antrenmanı Sil',
            style: AppTextStyles.inter14w500.copyWith(
              color: const Color(0xFFE53935).withValues(alpha: 0.7))),
        ),
      ),
    );
  }

  Future<void> _deleteWorkoutSession() async {
    final confirmed = await showDeleteConfirmationDialog(
      context,
      displayName: _d.workout.title,
    );
    if (!confirmed || !mounted) return;

    // workout_sessions tablosundan sil
    try {
      // ── Efor puanını storno et (silme öncesi) ──
      final leagueRepo = ref.read(leagueRepositoryProvider);
      try {
        await leagueRepo.rollbackEffortLog(
          sourceId: _d.workout.id,
          sourceType: 'workout',
        );
      } on RollbackException catch (e) {
        if (e.code != 'ALREADY_ROLLED_BACK' && e.code != 'LOG_NOT_FOUND') rethrow;
        debugPrint('⚠️ Workout rollback skipped: ${e.code}');
      }

      await Supabase.instance.client
          .from('workout_sessions')
          .delete()
          .eq('id', _d.workout.id);

      // ── daily_user_metrics yeniden hesapla ──
      final userId = Supabase.instance.client.auth.currentUser?.id;
      final completedAt = _d.completedAt ?? _d.workout.endTime;
      if (userId != null && completedAt != null) {
        final d = completedAt;
        final metricDateStr =
            '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
        try {
          await Supabase.instance.client.rpc('update_user_daily_metrics', params: {
            'p_user_id': userId,
            'p_date': metricDateStr,
          });
        } catch (rpcErr) {
          debugPrint('⚠️ daily_user_metrics RPC hatası: $rpcErr');
        }
      }
    } catch (e) {
      debugPrint('❌ Workout session delete error: $e');
    }

    // Provider state invalidate
    ref.invalidate(activityLogNotifierProvider);
    // Rapor provider'larını da invalidate et
    ref.invalidate(activityReportProvider);
    ref.invalidate(muscleDistributionProvider);
    ref.invalidate(volumeTrendProvider);
    ref.invalidate(personalRecordsProvider);
    ref.invalidate(insightsProvider);
    ref.invalidate(weeklyMetricsProvider);
    ref.invalidate(profileStatsProvider);
    // Lig/gamification state senkronizasyonu
    ref.invalidate(leagueStatusProvider);
    ref.invalidate(weeklyScoreProvider);

    if (mounted) context.pop();
  }

  // ═══════════════════════════════════════════════════
  // ÇALIŞTIRILAN BÖLGELER — Anatomi + Yüzde Kartları
  // ═══════════════════════════════════════════════════

  Widget _buildMuscleSection() {
    // Tüm egzersizlerden kas verisi topla — completedExerciseIds filtresine
    // bağlı kalmak yerine session'daki TÜM egzersizleri kullan.
    // Serbest antrenmanda data girişi yapılmamış ama eklenmiş egzersizler
    // de iskelet boyaması için sayılır.
    final exercisesToUse = _d.workout.exercises;
    if (exercisesToUse.isEmpty) return const SizedBox.shrink();

    // ── Tüm egzersizlerden topluca kas verisi topla ──
    final allPrimary = <String>{};
    final allSecondary = <String>{};
    for (final ews in exercisesToUse) {
      if (ews.exercise.target.isNotEmpty) {
        allPrimary.add(ews.exercise.target);
      }
      for (final s in ews.exercise.synergists) {
        if (s.isNotEmpty) allSecondary.add(s);
      }
    }
    allSecondary.removeAll(allPrimary);

    if (allPrimary.isEmpty && allSecondary.isEmpty) {
      return const SizedBox.shrink();
    }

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
            color: const Color(0xFF0C0C0C),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: const Color(0xFF222222),
              width: 0.5,
            ),
          ),
          child: AnatomyAtlasWidget(
            primaryMuscles: allPrimary.toList(),
            secondaryMuscles: allSecondary.toList(),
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
    final skipped = _skippedExercises;
    if (completed.isEmpty && skipped.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 28),
        _sectionTitle('EGZERSİZLER'),

        // ── Tamamlanan egzersizler ──
        ...completed.map((ews) {
          final data = _d.exerciseData[ews.exercise.id];
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
            child: UnifiedExerciseCard(
              exerciseName: ews.exercise.name,
              targetKey: ews.exercise.target,
              subtitle: data != null
                  ? data.summaryText
                  : UnifiedExerciseCard.formatSubtitle(
                      sets: ews.sets.length,
                      reps: ews.sets.isNotEmpty ? (ews.sets.first.reps ?? 0) : 0,
                      // duration/distance egzersizlerinde ağırlık gösterme
                      weight: (ews.sets.isNotEmpty && ews.sets.first.weight != null && ews.sets.first.weight! > 0)
                          ? ews.sets.first.weight
                          : null,
                    ),
              imageUrl: ews.exercise.safeImageUrl,
              exerciseId: ews.exercise.id,
              showCheckmark: true,
              showInfoButton: false,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ExerciseDetailScreen(
                      exerciseId: ews.exercise.id,
                      initialExercise: ews.exercise,
                    ),
                  ),
                );
              },
            ),
          );
        }),

        // ── Atlanan egzersizler ──
        ...skipped.map((ews) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
            child: _buildSkippedExerciseCard(ews),
          );
        }),
      ],
    );
  }

  /// Atlanan egzersiz kartı — active_workout_screen'deki _buildSkippedCard
  /// tasarımının özet ekranına uyarlanmış hali.
  Widget _buildSkippedExerciseCard(ExerciseWithSets ews) {
    final exercise = ews.exercise;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.info.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.info.withValues(alpha: 0.15),
          width: 1,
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
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: exercise.safeImageUrl != null
                    ? CachedImage(
                        imageUrl: exercise.safeImageUrl!,
                        width: 48,
                        height: 48,
                        fit: BoxFit.cover,
                      )
                    : Icon(
                        Icons.fitness_center_rounded,
                        color: Colors.white.withValues(alpha: 0.4),
                        size: 20,
                      ),
              ),
            ),
          ),
          const SizedBox(width: 12),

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
        ],
      ),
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
        style: AppTextStyles.inter11w700.copyWith(
          color: Colors.white.withValues(alpha: 0.3),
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

