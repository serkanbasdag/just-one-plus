// ─────────────────────────────────────────────────────
// Just One+ — Timer Summary Screen
// Timer antrenmanı bitişi veya geçmiş görüntüleme ekranı.
// Premium Wallet Card tasarımı, dinamik hero metric,
// RPE/Kalori/Nabız girişleri, paylaşım desteği.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../app/theme/app_text_styles.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../app/router.dart';
import '../../../workout/data/repositories/workout_session_repository.dart';
import '../../../../core/utils/input_validator.dart';
import '../../domain/models/timer_mode.dart';
import '../../domain/models/timer_summary_data.dart';
import '../../data/repositories/timer_history_repository.dart';
import '../providers/timer_engine_provider.dart';
import '../widgets/timer_hero_metric.dart';
import '../widgets/timer_stats_row.dart';
import '../widgets/work_rest_bar.dart';
import '../widgets/timer_round_summary.dart';

// Provider: kullanıcı kilosu (kalori hesabı için)
import '../../../profile/data/profile_stats_repository.dart';

// Shared: Silme dialogı + provider invalidation
import '../../../../shared/widgets/delete_confirmation_dialog.dart';
import '../../../workout/presentation/providers/activity_log_provider.dart';
import '../../../home/presentation/providers/daily_metrics_provider.dart';
import '../../../league/data/repositories/league_repository.dart';

/// Timer Summary ekranı — antrenman bitişi veya geçmiş görüntüleme.
///
/// [data] parametresi sealed class [TimerSummaryData] ile gelir.
/// Timer türüne göre UI dinamik olarak değişir.
class TimerSummaryScreen extends ConsumerStatefulWidget {
  final TimerSummaryData data;

  const TimerSummaryScreen({super.key, required this.data});

  @override
  ConsumerState<TimerSummaryScreen> createState() => _TimerSummaryScreenState();
}

class _TimerSummaryScreenState extends ConsumerState<TimerSummaryScreen> {
  // ── State ──
  RpeLevel? _selectedRpe;
  int? _estimatedCalories;
  bool _sessionSaved = false;
  final _shareButtonKey = GlobalKey();

  final _calorieCtrl = TextEditingController();
  final _heartRateCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  TimerSummaryData get _d => widget.data;
  bool get _isHistory => _d.isFromHistory;

  @override
  void initState() {
    super.initState();
    // History modunda kaydedilmiş değerleri yükle
    if (_isHistory) {
      _selectedRpe = _d.savedRpe;
      _estimatedCalories = _d.savedCalories;
      if (_d.savedCalories != null) _calorieCtrl.text = '${_d.savedCalories}';
      if (_d.savedHeartRate != null) _heartRateCtrl.text = '${_d.savedHeartRate}';
      if (_d.savedName != null) _nameCtrl.text = _d.savedName!;
      if (_d.savedNote != null) _noteCtrl.text = _d.savedNote!;
    } else {
      // Varsayılan isim: MOD — Tarih
      final now = DateTime.now();
      final months = ['Oca','Şub','Mar','Nis','May','Haz','Tem','Ağu','Eyl','Eki','Kas','Ara'];
      _nameCtrl.text = '${_d.mode.label} — ${now.day} ${months[now.month - 1]}';
      _initCalorieEstimate();
    }
  }

  @override
  void dispose() {
    _calorieCtrl.dispose();
    _heartRateCtrl.dispose();
    _nameCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  // ── Kalori Hesaplama ──

  double get _userWeight {
    final weightAsync = ref.read(userWeightProvider);
    return weightAsync.valueOrNull ?? 70.0;
  }

  void _initCalorieEstimate() {
    final heartRate = int.tryParse(_heartRateCtrl.text.trim());
    final cal = calculateSmartCalories(
      durationMinutes: _d.totalElapsed.inMinutes,
      weightKg: _userWeight,
      heartRateAvg: heartRate,
    );
    if (mounted) setState(() => _estimatedCalories = cal);
  }

  /// Nabız değiştiğinde kaloriyi güncelle.
  /// NOT: RPE artık kalori hesabını etkilemez.
  void _recalcCalories() {
    final heartRate = int.tryParse(_heartRateCtrl.text.trim());
    final cal = calculateSmartCalories(
      durationMinutes: _d.totalElapsed.inMinutes,
      weightKg: _userWeight,
      heartRateAvg: heartRate,
    );
    if (mounted) setState(() => _estimatedCalories = cal);
  }

  int? get _displayCalories {
    final userCal = int.tryParse(_calorieCtrl.text.trim());
    return (userCal != null && userCal > 0) ? userCal : _estimatedCalories;
  }

  // ── Kaydetme ──
  /// Re-entrant navigasyon guard — OOM fix.
  bool _isNavigating = false;

  void _saveAndClose() {
    if (_isNavigating) return;

    if (!_sessionSaved && !_isHistory) {
      _sessionSaved = true;
      final userCal = int.tryParse(_calorieCtrl.text.trim());
      final heartRate = int.tryParse(_heartRateCtrl.text.trim());

      final estimatedCal = calculateSmartCalories(
        durationMinutes: _d.totalElapsed.inMinutes,
        weightKg: _userWeight,
        heartRateAvg: heartRate,
        userInputCalories: userCal,
      );

      ref.read(timerHistoryRepositoryProvider).saveSession(
        engineState: _rebuildEngineState(),
        rpeLevel: _selectedRpe?.key,
        estimatedCalories: estimatedCal,
        heartRateAvg: heartRate,
        workoutName: _nameCtrl.text.trim().isNotEmpty ? _nameCtrl.text.trim() : null,
        workoutNote: _noteCtrl.text.trim().isNotEmpty ? _noteCtrl.text.trim() : null,
      );
    }

    _isNavigating = true;
    if (_isHistory) {
      context.pop();
    } else {
      if (mounted) context.go(AppRoutes.memberHome);
    }
  }

  /// TimerSummaryData'dan TimerEngineState'i yeniden oluşturur.
  /// saveSession'ın beklediği parametre için gerekli.
  TimerEngineState _rebuildEngineState() {
    final roundCount = switch (_d) {
      AmrapSummaryData(:final roundCount) => roundCount,
      ForTimeSummaryData(:final roundCount) => roundCount,
      EmomSummaryData(:final completedRounds) => completedRounds,
      TabataSummaryData(:final roundsPerSet, :final totalSets) => roundsPerSet * totalSets,
    };

    return TimerEngineState(
      status: EngineStatus.finished,
      queue: const [],
      currentStepIndex: 0,
      elapsed: _d.totalElapsed,
      totalElapsed: _d.totalElapsed,
      roundCounter: roundCount,
      lastRoundSplit: Duration.zero,
      config: _d.config,
      roundLogs: _d.roundLogs,
    );
  }

  // ── Paylaşım ──

  void _share() {
    final RenderBox? box =
        _shareButtonKey.currentContext?.findRenderObject() as RenderBox?;
    final Rect? origin = box != null
        ? (box.localToGlobal(Offset.zero) & box.size)
        : null;
    Share.share(
      _d.shareText,
      sharePositionOrigin: origin,
    );

    // 🏅 Paylaşım rozeti kontrolü (fire-and-forget)
    try { Supabase.instance.client.rpc('award_share_badge').then((_) {}, onError: (_) {}); } catch (_) {}
  }

  // ═══════════════════════════════════════════════════
  // BUILD
  // ═══════════════════════════════════════════════════

  // ── Kapatma / Geri Tuşu Yönetimi ──

  void _handleClose() {
    if (_isNavigating) return;
    if (_isHistory || _sessionSaved) {
      _isNavigating = true;
      _isHistory ? context.pop() : context.go(AppRoutes.memberHome);
    } else {
      _showUnsavedDialog();
    }
  }

  void _showUnsavedDialog() {
    final accent = _d.mode.accentColor;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 32),
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
        decoration: BoxDecoration(
          color: const Color(0xFF1C1C1E),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          // İkon
          Container(
            width: 56, height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFFFFC107).withValues(alpha: 0.12),
            ),
            child: const Icon(Icons.warning_amber_rounded,
              size: 28, color: Color(0xFFFFC107)),
          ),
          const SizedBox(height: 16),
          Text('Kaydedilmemiş Antrenman',
            style: AppTextStyles.outfit18w700),
          const SizedBox(height: 8),
          Text('Antrenman verilerin henüz kaydedilmedi.\nNe yapmak istersin?',
            textAlign: TextAlign.center,
            style: AppTextStyles.inter14w400.copyWith(
              color: Colors.white.withValues(alpha: 0.5))),
          const SizedBox(height: 24),

          // Kaydet & Kapat (Primary)
          GestureDetector(
            onTap: () {
              Navigator.of(context).pop(); // Bottom sheet kapat
              _saveAndClose();
            },
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 15),
              decoration: BoxDecoration(
                color: accent,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Center(child: Text('KAYDET & KAPAT',
                style: AppTextStyles.outfit15w700)),
            ),
          ),
          const SizedBox(height: 10),

          // Kaydetmeden Çık (Destructive)
          GestureDetector(
            onTap: () {
              Navigator.of(context).pop(); // Bottom sheet kapat
              _sessionSaved = true;
              _isNavigating = true;
              if (mounted) context.go(AppRoutes.memberHome);
            },
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 15),
              decoration: BoxDecoration(
                color: const Color(0xFFE53935).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: const Color(0xFFE53935).withValues(alpha: 0.3)),
              ),
              child: Center(child: Text('KAYDETMEDEN ÇIK',
                style: AppTextStyles.outfit15w700.copyWith(
                  color: const Color(0xFFE53935)))),
            ),
          ),
          const SizedBox(height: 10),

          // İptal (Ghost)
          GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 15),
              decoration: BoxDecoration(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
              ),
              child: Center(child: Text('İPTAL',
                style: AppTextStyles.outfit15w600.copyWith(
                  color: Colors.white.withValues(alpha: 0.5)))),
            ),
          ),
        ]),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // BUILD
  // ═══════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top;
    final accent = _d.mode.accentColor;

    return PopScope(
      canPop: _isHistory || _sessionSaved,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleClose();
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(children: [
          SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(height: topPad),
                // ── Wallet Card ──
                _buildWalletCard(accent),
                // ── Round Detail ──
                if (_d.roundLogs.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: TimerRoundSummary(
                      logs: _d.roundLogs,
                      accent: accent,
                      averageRoundSeconds: _resolveAvgSeconds(),
                    ),
                  ),
                ],
                // ── CTA Butonlar ──
                const SizedBox(height: 24),
                _buildCtaButtons(accent),
                // ── Hayalet Sil Butonu (sadece history modunda) ──
                if (_isHistory) ...[
                  const SizedBox(height: 16),
                  _buildDeleteButton(),
                ],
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
                width: 36, height: 36,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.close_rounded, color: Colors.white, size: 18),
              ),
            ),
          ),

          // ── Floating Title ──
          Positioned(
            top: topPad + 14, left: 0, right: 0,
            child: IgnorePointer(
              child: Center(
                child: Text('Özet', style: AppTextStyles.outfit18w700),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // WALLET CARD
  // ═══════════════════════════════════════════════════

  Widget _buildWalletCard(Color accent) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 48, 16, 0),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.grey[900],
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.08),
            blurRadius: 24, spreadRadius: 2,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(children: [
        // ── Hero Section ──
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(20, 28, 20, 20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                accent.withValues(alpha: 0.08),
                Colors.transparent,
              ],
            ),
          ),
          child: Column(children: [
            // Tamamlandı icon + başlık
            Container(
              width: 72, height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: accent.withValues(alpha: 0.1),
                border: Border.all(color: accent.withValues(alpha: 0.3), width: 2),
              ),
              child: Icon(Icons.check_rounded, size: 36, color: accent),
            ),
            const SizedBox(height: 14),
            Text('Tamamlandı!', style: AppTextStyles.outfit26w800),
            const SizedBox(height: 6),
            // Mode badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(_d.mode.label, style: AppTextStyles.outfit12w700.copyWith(
                color: accent)),
            ),
            const SizedBox(height: 20),

            // Hero Metric (Dinamik)
            TimerHeroMetric(data: _d),
          ]),
        ),

        const SizedBox(height: 8),

        // ── Stats Row ──
        TimerStatsRow(data: _d, displayCalories: _displayCalories),
        const SizedBox(height: 16),

        // ── Work/Rest Bar (EMOM & TABATA only) ──
        if (_d is EmomSummaryData || _d is TabataSummaryData) ...[
          WorkRestBar(data: _d),
          const SizedBox(height: 16),
        ],

        // ── Antrenman İsmi ──
        _buildNameInput(accent),
        const SizedBox(height: 16),

        // ── RPE ──
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: _buildRpeSection(accent),
        ),
        const SizedBox(height: 14),

        // ── Opsiyonel Kalori & Nabız ──
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: _isHistory ? _buildReadOnlyInputs() : _buildOptionalInputs(),
        ),

        // ── Antrenman Notu ──
        const SizedBox(height: 14),
        _buildNoteInput(),
        const SizedBox(height: 20),
      ]),
    );
  }

  // ═══════════════════════════════════════════════════
  // ANTRENMAN İSMİ
  // ═══════════════════════════════════════════════════

  Widget _buildNameInput(Color accent) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: IgnorePointer(
        ignoring: _isHistory,
        child: Opacity(
          opacity: _isHistory ? 0.5 : 1.0,
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
            decoration: BoxDecoration(
              color: _isHistory ? const Color(0xFF141414) : const Color(0xFF1A1A1A),
              borderRadius: BorderRadius.circular(12),
              border: _isHistory
                  ? null
                  : Border.all(color: Colors.white.withValues(alpha: 0.06)),
            ),
            child: Row(children: [
              Icon(_isHistory ? Icons.lock_rounded : Icons.edit_rounded,
                size: 16, color: accent.withValues(alpha: _isHistory ? 0.3 : 0.5)),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _nameCtrl,
                  readOnly: _isHistory,
                  enabled: !_isHistory,
                  textInputAction: TextInputAction.done,
                  onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
                  maxLength: 40,
                  style: AppTextStyles.inter15w600.copyWith(
                    color: _isHistory
                        ? Colors.white.withValues(alpha: 0.6)
                        : Colors.white),
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    hintText: 'Antrenman İsmi',
                    hintStyle: AppTextStyles.inter15w600.copyWith(
                      color: Colors.white.withValues(alpha: 0.2)),
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                    counterText: '',
                  ),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // RPE SEÇİMİ
  // ═══════════════════════════════════════════════════

  Widget _buildRpeSection(Color accent) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'NASIL HİSSETTİN?',
          style: AppTextStyles.inter10w700.copyWith(
            color: Colors.white.withValues(alpha: 0.3)),
        ),
        const SizedBox(height: 10),
        Row(
          children: RpeLevel.values.map((rpe) {
            final isSelected = _selectedRpe == rpe;
            final rColor = _rpeChipColor(rpe);
            return Expanded(
              child: GestureDetector(
                onTap: _isHistory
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
                              rColor.withValues(alpha: 0.25),
                              rColor.withValues(alpha: 0.08),
                            ],
                          )
                        : null,
                    color: isSelected ? null : const Color(0xFF1A1A1A),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected
                          ? rColor.withValues(alpha: 0.6)
                          : Colors.white.withValues(alpha: 0.06),
                      width: isSelected ? 1.5 : 0.5,
                    ),
                  ),
                  child: Column(children: [
                    Text(rpe.emoji, style: const TextStyle(fontSize: 20)),
                    const SizedBox(height: 4),
                    Text(
                      rpe.label,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.inter10w600.copyWith(
                        color: isSelected
                            ? Colors.white
                            : Colors.white.withValues(alpha: 0.4)),
                    ),
                  ]),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Color _rpeChipColor(RpeLevel rpe) => switch (rpe) {
    RpeLevel.easy => const Color(0xFF4CAF50),
    RpeLevel.moderate => const Color(0xFFFFC107),
    RpeLevel.hard => const Color(0xFFFF9800),
    RpeLevel.exhausted => const Color(0xFFE53935),
  };

  // ═══════════════════════════════════════════════════
  // OPSİYONEL GİRİŞLER (Kalori & Nabız)
  // ═══════════════════════════════════════════════════

  Widget _buildOptionalInputs() {
    return Row(children: [
      Expanded(child: _miniInput(
        controller: _calorieCtrl,
        label: 'Kalori (opsiyonel)',
        hint: _estimatedCalories?.toString() ?? '—',
        icon: Icons.local_fire_department_rounded,
        iconColor: const Color(0xFF00E5BF),
        suffix: 'kcal',
      )),
      const SizedBox(width: 10),
      Expanded(child: _miniInput(
        controller: _heartRateCtrl,
        label: 'Nabız (opsiyonel)',
        hint: '—',
        icon: Icons.favorite_rounded,
        iconColor: const Color(0xFFE53935),
        suffix: 'bpm',
        extraFormatters: [const MaxValueInputFormatter(300)],
        onValueChanged: (_) => _recalcCalories(),
      )),
    ]);
  }

  Widget _buildReadOnlyInputs() {
    final calText = _d.savedCalories != null ? '${_d.savedCalories}' : '—';
    final hrText = _d.savedHeartRate != null ? '${_d.savedHeartRate}' : '—';

    return Row(children: [
      Expanded(child: _readOnlyMetric(
        label: 'KALORİ',
        value: calText,
        suffix: 'kcal',
        icon: Icons.local_fire_department_rounded,
        iconColor: const Color(0xFF00E5BF),
      )),
      const SizedBox(width: 10),
      Expanded(child: _readOnlyMetric(
        label: 'NABIZ',
        value: hrText,
        suffix: 'bpm',
        icon: Icons.favorite_rounded,
        iconColor: const Color(0xFFE53935),
      )),
    ]);
  }

  Widget _miniInput({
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
          Row(children: [
            Icon(icon, size: 14, color: iconColor),
            const SizedBox(width: 6),
            Flexible(child: Text(label,
              style: AppTextStyles.inter10w600.copyWith(
                color: Colors.white.withValues(alpha: 0.3)),
              overflow: TextOverflow.ellipsis)),
          ]),
          const SizedBox(height: 6),
          Row(children: [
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
                    color: Colors.white.withValues(alpha: 0.12)),
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ),
            Text(suffix, style: AppTextStyles.inter11w500.copyWith(
              color: Colors.white.withValues(alpha: 0.3))),
          ]),
        ],
      ),
    );
  }

  Widget _readOnlyMetric({
    required String label,
    required String value,
    required String suffix,
    required IconData icon,
    required Color iconColor,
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
          Row(children: [
            Icon(icon, size: 14, color: iconColor),
            const SizedBox(width: 6),
            Text(label, style: AppTextStyles.inter10w600.copyWith(
              color: Colors.white.withValues(alpha: 0.3))),
          ]),
          const SizedBox(height: 6),
          Row(children: [
            Text(value, style: AppTextStyles.outfit20w700),
            const Spacer(),
            Text(suffix, style: AppTextStyles.inter11w500.copyWith(
              color: Colors.white.withValues(alpha: 0.3))),
          ]),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // ANTRENMAN NOTU
  // ═══════════════════════════════════════════════════

  Widget _buildNoteInput() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: IgnorePointer(
        ignoring: _isHistory,
        child: Opacity(
          opacity: _isHistory ? 0.5 : 1.0,
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
            decoration: BoxDecoration(
              color: _isHistory ? const Color(0xFF141414) : const Color(0xFF1A1A1A),
              borderRadius: BorderRadius.circular(12),
              border: _isHistory
                  ? null
                  : Border.all(color: Colors.white.withValues(alpha: 0.06)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Icon(
                    _isHistory ? Icons.lock_rounded : Icons.notes_rounded,
                    size: 16,
                    color: Colors.white.withValues(alpha: 0.3)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _noteCtrl,
                    readOnly: _isHistory,
                    enabled: !_isHistory,
                    maxLines: 3,
                    maxLength: 280,
                    textInputAction: TextInputAction.done,
                    onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
                    style: AppTextStyles.inter14w400.copyWith(
                      color: Colors.white.withValues(alpha: _isHistory ? 0.5 : 0.8)),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      disabledBorder: InputBorder.none,
                      hintText: _isHistory ? '' : 'Antrenman hakkında not ekle...',
                      hintStyle: AppTextStyles.inter14w400.copyWith(
                        color: Colors.white.withValues(alpha: 0.15)),
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                      counterText: _isHistory ? '' : null,
                      counterStyle: AppTextStyles.inter10w500.copyWith(
                        color: Colors.white.withValues(alpha: 0.15)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // ANTRENMAN SİL (History Ghost Button)
  // ═══════════════════════════════════════════════════

  Widget _buildDeleteButton() {
    return Center(
      child: TextButton(
        onPressed: _deleteSession,
        style: TextButton.styleFrom(
          foregroundColor: const Color(0xFFE53935),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        ),
        child: Text('Antrenmanı Sil',
          style: AppTextStyles.inter14w500.copyWith(
            color: const Color(0xFFE53935).withValues(alpha: 0.7))),
      ),
    );
  }

  Future<void> _deleteSession() async {
    final displayName = _nameCtrl.text.trim().isNotEmpty
        ? _nameCtrl.text.trim()
        : _d.mode.label;

    final confirmed = await showDeleteConfirmationDialog(
      context,
      displayName: displayName,
    );
    if (!confirmed || !mounted) return;

    final id = _d.sessionId;
    if (id == null || id.isEmpty) return;

    // Repository üzerinden sil
    final repo = ref.read(timerHistoryRepositoryProvider);
    await repo.deleteSession(id);

    // ── daily_user_metrics yeniden hesapla ──
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId != null) {
      final now = DateTime.now();
      final metricDateStr =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
      try {
        await Supabase.instance.client.rpc('update_user_daily_metrics', params: {
          'p_user_id': userId,
          'p_date': metricDateStr,
        });
      } catch (rpcErr) {
        debugPrint('⚠️ daily_user_metrics RPC hatası: $rpcErr');
      }
    }

    // Provider state invalidate
    ref.invalidate(timerSessionsProvider(null));
    ref.invalidate(timerOverallStatsProvider);
    ref.invalidate(activityLogNotifierProvider);

    // ── HOME SCREEN: Dairesel grafik (kalori / süre) ──
    // Silme sonrası Ana Sayfa ring chart'ının güncel kalması için
    // haftalık metrikleri sıfırla → otomatik yeniden fetch.
    ref.invalidate(weeklyMetricsProvider);

    // ── PROFILE SCREEN: İstatistik kartları ──
    ref.invalidate(profileStatsProvider);
    // Lig/gamification state senkronizasyonu
    ref.invalidate(leagueStatusProvider);
    ref.invalidate(weeklyScoreProvider);

    if (mounted) context.pop();
  }

  // ═══════════════════════════════════════════════════
  // CTA BUTONLARI
  // ═══════════════════════════════════════════════════

  Widget _buildCtaButtons(Color accent) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(children: [
        // Primary: Kaydet & Kapat
        GestureDetector(
          onTap: _saveAndClose,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              color: accent,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Center(child: Text(
              _isHistory ? 'KAPAT' : 'KAYDET & KAPAT',
              style: AppTextStyles.outfit16w700,
            )),
          ),
        ),
        const SizedBox(height: 10),
        // Secondary: Paylaş
        GestureDetector(
          onTap: _share,
          child: Container(
            key: _shareButtonKey,
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.ios_share_rounded, size: 18,
                  color: Colors.white.withValues(alpha: 0.6)),
                const SizedBox(width: 8),
                Text('PAYLAŞ', style: AppTextStyles.outfit14w600.copyWith(
                  color: Colors.white.withValues(alpha: 0.6))),
              ],
            ),
          ),
        ),
      ]),
    );
  }

  // ═══════════════════════════════════════════════════
  // HELPERS
  // ═══════════════════════════════════════════════════

  double _resolveAvgSeconds() => switch (_d) {
    AmrapSummaryData(:final averageRoundSeconds) => averageRoundSeconds,
    ForTimeSummaryData(:final averageRoundSeconds) => averageRoundSeconds,
    EmomSummaryData() => _d.roundLogs.isNotEmpty
        ? _d.totalElapsed.inSeconds / _d.roundLogs.length
        : 0.0,
    TabataSummaryData() => _d.roundLogs.isNotEmpty
        ? _d.totalElapsed.inSeconds / _d.roundLogs.length
        : 0.0,
  };
}
