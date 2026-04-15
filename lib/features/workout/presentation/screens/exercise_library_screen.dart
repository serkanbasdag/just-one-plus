// ─────────────────────────────────────────────────────
// Just One+ — Egzersiz Kütüphanesi Ekranı
// Arama, filtre, sonsuz kaydırma (pagination simülasyonu)
// ve favori yönetimi ile tam donanımlı kütüphane.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/theme/app_colors.dart';
import '../../domain/models/exercise_model.dart';
import '../../data/mock_workout_data.dart';
import '../widgets/data_entry_drawer.dart';
import 'exercise_detail_screen.dart';

class ExerciseLibraryScreen extends StatefulWidget {
  /// true ise: kart tıklandığında detay yerine data entry drawer açılır
  /// ve seçilen egzersiz + giriş verisi geri döndürülür.
  final bool isSelectionMode;

  const ExerciseLibraryScreen({super.key, this.isSelectionMode = false});

  @override
  State<ExerciseLibraryScreen> createState() => _ExerciseLibraryScreenState();
}

class _ExerciseLibraryScreenState extends State<ExerciseLibraryScreen> {
  // ── Arama ──
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  // ── Filtreler ──
  String? _selectedFilter;
  final List<String> _filters = [
    'Sırala',
    'Favorilerim',
    'Göğüs',
    'Sırt',
    'Bacak',
    'Omuz',
    'Kol',
    'Core',
  ];

  // ── Pagination ──
  final ScrollController _scrollController = ScrollController();
  final List<ExerciseModel> _displayedExercises = [];
  bool _isLoadingMore = false;
  bool _hasMore = true;
  static const int _pageSize = 12;

  // ── Tüm egzersizler (filtrelenmiş) ──
  List<ExerciseModel> get _allFiltered {
    var list = MockWorkoutData.exercises.toList();

    // Arama filtresi
    if (_searchQuery.isNotEmpty) {
      list = list
          .where((e) =>
              e.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
              e.targetMuscle.toLowerCase().contains(_searchQuery.toLowerCase()))
          .toList();
    }

    // Kas grubu filtresi
    if (_selectedFilter != null &&
        _selectedFilter != 'Sırala' &&
        _selectedFilter != 'Favorilerim') {
      list = list.where((e) => e.targetMuscle == _selectedFilter).toList();
    }

    // Favoriler filtresi
    if (_selectedFilter == 'Favorilerim') {
      list = list.where((e) => MockWorkoutData.favoriteExerciseIds.contains(e.id)).toList();
    }

    return list;
  }

  @override
  void initState() {
    super.initState();
    _loadMore();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - 200 &&
        !_isLoadingMore &&
        _hasMore) {
      _loadMore();
    }
  }

  Future<void> _loadMore() async {
    if (_isLoadingMore) return;
    setState(() => _isLoadingMore = true);

    // Gerçekçi API gecikmesi simülasyonu
    await Future.delayed(const Duration(milliseconds: 400));

    final all = _allFiltered;
    final start = _displayedExercises.length;
    final end = (start + _pageSize).clamp(0, all.length);

    if (start < all.length) {
      _displayedExercises.addAll(all.sublist(start, end));
    }

    setState(() {
      _isLoadingMore = false;
      _hasMore = _displayedExercises.length < all.length;
    });
  }

  void _resetAndReload() {
    _displayedExercises.clear();
    _hasMore = true;
    _loadMore();
  }

  void _toggleFavorite(ExerciseModel exercise) {
    setState(() {
      if (MockWorkoutData.favoriteExerciseIds.contains(exercise.id)) {
        MockWorkoutData.favoriteExerciseIds.remove(exercise.id);
        _showSnackBar('${exercise.name} favorilerden çıkarıldı', Icons.heart_broken_rounded);
      } else {
        MockWorkoutData.favoriteExerciseIds.add(exercise.id);
        _showSnackBar('${exercise.name} favorilere eklendi', Icons.favorite_rounded);
      }
    });
  }

  void _showSnackBar(String message, IconData icon) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(icon, color: Colors.white, size: 18),
            const SizedBox(width: 10),
            Text(
              message,
              style: GoogleFonts.inter(
                color: Colors.white,
                fontWeight: FontWeight.w500,
                fontSize: 14,
              ),
            ),
          ],
        ),
        backgroundColor: Colors.black,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 2),
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // BUILD
  // ═══════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            _buildSearchBar(),
            _buildFilterChips(),
            const SizedBox(height: 8),
            Expanded(child: _buildExerciseList()),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // HEADER
  // ═══════════════════════════════════════════════════

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.surfaceHigh,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.arrow_back_ios_new_rounded,
                color: Colors.white,
                size: 16,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Text(
            'Egzersiz Kütüphanesi',
            style: GoogleFonts.outfit(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const Spacer(),
          Text(
            '${_allFiltered.length} hareket',
            style: GoogleFonts.inter(
              fontSize: 12,
              color: AppColors.primary.withOpacity(0.5),
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // ARAMA ÇUBUĞU
  // ═══════════════════════════════════════════════════

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        height: 46,
        decoration: BoxDecoration(
          color: AppColors.surfaceHigh,
          borderRadius: BorderRadius.circular(12),
        ),
        child: TextField(
          controller: _searchController,
          onChanged: (val) {
            setState(() => _searchQuery = val);
            _resetAndReload();
          },
          style: GoogleFonts.inter(color: Colors.white, fontSize: 14),
          decoration: InputDecoration(
            hintText: 'Egzersiz ara...',
            hintStyle: GoogleFonts.inter(
              color: AppColors.primary.withOpacity(0.35),
              fontSize: 14,
            ),
            prefixIcon: Icon(
              Icons.search_rounded,
              color: AppColors.primary.withOpacity(0.4),
              size: 20,
            ),
            suffixIcon: _searchQuery.isNotEmpty
                ? GestureDetector(
                    onTap: () {
                      _searchController.clear();
                      setState(() => _searchQuery = '');
                      _resetAndReload();
                    },
                    child: Icon(
                      Icons.close_rounded,
                      color: AppColors.primary.withOpacity(0.4),
                      size: 18,
                    ),
                  )
                : null,
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // FİLTRE CHIP'LERİ
  // ═══════════════════════════════════════════════════

  Widget _buildFilterChips() {
    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        itemCount: _filters.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final filter = _filters[index];
          final isSelected = _selectedFilter == filter;
          return GestureDetector(
            onTap: () {
              setState(() {
                _selectedFilter = isSelected ? null : filter;
              });
              _resetAndReload();
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                color: isSelected ? Colors.white : Colors.transparent,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isSelected
                      ? Colors.white
                      : AppColors.primary.withOpacity(0.25),
                  width: 1,
                ),
              ),
              child: Center(
                child: Text(
                  filter,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isSelected ? Colors.black : AppColors.primary,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // EGZERSİZ LİSTESİ — Pagination
  // ═══════════════════════════════════════════════════

  Widget _buildExerciseList() {
    if (_displayedExercises.isEmpty && !_isLoadingMore) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.search_off_rounded,
              size: 64,
              color: AppColors.primary.withOpacity(0.2),
            ),
            const SizedBox(height: 16),
            Text(
              'Sonuç bulunamadı',
              style: GoogleFonts.outfit(
                fontSize: 18,
                color: AppColors.primary.withOpacity(0.4),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      controller: _scrollController,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      itemCount: _displayedExercises.length + (_hasMore ? 1 : 0),
      itemBuilder: (context, index) {
        // Son eleman = loading indicator
        if (index >= _displayedExercises.length) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: Colors.white,
                ),
              ),
            ),
          );
        }

        final exercise = _displayedExercises[index];
        final isFav = MockWorkoutData.favoriteExerciseIds.contains(exercise.id);

        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _buildExerciseCard(exercise, isFav),
        );
      },
    );
  }

  // ═══════════════════════════════════════════════════
  // TEKİL EGZERSİZ KARTI
  // ═══════════════════════════════════════════════════

  Widget _buildExerciseCard(ExerciseModel exercise, bool isFav) {
    return GestureDetector(
      onTap: () async {
        if (widget.isSelectionMode) {
          // Seçim modu — data entry drawer aç
          final entryResult = await showDataEntryDrawer(
            context,
            exerciseName: exercise.name,
          );
          if (entryResult != null && mounted) {
            // Egzersiz + giriş verisini geri döndür
            Navigator.of(context).pop({
              'exercise': exercise,
              'entry': entryResult,
            });
          }
        } else {
          // Normal mod — detay ekranına git
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => ExerciseDetailScreen(exercise: exercise),
            ),
          );
        }
      },
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            // Sol: Dinamik egzersiz görseli (CMS'den)
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: exercise.imageUrl != null && exercise.imageUrl!.isNotEmpty
                    ? Image.network(
                        exercise.imageUrl!,
                        width: 52,
                        height: 52,
                        fit: BoxFit.cover,
                        loadingBuilder: (ctx, child, progress) {
                          if (progress == null) return child;
                          return Container(
                            color: AppColors.primary.withOpacity(0.15),
                            child: Center(
                              child: SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 1.5,
                                  color: AppColors.primary.withOpacity(0.5),
                                ),
                              ),
                            ),
                          );
                        },
                        errorBuilder: (_, __, ___) => Container(
                          color: AppColors.primary.withOpacity(0.15),
                          child: Icon(
                            _getEquipmentIcon(exercise.equipment),
                            color: AppColors.primary.withOpacity(0.5),
                            size: 22,
                          ),
                        ),
                      )
                    : Icon(
                        _getEquipmentIcon(exercise.equipment),
                        color: AppColors.primary.withOpacity(0.5),
                        size: 22,
                      ),
              ),
            ),
            const SizedBox(width: 14),

            // Orta: Ad + Hedef Kas
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    exercise.name,
                    style: GoogleFonts.outfit(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Colors.black,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          exercise.targetMuscle,
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        exercise.equipment,
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          color: Colors.grey.shade500,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Sağ: Favori ikonu
            GestureDetector(
              onTap: () => _toggleFavorite(exercise),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                transitionBuilder: (child, anim) =>
                    ScaleTransition(scale: anim, child: child),
                child: Icon(
                  isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                  key: ValueKey(isFav),
                  color: isFav ? Colors.red : Colors.grey.shade400,
                  size: 22,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Ekipmana göre ikon seçici
  IconData _getEquipmentIcon(String equipment) {
    switch (equipment) {
      case 'Barbell':
        return Icons.fitness_center_rounded;
      case 'Dumbbell':
        return Icons.fitness_center_rounded;
      case 'Kablo':
        return Icons.cable_rounded;
      case 'Makine':
        return Icons.precision_manufacturing_rounded;
      case 'Bodyweight':
        return Icons.accessibility_new_rounded;
      default:
        return Icons.fitness_center_rounded;
    }
  }
}
