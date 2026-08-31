// ─────────────────────────────────────────────────────
// Just One+ — Egzersiz Detay Ekranı
// CMS (Web Panel) uyumlu — tüm veriler ExerciseModel'den gelir.
// Faz 9.6: Egzersiz Geçmişi, Dinamik Grafik ve 1RM Analizi
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';
// fl_chart ve intl kaldırıldı — Geçmiş modülü Supabase entegrasyonu bekliyor

import '../../../../core/extensions/string_extensions.dart';
import '../../../../core/presentation/widgets/cached_image.dart';
import '../../../../shared/widgets/just_plus_loader_widget.dart';
import '../../domain/models/exercise_model.dart';
import '../../domain/models/muscle_mapper.dart';
import '../../data/repositories/workout_repository.dart';
import '../widgets/anatomy_atlas_widget.dart';
import '../widgets/mini_exercise_atlas_card.dart';
import '../widgets/report_exercise_bottom_sheet.dart';

class ExerciseDetailScreen extends ConsumerStatefulWidget {
  /// Sayfaya SADECE id geçilir — tam model provider'dan çekilir.
  final String exerciseId;

  /// Opsiyonel: zaten yüklü bir model varsa ilk render için kullan.
  /// Provider cevap verene kadar bu gösterilir (optimistic UI).
  final ExerciseModel? initialExercise;

  const ExerciseDetailScreen({
    super.key,
    required this.exerciseId,
    this.initialExercise,
  });

  @override
  ConsumerState<ExerciseDetailScreen> createState() => _ExerciseDetailScreenState();
}

class _ExerciseDetailScreenState extends ConsumerState<ExerciseDetailScreen> {
  bool _isFavorite = false;
  bool _showGif = false;
  final _shareButtonKey = GlobalKey();

  // ── Alternatif Egzersizler Sayfalama State ──
  final List<ExerciseModel> _alternatives = [];
  bool _hasMoreAlternatives = true;
  bool _loadingMore = false;
  bool _initialAlternativesLoaded = false;
  /// Hangi grafiğin çizileceğini belirler: 'Weight', 'Volume', '1RM'
  // _selectedMetric kaldırıldı — geçmiş modülü Supabase entegrasyonu bekliyor

  /// Tek kaynak (Single Source of Truth): provider'dan veya optimistic initial
  ExerciseModel? get _resolvedExercise {
    final providerValue = ref.watch(exerciseByIdProvider(widget.exerciseId));
    return providerValue.valueOrNull ?? widget.initialExercise;
  }

  ExerciseModel get _ex => _resolvedExercise ?? ExerciseModel(
    id: widget.exerciseId,
    name: 'Yükleniyor...',
    target: '',
    equipment: '',
  );

  // Egzersiz geçmiş verisi — Supabase entegrasyonu bekliyor
  // Şimdilik boş liste döner, UI zaten isEmpty kontrolü yapıyor.

  /// Ekipman ikonları
  IconData get _equipmentIcon {
    final eq = _ex.equipment.toLowerCase();
    if (eq.contains('barbell') || eq.contains('dumbbell')) return Icons.fitness_center_rounded;
    if (eq.contains('cable')) return Icons.cable_rounded;
    if (eq.contains('machine') || eq.contains('leverage')) return Icons.precision_manufacturing_rounded;
    if (eq.contains('body weight') || eq.contains('bodyweight')) return Icons.accessibility_new_rounded;
    if (eq.contains('band')) return Icons.radio_button_unchecked_rounded;
    return Icons.fitness_center_rounded;
  }

  /// Egzersiz tipi ikonları
  IconData get _typeIcon {
    switch (_ex.exerciseType) {
      case 'Kuvvet':
        return Icons.fitness_center_rounded;
      case 'Kardiyo':
        return Icons.monitor_heart_rounded;
      case 'İzometrik':
        return Icons.timer_rounded;
      case 'Esneklik':
        return Icons.self_improvement_rounded;
      default:
        return Icons.fitness_center_rounded;
    }
  }

  void _share() {
    final RenderBox? box =
        _shareButtonKey.currentContext?.findRenderObject() as RenderBox?;
    final Rect? origin = box != null
        ? (box.localToGlobal(Offset.zero) & box.size)
        : null;
    Share.share(
      'Just One+ Egzersiz: ${_ex.name}\n'
      'Hedef: ${MuscleMapper.getLocalizedName(_ex.target)}\n'
      'Ekipman: ${_ex.equipment}\n'
      'Tip: ${_ex.exerciseType}',
      sharePositionOrigin: origin,
    );
  }

  @override
  void initState() {
    super.initState();
    // Provider'dan favori durumunu oku
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final favIds = ref.read(favoriteExerciseIdsProvider).valueOrNull ?? {};
      if (favIds.contains(widget.exerciseId) && mounted) {
        setState(() => _isFavorite = true);
      }
    });
  }

  // ═══════════════════════════════════════════════════
  // BUILD
  // ═══════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    // ── Favori toggle hata dinleyicisi ──
    ref.listen<AsyncValue<Set<String>>>(favoriteExerciseIdsProvider, (prev, next) {
      if (next is AsyncError && mounted) {
        setState(() => _isFavorite = !_isFavorite); // Geri al
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Favori güncellenemedi, tekrar deneyin'),
            backgroundColor: Colors.red.shade700,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    });

    final exerciseAsync = ref.watch(exerciseByIdProvider(widget.exerciseId));

    return Scaffold(
      backgroundColor: Colors.white,
      body: exerciseAsync.when(
        loading: () => _resolvedExercise != null
            ? _buildMainContent() // Optimistic: initialExercise varsa göster
            : const Center(child: JustPlusLoaderWidget(size: 100)),
        error: (_, __) => _resolvedExercise != null
            ? _buildMainContent()
            : Center(
                child: Text('Egzersiz bulunamadı',
                  style: GoogleFonts.inter(color: Colors.grey)),
              ),
        data: (_) => _buildMainContent(),
      ),
    );
  }

  Widget _buildMainContent() {
    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        SliverAppBar(
          pinned: true,
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0.5,
          shadowColor: Colors.black12,
          automaticallyImplyLeading: false,
          toolbarHeight: 56,
          title: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.arrow_back_ios_new_rounded,
                    color: Colors.black,
                    size: 18,
                  ),
                ),
              ),
              Row(
                children: [
                  GestureDetector(
                    onTap: () {
                      setState(() => _isFavorite = !_isFavorite);
                      ref.read(favoriteExerciseIdsProvider.notifier)
                          .toggle(widget.exerciseId);
                    },
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 250),
                        transitionBuilder: (child, anim) =>
                            ScaleTransition(scale: anim, child: child),
                        child: Icon(
                          _isFavorite
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          key: ValueKey(_isFavorite),
                          color: _isFavorite ? Colors.red : Colors.black,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  GestureDetector(
                    onTap: _share,
                    child: Container(
                      key: _shareButtonKey,
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.share_rounded,
                        color: Colors.black,
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        SliverToBoxAdapter(child: _buildVideoArea()),
        SliverToBoxAdapter(child: _buildContent()),
      ],
    );
  }

  // ═══════════════════════════════════════════════════
  // HEADER — Geri + Favori + Paylaş
  // ═══════════════════════════════════════════════════

  

  // ═══════════════════════════════════════════════════
  // VİDEO / GÖRSEL ALANI — CMS verisiyle
  // ═══════════════════════════════════════════════════

  Widget _buildVideoArea() {
    final hasThumbnail = _ex.thumbnailUrl != null && _ex.thumbnailUrl!.isNotEmpty;
    final hasGif = _ex.gifUrl != null && _ex.gifUrl!.isNotEmpty;

    // İkisi de yoksa alanı tamamen gizle
    if (!hasThumbnail && !hasGif) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.fromLTRB(24, 24, 24, 0),
      height: 280,
      decoration: BoxDecoration(
        color: const Color(0xFFF5F5F5), // Nötr arka plan — contain modda kenarlar
        borderRadius: BorderRadius.circular(20),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // GIF oynatma modu — Image.network ile animasyonlu GIF desteği
            if (_showGif && hasGif)
              Image.network(
                _ex.gifUrl!,
                width: double.infinity,
                height: 280,
                fit: BoxFit.contain,
                cacheWidth: 600,
                filterQuality: FilterQuality.medium,
                // Yükleme sırasında thumbnail göster
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return hasThumbnail
                      ? CachedImage(
                          imageUrl: _ex.thumbnailUrl!,
                          width: double.infinity,
                          height: 280,
                          fit: BoxFit.cover,
                        )
                      : _buildImagePlaceholder();
                },
                // Hata durumunda thumbnail'e geri dön
                errorBuilder: (_, __, ___) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) setState(() => _showGif = false);
                  });
                  return hasThumbnail
                      ? CachedImage(
                          imageUrl: _ex.thumbnailUrl!,
                          width: double.infinity,
                          height: 280,
                          fit: BoxFit.cover,
                        )
                      : _buildImagePlaceholder();
                },
              )
            // Statik kapak görseli (thumbnail)
            else if (hasThumbnail)
              CachedImage(
                imageUrl: _ex.thumbnailUrl!,
                width: double.infinity,
                height: 280,
                fit: BoxFit.cover,
                placeholder: _buildImagePlaceholder(),
                errorWidget: _buildImagePlaceholder(),
              )
            else
              _buildImagePlaceholder(),

            // GIF varsa ve henüz tıklanmadıysa Play butonu göster
            if (hasGif && !_showGif)
              GestureDetector(
                onTap: () => setState(() => _showGif = true),
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.7),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.15),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 32,
                  ),
                ),
              ),

            // GIF oynatılıyorken durdurma butonu
            if (_showGif && hasGif)
              Positioned(
                top: 12,
                right: 12,
                child: GestureDetector(
                  onTap: () => setState(() => _showGif = false),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.stop_rounded,
                          color: Colors.white,
                          size: 14,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Durdur',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildImagePlaceholder() {
    return Container(
      width: double.infinity,
      height: 280,
      color: Colors.grey.shade100,
      child: Icon(
        _equipmentIcon,
        size: 64,
        color: Colors.grey.shade300,
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // İÇERİK — Tüm veriler model'den
  // ═══════════════════════════════════════════════════

  Widget _buildContent() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Egzersiz Adı ──
          Text(
            _ex.name.toTitleCase,
            style: GoogleFonts.outfit(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 20),

          // ── Tip + Ekipman ── (model'den)
          Row(
            children: [
              Expanded(
                child: _buildInfoCard(
                  'EGZERSİZ TİPİ',
                  _ex.exerciseType,
                  _typeIcon,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildInfoCard(
                  'EKİPMAN',
                  _ex.equipment.toTitleCase,
                  _equipmentIcon,
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),

          // ── Nasıl Yapılır ── (çoklu dil desteği)
          if (_ex.instructions.isNotEmpty) ...[
            Text(
              'NASIL YAPILIR',
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: Colors.grey.shade400,
                letterSpacing: 1.5,
              ),
            ),
            const SizedBox(height: 12),
            ..._ex.getInstructions('tr').asMap().entries.map((entry) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 22,
                      height: 22,
                      margin: const EdgeInsets.only(top: 2),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade200,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '${entry.key + 1}',
                        style: GoogleFonts.outfit(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        entry.value,
                        style: GoogleFonts.inter(
                          fontSize: 15,
                          color: Colors.grey.shade700,
                          height: 1.6,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 32),
          ],

          // ── Hedef Bölge ──
          Text(
            'HEDEF BÖLGE',
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: Colors.grey.shade400,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 16),
          _buildTargetMuscleVisual(),

          // ── GEÇMİŞ MODÜLÜ — Supabase entegrasyonu bekliyor ──

          // ── ALTERNATİF EGZERSİZLER (fallback destekli) ──
          const SizedBox(height: 36),
          _buildAlternativesSection(),

          // ── HATA BİLDİR ──
          const SizedBox(height: 36),
          _buildReportSection(),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // BİLGİ KARTI
  // ═══════════════════════════════════════════════════

  Widget _buildInfoCard(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade400,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(icon, size: 20, color: Colors.black87),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  value,
                  style: GoogleFonts.outfit(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Colors.black,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // HEDEF KAS ANATOMİSİ — CMS verisiyle
  // ═══════════════════════════════════════════════════

  Widget _buildTargetMuscleVisual() {
    // target her zaman dolu — atlas'ı her zaman gösterebiliriz
    final hasMuscleData = _ex.target.isNotEmpty;

    if (!hasMuscleData) {
      // Fallback: basit etiket
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: const BoxDecoration(
                color: MuscleMapper.primaryColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              MuscleMapper.getLocalizedName(_ex.target),
              style: GoogleFonts.outfit(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Colors.black87,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              '• Birincil hedef',
              style: GoogleFonts.inter(
                fontSize: 12,
                color: Colors.grey.shade500,
              ),
            ),
          ],
        ),
      );
    }

    // ── Premium Dinamik Anatomi Atlas ──
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF0C0C0C),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF222222), width: 0.5),
      ),
      child: AnatomyAtlasWidget(
        primaryMuscles: [_ex.target],
        secondaryMuscles: _ex.synergists,
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // GEÇMİŞ MODÜLÜ — Metrik Kutucuklar + Grafik
  // ═══════════════════════════════════════════════════

  

  // ═══════════════════════════════════════════════════
  // ALTERNATİF EGZERSİZLER — Yatay Kaydırmalı Atlas Kartları
  // ═══════════════════════════════════════════════════

  Widget _buildAlternativesSection() {
    if (_ex.target.isEmpty) return const SizedBox.shrink();

    // İlk yükleme: provider'dan ilk 6'yı çek
    if (!_initialAlternativesLoaded) {
      final alternativesAsync = ref.watch(
        alternativeExercisesProvider(
          (target: _ex.target, excludeId: _ex.id),
        ),
      );

      return alternativesAsync.when(
        loading: () => const SizedBox.shrink(),
        error: (_, __) => const SizedBox.shrink(),
        data: (initialList) {
          // Provider verisi geldiğinde state'e ata (bir kere)
          if (!_initialAlternativesLoaded) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) {
                setState(() {
                  _alternatives
                    ..clear()
                    ..addAll(initialList);
                  _hasMoreAlternatives = initialList.length >= 6;
                  _initialAlternativesLoaded = true;
                });
              }
            });
          }

          if (initialList.isEmpty) return const SizedBox.shrink();
          return _buildAlternativesList(initialList);
        },
      );
    }

    // Sonraki yüklemelerde local state'ten göster
    if (_alternatives.isEmpty) return const SizedBox.shrink();
    return _buildAlternativesList(_alternatives);
  }

  Widget _buildAlternativesList(List<ExerciseModel> list) {
    // "Daha Fazla" kartı dahil toplam item sayısı
    final itemCount = list.length + (_hasMoreAlternatives ? 1 : 0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'ALTERNATİF EGZERSİZLER',
          style: GoogleFonts.inter(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: Colors.grey.shade400,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 190,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: itemCount,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              // Son eleman: "Daha Fazla" kartı
              if (index == list.length && _hasMoreAlternatives) {
                return _buildLoadMoreCard();
              }

              final alt = list[index];
              return MiniExerciseAtlasCard(
                exercise: alt,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ExerciseDetailScreen(
                        exerciseId: alt.id,
                        initialExercise: alt,
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  /// "Daha Fazla" yükleme kartı — premium dark tasarım
  Widget _buildLoadMoreCard() {
    return GestureDetector(
      onTap: _loadingMore ? null : _loadMoreAlternatives,
      child: Container(
        width: 100,
        height: 185,
        decoration: BoxDecoration(
          color: const Color(0xFF111111),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.08),
            width: 0.5,
          ),
        ),
        child: Center(
          child: _loadingMore
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white38,
                  ),
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.arrow_forward_rounded,
                        color: Colors.white.withValues(alpha: 0.5),
                        size: 20,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Daha\nFazla',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Colors.white.withValues(alpha: 0.4),
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  /// Offset-based pagination ile sonraki 6 alternatifi yükler.
  Future<void> _loadMoreAlternatives() async {
    if (_loadingMore || !_hasMoreAlternatives) return;

    setState(() => _loadingMore = true);

    try {
      final repository = ref.read(workoutRepositoryProvider);
      final nextPage = await repository.getAlternativeExercises(
        _ex.target,
        _ex.id,
        offset: _alternatives.length,
      );

      if (mounted) {
        setState(() {
          _alternatives.addAll(nextPage);
          _hasMoreAlternatives = nextPage.length >= 6;
          _loadingMore = false;
        });
      }
    } catch (e) {
      debugPrint('[Alternatives] loadMore error: $e');
      if (mounted) {
        setState(() => _loadingMore = false);
      }
    }
  }

  // ═══════════════════════════════════════════════════
  // HATA BİLDİR — "Yanlış veya eksik veriler?" + "Bildir"
  // ═══════════════════════════════════════════════════

  Widget _buildReportSection() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200, width: 1),
      ),
      child: Row(
        children: [
          // ── Sol: Açıklama metni ──
          Expanded(
            child: Text(
              'Yanlış veya eksik veriler?',
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: Colors.grey.shade500,
              ),
            ),
          ),
          const SizedBox(width: 12),
          // ── Sağ: Outlined kapsül "Bildir" butonu ──
          GestureDetector(
            onTap: () => ReportExerciseBottomSheet.show(
              context,
              exerciseId: _ex.id,
              exerciseName: _ex.name,
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.grey.shade400, width: 1.2),
              ),
              child: Text(
                'Bildir',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // METRİK KUTUCUĞU (GestureDetector + Animasyonlu Çerçeve)
  // ═══════════════════════════════════════════════════

  



  // ═══════════════════════════════════════════════════
  // DİNAMİK ÇİZGİ GRAFİK (fl_chart)
  // ═══════════════════════════════════════════════════

  


}
