// ─────────────────────────────────────────────────────
// Just One+ — Antrenman Detay Ekranı
// SliverAppBar ile kapak görseli, bilgi satırları,
// eğitmen bölümü, hedef bölge, antrenman serisi.
// Premium açık tema tasarımı.
// ─────────────────────────────────────────────────────


import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../app/router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../data/mock_workout_data.dart';
import '../../domain/models/exercise_model.dart';
import '../../domain/models/workout_session_model.dart';
import '../../domain/models/workout_set_model.dart';
import '../widgets/anatomy_atlas_widget.dart';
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

          // ── Bölge Analizi (Dinamik Anatomi) ──
          _buildRegionAnalysis(),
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
                Text(widget.workout['assignerName'] as String? ?? 'Serkan Başdağ',
                  style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.w700,
                      color: Colors.black)),
                const SizedBox(height: 2),
                Text(widget.workout['assignerRole'] as String? ?? 'Kişisel Antrenör',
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
  // BÖLGE ANALİZİ — Dinamik Anatomi Atlas
  // Antrenman içindeki TÜM egzersizlerin birincil ve
  // ikincil kaslarını toplar, AnatomyAtlasWidget'a gönderir.
  // ═══════════════════════════════════════════════════

  /// Antrenman egzersiz listesinden birleştirilmiş kas verileri döner.
  /// Birincil kaslar [Set] olarak toplanır.
  /// İkincil kaslar ayrı bir [Set] olarak toplanır.
  /// Bir kas birincil listede zaten varsa ikincil listeye EKLENmez
  /// (renk çakışmasını önler).
  ({List<String> primaries, List<String> secondaries}) _aggregateMuscles() {
    final primarySet = <String>{};
    final secondarySet = <String>{};

    for (final ex in _exercises) {
      if (ex['type'] != 'exercise') continue;

      // Egzersizi katalogdan bul
      ExerciseModel? found;

      // Önce exerciseId ile dene
      final exerciseId = ex['exerciseId'] as String?;
      if (exerciseId != null && exerciseId.isNotEmpty) {
        final matches = MockWorkoutData.exercises.where((e) => e.id == exerciseId);
        if (matches.isNotEmpty) found = matches.first;
      }

      // exerciseId bulunamazsa exerciseName ile dene
      if (found == null) {
        final exerciseName = ex['exerciseName'] as String? ?? ex['name'] as String? ?? '';
        if (exerciseName.isNotEmpty) {
          final matches = MockWorkoutData.exercises.where((e) => e.name == exerciseName);
          if (matches.isNotEmpty) found = matches.first;
        }
      }

      // Doğrudan Map'te target varsa (assigned workouts yapısı)
      if (found == null) {
        final directTarget = ex['target'] as String?;
        if (directTarget != null && directTarget.isNotEmpty) {
          primarySet.add(directTarget);
        }
        continue;
      }

      // Birincil kas
      if (found.target.isNotEmpty) {
        primarySet.add(found.target);
      }

      // İkincil kaslar — birincilde zaten varsa EKLEME
      for (final s in found.synergists) {
        if (!primarySet.contains(s)) {
          secondarySet.add(s);
        }
      }
    }

    // Son kontrol: ikincil setten birincilde olanları çıkar
    secondarySet.removeWhere((s) => primarySet.contains(s));

    return (
      primaries: primarySet.toList(),
      secondaries: secondarySet.toList(),
    );
  }

  /// Dinamik Bölge Analizi bileşeni.
  /// Eski placeholder "Hedef Bölge" kartının yerini alır.
  Widget _buildRegionAnalysis() {
    final (:primaries, :secondaries) = _aggregateMuscles();

    // Hiç kas verisi yoksa fallback
    if (primaries.isEmpty && secondaries.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFF0C0C0C),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF222222), width: 0.5),
        ),
        child: Center(
          child: Text(
            'Egzersiz eklendikçe\nbölge analizi görünecek',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 13,
              color: Colors.grey.shade600,
              height: 1.5,
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF0C0C0C),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF222222), width: 0.5),
      ),
      child: AnatomyAtlasWidget(
        primaryMuscles: primaries,
        secondaryMuscles: secondaries,
      ),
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
          onTap: _startSession,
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
  // GERİ SAYIM → workout_session_screen.dart'a taşındı
  // Burada direkt yönlendirme yapılır.

  void _startSession() {
    final session = _buildWorkoutSession();
    context.push(AppRoutes.workoutSession, extra: session);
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

