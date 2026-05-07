// ─────────────────────────────────────────────────────
// Just One+ — Active Timer Screen
// Phase-specific UI, dynamic round counter,
// tree-structured summary, vocal coaching.
// ─────────────────────────────────────────────────────

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../../../app/theme/app_colors.dart';
import '../../domain/models/timer_mode.dart';
import '../../domain/models/timer_config.dart';
import '../../domain/models/timer_step.dart';
import '../../domain/models/round_log.dart';
import '../providers/timer_engine_provider.dart';
import '../services/timer_audio_service.dart';
import '../../data/repositories/timer_history_repository.dart';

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
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    WakelockPlus.disable();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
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

  String _fmtSplit(Duration d) {
    final m = d.inMinutes.remainder(60);
    final s = d.inSeconds.remainder(60);
    return m > 0 ? '${m}dk ${s}sn' : '${s}sn';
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
                  ? _finishedView(es) : _clockSection(es, sc, notifier),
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
          icon: Icon(Icons.close_rounded, color: Colors.white.withOpacity(0.5), size: 28),
        ),
        const Spacer(),
        Column(children: [
          Text(widget.config.mode.label, style: GoogleFonts.outfit(
            fontSize: 14, fontWeight: FontWeight.w700,
            color: sc.withOpacity(0.8), letterSpacing: 2.0,
          )),
          if (step != null && step.type != StepType.finish)
            Text(step.label, style: GoogleFonts.inter(
              fontSize: 12, fontWeight: FontWeight.w500,
              color: Colors.white.withOpacity(0.4),
            )),
        ]),
        const Spacer(),
        Row(mainAxisSize: MainAxisSize.min, children: [
          GestureDetector(
            onTap: () => setState(() => _audio.isMuted = !_audio.isMuted),
            child: Icon(
              _audio.isMuted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
              color: Colors.white.withOpacity(0.3), size: 20,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.06),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(_fmt(es.totalElapsed), style: GoogleFonts.outfit(
              fontSize: 13, fontWeight: FontWeight.w600,
              color: Colors.white.withOpacity(0.4),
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
      Text(_stepLabel(step.type), style: GoogleFonts.outfit(
        fontSize: 18, fontWeight: FontWeight.w700, color: sc, letterSpacing: 3.0,
      )),

      // Son tur bilgisi
      if (_hasRoundCounter && es.lastRoundSplit != null) ...[
        const SizedBox(height: 6),
        Text('Son Tur: ${_fmt(es.lastRoundSplit!)}', style: GoogleFonts.inter(
          fontSize: 14, fontWeight: FontWeight.w600,
          color: Colors.white.withOpacity(0.45),
        )),
      ],

      const SizedBox(height: 28),

      // Progress ring + clock
      AnimatedBuilder(animation: _pulseAnim, builder: (ctx, child) {
        return SizedBox(width: 280, height: 280, child: Stack(
          alignment: Alignment.center, children: [
            SizedBox(width: 280, height: 280, child: CircularProgressIndicator(
              value: 1.0, strokeWidth: 6, color: sc.withOpacity(0.08),
              backgroundColor: Colors.transparent,
            )),
            if (!isUp) SizedBox(width: 280, height: 280, child: Transform(
              alignment: Alignment.center,
              transform: Matrix4.rotationY(math.pi),
              child: CircularProgressIndicator(
                value: es.progress, strokeWidth: 6, strokeCap: StrokeCap.round,
                color: sc.withOpacity(_pulseAnim.value),
                backgroundColor: Colors.transparent,
              ),
            )),
            Container(width: 240, height: 240, decoration: BoxDecoration(
              shape: BoxShape.circle, boxShadow: [BoxShadow(
                color: sc.withOpacity(0.05 * _pulseAnim.value),
                blurRadius: 60, spreadRadius: 10,
              )],
            )),
            child!,
          ],
        ));
      }, child: Column(mainAxisSize: MainAxisSize.min, children: [
        if (isUp) Icon(Icons.trending_up_rounded, color: sc.withOpacity(0.4), size: 20),
        Text(timeText, style: GoogleFonts.outfit(
          fontSize: 72, fontWeight: FontWeight.w800, color: Colors.white,
          letterSpacing: 2.0, height: 1.0,
        )),
        if (step.roundNumber != null && step.totalRounds != null)
          Padding(padding: const EdgeInsets.only(top: 8), child: Text(
            '${step.roundNumber}/${step.totalRounds}',
            style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w500,
              color: Colors.white.withOpacity(0.3)),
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
          color: sc.withOpacity(count == 0 ? 0.1 : 0.15),
          border: Border.all(color: sc.withOpacity(0.35), width: 1.5),
        ),
        child: Center(
          child: count == 0
              ? Icon(Icons.add_rounded, color: sc, size: 28)
              : Text('$count', style: GoogleFonts.outfit(
                  fontSize: 22, fontWeight: FontWeight.w800, color: sc)),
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
          Colors.white.withOpacity(0.3), () => _exitDialog(n)),
        _playPause(isRunning, sc, n),
        _ctrlBtn(Icons.skip_next_rounded, 'Geç',
          Colors.white.withOpacity(0.3), () => n.skipStep()),
      ]),
    );
  }

  Widget _playPause(bool running, Color sc, TimerEngineNotifier n) {
    return GestureDetector(
      onTap: () => running ? n.pause() : n.start(),
      child: Container(width: 76, height: 76, decoration: BoxDecoration(
        shape: BoxShape.circle, color: sc,
        boxShadow: [BoxShadow(color: sc.withOpacity(0.4), blurRadius: 20, offset: const Offset(0, 4))],
      ), child: Icon(running ? Icons.pause_rounded : Icons.play_arrow_rounded,
        color: Colors.white, size: 40)),
    );
  }

  Widget _ctrlBtn(IconData icon, String label, Color c, VoidCallback onTap) {
    return GestureDetector(onTap: onTap, child: Column(
      mainAxisSize: MainAxisSize.min, children: [
        Container(width: 52, height: 52, decoration: BoxDecoration(
          shape: BoxShape.circle, color: Colors.white.withOpacity(0.06),
          border: Border.all(color: c, width: 1),
        ), child: Icon(icon, color: c, size: 26)),
        const SizedBox(height: 6),
        Text(label, style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w500, color: c)),
      ],
    ));
  }

  // ── Finished View ────────────────────────────────────

  Widget _finishedView(TimerEngineState es) {
    final accent = widget.config.mode.accentColor;
    final logs = es.roundLogs;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      physics: const BouncingScrollPhysics(),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 88, height: 88, decoration: BoxDecoration(
          shape: BoxShape.circle, color: accent.withOpacity(0.1),
          border: Border.all(color: accent.withOpacity(0.3), width: 2),
        ), child: Icon(Icons.check_rounded, size: 44, color: accent)),
        const SizedBox(height: 16),
        Text('Tamamlandı!', style: GoogleFonts.outfit(
          fontSize: 28, fontWeight: FontWeight.w800, color: Colors.white, letterSpacing: 1.5)),
        const SizedBox(height: 6),
        Text('Toplam: ${_fmt(es.totalElapsed)}', style: GoogleFonts.inter(
          fontSize: 16, fontWeight: FontWeight.w500, color: Colors.white.withOpacity(0.5))),

        if (logs.isNotEmpty) ...[
          const SizedBox(height: 20),
          _treeSummary(logs, accent, es),
        ],

        const SizedBox(height: 24),
        GestureDetector(
          onTap: () {
            // Otomatik Supabase kayıt
            ref.read(timerHistoryRepositoryProvider).saveSession(
              engineState: es,
            );
            Navigator.of(context).pop();
          },
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(color: accent, borderRadius: BorderRadius.circular(16)),
            child: Center(child: Text('Kapat', style: GoogleFonts.outfit(
              fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white))),
          ),
        ),
        const SizedBox(height: 16),
      ]),
    );
  }

  // ── Tree-Structured Summary ──────────────────────────

  Widget _treeSummary(List<RoundLog> logs, Color accent, TimerEngineState es) {
    // Logları blockLabel'a göre grupla
    final groups = <String, List<RoundLog>>{};
    for (final log in logs) {
      final key = log.blockLabel ?? 'Genel';
      groups.putIfAbsent(key, () => []);
      groups[key]!.add(log);
    }

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface, borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Column(children: [
        // Başlık
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: accent.withOpacity(0.06),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(13)),
          ),
          child: Row(children: [
            Icon(Icons.analytics_outlined, color: accent, size: 18),
            const SizedBox(width: 8),
            Text('Antrenman Özeti', style: GoogleFonts.outfit(
              fontSize: 15, fontWeight: FontWeight.w700,
              color: Colors.white.withOpacity(0.8))),
          ]),
        ),
        // Grup bazlı tree
        ...groups.entries.map((entry) =>
          _buildGroup(entry.key, entry.value, accent, groups.length > 1)),
        // Genel ortalama
        if (logs.length > 1) ...[
          const Divider(color: AppColors.divider, height: 1),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(children: [
              const SizedBox(width: 24),
              Expanded(child: Text('Ortalama', style: GoogleFonts.inter(
                fontSize: 13, fontWeight: FontWeight.w700,
                color: Colors.white.withOpacity(0.5)))),
              SizedBox(width: 56, child: Text(
                '${es.averageRoundSeconds.toStringAsFixed(1)}s',
                textAlign: TextAlign.right, style: GoogleFonts.outfit(
                  fontSize: 13, fontWeight: FontWeight.w700, color: accent),
              )),
              const SizedBox(width: 56),
            ]),
          ),
        ],
      ]),
    );
  }

  Widget _buildGroup(String title, List<RoundLog> logs, Color accent, bool showHeader) {
    return Column(children: [
      // Grup başlık (birden fazla grup varsa göster)
      if (showHeader) ...[
        const Divider(color: AppColors.divider, height: 1),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          color: accent.withOpacity(0.04),
          child: Text(title, style: GoogleFonts.outfit(
            fontSize: 13, fontWeight: FontWeight.w700,
            color: accent, letterSpacing: 0.5)),
        ),
      ],
      // Sütun başlıkları
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        color: Colors.white.withOpacity(0.02),
        child: Row(children: [
          SizedBox(width: 24, child: Text('#', style: _hdr(), textAlign: TextAlign.center)),
          const SizedBox(width: 8),
          Expanded(child: Text('Tur', style: _hdr())),
          SizedBox(width: 56, child: Text('Süre', style: _hdr(), textAlign: TextAlign.right)),
          SizedBox(width: 56, child: Text('Δ', style: _hdr(), textAlign: TextAlign.right)),
        ]),
      ),
      const Divider(color: AppColors.divider, height: 1),
      // Satırlar — delta aynı grup içinde hesaplanır
      ...List.generate(logs.length, (i) {
        final log = logs[i];
        final prev = i > 0 ? logs[i - 1] : null;
        return _logRow(log, prev, accent, i);
      }),
    ]);
  }

  Widget _logRow(RoundLog log, RoundLog? prev, Color accent, int i) {
    String dt = '';
    Color dc = Colors.white.withOpacity(0.3);
    if (prev != null) {
      final d = (log.splitTime - prev.splitTime).inSeconds;
      if (d > 0) { dt = '+${d}s'; dc = const Color(0xFFEF5350); }
      else if (d < 0) { dt = '${d}s'; dc = const Color(0xFF66BB6A); }
      else { dt = '0s'; }
    }
    // Tur numarasını label'dan çıkar (1-based within group)
    final displayIndex = i + 1;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      color: i.isEven ? Colors.transparent : Colors.white.withOpacity(0.015),
      child: Row(children: [
        SizedBox(width: 24, child: Text('$displayIndex', textAlign: TextAlign.center,
          style: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.w600,
            color: Colors.white.withOpacity(0.4)))),
        const SizedBox(width: 8),
        Expanded(child: Row(children: [
          Flexible(child: Text(log.label, overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500,
              color: log.wasSkipped ? Colors.white.withOpacity(0.3) : Colors.white.withOpacity(0.7),
              decoration: log.wasSkipped ? TextDecoration.lineThrough : null))),
          if (log.wasSkipped) ...[
            const SizedBox(width: 4),
            Text('GEÇ', style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w700,
              color: const Color(0xFFFFC107))),
          ],
        ])),
        SizedBox(width: 56, child: Text(_fmtSplit(log.splitTime), textAlign: TextAlign.right,
          style: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.w600, color: accent))),
        SizedBox(width: 56, child: Text(dt, textAlign: TextAlign.right,
          style: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.w700, color: dc))),
      ]),
    );
  }

  TextStyle _hdr() => GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w600,
    color: Colors.white.withOpacity(0.3), letterSpacing: 0.5);

  // ── Exit Dialog ──────────────────────────────────────

  void _exitDialog(TimerEngineNotifier n) {
    showDialog(context: context, barrierColor: Colors.black87, builder: (ctx) =>
      AlertDialog(
        backgroundColor: AppColors.surfaceHighest,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Antrenmanı Bitir', style: GoogleFonts.outfit(
          fontSize: 20, fontWeight: FontWeight.w700, color: Colors.white)),
        content: Text('Antrenmanı bitirmek istediğinize emin misiniz?',
          style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w400,
            color: Colors.white.withOpacity(0.6))),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(),
            child: Text('İptal', style: GoogleFonts.inter(fontSize: 14,
              fontWeight: FontWeight.w600, color: Colors.white.withOpacity(0.5)))),
          TextButton(onPressed: () { Navigator.of(ctx).pop(); n.finish(); Navigator.of(context).pop(); },
            child: Text('Bitir', style: GoogleFonts.inter(fontSize: 14,
              fontWeight: FontWeight.w600, color: AppColors.error))),
        ],
      ),
    );
  }
}
