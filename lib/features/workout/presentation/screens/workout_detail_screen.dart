// ─────────────────────────────────────────────────────
// Just One+ — Master Workout Detail Screen
// SliverAppBar ile kapak görseli, bilgi satırları,
// eğitmen bölümü, hedef bölge, antrenman serisi.
// Premium FitXOS Dark Theme.
// ─────────────────────────────────────────────────────


import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../../../app/router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../data/repositories/workout_repository.dart';
import '../../data/models/workout_exercise_model.dart';
import '../../domain/models/workout_session_model.dart';
import '../../domain/models/workout_set_model.dart';

import '../widgets/anatomy_atlas_widget.dart';
import 'workout_series_screen.dart';
import '../../../../shared/widgets/just_plus_loader_widget.dart';

class WorkoutDetailScreen extends ConsumerStatefulWidget {
  final Map<String, dynamic> workout;

  const WorkoutDetailScreen({super.key, required this.workout});

  @override
  ConsumerState<WorkoutDetailScreen> createState() => _WorkoutDetailScreenState();
}

class _WorkoutDetailScreenState extends ConsumerState<WorkoutDetailScreen> {
  late bool _isFavorited;

  // ── Workout verilerini çıkart (Supabase snake_case + eski Türkçe key uyumu) ──
  String get _name =>
      widget.workout['title'] as String? ??
      widget.workout['name'] as String? ??
      'İsimsiz Antrenman';
  String? get _workoutId => widget.workout['id'] as String?;
  int? get _sure =>
      (widget.workout['duration_minutes'] as num?)?.toInt() ??
      widget.workout['sure'] as int?;
  String? get _seviye =>
      widget.workout['level'] as String? ??
      widget.workout['seviye'] as String?;
  String? get _hedef =>
      widget.workout['goal'] as String? ??
      widget.workout['hedef'] as String?;
  String? get _kategori =>
      widget.workout['category'] as String? ??
      widget.workout['kategori'] as String?;
  String? get _thumbnailUrl =>
      widget.workout['thumbnail_url'] as String? ??
      widget.workout['coverImage'] as String?;
  String? get _description =>
      widget.workout['description'] as String?;
  List<dynamic> get _exercises => widget.workout['exercises'] as List<dynamic>? ?? [];
  int get _exerciseCount => _exercises.where((e) => e['type'] == 'exercise').length;

  @override
  void initState() {
    super.initState();
    _isFavorited = ref.read(favoriteWorkoutNamesProvider).contains(_name);
  }

  void _toggleFavorite() {
    setState(() {
      if (_isFavorited) {
        ref.read(favoriteWorkoutNamesProvider.notifier).update((s) => {...s}..remove(_name));
        _isFavorited = false;
      } else {
        ref.read(favoriteWorkoutNamesProvider.notifier).update((s) => {...s, _name});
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
      backgroundColor: Colors.black,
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
    final fallbackBg = bgImages[_name.hashCode.abs() % bgImages.length];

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
            if (_thumbnailUrl != null && _thumbnailUrl!.isNotEmpty)
              CachedNetworkImage(
                imageUrl: _thumbnailUrl!,
                fit: BoxFit.cover,
                placeholder: (_, __) => Container(color: AppColors.surfaceHigh),
                errorWidget: (_, __, ___) => Image.asset(fallbackBg, fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(color: AppColors.surfaceHigh)),
              )
            else
              Image.asset(fallbackBg, fit: BoxFit.cover,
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
                color: Colors.white, height: 1.2)),
          const SizedBox(height: 16),

          // ── Info Row ──
          _buildInfoRow(),
          const SizedBox(height: 20),

          // ── Açıklama ──
          if (_description != null && _description!.trim().isNotEmpty) ...[
            Text(
              _description!,
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w400,
                color: Colors.grey.shade400,
                height: 1.6,
              ),
            ),
            const SizedBox(height: 28),
          ] else
            const SizedBox(height: 8),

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

          // ── Egzersiz Dizilimi (Dinamik) ──
          _buildSectionTitle('EGZERSİZ DİZİLİMİ'),
          const SizedBox(height: 12),
          _buildDynamicExerciseList(),
          const SizedBox(height: 28),

          // ── Bölge Analizi (Dinamik Anatomi) ──
          _buildDynamicRegionAnalysis(),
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
        color: const Color(0xFF2C2C2E),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: Colors.grey.shade400),
          const SizedBox(width: 6),
          Text(label,
            style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500,
                color: Colors.grey.shade300)),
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
        color: const Color(0xFF1C1C1E),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF2C2C2E)),
      ),
      child: Row(
        children: [
          Container(
            width: 48, height: 48,
            decoration: const BoxDecoration(
              color: Color(0xFF2C2C2E),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.person_rounded, color: Colors.grey.shade400, size: 28),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.workout['assignerName'] as String? ?? 'Serkan Başdağ',
                  style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.w700,
                      color: Colors.white)),
                const SizedBox(height: 2),
                Text(widget.workout['assignerRole'] as String? ?? 'Kişisel Antrenör',
                  style: GoogleFonts.inter(fontSize: 12, color: Colors.grey.shade500)),
              ],
            ),
          ),
          Icon(Icons.arrow_forward_ios_rounded, color: Colors.grey.shade500, size: 16),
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
        color: const Color(0xFF1C1C1E),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF2C2C2E)),
      ),
      child: Row(
        children: [
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(
              color: const Color(0xFF2C2C2E),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: Colors.grey.shade400, size: 20),
          ),
          const SizedBox(width: 14),
          Text(text,
            style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w600,
                color: Colors.white)),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // EGZERSİZ DİZİLİMİ — Supabase'den Dinamik
  // ═══════════════════════════════════════════════════

  Widget _buildDynamicExerciseList() {
    if (_workoutId == null) return _buildFallbackSeriesTile();

    final exercisesAsync = ref.watch(workoutExercisesProvider(_workoutId!));

    return exercisesAsync.when(
      loading: () => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFF1C1C1E),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFF2C2C2E)),
        ),
        child: const JustPlusLoaderWidget(size: 80),
      ),
      error: (_, __) => _buildFallbackSeriesTile(),
      data: (exercises) {
        // Her zaman özet kart göster — flat liste YOK (DRY)
        final exerciseOnly = exercises.where((e) => e.isExercise).length;
        return _buildExerciseSeriesTile(exerciseOnly);
      },
    );
  }

  /// Supabase verisi yoksa eski navigasyon satırına fallback
  Widget _buildFallbackSeriesTile() {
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
          color: const Color(0xFF1C1C1E),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFF2C2C2E)),
        ),
        child: Row(
          children: [
            Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                color: const Color(0xFF2C2C2E),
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
                        color: Colors.white)),
                  const SizedBox(height: 2),
                  Text(_exerciseCount > 0 ? '$_exerciseCount egzersiz' : 'Egzersiz eklenmedi',
                    style: GoogleFonts.inter(fontSize: 12, color: Colors.grey.shade500)),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios_rounded, color: Colors.grey.shade500, size: 16),
          ],
        ),
      ),
    );
  }

  /// Supabase egzersiz sayısıyla özet yönlendirme kartı
  Widget _buildExerciseSeriesTile(int count) {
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
          color: const Color(0xFF1C1C1E),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFF2C2C2E)),
        ),
        child: Row(
          children: [
            Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                color: const Color(0xFF2C2C2E),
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
                        color: Colors.white)),
                  const SizedBox(height: 2),
                  Text(count > 0 ? '$count egzersiz' : 'Egzersiz eklenmedi',
                    style: GoogleFonts.inter(fontSize: 12, color: Colors.grey.shade500)),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios_rounded, color: Colors.grey.shade500, size: 16),
          ],
        ),
      ),
    );
  }


  // ═══════════════════════════════════════════════════
  // BÖLGE ANALİZİ — Unified Data (Supabase → Local Fallback)
  // ═══════════════════════════════════════════════════

  Widget _buildDynamicRegionAnalysis() {
    // 1) Supabase ID varsa → Riverpod provider'dan dene
    if (_workoutId != null) {
      final exercisesAsync = ref.watch(workoutExercisesProvider(_workoutId!));

      return exercisesAsync.when(
        loading: () => Container(
          height: 200,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xFF0C0C0C),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFF222222), width: 0.5),
          ),
          child: const Center(
            child: SizedBox(
              width: 24, height: 24,
              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white38),
            ),
          ),
        ),
        error: (_, __) => _buildAnatomyFromLocalOrEmpty(),
        data: (exercises) {
          final (:primaries, :secondaries) = _aggregateMuscles(exercises);

          // Supabase verisi boşsa → local fallback
          if (primaries.isEmpty && secondaries.isEmpty) {
            return _buildAnatomyFromLocalOrEmpty();
          }

          return _buildAnatomyContainer(primaries, secondaries);
        },
      );
    }

    // 2) Supabase ID yoksa → doğrudan local veriden dene
    return _buildAnatomyFromLocalOrEmpty();
  }

  /// Unified: local/mock egzersiz verisinden anatomi haritası oluştur.
  /// Veri yoksa empty state göster.
  Widget _buildAnatomyFromLocalOrEmpty() {
    final (:primaries, :secondaries) = _aggregateMusclesFromLocal();
    if (primaries.isEmpty && secondaries.isEmpty) {
      return _buildEmptyAnatomyState();
    }
    return _buildAnatomyContainer(primaries, secondaries);
  }

  /// Anatomi haritası container widget'ı (DRY)
  Widget _buildAnatomyContainer(List<String> primaries, List<String> secondaries) {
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

  /// Supabase WorkoutExerciseModel listesinden kas analizi
  ({List<String> primaries, List<String> secondaries})
      _aggregateMuscles(List<WorkoutExerciseModel> exercises) {
    final primarySet = <String>{};
    final secondarySet = <String>{};

    for (final item in exercises) {
      if (!item.isExercise || item.exercise == null) continue;

      final ex = item.exercise!;

      if (ex.target.isNotEmpty) {
        primarySet.add(ex.target);
      }

      for (final s in ex.synergists) {
        if (!primarySet.contains(s)) {
          secondarySet.add(s);
        }
      }
    }

    secondarySet.removeWhere((s) => primarySet.contains(s));
    return (primaries: primarySet.toList(), secondaries: secondarySet.toList());
  }

  /// Local Map verisinden kas analizi.
  /// Egzersiz adından Supabase kataloğunu arar → target + synergists çıkarır.
  ({List<String> primaries, List<String> secondaries})
      _aggregateMusclesFromLocal() {
    final primarySet = <String>{};
    final secondarySet = <String>{};

    for (final item in _exercises) {
      if (item['type'] != 'exercise') continue;

      final exerciseName = item['exerciseName'] as String? ?? '';
      final targetFromMap = item['target'] as String? ?? '';

      // Önce map'teki target'ı ekle
      if (targetFromMap.isNotEmpty) {
        primarySet.add(targetFromMap);
      }

      // Supabase kataloğundan eşleşen egzersizi bul → synergists al
      final catalog = ref.read(exerciseCatalogProvider).valueOrNull ?? [];
      final match = catalog
          .where((e) => e.name == exerciseName)
          .toList();

      if (match.isNotEmpty) {
        final ex = match.first;

        // target boşsa katalogdakini kullan
        if (targetFromMap.isEmpty && ex.target.isNotEmpty) {
          primarySet.add(ex.target);
        }

        for (final s in ex.synergists) {
          if (!primarySet.contains(s)) {
            secondarySet.add(s);
          }
        }
      }
    }

    secondarySet.removeWhere((s) => primarySet.contains(s));
    return (primaries: primarySet.toList(), secondaries: secondarySet.toList());
  }

  Widget _buildEmptyAnatomyState() {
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

  // ═══════════════════════════════════════════════════
  // SECTION TITLE
  // ═══════════════════════════════════════════════════

  Widget _buildSectionTitle(String title) {
    return Text(title,
      style: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.w700,
          color: Colors.grey.shade400, letterSpacing: 1.2));
  }

  // ═══════════════════════════════════════════════════
  // FOOTER CTA — ANTRENMANA BAŞLA butonu
  // ═══════════════════════════════════════════════════

  Widget _buildFooterCTA() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      decoration: BoxDecoration(
        color: Colors.black,
        border: Border(
          top: BorderSide(color: const Color(0xFF2C2C2E), width: 0.5),
        ),
      ),
      child: SafeArea(
        top: false,
        child: GestureDetector(
          onTap: _startSession,
          child: Container(
            height: 56,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(
              child: Text('ANTRENMANA BAŞLA',
                style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.w700,
                    color: Colors.black, letterSpacing: 1.5)),
            ),
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // SESSION START — WorkoutSessionScreen'e yönlendir
  // Supabase veya Local fark etmez → tek master player.
  // ═══════════════════════════════════════════════════

  void _startSession() {
    debugPrint('[WorkoutDetail] _startSession çağrıldı. workoutId=$_workoutId');

    try {
      // 1) Supabase provider'dan çek
      if (_workoutId != null) {
        final exercisesAsync = ref.read(workoutExercisesProvider(_workoutId!));
        debugPrint('[WorkoutDetail] exercisesAsync state: '
            'isLoading=${exercisesAsync.isLoading}, '
            'hasValue=${exercisesAsync.hasValue}, '
            'hasError=${exercisesAsync.hasError}');

        // Hala yükleniyorsa → SnackBar ile bilgilendir ve tekrar dene
        if (exercisesAsync.isLoading) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Egzersiz verileri yükleniyor...',
                  style: GoogleFonts.inter(fontWeight: FontWeight.w500)),
              backgroundColor: const Color(0xFF1C1C1E),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              duration: const Duration(seconds: 2),
            ),
          );
          return;
        }

        // Hata durumu → log + fallback'e geç
        if (exercisesAsync.hasError) {
          debugPrint('[WorkoutDetail] Provider error: ${exercisesAsync.error}');
        }

        // Veri yüklendiyse ve doluysa → Supabase verisini session modeline çevir
        final supabaseExercises = exercisesAsync.valueOrNull;

        if (supabaseExercises != null && supabaseExercises.isNotEmpty) {
          final exercisesOnly = supabaseExercises.where((e) => e.isExercise && e.exercise != null).toList();
          debugPrint('[WorkoutDetail] Supabase exercises: ${exercisesOnly.length} egzersiz');

          if (exercisesOnly.isNotEmpty) {
            final session = _buildSessionFromSupabase(exercisesOnly);
            debugPrint('[WorkoutDetail] Session oluşturuldu: ${session.exercises.length} egzersiz → navigasyon');
            if (context.mounted) {
              context.push(AppRoutes.workoutSession, extra: session);
            }
            return;
          }
        }
      }

      // 2) Fallback — Local/mock veriden session oluştur
      final session = _buildWorkoutSession();
      debugPrint('[WorkoutDetail] Local session: ${session.exercises.length} egzersiz');

      if (session.exercises.isNotEmpty) {
        if (context.mounted) {
          context.push(AppRoutes.workoutSession, extra: session);
        }
        return;
      }

      // 3) Hiç veri yok → Egzersiz dizilimine yönlendir
      debugPrint('[WorkoutDetail] Hiç egzersiz bulunamadı → WorkoutSeriesScreen\'e yönlendiriliyor');
      if (context.mounted) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => WorkoutSeriesScreen(workout: widget.workout),
          ),
        );
      }
    } catch (e, stack) {
      debugPrint('[WorkoutDetail] ⚠️ _startSession HATA: $e');
      debugPrint('[WorkoutDetail] Stack: $stack');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.white, size: 18),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Antrenman başlatılamadı. Lütfen tekrar deneyin.',
                    style: GoogleFonts.inter(fontWeight: FontWeight.w500, fontSize: 13),
                  ),
                ),
              ],
            ),
            backgroundColor: const Color(0xFFD32F2F),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  /// Supabase'den gelen WorkoutExerciseModel listesini
  /// WorkoutSessionModel'e dönüştürür.
  WorkoutSessionModel _buildSessionFromSupabase(
      List<WorkoutExerciseModel> models) {
    final exerciseItems = <ExerciseWithSets>[];

    for (final model in models) {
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
              ),
            ),
            restSeconds: model.restSeconds,
          ),
        );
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

  /// Map tabanlı workout verisini WorkoutSessionModel'e dönüştürür (local/mock).
  WorkoutSessionModel _buildWorkoutSession() {
    final exerciseItems = <ExerciseWithSets>[];

    for (final item in _exercises) {
      if (item['type'] == 'exercise') {
        final exerciseName = item['exerciseName'] as String? ?? '';

        // Supabase kataloğundan egzersizi bul
        final catalog = ref.read(exerciseCatalogProvider).valueOrNull ?? [];
        final matchingExercises = catalog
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

  void _showNoExerciseWarning() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Bu antrenman için henüz egzersiz eklenmemiş.',
            style: GoogleFonts.inter(fontWeight: FontWeight.w500)),
        backgroundColor: const Color(0xFF1C1C1E),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 2),
      ),
    );
  }
}
