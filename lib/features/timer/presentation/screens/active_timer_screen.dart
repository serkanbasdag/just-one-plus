// ─────────────────────────────────────────────────────
// Just One+ — Active Timer Ekranı
// Premium tam-ekran zamanlayıcı UI.
// "Quiet Strength" tasarım dili.
// Rest=Gri, round logging, delta analizi, audio/haptic.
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

/// Aktif Zamanlayıcı — Premium tam-ekran UI.
class ActiveTimerScreen extends ConsumerStatefulWidget {
  final TimerConfig config;

  const ActiveTimerScreen({super.key, required this.config});

  @override
  ConsumerState<ActiveTimerScreen> createState() => _ActiveTimerScreenState();
}

class _ActiveTimerScreenState extends ConsumerState<ActiveTimerScreen>
    with TickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;
  final _audio = TimerAudioService.instance;

  @override
  void initState() {
    super.initState();

    // Ekran uyku modunu engelle
    WakelockPlus.enable();

    // Tam ekran immersive
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

    // Pulse animasyonu (progress ring glow)
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.6, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // Motoru otomatik başlat
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(timerEngineProvider(widget.config).notifier).start();
    });
  }

  @override
  void dispose() {
    _pulseController.dispose();
    WakelockPlus.disable();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  // ─── Renkler ─────────────────────────────────────────
  // Quiet Strength: Rest = Premium Gri, Work = Mod rengi

  static const _restColor = Color(0xFF7A7A7A); // Sessiz güç grisi
  static const _prepareColor = Color(0xFFFFC107); // Amber

  Color _getStepColor(StepType? type, Color modeAccent) {
    switch (type) {
      case StepType.prepare:
        return _prepareColor;
      case StepType.work:
        return modeAccent;
      case StepType.rest:
      case StepType.cooldown:
        return _restColor;
      case StepType.finish:
        return modeAccent;
      case null:
        return modeAccent;
    }
  }

  String _getStepTypeLabel(StepType type) {
    switch (type) {
      case StepType.prepare:
        return 'HAZIRLAN';
      case StepType.work:
        return 'ÇALIŞ';
      case StepType.rest:
        return 'DİNLEN';
      case StepType.cooldown:
        return 'SOĞUMA';
      case StepType.finish:
        return 'BİTTİ';
    }
  }

  String _formatTime(Duration d) {
    final minutes = d.inMinutes.remainder(60).abs();
    final seconds = d.inSeconds.remainder(60).abs();
    if (d.inHours > 0) {
      final hours = d.inHours.abs();
      return '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    }
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  String _formatSplit(Duration d) {
    final m = d.inMinutes.remainder(60);
    final s = d.inSeconds.remainder(60);
    if (m > 0) return '${m}dk ${s}sn';
    return '${s}sn';
  }

  // ─── Build ───────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final engineState = ref.watch(timerEngineProvider(widget.config));
    final notifier = ref.read(timerEngineProvider(widget.config).notifier);
    final accent = widget.config.mode.accentColor;
    final step = engineState.currentStep;
    final stepColor = _getStepColor(step?.type, accent);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _showExitDialog(context, notifier);
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Column(
            children: [
              _buildTopBar(engineState, stepColor, notifier),
              Expanded(
                child: Center(
                  child: engineState.status == EngineStatus.finished
                      ? _buildFinishedView(engineState)
                      : _buildClockSection(engineState, stepColor),
                ),
              ),
              _buildControls(engineState, stepColor, notifier),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Üst Bar ─────────────────────────────────────────

  Widget _buildTopBar(
      TimerEngineState state, Color stepColor, TimerEngineNotifier notifier) {
    final step = state.currentStep;

    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
      child: Row(
        children: [
          IconButton(
            onPressed: () => _showExitDialog(context, notifier),
            icon: Icon(
              Icons.close_rounded,
              color: Colors.white.withOpacity(0.5),
              size: 28,
            ),
          ),
          const Spacer(),
          Column(
            children: [
              Text(
                widget.config.mode.label,
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: stepColor.withOpacity(0.8),
                  letterSpacing: 2.0,
                ),
              ),
              if (step != null && step.type != StepType.finish)
                Text(
                  step.label,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: Colors.white.withOpacity(0.4),
                  ),
                ),
            ],
          ),
          const Spacer(),
          // Toplam süre + Ses kontrol
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              GestureDetector(
                onTap: () {
                  setState(() {
                    _audio.isMuted = !_audio.isMuted;
                  });
                },
                child: Icon(
                  _audio.isMuted
                      ? Icons.volume_off_rounded
                      : Icons.volume_up_rounded,
                  color: Colors.white.withOpacity(0.3),
                  size: 20,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _formatTime(state.totalElapsed),
                  style: GoogleFonts.outfit(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.white.withOpacity(0.4),
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ─── Merkez Saat ─────────────────────────────────────

  Widget _buildClockSection(TimerEngineState state, Color stepColor) {
    final step = state.currentStep;
    if (step == null) return const SizedBox.shrink();

    final isCountUp = step.isCountUp;
    final displayDuration = isCountUp ? state.elapsed : state.remaining;
    final timeText = _formatTime(displayDuration);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Aşama etiketi
        Text(
          _getStepTypeLabel(step.type),
          style: GoogleFonts.outfit(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: stepColor,
            letterSpacing: 3.0,
          ),
        ),
        const SizedBox(height: 32),

        // Progress ring + saat
        AnimatedBuilder(
          animation: _pulseAnimation,
          builder: (context, child) {
            return SizedBox(
              width: 280,
              height: 280,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Track ring
                  SizedBox(
                    width: 280,
                    height: 280,
                    child: CircularProgressIndicator(
                      value: 1.0,
                      strokeWidth: 6,
                      color: stepColor.withOpacity(0.08),
                      backgroundColor: Colors.transparent,
                    ),
                  ),
                  // Progress ring
                  if (!isCountUp)
                    SizedBox(
                      width: 280,
                      height: 280,
                      child: Transform(
                        alignment: Alignment.center,
                        transform: Matrix4.rotationY(math.pi),
                        child: CircularProgressIndicator(
                          value: state.progress,
                          strokeWidth: 6,
                          strokeCap: StrokeCap.round,
                          color:
                              stepColor.withOpacity(_pulseAnimation.value),
                          backgroundColor: Colors.transparent,
                        ),
                      ),
                    ),
                  // Glow
                  Container(
                    width: 240,
                    height: 240,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: stepColor.withOpacity(
                              0.05 * _pulseAnimation.value),
                          blurRadius: 60,
                          spreadRadius: 10,
                        ),
                      ],
                    ),
                  ),
                  child!,
                ],
              ),
            );
          },
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isCountUp)
                Icon(
                  Icons.trending_up_rounded,
                  color: stepColor.withOpacity(0.4),
                  size: 20,
                ),
              Text(
                timeText,
                style: GoogleFonts.outfit(
                  fontSize: 72,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  letterSpacing: 2.0,
                  height: 1.0,
                ),
              ),
              if (step.roundNumber != null && step.totalRounds != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    '${step.roundNumber}/${step.totalRounds}',
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: Colors.white.withOpacity(0.3),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // FOR TIME tur sayacı
        if (widget.config.mode == TimerMode.forTime &&
            state.forTimeRound > 0)
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: stepColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                  color: stepColor.withOpacity(0.2), width: 1),
            ),
            child: Text(
              'Tur: ${state.forTimeRound}',
              style: GoogleFonts.outfit(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: stepColor,
              ),
            ),
          ),
      ],
    );
  }

  // ─── Bitiş + Özet ───────────────────────────────────

  Widget _buildFinishedView(TimerEngineState state) {
    final accent = widget.config.mode.accentColor;
    final logs = state.roundLogs;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      physics: const BouncingScrollPhysics(),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Onay ikonu
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: accent.withOpacity(0.1),
              border: Border.all(color: accent.withOpacity(0.3), width: 2),
            ),
            child: Icon(Icons.check_rounded, size: 44, color: accent),
          ),
          const SizedBox(height: 16),
          Text(
            'Tamamlandı!',
            style: GoogleFonts.outfit(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Toplam: ${_formatTime(state.totalElapsed)}',
            style: GoogleFonts.inter(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: Colors.white.withOpacity(0.5),
            ),
          ),
          const SizedBox(height: 24),

          // Özet tablo
          if (logs.isNotEmpty) ...[
            _buildSummaryHeader(accent),
            const SizedBox(height: 8),
            _buildSummaryTable(logs, accent),
            const SizedBox(height: 24),
          ],

          // Kapat butonu
          GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(
                color: accent,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Center(
                child: Text(
                  'Kapat',
                  style: GoogleFonts.outfit(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildSummaryHeader(Color accent) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: accent.withOpacity(0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent.withOpacity(0.12), width: 1),
      ),
      child: Row(
        children: [
          Icon(Icons.analytics_outlined, color: accent, size: 18),
          const SizedBox(width: 8),
          Text(
            'Antrenman Özeti',
            style: GoogleFonts.outfit(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Colors.white.withOpacity(0.8),
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryTable(List<RoundLog> logs, Color accent) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Colors.white.withOpacity(0.06),
          width: 1,
        ),
      ),
      child: Column(
        children: [
          // Tablo başlık
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.03),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(13)),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 36,
                  child: Text('#',
                      style: _headerStyle(), textAlign: TextAlign.center),
                ),
                Expanded(
                  flex: 3,
                  child: Text('Tur', style: _headerStyle()),
                ),
                SizedBox(
                  width: 60,
                  child: Text('Süre',
                      style: _headerStyle(), textAlign: TextAlign.right),
                ),
                SizedBox(
                  width: 60,
                  child: Text('Δ',
                      style: _headerStyle(), textAlign: TextAlign.right),
                ),
              ],
            ),
          ),
          const Divider(
            color: AppColors.divider,
            height: 1,
          ),
          // Satırlar
          ...List.generate(logs.length, (i) {
            final log = logs[i];
            final prevLog = i > 0 ? logs[i - 1] : null;
            return _buildLogRow(log, prevLog, accent, i);
          }),
        ],
      ),
    );
  }

  Widget _buildLogRow(
      RoundLog log, RoundLog? prevLog, Color accent, int index) {
    // Delta hesabı
    String deltaText = '';
    Color deltaColor = Colors.white.withOpacity(0.3);

    if (prevLog != null) {
      final delta = log.splitTime - prevLog.splitTime;
      final deltaSec = delta.inSeconds;

      if (deltaSec > 0) {
        deltaText = '+${deltaSec}s';
        deltaColor = const Color(0xFFEF5350); // Yavaşladı — kırmızı
      } else if (deltaSec < 0) {
        deltaText = '${deltaSec}s';
        deltaColor = const Color(0xFF66BB6A); // Hızlandı — yeşil
      } else {
        deltaText = '0s';
        deltaColor = Colors.white.withOpacity(0.3);
      }
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: index.isEven
            ? Colors.transparent
            : Colors.white.withOpacity(0.015),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 36,
            child: Text(
              '${log.roundIndex}',
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.white.withOpacity(0.4),
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    log.label,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: log.wasSkipped
                          ? Colors.white.withOpacity(0.3)
                          : Colors.white.withOpacity(0.7),
                      decoration: log.wasSkipped
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                ),
                if (log.wasSkipped) ...[
                  const SizedBox(width: 4),
                  Text(
                    'GEÇ',
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFFFFC107),
                    ),
                  ),
                ],
              ],
            ),
          ),
          SizedBox(
            width: 60,
            child: Text(
              _formatSplit(log.splitTime),
              textAlign: TextAlign.right,
              style: GoogleFonts.outfit(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: accent,
              ),
            ),
          ),
          SizedBox(
            width: 60,
            child: Text(
              deltaText,
              textAlign: TextAlign.right,
              style: GoogleFonts.outfit(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: deltaColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  TextStyle _headerStyle() => GoogleFonts.inter(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: Colors.white.withOpacity(0.3),
        letterSpacing: 0.5,
      );

  // ─── Alt Kontroller ──────────────────────────────────

  Widget _buildControls(
      TimerEngineState state, Color stepColor, TimerEngineNotifier notifier) {
    if (state.status == EngineStatus.finished) {
      return const SizedBox.shrink();
    }

    final isForTime = widget.config.mode == TimerMode.forTime;
    final isRunning = state.status == EngineStatus.running;
    final isPrepare = state.currentStep?.type == StepType.prepare;

    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 0, 32, 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildControlButton(
            icon: Icons.stop_rounded,
            label: 'Bitir',
            color: Colors.white.withOpacity(0.3),
            onTap: () => _showExitDialog(context, notifier),
            size: 52,
          ),
          if (isForTime && !isPrepare)
            _buildForTimeRoundButton(stepColor, notifier, state)
          else
            _buildPlayPauseButton(isRunning, stepColor, notifier),
          _buildControlButton(
            icon: Icons.skip_next_rounded,
            label: 'Geç',
            color: Colors.white.withOpacity(0.3),
            onTap: () => notifier.skipStep(),
            size: 52,
          ),
        ],
      ),
    );
  }

  Widget _buildPlayPauseButton(
      bool isRunning, Color stepColor, TimerEngineNotifier notifier) {
    return GestureDetector(
      onTap: () {
        if (isRunning) {
          notifier.pause();
        } else {
          notifier.start();
        }
      },
      child: Container(
        width: 76,
        height: 76,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: stepColor,
          boxShadow: [
            BoxShadow(
              color: stepColor.withOpacity(0.4),
              blurRadius: 20,
              spreadRadius: 0,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Icon(
          isRunning ? Icons.pause_rounded : Icons.play_arrow_rounded,
          color: Colors.white,
          size: 40,
        ),
      ),
    );
  }

  Widget _buildForTimeRoundButton(
      Color stepColor, TimerEngineNotifier notifier, TimerEngineState state) {
    final isRunning = state.status == EngineStatus.running;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: () {
            if (isRunning) {
              notifier.pause();
            } else {
              notifier.start();
            }
          },
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withOpacity(0.1),
              border: Border.all(
                color: stepColor.withOpacity(0.3),
                width: 1,
              ),
            ),
            child: Icon(
              isRunning ? Icons.pause_rounded : Icons.play_arrow_rounded,
              color: Colors.white.withOpacity(0.7),
              size: 22,
            ),
          ),
        ),
        const SizedBox(height: 10),
        GestureDetector(
          onTap: () => notifier.incrementForTimeRound(),
          child: Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: stepColor,
              boxShadow: [
                BoxShadow(
                  color: stepColor.withOpacity(0.4),
                  blurRadius: 20,
                  spreadRadius: 0,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Icon(
              Icons.add_rounded,
              color: Colors.white,
              size: 40,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
    double size = 48,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withOpacity(0.06),
              border: Border.all(color: color, width: 1),
            ),
            child: Icon(icon, color: color, size: size * 0.5),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  // ─── Çıkış Dialogu ──────────────────────────────────

  void _showExitDialog(BuildContext context, TimerEngineNotifier notifier) {
    showDialog(
      context: context,
      barrierColor: Colors.black87,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceHighest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: Text(
          'Antrenmanı Bitir',
          style: GoogleFonts.outfit(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        content: Text(
          'Antrenmanı bitirmek istediğinize emin misiniz?',
          style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w400,
            color: Colors.white.withOpacity(0.6),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              'İptal',
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.white.withOpacity(0.5),
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              notifier.finish();
              Navigator.of(context).pop();
            },
            child: Text(
              'Bitir',
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.error,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
