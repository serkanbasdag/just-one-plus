// ─────────────────────────────────────────────────────
// Just One+ — Active Timer Screen
// Phase-specific UI, dynamic round counter,
// tree-structured summary, vocal coaching.
// ─────────────────────────────────────────────────────

import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_text_styles.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/router.dart';
import '../../domain/models/timer_mode.dart';
import '../../domain/models/timer_config.dart';
import '../../domain/models/timer_step.dart';
import '../../domain/models/timer_summary_data.dart';
import '../providers/timer_engine_provider.dart';
import '../services/timer_audio_service.dart';
import '../../../../core/services/workout_draft_service.dart';

class ActiveTimerScreen extends ConsumerStatefulWidget {
  final TimerConfig config;
  const ActiveTimerScreen({super.key, required this.config});
  @override
  ConsumerState<ActiveTimerScreen> createState() => _ActiveTimerScreenState();
}

class _ActiveTimerScreenState extends ConsumerState<ActiveTimerScreen>
    with TickerProviderStateMixin {
  late final AnimationController _pulseCtrl;
  late final Animation<double> _pulseAnim;
  final _audio = TimerAudioService.instance;


  // ── Auto-Save Draft ──
  Timer? _autoSaveTimer;
  final _draftService = WorkoutDraftService();
  bool _navigatedToSummary = false;

  static const _restColor = Color(0xFF7A7A7A);
  static const _prepareColor = Color(0xFFFFC107);

  @override
  void initState() {
    super.initState();
    WakelockPlus.enable();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _pulseCtrl = AnimationController(
      duration: const Duration(milliseconds: 1500), vsync: this,
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.6, end: 1.0).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(timerEngineProvider(widget.config).notifier).start();
    });
    // ── Auto-Save: 30sn periyodik draft kayıt ──
    _autoSaveTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _saveDraft(),
    );
  }

  @override
  void dispose() {
    _autoSaveTimer?.cancel();
    _pulseCtrl.dispose();
    WakelockPlus.disable();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  // ── Auto-Save Helper ──
  Future<void> _saveDraft() async {
    try {
      if (!mounted) return;
      final engineState = ref.read(timerEngineProvider(widget.config));
      if (engineState.status == EngineStatus.finished) return;

      final configJson = <String, dynamic>{
        'mode': widget.config.mode.index,
        'blocks': widget.config.blocks.map((b) => {
          'workDurationMs': b.workDuration.inMilliseconds,
          'restDurationMs': b.restDuration.inMilliseconds,
          'rounds': b.rounds,
        }).toList(),
        'restBetweenBlocksMs': widget.config.restBetweenBlocks.inMilliseconds,
        'isDeathBy': widget.config.isDeathBy,
        if (widget.config.intervalSignal != null)
          'intervalSignalMs': widget.config.intervalSignal!.inMilliseconds,
      };

      await _draftService.saveTimerDraft(
        timerMode: widget.config.mode.name,
        displayName: widget.config.mode.label,
        elapsedSeconds: engineState.totalElapsed.inSeconds,
        configJson: configJson,
        roundCounter: engineState.roundCounter,
        currentStepIndex: engineState.currentStepIndex,
      );
    } catch (e) {
      debugPrint('⚠️ [AutoSave] Timer draft save error (swallowed): $e');
    }
  }

  Color _stepColor(StepType? t, Color accent) => switch (t) {
    StepType.prepare => _prepareColor,
    StepType.work => accent,
    StepType.rest || StepType.cooldown => _restColor,
    _ => accent,
  };

  String _stepLabel(StepType t) => switch (t) {
    StepType.prepare => 'HAZIRLAN',
    StepType.work => 'ÇALIŞ',
    StepType.rest => 'DİNLEN',
    StepType.cooldown => 'SOĞUMA',
    StepType.finish => 'BİTTİ',
  };

  String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).abs();
    final s = d.inSeconds.remainder(60).abs();
    if (d.inHours > 0) {
      return '${d.inHours.abs().toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
    }
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  bool get _hasRoundCounter =>
      widget.config.mode == TimerMode.amrap ||
      widget.config.mode == TimerMode.forTime;

  @override
  Widget build(BuildContext context) {
    final es = ref.watch(timerEngineProvider(widget.config));
    final notifier = ref.read(timerEngineProvider(widget.config).notifier);
    final accent = widget.config.mode.accentColor;
    final step = es.currentStep;
    final sc = _stepColor(step?.type, accent);
    final isPrepare = step?.type == StepType.prepare;

    // ── Timer bittiğinde Summary ekranına yönlendir ──
    if (es.status == EngineStatus.finished && !_navigatedToSummary) {
      _navigatedToSummary = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final summaryData = TimerSummaryData.fromEngineState(es);
        context.pushReplacement(AppRoutes.timerSummary, extra: summaryData);
      });
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (d, _) { if (!d) _exitDialog(notifier); },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Column(children: [
            _topBar(es, sc, notifier),
            Expanded(child: Center(
              child: es.status == EngineStatus.finished
                  ? _buildTransitionPlaceholder(accent)
                  : _clockSection(es, sc, notifier),
            )),
            // Phase-specific: hide controls during prepare
            AnimatedOpacity(
              opacity: isPrepare == true ? 0.0 : 1.0,
              duration: const Duration(milliseconds: 400),
              child: AnimatedSlide(
                offset: isPrepare == true ? const Offset(0, 0.5) : Offset.zero,
                duration: const Duration(milliseconds: 400),
                curve: Curves.easeOut,
                child: IgnorePointer(
                  ignoring: isPrepare == true,
                  child: _controls(es, sc, notifier),
                ),
              ),
            ),
            const SizedBox(height: 16),
          ]),
        ),
      ),
    );
  }

  // ── Top Bar ──────────────────────────────────────────

  Widget _topBar(TimerEngineState es, Color sc, TimerEngineNotifier n) {
    final step = es.currentStep;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
      child: Row(children: [
        IconButton(
          onPressed: () => _exitDialog(n),
          icon: Icon(Icons.close_rounded, color: Colors.white.withValues(alpha: 0.5), size: 28),
        ),
        const Spacer(),
        Column(children: [
          Text(widget.config.mode.label, style: AppTextStyles.outfit14w700.copyWith(
            color: sc.withValues(alpha: 0.8),
          )),
          if (step != null && step.type != StepType.finish)
            Text(step.label, style: AppTextStyles.inter12w500.copyWith(
              color: Colors.white.withValues(alpha: 0.4),
            )),
        ]),
        const Spacer(),
        Row(mainAxisSize: MainAxisSize.min, children: [
          GestureDetector(
            onTap: () => setState(() => _audio.isMuted = !_audio.isMuted),
            child: Icon(
              _audio.isMuted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
              color: Colors.white.withValues(alpha: 0.3), size: 20,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(_fmt(es.totalElapsed), style: AppTextStyles.outfit13w700.copyWith(
              fontWeight: FontWeight.w600,
              color: Colors.white.withValues(alpha: 0.4),
            )),
          ),
        ]),
      ]),
    );
  }

  // ── Clock Section ────────────────────────────────────

  Widget _clockSection(TimerEngineState es, Color sc, TimerEngineNotifier n) {
    final step = es.currentStep;
    if (step == null) return const SizedBox.shrink();
    final isUp = step.isCountUp;
    final timeText = _fmt(isUp ? es.elapsed : es.remaining);

    return Column(mainAxisSize: MainAxisSize.min, children: [
      Text(_stepLabel(step.type), style: AppTextStyles.outfit18w700.copyWith(
        color: sc,
      )),

      // Son tur bilgisi
      if (_hasRoundCounter && es.lastRoundSplit != null) ...[
        const SizedBox(height: 6),
        Text('Son Tur: ${_fmt(es.lastRoundSplit!)}', style: AppTextStyles.inter14w600.copyWith(
          color: Colors.white.withValues(alpha: 0.45),
        )),
      ],

      const SizedBox(height: 28),

      // Progress ring + clock
      AnimatedBuilder(animation: _pulseAnim, builder: (ctx, child) {
        return SizedBox(width: 280, height: 280, child: Stack(
          alignment: Alignment.center, children: [
            SizedBox(width: 280, height: 280, child: CircularProgressIndicator(
              value: 1.0, strokeWidth: 6, color: sc.withValues(alpha: 0.08),
              backgroundColor: Colors.transparent,
            )),
            if (!isUp) SizedBox(width: 280, height: 280, child: Transform(
              alignment: Alignment.center,
              transform: Matrix4.rotationY(math.pi),
              child: CircularProgressIndicator(
                value: es.progress, strokeWidth: 6, strokeCap: StrokeCap.round,
                color: sc.withValues(alpha: _pulseAnim.value),
                backgroundColor: Colors.transparent,
              ),
            )),
            Container(width: 240, height: 240, decoration: BoxDecoration(
              shape: BoxShape.circle, boxShadow: [BoxShadow(
                color: sc.withValues(alpha: 0.05 * _pulseAnim.value),
                blurRadius: 60, spreadRadius: 10,
              )],
            )),
            child!,
          ],
        ));
      }, child: Column(mainAxisSize: MainAxisSize.min, children: [
        if (isUp) Icon(Icons.trending_up_rounded, color: sc.withValues(alpha: 0.4), size: 20),
        Text(timeText, style: AppTextStyles.outfit28w800.copyWith(
          fontSize: 72, letterSpacing: 2.0, height: 1.0,
        )),
        if (step.roundNumber != null && step.totalRounds != null)
          Padding(padding: const EdgeInsets.only(top: 8), child: Text(
            '${step.roundNumber}/${step.totalRounds}',
            style: AppTextStyles.inter16w500.copyWith(
              color: Colors.white.withValues(alpha: 0.3)),
          )),
      ])),

      const SizedBox(height: 16),

      // Dynamic round counter — timer dairesinin hemen altında
      if (_hasRoundCounter && step.type == StepType.work)
        _dynamicRoundCounter(es, sc, n),
    ]);
  }

  /// Başlangıçta sadece "+" ikonu, tıklandıkça rakam gösteren sayaç.
  Widget _dynamicRoundCounter(TimerEngineState es, Color sc, TimerEngineNotifier n) {
    final count = es.roundCounter;
    return GestureDetector(
      onTap: () => n.incrementRoundCounter(),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
        width: count == 0 ? 52 : 72,
        height: count == 0 ? 52 : 44,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(count == 0 ? 26 : 22),
          color: sc.withValues(alpha: count == 0 ? 0.1 : 0.15),
          border: Border.all(color: sc.withValues(alpha: 0.35), width: 1.5),
        ),
        child: Center(
          child: count == 0
              ? Icon(Icons.add_rounded, color: sc, size: 28)
              : Text('$count', style: AppTextStyles.outfit22w800.copyWith(color: sc)),
        ),
      ),
    );
  }

  // ── Controls (Bitir | Duraklat | Geç) ────────────────

  Widget _controls(TimerEngineState es, Color sc, TimerEngineNotifier n) {
    if (es.status == EngineStatus.finished) return const SizedBox.shrink();
    final isRunning = es.status == EngineStatus.running;

    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 0, 32, 16),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
        _ctrlBtn(Icons.stop_rounded, 'Bitir',
          Colors.white.withValues(alpha: 0.3), () => _exitDialog(n)),
        _playPause(isRunning, sc, n),
        _ctrlBtn(Icons.skip_next_rounded, 'Geç',
          Colors.white.withValues(alpha: 0.3), () => n.skipStep()),
      ]),
    );
  }

  Widget _playPause(bool running, Color sc, TimerEngineNotifier n) {
    return GestureDetector(
      onTap: () => running ? n.pause() : n.start(),
      child: Container(width: 76, height: 76, decoration: BoxDecoration(
        shape: BoxShape.circle, color: sc,
        boxShadow: [BoxShadow(color: sc.withValues(alpha: 0.4), blurRadius: 20, offset: const Offset(0, 4))],
      ), child: Icon(running ? Icons.pause_rounded : Icons.play_arrow_rounded,
        color: Colors.white, size: 40)),
    );
  }

  Widget _ctrlBtn(IconData icon, String label, Color c, VoidCallback onTap) {
    return GestureDetector(onTap: onTap, child: Column(
      mainAxisSize: MainAxisSize.min, children: [
        Container(width: 52, height: 52, decoration: BoxDecoration(
          shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.06),
          border: Border.all(color: c, width: 1),
        ), child: Icon(icon, color: c, size: 26)),
        const SizedBox(height: 6),
        Text(label, style: AppTextStyles.inter11w500.copyWith(color: c)),
      ],
    ));
  }

  // ── Transition Placeholder (Summary'ye geçerken kısa süre gösterilir) ──

  Widget _buildTransitionPlaceholder(Color accent) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 88, height: 88,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: accent.withValues(alpha: 0.1),
            border: Border.all(color: accent.withValues(alpha: 0.3), width: 2),
          ),
          child: Icon(Icons.check_rounded, size: 44, color: accent),
        ),
        const SizedBox(height: 16),
        Text('Tamamlandı!', style: AppTextStyles.outfit28w800),
      ],
    );
  }

  // ── Exit Dialog ──────────────────────────────────────────────

  void _exitDialog(TimerEngineNotifier n) {
    showDialog(context: context, barrierColor: Colors.black87, builder: (ctx) =>
      AlertDialog(
        backgroundColor: AppColors.surfaceHighest,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Antrenmanı Bitir', style: AppTextStyles.outfit20w700),
        content: Text('Antrenmanı bitirmek istediğinize emin misiniz?',
          style: AppTextStyles.inter14w400.copyWith(
            color: Colors.white.withValues(alpha: 0.6))),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(),
            child: Text('İptal', style: AppTextStyles.inter14w600.copyWith(
              color: Colors.white.withValues(alpha: 0.5)))),
          TextButton(onPressed: () { Navigator.of(ctx).pop(); n.finish(); _draftService.clearDraft(); Navigator.of(context).pop(); },
            child: Text('Bitir', style: AppTextStyles.inter14w600.copyWith(
              color: AppColors.error))),
        ],
      ),
    );
  }
}
