// ─────────────────────────────────────────────────────
// Just One+ — Workout Player Screen
// Faz 16.2: Adım adım interaktif antrenman ekranı
// Egzersiz/Dinlenme geçişli, geriye sayan kronometre
// ─────────────────────────────────────────────────────

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../data/models/workout_exercise_model.dart';
import '../controllers/workout_player_controller.dart';

/// Aktif antrenman oynatıcı — adım adım egzersiz rehberi.
class WorkoutPlayerScreen extends ConsumerStatefulWidget {
  final List<WorkoutExerciseModel> exercises;
  final String workoutTitle;

  const WorkoutPlayerScreen({
    super.key,
    required this.exercises,
    required this.workoutTitle,
  });

  @override
  ConsumerState<WorkoutPlayerScreen> createState() =>
      _WorkoutPlayerScreenState();
}

class _WorkoutPlayerScreenState extends ConsumerState<WorkoutPlayerScreen>
    with TickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnim;

  @override
  void initState() {
    super.initState();
    // Dinlenme sayacı için nabız animasyonu
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(workoutPlayerProvider(widget.exercises));
    final controller =
        ref.read(workoutPlayerProvider(widget.exercises).notifier);

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            // ── Üst: Header + İlerleme ──
            _buildHeader(state),

            // ── Orta: Dinamik İçerik ──
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 400),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                child: _buildCenterContent(state, controller),
              ),
            ),

            // ── Alt: Aksiyon Butonu ──
            _buildActionButton(state, controller),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // HEADER — İlerleme çubuğu + Başlık + Geri
  // ═══════════════════════════════════════════════════

  Widget _buildHeader(WorkoutPlayerState state) {
    final totalSteps = state.items.length;
    final currentStep = state.currentIndex.clamp(0, totalSteps);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Column(
        children: [
          // ── Üst satır: Geri + Başlık + Süre ──
          Row(
            children: [
              GestureDetector(
                onTap: () => _showExitDialog(context),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.close_rounded,
                    color: Colors.white70,
                    size: 20,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.workoutTitle,
                      style: GoogleFonts.outfit(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Adım ${currentStep + 1}/$totalSteps',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: Colors.white38,
                      ),
                    ),
                  ],
                ),
              ),
              // Toplam süre
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.timer_outlined,
                        size: 14, color: Colors.white.withValues(alpha: 0.5)),
                    const SizedBox(width: 4),
                    Text(
                      state.formattedElapsed,
                      style: GoogleFonts.outfit(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.white70,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // ── İlerleme çubuğu ──
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: state.progress,
              minHeight: 4,
              backgroundColor: Colors.white.withValues(alpha: 0.08),
              valueColor:
                  const AlwaysStoppedAnimation<Color>(Color(0xFFB8FF6E)),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // CENTER — Egzersiz / Dinlenme / Tamamlandı
  // ═══════════════════════════════════════════════════

  Widget _buildCenterContent(
      WorkoutPlayerState state, WorkoutPlayerController controller) {
    switch (state.phase) {
      case PlayerPhase.exercise:
        return _buildExerciseView(state);
      case PlayerPhase.rest:
        return _buildRestView(state);
      case PlayerPhase.completed:
        return _buildCompletedView(state);
    }
  }

  // ── Egzersiz Görünümü ──
  Widget _buildExerciseView(WorkoutPlayerState state) {
    final item = state.currentItem!;
    final exercise = item.exercise;

    return Padding(
      key: ValueKey('exercise_${state.currentIndex}_${state.currentSet}'),
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // ── Kapak görseli ──
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: SizedBox(
              height: 260,
              width: double.infinity,
              child: exercise?.thumbnailUrl != null &&
                      exercise!.thumbnailUrl!.isNotEmpty
                  ? CachedNetworkImage(
                      imageUrl: exercise.thumbnailUrl!,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => _imagePlaceholder(),
                      errorWidget: (_, __, ___) => _imagePlaceholder(),
                    )
                  : _imagePlaceholder(),
            ),
          ),
          const SizedBox(height: 28),

          // ── Egzersiz adı ──
          Text(
            exercise?.name ?? 'Egzersiz',
            textAlign: TextAlign.center,
            style: GoogleFonts.outfit(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 8),

          // ── Hedef kas ──
          if (exercise?.target != null && exercise!.target.isNotEmpty)
            Text(
              exercise.target.toUpperCase(),
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: const Color(0xFFB8FF6E),
                letterSpacing: 2,
              ),
            ),
          const SizedBox(height: 32),

          // ── Set / Tekrar ──
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 20),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.08),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildStatColumn(
                    'SET', '${state.currentSet}/${item.sets}'),
                Container(
                  width: 1,
                  height: 40,
                  margin: const EdgeInsets.symmetric(horizontal: 32),
                  color: Colors.white.withValues(alpha: 0.1),
                ),
                _buildStatColumn('TEKRAR', '${item.reps}'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatColumn(String label, String value) {
    return Column(
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: Colors.white38,
            letterSpacing: 2,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style: GoogleFonts.outfit(
            fontSize: 36,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
      ],
    );
  }

  // ── Dinlenme Görünümü — Circular Timer ──
  Widget _buildRestView(WorkoutPlayerState state) {
    final item = state.currentItem;
    final totalRest = item?.restSeconds ?? 60;
    final fraction = totalRest > 0 ? state.timeRemaining / totalRest : 0.0;

    return Padding(
      key: ValueKey('rest_${state.currentIndex}_${state.currentSet}'),
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'DİNLENME',
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Colors.white38,
              letterSpacing: 3,
            ),
          ),
          const SizedBox(height: 40),

          // ── Devasa Circular Timer ──
          AnimatedBuilder(
            animation: _pulseAnim,
            builder: (_, child) => Transform.scale(
              scale: _pulseAnim.value,
              child: child,
            ),
            child: SizedBox(
              width: 220,
              height: 220,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Background ring
                  SizedBox(
                    width: 220,
                    height: 220,
                    child: CircularProgressIndicator(
                      value: 1.0,
                      strokeWidth: 6,
                      color: Colors.white.withValues(alpha: 0.06),
                    ),
                  ),
                  // Progress ring
                  SizedBox(
                    width: 220,
                    height: 220,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: fraction, end: fraction),
                      duration: const Duration(milliseconds: 300),
                      builder: (_, value, __) => CircularProgressIndicator(
                        value: value,
                        strokeWidth: 6,
                        strokeCap: StrokeCap.round,
                        color: const Color(0xFFB8FF6E),
                      ),
                    ),
                  ),
                  // Timer text
                  Text(
                    '${state.timeRemaining}',
                    style: GoogleFonts.outfit(
                      fontSize: 72,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 40),

          // ── Sonraki egzersiz ipucu ──
          _buildNextExerciseHint(state),
        ],
      ),
    );
  }

  Widget _buildNextExerciseHint(WorkoutPlayerState state) {
    // Sonraki egzersiz item'ını bul
    WorkoutExerciseModel? nextExercise;
    for (int i = state.currentIndex + 1; i < state.items.length; i++) {
      if (state.items[i].isExercise) {
        nextExercise = state.items[i];
        break;
      }
    }
    if (nextExercise == null) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Sıradaki: ',
            style: GoogleFonts.inter(
              fontSize: 13,
              color: Colors.white38,
            ),
          ),
          Flexible(
            child: Text(
              nextExercise.exercise?.name ?? 'Egzersiz',
              style: GoogleFonts.outfit(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.white70,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  // ── Tamamlandı Görünümü ──
  Widget _buildCompletedView(WorkoutPlayerState state) {
    return Padding(
      key: const ValueKey('completed'),
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Konfeti ikonu
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFFB8FF6E).withValues(alpha: 0.12),
            ),
            child: const Icon(
              Icons.emoji_events_rounded,
              size: 52,
              color: Color(0xFFB8FF6E),
            ),
          ),
          const SizedBox(height: 32),
          Text(
            'Tebrikler!',
            style: GoogleFonts.outfit(
              fontSize: 32,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Antrenmanı başarıyla tamamladın.',
            style: GoogleFonts.inter(
              fontSize: 15,
              color: Colors.white54,
            ),
          ),
          const SizedBox(height: 40),
          // İstatistikler
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.08),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildCompletedStat(
                    Icons.timer_outlined, state.formattedElapsed, 'Süre'),
                _buildCompletedStat(Icons.fitness_center_rounded,
                    '${state.exerciseItemCount}', 'Egzersiz'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompletedStat(IconData icon, String value, String label) {
    return Column(
      children: [
        Icon(icon, color: const Color(0xFFB8FF6E), size: 24),
        const SizedBox(height: 8),
        Text(
          value,
          style: GoogleFonts.outfit(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: GoogleFonts.inter(fontSize: 12, color: Colors.white38),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════
  // ALT — Aksiyon Butonu
  // ═══════════════════════════════════════════════════

  Widget _buildActionButton(
      WorkoutPlayerState state, WorkoutPlayerController controller) {
    if (state.phase == PlayerPhase.completed) {
      return _buildBottomButton(
        label: 'ANTRENMANI KAPAT',
        color: const Color(0xFFB8FF6E),
        textColor: Colors.black,
        onTap: () => context.pop(),
      );
    }

    if (state.phase == PlayerPhase.rest) {
      return _buildBottomButton(
        label: 'DİNLENMEYİ GEÇ',
        color: Colors.white.withValues(alpha: 0.1),
        textColor: Colors.white,
        onTap: () {
          HapticFeedback.lightImpact();
          controller.skipRest();
        },
      );
    }

    // Egzersiz adımı
    final item = state.currentItem!;
    final isLastSet = state.currentSet >= item.sets;

    return _buildBottomButton(
      label: isLastSet ? 'SONRAKİ EGZERSİZ' : 'SETİ BİTİR',
      color: Colors.white,
      textColor: Colors.black,
      onTap: () {
        HapticFeedback.mediumImpact();
        controller.completeSet();
      },
    );
  }

  Widget _buildBottomButton({
    required String label,
    required Color color,
    required Color textColor,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: double.infinity,
          height: 60,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Center(
            child: Text(
              label,
              style: GoogleFonts.outfit(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: textColor,
                letterSpacing: 1.5,
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // HELPERS
  // ═══════════════════════════════════════════════════

  Widget _imagePlaceholder() {
    return Container(
      color: const Color(0xFF1A1A1A),
      child: Center(
        child: Icon(
          Icons.fitness_center_rounded,
          size: 48,
          color: Colors.white.withValues(alpha: 0.08),
        ),
      ),
    );
  }

  void _showExitDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1C1C1E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Antrenmanı bırak?',
          style: GoogleFonts.outfit(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Text(
          'İlerleme kaydedilmeyecek.',
          style: GoogleFonts.inter(
            color: Colors.white54,
            fontSize: 14,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              'Devam Et',
              style: GoogleFonts.outfit(
                color: const Color(0xFFB8FF6E),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              context.pop();
            },
            child: Text(
              'Bırak',
              style: GoogleFonts.outfit(
                color: Colors.red.shade400,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
