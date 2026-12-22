// ─────────────────────────────────────────────────────
// Just One+ — Egzersiz Kütüphanesi Ekranı
// Faz 9.43: Dinamik Atlas Grid ve Kategori Mimarisi
//
// İki seviyeli drill-down (Kas Grupları → Egzersizler),
// flutter_body_atlas dinamik kapak, infinite scroll,
// iOS App Store tarzı premium filtre barı.
// ─────────────────────────────────────────────────────

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_body_atlas/flutter_body_atlas.dart';
import '../../../../shared/widgets/just_plus_loader_widget.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/theme/app_text_styles.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/extensions/string_extensions.dart';
import '../../../../core/presentation/widgets/cached_image.dart';
import '../../data/repositories/workout_repository.dart';
import '../../domain/models/equipment_model.dart';
import '../../domain/models/exercise_model.dart';
import '../../domain/models/muscle_mapper.dart';
import '../widgets/anatomy_atlas_widget.dart';
import '../widgets/data_entry_drawer.dart';
import 'exercise_detail_screen.dart';
import '../../../../core/providers/unit_preference_provider.dart';

// _toTitleCase kaldırıldı — StringExtensions.toTitleCase kullanılıyor

// ═══════════════════════════════════════════════════
// KAS GRUBU KATEGORİ MODELİ
// ═══════════════════════════════════════════════════

class _MuscleCategory {
  final String name;
  final List<String> cmsKeys;
  final bool showBackView;

  const _MuscleCategory({
    required this.name,
    required this.cmsKeys,
    this.showBackView = false,
  });
}

// ═══════════════════════════════════════════════════
// ANA EKRAN
// ═══════════════════════════════════════════════════

class ExerciseLibraryScreen extends ConsumerStatefulWidget {
  final bool isSelectionMode;

  const ExerciseLibraryScreen({super.key, this.isSelectionMode = false});

  @override
  ConsumerState<ExerciseLibraryScreen> createState() => _ExerciseLibraryScreenState();
}

class _ExerciseLibraryScreenState extends ConsumerState<ExerciseLibraryScreen> {
  // ── Arama ──
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  // ── Filtre — Multi-Selection ──
  final Set<String> _selectedFilters = {};
  bool _showFavorites = false;
  bool _isEquipmentFilter = false;
  String _equipmentFilterName = '';

  // ── Giriş Loader Gate ──
  bool _isScreenReady = false;

  // ── Pagination (Level 2) ──
  final ScrollController _scrollController = ScrollController();
  final List<ExerciseModel> _displayedExercises = [];
  bool _isLoadingMore = false;
  bool _hasMore = true;
  static const int _pageSize = 20;

  // ── Kategori Verileri (evrensel İngilizce anahtarlar) ──
  static const List<_MuscleCategory> _categories = [
    _MuscleCategory(name: 'pectorals', cmsKeys: ['chest', 'pectorals', 'upper_chest', 'lower_chest']),
    _MuscleCategory(
        name: 'lats', cmsKeys: ['back', 'lats', 'upper_back', 'lower_back', 'rhomboids'], showBackView: true),
    _MuscleCategory(name: 'quadriceps', cmsKeys: ['quadriceps', 'quads']),
    _MuscleCategory(name: 'hamstrings', cmsKeys: ['hamstrings'], showBackView: true),
    _MuscleCategory(name: 'glutes', cmsKeys: ['glutes', 'hip_flexors'], showBackView: true),
    _MuscleCategory(name: 'calves', cmsKeys: ['calves'], showBackView: true),
    _MuscleCategory(name: 'delts', cmsKeys: ['shoulders', 'delts', 'front_delts', 'side_delts', 'rear_delts']),
    _MuscleCategory(name: 'biceps', cmsKeys: ['biceps']),
    _MuscleCategory(
        name: 'triceps', cmsKeys: ['triceps'], showBackView: true),
    _MuscleCategory(name: 'forearms', cmsKeys: ['forearms', 'brachialis']),
    _MuscleCategory(name: 'abs', cmsKeys: ['core', 'abs', 'obliques', 'transverse_abs', 'serratus_anterior']),
    _MuscleCategory(
        name: 'traps', cmsKeys: ['traps'], showBackView: true),
    _MuscleCategory(name: 'adductors', cmsKeys: ['adductors']),
    _MuscleCategory(name: 'abductors', cmsKeys: ['abductors']),
  ];

  /// Filtre çubuğu key'leri — MuscleMapper üzerinden Türkçe label alır.
  static const List<String> _filterKeys = [
    'Tümü',
    'Favorilerim',
    'pectorals',
    'lats',
    'quadriceps',
    'hamstrings',
    'glutes',
    'calves',
    'delts',
    'biceps',
    'triceps',
    'forearms',
    'abs',
    'traps',
    'adductors',
    'abductors',
  ];

  /// Seviye 1 (ana sayfa) mı gösterilecek?
  bool get _showHome =>
      _selectedFilters.isEmpty && !_showFavorites && !_isEquipmentFilter && _searchQuery.isEmpty;

  /// Egzersiz veri kaynağı: Supabase başarılıysa onu, değilse mock kullan.
  /// Loading sırasında boş liste döner — build() zaten loader gösterir.
  List<ExerciseModel> get _exerciseSource {
    final catalogAsync = ref.read(exerciseCatalogProvider);
    return catalogAsync.when(
      data: (list) => list,
      loading: () => <ExerciseModel>[],
      error: (_, __) => <ExerciseModel>[],
    );
  }

  /// Filtrelenmiş tüm egzersizler (pagination öncesi).
  List<ExerciseModel> get _allFiltered {
    var list = _exerciseSource;

    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      list = list
          .where((e) =>
              e.name.toLowerCase().contains(q) ||
              MuscleMapper.getLocalizedName(e.target).toLowerCase().contains(q) ||
              e.equipment.toLowerCase().contains(q))
          .toList();
    }

    if (_isEquipmentFilter && _equipmentFilterName.isNotEmpty) {
      final eqList = ref.read(equipmentListProvider).valueOrNull ?? [];
      final eq = eqList
          .where((e) => e.name == _equipmentFilterName)
          .firstOrNull;
      if (eq != null) {
        list = list.where((e) => e.equipment.toLowerCase() == eq.filterKey.toLowerCase()).toList();
      }
    } else if (_selectedFilters.isNotEmpty) {
      // Multi-select: seçili kategorilerin cmsKeys'lerinden herhangi birine uymalı
      final allowedTargets = <String>{};
      for (final filterName in _selectedFilters) {
        final cat = _categories.where((c) => c.name == filterName).firstOrNull;
        if (cat != null) {
          allowedTargets.addAll(cat.cmsKeys);
        }
      }
      list = list.where((e) {
        final resolved = MuscleMapper.resolveKey(e.target);
        return allowedTargets.contains(resolved);
      }).toList();
    }

    if (_showFavorites) {
      final favIds = ref.read(favoriteExerciseIdsProvider).valueOrNull ?? {};
      list = list
          .where((e) => favIds.contains(e.id))
          .toList();
    }

    return list;
  }

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);

    // Ekrana her girişte loader göster, ardından 1 frame sonra içeriği çiz.
    // Bu sayede ağır widget tree (atlas kartları) UI thread'i bloklamaz.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() => _isScreenReady = true);
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - 300 &&
        !_isLoadingMore &&
        _hasMore) {
      _loadMore();
    }
  }

  Future<void> _loadMore() async {
    if (_isLoadingMore) return;
    setState(() => _isLoadingMore = true);

    // Yeniden yükleme simülasyonu (production'da kaldırılacak)

    final all = _allFiltered;
    final start = _displayedExercises.length;
    final end = (start + _pageSize).clamp(0, all.length);

    if (start < all.length) {
      _displayedExercises.addAll(all.sublist(start, end));
    }

    if (!mounted) return;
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

  void _selectFilter(String filter) {
    setState(() {
      if (filter == 'Tümü') {
        _selectedFilters.clear();
        _showFavorites = false;
        _isEquipmentFilter = false;
        _equipmentFilterName = '';
      } else if (filter == 'Favorilerim') {
        _showFavorites = !_showFavorites;
        _isEquipmentFilter = false;
        _equipmentFilterName = '';
      } else {
        _isEquipmentFilter = false;
        _equipmentFilterName = '';
        if (_selectedFilters.contains(filter)) {
          _selectedFilters.remove(filter);
        } else {
          _selectedFilters.add(filter);
        }
      }
    });
    if (!_showHome) {
      _resetAndReload();
    }
  }

  void _selectCategory(String categoryName) {
    setState(() {
      _selectedFilters.add(categoryName);
      _isEquipmentFilter = false;
      _equipmentFilterName = '';
    });
    _resetAndReload();
  }

  void _selectEquipment(EquipmentModel equipment) {
    setState(() {
      _selectedFilters.clear();
      _isEquipmentFilter = true;
      _equipmentFilterName = equipment.name;
    });
    _resetAndReload();
  }

  void _toggleFavorite(ExerciseModel exercise) {
    final favIds = ref.read(favoriteExerciseIdsProvider).valueOrNull ?? {};
    final isFav = favIds.contains(exercise.id);
    ref.read(favoriteExerciseIdsProvider.notifier).toggle(exercise.id);
    setState(() {});
    _showSnackBar(
      isFav
          ? '${exercise.name.toTitleCase} favorilerden çıkarıldı'
          : '${exercise.name.toTitleCase} favorilere eklendi',
      isFav ? Icons.heart_broken_rounded : Icons.favorite_rounded,
    );
  }

  void _showSnackBar(String message, IconData icon) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(icon, color: Colors.white, size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: AppTextStyles.inter14w500,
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
    // ── Favori toggle hata dinleyicisi ──
    ref.listen<AsyncValue<Set<String>>>(favoriteExerciseIdsProvider, (prev, next) {
      if (next is AsyncError && mounted) {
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

    // Supabase verisi geldiğinde ekranı yeniden çiz
    final catalogAsync = ref.watch(exerciseCatalogProvider);

    // ── Loading state: Supabase verisi çekilirken VEYA ekran henüz hazır değilken ──
    if (catalogAsync.isLoading || !_isScreenReady) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: JustPlusLoaderWidget(),
      );
    }

    return PopScope(
      canPop: _showHome,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          setState(() {
            _selectedFilters.clear();
            _showFavorites = false;
            _isEquipmentFilter = false;
            _equipmentFilterName = '';
            _searchQuery = '';
            _searchController.clear();
          });
        }
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              _buildSearchBar(),
              const SizedBox(height: 8),
              _buildFilterBar(),
              const SizedBox(height: 12),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 350),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  child: _showHome
                      ? _buildHomeView()
                      : _buildExerciseGrid(),
                ),
              ),
            ],
          ),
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
            onTap: () {
              if (!_showHome) {
                setState(() {
                  _selectedFilters.clear();
                  _showFavorites = false;
                  _isEquipmentFilter = false;
                  _equipmentFilterName = '';
                  _searchQuery = '';
                  _searchController.clear();
                });
              } else {
                Navigator.of(context).pop();
              }
            },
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
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Egzersiz Kütüphanesi',
                  style: AppTextStyles.outfit22w700,
                ),
              ],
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
        height: 44,
        decoration: BoxDecoration(
          color: Colors.grey[900],
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
        ),
        child: TextField(
          controller: _searchController,
          onChanged: (val) {
            setState(() => _searchQuery = val);
            if (!_showHome) {
              _resetAndReload();
            } else if (val.isNotEmpty && _showHome) {
              // Arama başlayınca Level 2'ye geç
              _resetAndReload();
            }
          },
          style: AppTextStyles.inter14w400,
          decoration: InputDecoration(
            hintText: 'Egzersiz ara...',
            hintStyle: AppTextStyles.inter14w400.copyWith(color: Colors.white30),
            prefixIcon: const Icon(
              Icons.search_rounded,
              color: Colors.white54,
              size: 20,
            ),
            suffixIcon: _searchQuery.isNotEmpty
                ? GestureDetector(
                    onTap: () {
                      _searchController.clear();
                      setState(() => _searchQuery = '');
                      if (_selectedFilters.isEmpty && !_showFavorites && !_isEquipmentFilter) {
                        // Aramadan çıkınca ana sayfaya dön
                        _displayedExercises.clear();
                      } else {
                        _resetAndReload();
                      }
                    },
                    child: Icon(
                      Icons.close_rounded,
                      color: Colors.white.withValues(alpha: 0.4),
                      size: 18,
                    ),
                  )
                : null,
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // FİLTRE BARI — iOS App Store Tarzı
  // ═══════════════════════════════════════════════════

  Widget _buildFilterBar() {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: _filterKeys.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final filter = _filterKeys[index];

          // Multi-select durum kontrolü
          final bool isSelected;
          if (filter == 'Tümü') {
            isSelected = _selectedFilters.isEmpty && !_showFavorites && !_isEquipmentFilter;
          } else if (filter == 'Favorilerim') {
            isSelected = _showFavorites;
          } else {
            isSelected = _selectedFilters.contains(filter);
          }

          // MuscleMapper ile Türkçe label
          final String label;
          if (filter == 'Tümü') {
            label = 'Tümü';
          } else if (filter == 'Favorilerim') {
            label = '♡  Favorilerim';
          } else {
            label = MuscleMapper.getLocalizedName(filter);
          }

          return GestureDetector(
            onTap: () {
              _searchController.clear();
              setState(() => _searchQuery = '');
              _selectFilter(filter);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOutCubic,
              padding:
                  const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected
                    ? Colors.white.withValues(alpha: 0.08)
                    : Colors.grey[900],
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: isSelected
                      ? Colors.white.withValues(alpha: 0.6)
                      : Colors.white.withValues(alpha: 0.06),
                  width: isSelected ? 0.8 : 0.5,
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: Colors.white.withValues(alpha: 0.04),
                          blurRadius: 12,
                          spreadRadius: 0,
                        ),
                      ]
                    : null,
              ),
              child: Center(
                child: Text(
                  label,
                  style: isSelected
                      ? AppTextStyles.inter13w600.copyWith(letterSpacing: 0.2)
                      : AppTextStyles.inter13w500.copyWith(fontWeight: FontWeight.w400, color: Colors.grey[500], letterSpacing: 0.2),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // SEVİYE 1 — ANA SAYFA (Kas Grupları + Teçhizatlar)
  // ═══════════════════════════════════════════════════

  Widget _buildSectionHeader(String title) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
        child: Text(
          title,
          style: AppTextStyles.outfit14w700.copyWith(color: Colors.white.withValues(alpha: 0.5), letterSpacing: 2.0),
        ),
      ),
    );
  }

  Widget _buildHomeView() {
    final equipmentAsync = ref.watch(equipmentListProvider);

    return CustomScrollView(
      key: const ValueKey('home-view'),
      physics: const BouncingScrollPhysics(),
      // OOM Fix: BodyAtlasView SVG'leri çok ağır (~100MB/adet).
      // cacheExtent: 0 → off-screen atlas'ları pre-render etme.
      // ignore: deprecated_member_use
      cacheExtent: 0.0,
      slivers: [
        // ── Bölüm 1: Kas Grupları ──
        _buildSectionHeader('KAS GRUPLARI'),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          sliver: SliverGrid(
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                final cat = _categories[index];
                final count = _exerciseSource
                    .where((e) {
                      final resolved = MuscleMapper.resolveKey(e.target);
                      return cat.cmsKeys.contains(resolved);
                    })
                    .length;
                return _CategoryAtlasCard(
                  category: cat,
                  exerciseCount: count,
                  onTap: () => _selectCategory(cat.name),
                );
              },
              childCount: _categories.length,
              addAutomaticKeepAlives: false, // Dispose off-screen atlas hemen
              addRepaintBoundaries: true,
            ),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              childAspectRatio: 0.85,
            ),
          ),
        ),

        // ── Bölüm 2: Teçhizatlar ──
        _buildSectionHeader('TEÇHİZATLAR'),
        ...equipmentAsync.when(
          data: (rawEquipments) {
            // Frontend safety net: boş teçhizatları (count = 0) filtrele
            final equipments = rawEquipments.where((eq) {
              final count = _exerciseSource
                  .where((e) => e.equipment.toLowerCase() == eq.filterKey.toLowerCase())
                  .length;
              return count > 0;
            }).toList();
            if (equipments.isEmpty) return <Widget>[];
            return [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
              sliver: SliverGrid(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final eq = equipments[index];
                    final count = _exerciseSource
                        .where((e) => e.equipment.toLowerCase() == eq.filterKey.toLowerCase())
                        .length;
                    return _EquipmentCard(
                      equipment: eq,
                      exerciseCount: count,
                      onTap: () => _selectEquipment(eq),
                    );
                  },
                  childCount: equipments.length,
                ),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 14,
                  childAspectRatio: 0.72,
                ),
              ),
            ),
          ];
          },
          loading: () => [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
              sliver: SliverGrid(
                delegate: SliverChildBuilderDelegate(
                  (context, index) => _buildEquipmentSkeleton(),
                  childCount: 6,
                ),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 14,
                  childAspectRatio: 0.72,
                ),
              ),
            ),
          ],
          error: (_, __) => [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
              sliver: SliverToBoxAdapter(
                child: Center(
                  child: Text(
                    'Teçhizatlar yüklenemedi',
                    style: AppTextStyles.inter12w500.copyWith(fontWeight: FontWeight.w400, color: Colors.grey[600]),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════
  // SEVİYE 2 — EGZERSİZ GRİD'İ (Infinite Scroll)
  // ═══════════════════════════════════════════════════

  Widget _buildExerciseGrid() {
    if (_displayedExercises.isEmpty && !_isLoadingMore) {
      return Center(
        key: const ValueKey('empty'),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.search_off_rounded,
              size: 64,
              color: AppColors.primary.withValues(alpha: 0.2),
            ),
            const SizedBox(height: 16),
            Text(
              'Sonuç bulunamadı',
              style: AppTextStyles.outfit18w700.copyWith(color: AppColors.primary.withValues(alpha: 0.4), fontWeight: FontWeight.w600),
            ),
          ],
        ),
      );
    }

    final itemCount =
        _displayedExercises.length + (_hasMore || _isLoadingMore ? 1 : 0);

    return GridView.builder(
      key: const ValueKey('exercise-grid'),
      controller: _scrollController,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        childAspectRatio: 0.85,
      ),
      itemCount: itemCount,
      itemBuilder: (context, index) {
        // Son eleman(lar) = loading indicator
        if (index >= _displayedExercises.length) {
          return const JustPlusLoaderWidget(size: 60);
        }

        final exercise = _displayedExercises[index];
        final isFav =
            (ref.read(favoriteExerciseIdsProvider).valueOrNull ?? {}).contains(exercise.id);

        return _ExerciseAtlasCard(
          exercise: exercise,
          isFavorite: isFav,
          onTap: () => _onExerciseTap(exercise),
          onFavoriteTap: () => _toggleFavorite(exercise),
          onInfoTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => ExerciseDetailScreen(
                  exerciseId: exercise.id,
                  initialExercise: exercise,
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _onExerciseTap(ExerciseModel exercise) async {
    if (widget.isSelectionMode) {
      final entryResult = await showDataEntryDrawer(
        context,
        exerciseName: exercise.name,
        weightUnit: ref.read(weightUnitProvider),
        distanceUnit: ref.read(distanceUnitProvider),
      );
      if (entryResult != null && mounted) {
        Navigator.of(context).pop({
          'exercise': exercise,
          'entry': entryResult,
        });
      }
    } else {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ExerciseDetailScreen(
            exerciseId: exercise.id,
            initialExercise: exercise,
          ),
        ),
      );
    }
  }
}

// ═══════════════════════════════════════════════════
// KATEGORİ ATLAS KARTI (Seviye 1)
// ═══════════════════════════════════════════════════

class _CategoryAtlasCard extends StatefulWidget {
  final _MuscleCategory category;
  final int exerciseCount;
  final VoidCallback onTap;

  const _CategoryAtlasCard({
    required this.category,
    required this.exerciseCount,
    required this.onTap,
  });

  @override
  State<_CategoryAtlasCard> createState() => _CategoryAtlasCardState();
}

class _CategoryAtlasCardState extends State<_CategoryAtlasCard> {
  late final Map<MuscleInfo, Color?> _colorMapping;
  late final dynamic _atlasView;

  @override
  void initState() {
    super.initState();
    _colorMapping = AtlasCmsMapping.buildColorMapping(widget.category.cmsKeys);
    _atlasView = widget.category.showBackView
        ? AtlasAsset.musclesBack
        : AtlasAsset.musclesFront;
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF1A1A1A),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.06),
            width: 0.3,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Atlas Görsel Alanı (Expanded) ──
            Expanded(
              child: ClipRRect(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(16)),
                child: Container(
                  color: const Color(0xFF111111),
                  child: IgnorePointer(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          vertical: 8, horizontal: 6),
                      child: RepaintBoundary(
                        child: BodyAtlasView<MuscleInfo>(
                          view: _atlasView,
                          resolver: const MuscleResolver(),
                          colorMapping: _colorMapping,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // ── Tipografi Alanı (Sabit yükseklik) ──
            Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      MuscleMapper.getLocalizedName(widget.category.name),
                      style: AppTextStyles.outfit14w700,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${widget.exerciseCount} egzersiz',
                        style: AppTextStyles.inter10w500.copyWith(fontWeight: FontWeight.w400, color: Colors.grey[500]),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(width: 2),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 14,
                        color: Colors.grey[600],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════
// EGZERSİZ ATLAS KARTI (Seviye 2)
// ═══════════════════════════════════════════════════

class _ExerciseAtlasCard extends StatefulWidget {
  final ExerciseModel exercise;
  final bool isFavorite;
  final VoidCallback onTap;
  final VoidCallback onFavoriteTap;
  final VoidCallback? onInfoTap;

  const _ExerciseAtlasCard({
    required this.exercise,
    required this.isFavorite,
    required this.onTap,
    required this.onFavoriteTap,
    this.onInfoTap,
  });

  @override
  State<_ExerciseAtlasCard> createState() => _ExerciseAtlasCardState();
}

class _ExerciseAtlasCardState extends State<_ExerciseAtlasCard> {
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF1A1A1A),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.06),
            width: 0.3,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Egzersiz Görseli veya Premium Placeholder ──
            Expanded(
              flex: 7,
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(16)),
                    child: _hasCoverImage
                        ? _buildCoverImage()
                        : _buildPlaceholder(),
                  ),

                  // Favori İkonu — Sağ Üst
                  Positioned(
                    top: 8,
                    right: 8,
                    child: GestureDetector(
                      onTap: widget.onFavoriteTap,
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.5),
                          shape: BoxShape.circle,
                        ),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 250),
                          transitionBuilder: (child, anim) =>
                              ScaleTransition(scale: anim, child: child),
                          child: Icon(
                            widget.isFavorite
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            key: ValueKey(widget.isFavorite),
                            color: widget.isFavorite
                                ? Colors.red.shade400
                                : Colors.white24,
                            size: 16,
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Info İkonu — Sağ Üst (Favori'nin solunda)
                  if (widget.onInfoTap != null)
                    Positioned(
                      top: 8,
                      right: 44,
                      child: GestureDetector(
                        onTap: widget.onInfoTap,
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.5),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.info_outline_rounded,
                            color: Colors.white70,
                            size: 16,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // ── Tipografi Alanı — Kompakt Premium ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    widget.exercise.name.toTitleCase,
                    style: AppTextStyles.outfit13w700.copyWith(fontWeight: FontWeight.w800, height: 1.1),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${MuscleMapper.getLocalizedName(widget.exercise.target).toUpperCase()} • ${widget.exercise.equipment.toUpperCase()}',
                    style: AppTextStyles.inter10w600.copyWith(color: Colors.grey[400], letterSpacing: 1.2, height: 1.1),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Hibrit: Cover image var mı? ──
  bool get _hasCoverImage => widget.exercise.safeImageUrl != null;

  // ── CMS Kapak Görseli — Koyu tema ile harmanlama ──
  Widget _buildCoverImage() {
    return Container(
      color: const Color(0xFF111111),
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Kapak görseli
          CachedImage(
            imageUrl: widget.exercise.safeImageUrl!,
            fit: BoxFit.cover,
          ),
          // Tam kart üstüne hafif koyu maske (beyaz bg'li resimleri eritir)
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x30000000), // %19 siyah — üst kenar hafif
                  Color(0x10000000), // %6 siyah — orta nötr
                  Color(0xDD1A1A1A), // %87 koyu — alt tipografi geçişi
                ],
                stops: [0.0, 0.5, 1.0],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Premium Placeholder — Görsel yoksa ──
  Widget _buildPlaceholder() {
    return Container(
      color: const Color(0xFF111111),
      width: double.infinity,
      child: Center(
        child: Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.04),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(
            Icons.fitness_center_rounded,
            color: Colors.white.withValues(alpha: 0.12),
            size: 32,
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════
// TEÇHİZAT KARTI (Dairesel Premium UI)
// ═══════════════════════════════════════════════════

// ── Teçhizat Skeleton — Loading State ──
Widget _buildEquipmentSkeleton() {
  return Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Expanded(
        child: AspectRatio(
          aspectRatio: 1,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.grey[900],
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.04),
                width: 0.5,
              ),
            ),
            child: const Center(
              child: CupertinoActivityIndicator(
                radius: 8,
                color: Colors.white24,
              ),
            ),
          ),
        ),
      ),
      const SizedBox(height: 8),
      Container(
        height: 10,
        width: 48,
        decoration: BoxDecoration(
          color: Colors.grey[850] ?? Colors.grey[900],
          borderRadius: BorderRadius.circular(4),
        ),
      ),
    ],
  );
}

class _EquipmentCard extends StatelessWidget {
  final EquipmentModel equipment;
  final VoidCallback onTap;
  final int? exerciseCount;

  const _EquipmentCard({
    required this.equipment,
    required this.onTap,
    this.exerciseCount,
  });

  @override
  Widget build(BuildContext context) {
    final count = exerciseCount ?? equipment.exerciseCount;
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Dairesel Görsel Alanı (sabit 100×100) ──
          SizedBox(
            width: 100,
            height: 100,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.grey[900],
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.06),
                    width: 0.5,
                  ),
                ),
                child: ClipOval(
                  child: equipment.imageUrl != null &&
                          equipment.imageUrl!.isNotEmpty
                      ? ColorFiltered(
                          colorFilter: ColorFilter.mode(
                            Colors.black.withValues(alpha: 0.4),
                            BlendMode.darken,
                          ),
                          child: CachedNetworkImage(
                            memCacheWidth: 600, fadeInDuration: Duration.zero, fadeOutDuration: Duration.zero, placeholderFadeInDuration: Duration.zero,
                            imageUrl: equipment.imageUrl!,
                            fit: BoxFit.cover,
                            width: 100,
                            height: 100,
                            placeholder: (_, __) => Container(
                              color: Colors.grey[900],
                              child: const Center(
                                child: CupertinoActivityIndicator(
                                  radius: 8,
                                  color: Colors.white24,
                                ),
                              ),
                            ),
                            errorWidget: (_, __, ___) =>
                                _buildPlaceholderIcon(),
                          ),
                        )
                      : _buildPlaceholderIcon(),
                ),
              ),
          ),
          const SizedBox(height: 8),
          // ── Teçhizat Adı ──
          Text(
            equipment.displayName.toTitleCase,
            style: AppTextStyles.inter11w500.copyWith(color: Colors.white.withValues(alpha: 0.85)),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          if (count > 0)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                '$count',
                style: AppTextStyles.inter10w500.copyWith(fontWeight: FontWeight.w400, color: Colors.grey[600]),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPlaceholderIcon() {
    return Center(
      child: Icon(
        Icons.fitness_center_rounded,
        color: Colors.white.withValues(alpha: 0.15),
        size: 28,
      ),
    );
  }
}
