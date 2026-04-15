// ─────────────────────────────────────────────────────
// Just One+ — Antrenman Detay Ekranı
// SliverAppBar ile kapak görseli, bilgi satırları,
// eğitmen bölümü, hedef bölge, antrenman serisi.
// Premium açık tema tasarımı.
// ─────────────────────────────────────────────────────

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../app/router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../data/mock_workout_data.dart';
import '../../domain/models/workout_session_model.dart';
import '../../domain/models/workout_set_model.dart';
import 'workout_series_screen.dart';

class WorkoutDetailScreen extends StatefulWidget {
  final Map<String, dynamic> workout;

  const WorkoutDetailScreen({super.key, required this.workout});

  @override
  State<WorkoutDetailScreen> createState() => _WorkoutDetailScreenState();
}

class _WorkoutDetailScreenState extends State<WorkoutDetailScreen> {
  late bool _isFavorited;

  // ── Workout verilerini çıkart ──
  String get _name => widget.workout['name'] as String? ?? 'İsimsiz Antrenman';
  int? get _sure => widget.workout['sure'] as int?;
  String? get _seviye => widget.workout['seviye'] as String?;
  String? get _hedef => widget.workout['hedef'] as String?;
  String? get _kategori => widget.workout['kategori'] as String?;
  List<dynamic> get _exercises => widget.workout['exercises'] as List<dynamic>? ?? [];
  int get _exerciseCount => _exercises.where((e) => e['type'] == 'exercise').length;

  @override
  void initState() {
    super.initState();
    _isFavorited = MockWorkoutData.favoriteWorkoutNames.contains(_name);
  }

  void _toggleFavorite() {
    setState(() {
      if (_isFavorited) {
        MockWorkoutData.favoriteWorkoutNames.remove(_name);
        _isFavorited = false;
      } else {
        MockWorkoutData.favoriteWorkoutNames.add(_name);
        _isFavorited = true;
      }
    });
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(children: [
          Icon(
            _isFavorited ? Icons.favorite_rounded : Icons.heart_broken_rounded,
            color: Colors.white, size: 18,
          ),
          const SizedBox(width: 10),
          Text(
            _isFavorited ? 'Favorilere eklendi' : 'Favorilerden çıkarıldı',
            style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500),
          ),
        ]),
        backgroundColor: AppColors.surfaceHighest,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // ── İçerik ──
          CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              _buildSliverAppBar(),
              SliverToBoxAdapter(child: _buildBody()),
            ],
          ),
          // ── Footer CTA ──
          Positioned(
            left: 0, right: 0, bottom: 0,
            child: _buildFooterCTA(),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // SLIVER APP BAR — Kapak görseli + aksiyon ikonları
  // ═══════════════════════════════════════════════════

  Widget _buildSliverAppBar() {
    final bgImages = ['assets/images/bg1.jpg', 'assets/images/bg2.jpg', 'assets/images/bg3.jpg'];
    final bgImage = widget.workout['coverImage'] as String? ??
        bgImages[_name.hashCode.abs() % bgImages.length];

    return SliverAppBar(
      expandedHeight: 280,
      pinned: true,
      backgroundColor: Colors.black,
      leading: Padding(
        padding: const EdgeInsets.all(8),
        child: GestureDetector(
          onTap: () => Navigator.of(context).pop(),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.4),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18),
          ),
        ),
      ),
      actions: [
        // Favori
        GestureDetector(
          onTap: _toggleFavorite,
          child: Container(
            width: 40, height: 40,
            margin: const EdgeInsets.only(right: 4),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.4),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                transitionBuilder: (child, anim) => ScaleTransition(scale: anim, child: child),
                child: Icon(
                  _isFavorited ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                  key: ValueKey(_isFavorited),
                  color: _isFavorited ? Colors.red : Colors.white,
                  size: 20,
                ),
              ),
            ),
          ),
        ),
        // Paylaş
        GestureDetector(
          onTap: () => Share.share('$_name — Just One+ Antrenman'),
          child: Container(
            width: 40, height: 40,
            margin: const EdgeInsets.only(right: 12),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.4),
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: Icon(Icons.ios_share_rounded, color: Colors.white, size: 18),
            ),
          ),
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        background: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(bgImage, fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(color: AppColors.surfaceHigh)),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    Colors.black.withOpacity(0.7),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.6],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // BODY — Tüm bilgi bölümleri
  // ═══════════════════════════════════════════════════

  Widget _buildBody() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 120),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Başlık ──
          Text(_name,
            style: GoogleFonts.outfit(fontSize: 26, fontWeight: FontWeight.w800,
                color: Colors.black, height: 1.2)),
          const SizedBox(height: 16),

          // ── Info Row ──
          _buildInfoRow(),
          const SizedBox(height: 28),

          // ── Eğitmen ──
          _buildSectionTitle('EĞİTMEN'),
          const SizedBox(height: 12),
          _buildTrainerTile(),
          const SizedBox(height: 28),

          // ── Hedef ──
          if (_hedef != null) ...[
            _buildSectionTitle('HEDEF'),
            const SizedBox(height: 12),
            _buildInfoTile(Icons.flag_rounded, _hedef!),
            const SizedBox(height: 28),
          ],

          // ── Antrenman Serisi ──
          _buildSectionTitle('ANTRENMAN SERİSİ'),
          const SizedBox(height: 12),
          _buildSeriesTile(),
          const SizedBox(height: 28),

          // ── Hedef Bölge (Anatomi) ──
          _buildSectionTitle('HEDEF BÖLGE'),
          const SizedBox(height: 12),
          _buildTargetZone(),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // INFO ROW — Süre, Seviye, Kategori
  // ═══════════════════════════════════════════════════

  Widget _buildInfoRow() {
    return Wrap(
      spacing: 12, runSpacing: 8,
      children: [
        if (_sure != null) _buildInfoChip(Icons.access_time_rounded, '$_sure Dakika'),
        if (_seviye != null) _buildInfoChip(Icons.signal_cellular_alt_rounded, _seviye!),
        _buildInfoChip(Icons.fitness_center_rounded, _kategori ?? 'Kuvvet'),
        if (_exerciseCount > 0) _buildInfoChip(Icons.format_list_numbered_rounded, '$_exerciseCount Egzersiz'),
      ],
    );
  }

  Widget _buildInfoChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: Colors.grey.shade600),
          const SizedBox(width: 6),
          Text(label,
            style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500,
                color: Colors.grey.shade700)),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // EĞİTMEN — Profil + isim + ok
  // ═══════════════════════════════════════════════════

  Widget _buildTrainerTile() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Container(
            width: 48, height: 48,
            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.person_rounded, color: Colors.grey.shade500, size: 28),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Serkan Başdağ',
                  style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.w700,
                      color: Colors.black)),
                const SizedBox(height: 2),
                Text('Kişisel Antrenör',
                  style: GoogleFonts.inter(fontSize: 12, color: Colors.grey.shade500)),
              ],
            ),
          ),
          Icon(Icons.arrow_forward_ios_rounded, color: Colors.grey.shade400, size: 16),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // INFO TILE — Tekil bilgi satırı
  // ═══════════════════════════════════════════════════

  Widget _buildInfoTile(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: Colors.grey.shade600, size: 20),
          ),
          const SizedBox(width: 14),
          Text(text,
            style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w600,
                color: Colors.black)),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // ANTRENMAN SERİSİ — Navigasyon satırı
  // ═══════════════════════════════════════════════════

  Widget _buildSeriesTile() {
    return InkWell(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => WorkoutSeriesScreen(workout: widget.workout),
          ),
        );
      },
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Row(
          children: [
            Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.playlist_play_rounded, color: Colors.white, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Egzersiz Dizilimi',
                    style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.w700,
                        color: Colors.black)),
                  const SizedBox(height: 2),
                  Text(_exerciseCount > 0 ? '$_exerciseCount egzersiz' : 'Egzersiz eklenmedi',
                    style: GoogleFonts.inter(fontSize: 12, color: Colors.grey.shade500)),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios_rounded, color: Colors.grey.shade400, size: 16),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // HEDEF BÖLGE — Anatomi + kas çipleri
  // ═══════════════════════════════════════════════════

  Widget _buildTargetZone() {
    // Egzersizlerden benzersiz kas gruplarını topla
    final targetMuscles = <String>{};
    for (final ex in _exercises) {
      if (ex['type'] == 'exercise') {
        final exerciseName = ex['exerciseName'] as String? ?? '';
        final matchingExercise = MockWorkoutData.exercises
            .where((e) => e.name == exerciseName)
            .toList();
        if (matchingExercise.isNotEmpty) {
          targetMuscles.add(matchingExercise.first.targetMuscle);
        }
      }
    }

    if (targetMuscles.isEmpty) {
      targetMuscles.addAll(['Göğüs', 'Sırt', 'Bacak']);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Anatomi görseli (placeholder)
        Container(
          height: 180,
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.accessibility_new_rounded, size: 72, color: Colors.grey.shade300),
              const SizedBox(height: 8),
              Text('Anatomi Görseli',
                style: GoogleFonts.inter(fontSize: 12, color: Colors.grey.shade400)),
            ],
          ),
        ),
        const SizedBox(height: 14),
        // Kas çipleri
        Wrap(
          spacing: 8, runSpacing: 8,
          children: targetMuscles.map((muscle) => Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.black,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(muscle,
              style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600,
                  color: Colors.white)),
          )).toList(),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════
  // SECTION TITLE
  // ═══════════════════════════════════════════════════

  Widget _buildSectionTitle(String title) {
    return Text(title,
      style: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.w700,
          color: Colors.grey.shade500, letterSpacing: 1.2));
  }

  // ═══════════════════════════════════════════════════
  // FOOTER CTA — ANTRENMANA BAŞLA butonu
  // ═══════════════════════════════════════════════════

  Widget _buildFooterCTA() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: GestureDetector(
          onTap: _startCountdown,
          child: Container(
            height: 56,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.black,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(
              child: Text('ANTRENMANA BAŞLA',
                style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.w700,
                    color: Colors.white, letterSpacing: 1.5)),
            ),
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // GERİ SAYIM ANİMASYONU — 3… 2… 1… BAŞLA!
  // ═══════════════════════════════════════════════════

  void _startCountdown() {
    showGeneralDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withOpacity(0.92),
      pageBuilder: (dialogCtx, _, __) {
        return _CountdownOverlay(
          onComplete: () {
            // Dialogu kapat
            Navigator.of(dialogCtx).pop();

            // WorkoutSessionModel oluştur ve yönlendir
            final session = _buildWorkoutSession();
            context.push(AppRoutes.workoutSession, extra: session);
          },
        );
      },
    );
  }

  /// Map tabanlı workout verisini WorkoutSessionModel'e dönüştürür.
  WorkoutSessionModel _buildWorkoutSession() {
    // Exercises listesinden ExerciseWithSets oluştur
    final exerciseItems = <ExerciseWithSets>[];

    for (final item in _exercises) {
      if (item['type'] == 'exercise') {
        final exerciseName = item['exerciseName'] as String? ?? '';

        // Mock kataloğundan egzersizi bul
        final matchingExercises = MockWorkoutData.exercises
            .where((e) => e.name == exerciseName)
            .toList();

        if (matchingExercises.isNotEmpty) {
          final exercise = matchingExercises.first;
          final sets = item['sets'] as int? ?? 3;
          final reps = item['reps'] as int? ?? 10;

          exerciseItems.add(
            ExerciseWithSets(
              exercise: exercise,
              sets: List.generate(
                sets,
                (i) => WorkoutSetModel(
                  id: '${exercise.id}-set-${i + 1}',
                  setNumber: i + 1,
                  reps: reps,
                ),
              ),
              restSeconds: item['restSeconds'] as int? ?? 90,
            ),
          );
        }
      }
    }

    return WorkoutSessionModel(
      id: 'session-${DateTime.now().millisecondsSinceEpoch}',
      title: _name,
      estimatedMinutes: _sure ?? 30,
      difficulty: _seviye ?? 'Orta Seviye',
      exercises: exerciseItems,
    );
  }
}

// ═══════════════════════════════════════════════════
// GERİ SAYIM OVERLAY WIDGET'I
// ═══════════════════════════════════════════════════

class _CountdownOverlay extends StatefulWidget {
  final VoidCallback onComplete;

  const _CountdownOverlay({required this.onComplete});

  @override
  State<_CountdownOverlay> createState() => _CountdownOverlayState();
}

class _CountdownOverlayState extends State<_CountdownOverlay>
    with SingleTickerProviderStateMixin {
  int _count = 3;
  Timer? _timer;
  late final AnimationController _scaleController;
  late final Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _scaleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _scaleAnim = Tween<double>(begin: 0.5, end: 1.2).animate(
      CurvedAnimation(parent: _scaleController, curve: Curves.elasticOut),
    );

    _scaleController.forward();

    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_count <= 1) {
        _timer?.cancel();
        widget.onComplete();
      } else {
        setState(() => _count--);
        _scaleController
          ..reset()
          ..forward();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _scaleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Center(
        child: ScaleTransition(
          scale: _scaleAnim,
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
                '$_count',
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
}
