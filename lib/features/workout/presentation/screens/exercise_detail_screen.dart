// ─────────────────────────────────────────────────────
// Just One+ — Egzersiz Detay Ekranı
// CMS (Web Panel) uyumlu — tüm veriler ExerciseModel'den gelir.
// Faz 9.6: Egzersiz Geçmişi, Dinamik Grafik ve 1RM Analizi
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';

import '../../../../core/presentation/widgets/cached_image.dart';
import '../../domain/models/exercise_model.dart';
import '../../domain/models/exercise_history_model.dart';
import '../../domain/models/muscle_mapper.dart';
import '../../data/mock_workout_data.dart';
import '../widgets/anatomy_atlas_widget.dart';
import '../widgets/mini_exercise_atlas_card.dart';
import '../widgets/report_exercise_bottom_sheet.dart';

class ExerciseDetailScreen extends StatefulWidget {
  final ExerciseModel exercise;

  /// Supabase catalog cache — alternatif egzersizleri zenginleştirmek için.
  /// Null ise mock veriden fallback yapılır.
  final List<ExerciseModel>? catalogCache;

  const ExerciseDetailScreen({
    super.key,
    required this.exercise,
    this.catalogCache,
  });

  @override
  State<ExerciseDetailScreen> createState() => _ExerciseDetailScreenState();
}

class _ExerciseDetailScreenState extends State<ExerciseDetailScreen> {
  bool _isFavorite = false;
  bool _showGif = false;

  /// Hangi grafiğin çizileceğini belirler: 'Weight', 'Volume', '1RM'
  String _selectedMetric = '1RM';

  ExerciseModel get _ex => widget.exercise;

  /// Catalog cache veya mock'tan tam model bul.
  /// Supabase verisi öncelikli (gifUrl dahil), yoksa mock fallback.
  ExerciseModel _enrichExercise(ExerciseModel partial) {
    // 1) Catalog cache'te ID ile ara
    if (widget.catalogCache != null) {
      final match = widget.catalogCache!
          .where((e) => e.id == partial.id)
          .toList();
      if (match.isNotEmpty) return match.first;
    }

    // 2) Mock kataloğunda ID ile ara
    final mockMatch = MockWorkoutData.exercises
        .where((e) => e.id == partial.id)
        .toList();
    if (mockMatch.isNotEmpty) {
      final mock = mockMatch.first;
      // Partial'daki Supabase verilerini koru, eksikleri mock'tan doldur
      return partial.copyWith(
        instructions: partial.instructions.isEmpty ? mock.instructions : null,
        gifUrl: (partial.gifUrl == null || partial.gifUrl!.isEmpty)
            ? mock.gifUrl
            : null,
        thumbnailUrl: (partial.thumbnailUrl == null || partial.thumbnailUrl!.isEmpty)
            ? mock.thumbnailUrl
            : null,
        synergists: partial.synergists.isEmpty ? mock.synergists : null,
      );
    }

    return partial;
  }

  /// Egzersiz geçmiş verisi
  List<ExerciseHistory> get _historyData =>
      MockWorkoutData.getHistoryForExercise(_ex.id);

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
    Share.share(
      'Just One+ Egzersiz: ${_ex.name}\n'
      'Hedef: ${MuscleMapper.getLocalizedName(_ex.target)}\n'
      'Ekipman: ${_ex.equipment}\n'
      'Tip: ${_ex.exerciseType}',
    );
  }

  // ═══════════════════════════════════════════════════
  // BUILD
  // ═══════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          // ── Sabit (Pinned) AppBar — Geri + Favori + Paylaş ──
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
                      onTap: () => setState(() => _isFavorite = !_isFavorite),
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
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // HEADER — Geri + Favori + Paylaş
  // ═══════════════════════════════════════════════════

  Widget _buildHeader() {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        child: Row(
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
                  onTap: () => setState(() => _isFavorite = !_isFavorite),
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
    );
  }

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
        color: Colors.grey.shade100,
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
                fit: BoxFit.cover,
                filterQuality: FilterQuality.high,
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
                    color: Colors.black.withOpacity(0.7),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.15),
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
                      color: Colors.black.withOpacity(0.6),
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
            _ex.name,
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
                  _ex.equipment.isNotEmpty
                      ? _ex.equipment[0].toUpperCase() + _ex.equipment.substring(1)
                      : _ex.equipment,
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

          // ── GEÇMİŞ MODÜLÜ ──
          if (_historyData.isNotEmpty) ...[
            const SizedBox(height: 36),
            _buildHistorySection(),
          ],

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
      final color = MuscleMapper.primaryColor;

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
              decoration: BoxDecoration(
                color: color,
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

  Widget _buildHistorySection() {
    final history = _historyData;

    // En iyi değerleri hesapla
    final bestWeight = history
        .map((e) => e.maxWeight)
        .reduce((a, b) => a > b ? a : b);
    final bestVolume = history
        .map((e) => e.maxVolume)
        .reduce((a, b) => a > b ? a : b);
    final best1RM = history
        .map((e) => e.calculated1RM)
        .reduce((a, b) => a > b ? a : b);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Başlık ──
        Text(
          'GEÇMİŞ',
          style: GoogleFonts.inter(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: Colors.grey.shade400,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 16),

        // ── 3'lü Kutucuklar ──
        Row(
          children: [
            Expanded(
              child: _buildMetricTile(
                title: 'Maks. Ağırlık',
                value: '${bestWeight.toStringAsFixed(1)} kg',
                metricKey: 'Weight',
                helpText:
                    'İlgili egzersizi yaparken kaldırdığın en yüksek ağırlığı gösterir.',
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildMetricTile(
                title: 'Maks. Hacim',
                value: '${bestVolume.toStringAsFixed(0)} kg',
                metricKey: 'Volume',
                helpText:
                    'Bir sette kaldırdığın toplam ağırlığı ifade eder. Bu değer, kaldırılan ağırlığın tekrar sayısı ile çarpılmasıyla hesaplanır.',
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildMetricTile(
                title: 'En İyi 1RM',
                value: '${best1RM.toStringAsFixed(1)} kg',
                metricKey: '1RM',
                helpText:
                    'Tek tekrar maksimum (1RM), tek seferde kaldırabileceğin en yüksek ağırlığı gösterir. Epley formülü ile hesaplanarak gerçek maksimum gücünü yansıtır.',
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),

        // ── Alt başlık ──
        Text(
          'Son 3 Ay',
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: Colors.grey.shade400,
          ),
        ),
        const SizedBox(height: 12),

        // ── Grafik ──
        _buildLineChart(),
      ],
    );
  }

  // ═══════════════════════════════════════════════════
  // ALTERNATİF EGZERSİZLER — Yatay Kaydırmalı Atlas Kartları
  // ═══════════════════════════════════════════════════

  Widget _buildAlternativesSection() {
    List<ExerciseModel> alternatives = [];

    // ADIM 1: Manuel ilişkiler (alternativeExerciseIds)
    if (_ex.alternativeExerciseIds.isNotEmpty) {
      alternatives = _ex.alternativeExerciseIds
          .map((id) => MockWorkoutData.exercises
              .cast<ExerciseModel?>()
              .firstWhere((e) => e!.id == id, orElse: () => null))
          .whereType<ExerciseModel>()
          .toList();
    }

    // ADIM 2: Fallback — aynı target kasına sahip rastgele 5 egzersiz
    if (alternatives.isEmpty) {
      final sameTarget = MockWorkoutData.exercises
          .where((e) => e.target == _ex.target && e.id != _ex.id)
          .toList();
      sameTarget.shuffle();
      alternatives = sameTarget.take(5).toList();
    }

    if (alternatives.isEmpty) return const SizedBox.shrink();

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
            itemCount: alternatives.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final alt = alternatives[index];
              final enriched = _enrichExercise(alt);
              return MiniExerciseAtlasCard(
                exercise: enriched,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ExerciseDetailScreen(
                        exercise: enriched,
                        catalogCache: widget.catalogCache,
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

  Widget _buildMetricTile({
    required String title,
    required String value,
    required String metricKey,
    required String helpText,
  }) {
    final isSelected = _selectedMetric == metricKey;

    return GestureDetector(
      onTap: () => setState(() => _selectedMetric = metricKey),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
        decoration: BoxDecoration(
          color: isSelected ? Colors.grey.shade50 : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? Colors.black : Colors.grey.shade200,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.06),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : [],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Başlık + Yardım ikonu
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: isSelected
                          ? Colors.black87
                          : Colors.grey.shade400,
                      letterSpacing: 0.5,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                GestureDetector(
                  onTap: () => _showHelpBottomSheet(title, helpText),
                  child: Icon(
                    Icons.help_outline_rounded,
                    size: 14,
                    color: Colors.grey.shade400,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            // Değer
            Text(
              value,
              style: GoogleFonts.outfit(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: Colors.black,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // BİLGİLENDİRME ALT EKRANI (BottomSheet)
  // ═══════════════════════════════════════════════════

  void _showHelpBottomSheet(String title, String description) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 40),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Tutamak çizgisi
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 24),

              // Başlık
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.info_outline_rounded,
                      color: Colors.black87,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    title,
                    style: GoogleFonts.outfit(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: Colors.black,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Açıklama
              Text(
                description,
                style: GoogleFonts.inter(
                  fontSize: 15,
                  color: Colors.grey.shade600,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 24),

              // Kapat butonu
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.black,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    'Anladım',
                    style: GoogleFonts.inter(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ═══════════════════════════════════════════════════
  // DİNAMİK ÇİZGİ GRAFİK (fl_chart)
  // ═══════════════════════════════════════════════════

  Widget _buildLineChart() {
    final history = _historyData;
    if (history.isEmpty) return const SizedBox.shrink();

    // Seçili metriğe göre Y değerlerini al
    final spots = history.asMap().entries.map((entry) {
      final i = entry.key;
      final h = entry.value;
      double yValue;
      switch (_selectedMetric) {
        case 'Weight':
          yValue = h.maxWeight;
          break;
        case 'Volume':
          yValue = h.maxVolume;
          break;
        case '1RM':
        default:
          yValue = h.calculated1RM;
          break;
      }
      return FlSpot(i.toDouble(), yValue);
    }).toList();

    // Y ekseni min-max hesapla
    final yValues = spots.map((s) => s.y).toList();
    final minY = yValues.reduce((a, b) => a < b ? a : b);
    final maxY = yValues.reduce((a, b) => a > b ? a : b);
    final yPadding = (maxY - minY) * 0.15;
    final effectiveMinY = (minY - yPadding).clamp(0.0, double.infinity);
    final effectiveMaxY = maxY + yPadding;

    // Grafik rengi — Premium siyah tema
    const lineColor = Colors.black;

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 400),
      child: Container(
        key: ValueKey(_selectedMetric),
        height: 200,
        padding: const EdgeInsets.only(right: 8, top: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: LineChart(
          LineChartData(
            minY: effectiveMinY,
            maxY: effectiveMaxY,
            gridData: FlGridData(
              show: true,
              drawVerticalLine: false,
              horizontalInterval: _calculateInterval(effectiveMinY, effectiveMaxY),
              getDrawingHorizontalLine: (value) {
                return FlLine(
                  color: Colors.grey.shade200,
                  strokeWidth: 0.8,
                  dashArray: [5, 5],
                );
              },
            ),
            titlesData: FlTitlesData(
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 32,
                  interval: 1,
                  getTitlesWidget: (value, meta) {
                    final idx = value.toInt();
                    if (idx < 0 || idx >= history.length) {
                      return const SizedBox.shrink();
                    }
                    final date = history[idx].date;
                    return Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        DateFormat('d MMM', 'tr_TR').format(date),
                        style: GoogleFonts.inter(
                          fontSize: 9,
                          fontWeight: FontWeight.w500,
                          color: Colors.grey.shade500,
                        ),
                      ),
                    );
                  },
                ),
              ),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 44,
                  interval: _calculateInterval(effectiveMinY, effectiveMaxY),
                  getTitlesWidget: (value, meta) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: Text(
                        value.toStringAsFixed(0),
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                          color: Colors.grey.shade400,
                        ),
                      ),
                    );
                  },
                ),
              ),
              topTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              rightTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
            ),
            borderData: FlBorderData(show: false),
            lineTouchData: LineTouchData(
              touchTooltipData: LineTouchTooltipData(
                getTooltipColor: (_) => Colors.black87,
                tooltipRoundedRadius: 10,
                tooltipPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                getTooltipItems: (touchedSpots) {
                  return touchedSpots.map((spot) {
                    final idx = spot.x.toInt();
                    final date = history[idx].date;
                    final label = DateFormat('d MMM yyyy', 'tr_TR').format(date);
                    String unit = 'kg';
                    if (_selectedMetric == 'Volume') unit = 'kg';
                    return LineTooltipItem(
                      '$label\n',
                      GoogleFonts.inter(
                        fontSize: 11,
                        color: Colors.white70,
                      ),
                      children: [
                        TextSpan(
                          text: '${spot.y.toStringAsFixed(1)} $unit',
                          style: GoogleFonts.outfit(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    );
                  }).toList();
                },
              ),
              handleBuiltInTouches: true,
            ),
            lineBarsData: [
              LineChartBarData(
                spots: spots,
                isCurved: true,
                curveSmoothness: 0.3,
                color: lineColor,
                barWidth: 2.5,
                isStrokeCapRound: true,
                dotData: FlDotData(
                  show: true,
                  getDotPainter: (spot, percent, barData, index) {
                    return FlDotCirclePainter(
                      radius: 4,
                      color: Colors.white,
                      strokeWidth: 2.5,
                      strokeColor: lineColor,
                    );
                  },
                ),
                belowBarData: BarAreaData(
                  show: true,
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.grey.withOpacity(0.10),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ],
          ),
          duration: const Duration(milliseconds: 800),
          curve: Curves.easeInOut,
        ),
      ),
    );
  }

  /// Y ekseni aralığını dinamik hesapla
  double _calculateInterval(double minY, double maxY) {
    final range = maxY - minY;
    if (range <= 0) return 1;
    if (range <= 20) return 5;
    if (range <= 50) return 10;
    if (range <= 100) return 20;
    if (range <= 500) return 50;
    return 100;
  }
}
