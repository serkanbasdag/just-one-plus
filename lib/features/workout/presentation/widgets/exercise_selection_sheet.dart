// ─────────────────────────────────────────────────────
// Just One+ — Egzersiz Seçim Kütüphanesi (Bottom Sheet)
// Arama + Filtre + Egzersiz listesi.
// Pure Black/Silver premium alt sayfa tasarımı.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/extensions/string_extensions.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/presentation/widgets/cached_image.dart';
import '../../data/repositories/workout_repository.dart';
import '../../domain/models/exercise_model.dart';
import '../../domain/models/muscle_mapper.dart';
import '../screens/exercise_detail_screen.dart';

/// Egzersiz seçim modalı.
///
/// `showExerciseSelectionSheet` fonksiyonu ile açılır.
/// Seçilen egzersiz [ExerciseModel] olarak döner.
Future<ExerciseModel?> showExerciseSelectionSheet(BuildContext context) {
  return showModalBottomSheet<ExerciseModel>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _ExerciseSelectionSheet(),
  );
}

class _ExerciseSelectionSheet extends ConsumerStatefulWidget {
  const _ExerciseSelectionSheet();

  @override
  ConsumerState<_ExerciseSelectionSheet> createState() =>
      _ExerciseSelectionSheetState();
}

class _ExerciseSelectionSheetState extends ConsumerState<_ExerciseSelectionSheet> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String? _selectedMuscle;
  String? _selectedEquipment;
  bool _isFavoritesActive = false;

  // ── Filtre seçenekleri (evrensel İngilizce key'ler) ──
  static const List<String> _muscleFilterKeys = [
    'Tümü',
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

  /// Türkçe gösterim için
  static const Map<String, String> _muscleDisplayNames = {
    'Tümü': 'Tümü',
    'pectorals': 'Göğüs',
    'lats': 'Sırt',
    'quadriceps': 'Ön Bacak',
    'hamstrings': 'Arka Bacak',
    'glutes': 'Kalça',
    'calves': 'Baldır',
    'delts': 'Omuz',
    'biceps': 'Biceps',
    'triceps': 'Triceps',
    'forearms': 'Ön Kol',
    'abs': 'Karın',
    'traps': 'Trapez',
    'adductors': 'İç Bacak',
    'abductors': 'Dış Bacak',
  };

  /// Her filtre key'inin kapsadığı target değerleri
  static const Map<String, List<String>> _muscleTargetMapping = {
    'pectorals': ['pectorals', 'chest', 'upper_chest', 'lower_chest'],
    'lats': ['lats', 'back', 'upper_back', 'lower_back', 'rhomboids'],
    'quadriceps': ['quadriceps', 'quads'],
    'hamstrings': ['hamstrings'],
    'glutes': ['glutes', 'hip_flexors'],
    'calves': ['calves'],
    'delts': ['delts', 'shoulders', 'front_delts', 'side_delts', 'rear_delts'],
    'biceps': ['biceps'],
    'triceps': ['triceps'],
    'forearms': ['forearms', 'brachialis'],
    'abs': ['abs', 'core', 'obliques', 'transverse_abs', 'serratus_anterior'],
    'traps': ['traps'],
    'adductors': ['adductors'],
    'abductors': ['abductors'],
  };

  static const List<String> _equipmentFilters = [
    'Tümü',
    'barbell',
    'dumbbell',
    'cable',
    'leverage machine',
    'body weight',
  ];

  /// Katalog provider'ının güncel AsyncValue'su — build'de watch edilir.
  AsyncValue<List<ExerciseModel>> get _catalogAsync =>
      ref.watch(exerciseCatalogProvider);

  List<ExerciseModel> _applyFilters(List<ExerciseModel> catalog) {
    return catalog.where((e) {
      // Arama filtresi
      if (_searchQuery.isNotEmpty &&
          !e.name.toLowerCase().contains(_searchQuery.toLowerCase()) &&
          !MuscleMapper.getLocalizedName(e.target).toLowerCase().contains(_searchQuery.toLowerCase())) {
        return false;
      }
      // Kas grubu filtresi (sadece birincil hedef kas kontrolü)
      if (_selectedMuscle != null &&
          _selectedMuscle != 'Tümü') {
        final targets = _muscleTargetMapping[_selectedMuscle];
        if (targets != null) {
          final resolved = MuscleMapper.resolveKey(e.target);
          if (!targets.contains(resolved)) return false;
        }
      }
      // Ekipman filtresi
      if (_selectedEquipment != null &&
          _selectedEquipment != 'Tümü' &&
          e.equipment.toLowerCase() != _selectedEquipment!.toLowerCase()) {
        return false;
      }
      // Favoriler filtresi
      if (_isFavoritesActive) {
        final favIds = ref.read(favoriteExerciseIdsProvider).valueOrNull ?? {};
        if (!favIds.contains(e.id)) return false;
      }
      return true;
    }).toList();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      height: MediaQuery.of(context).size.height * 0.9,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          // ── Tutamaç ──
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // ── Başlık ──
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Egzersiz Seç',
                  style: GoogleFonts.outfit(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceHigh,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.close_rounded,
                      color: AppColors.primary.withValues(alpha: 0.6),
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ── Arama Çubuğu ──
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: _buildSearchBar(),
          ),
          const SizedBox(height: 16),

          // ── Filtre Butonları ──
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                _buildFilterChipGroup(
                  label: 'Odak Bölge',
                  options: _muscleFilterKeys,
                  selected: _selectedMuscle,
                  displayName: (k) => _muscleDisplayNames[k] ?? k,
                  onSelected: (val) =>
                      setState(() => _selectedMuscle = val),
                ),
                const SizedBox(width: 10),
                _buildFilterChipGroup(
                  label: 'Ekipman',
                  options: _equipmentFilters,
                  selected: _selectedEquipment,
                  displayName: (k) => k.toTitleCase,
                  onSelected: (val) =>
                      setState(() => _selectedEquipment = val),
                ),
                const SizedBox(width: 10),
                _buildFavoritesToggle(),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ── Egzersiz Listesi ──
          Expanded(
            child: _catalogAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              error: (error, _) => Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.error_outline_rounded,
                        color: Colors.white.withValues(alpha: 0.4), size: 32),
                    const SizedBox(height: 8),
                    Text('Egzersizler yüklenemedi',
                        style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.5),
                            fontSize: 14)),
                  ],
                ),
              ),
              data: (catalog) {
                final filtered = _applyFilters(catalog);
                if (filtered.isEmpty) return _buildEmptySearch();
                return ListView.separated(
                  physics: const BouncingScrollPhysics(),
                  padding:
                      EdgeInsets.fromLTRB(20, 0, 20, bottomPadding + 20),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => Divider(
                    color: AppColors.primary.withValues(alpha: 0.08),
                    height: 1,
                  ),
                  itemBuilder: (context, index) {
                    return _buildExerciseRow(filtered[index]);
                  },
                );
              },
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
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: AppColors.surfaceHigh,
        borderRadius: BorderRadius.circular(14),
      ),
      child: TextField(
        controller: _searchController,
        onChanged: (val) => setState(() => _searchQuery = val),
        style: GoogleFonts.inter(color: Colors.white, fontSize: 15),
        cursorColor: AppColors.primary,
        decoration: InputDecoration(
          hintText: 'Egzersiz ara...',
          hintStyle: GoogleFonts.inter(
            color: AppColors.primary.withValues(alpha: 0.35),
            fontSize: 15,
          ),
          prefixIcon: Icon(
            Icons.search_rounded,
            color: AppColors.primary.withValues(alpha: 0.4),
            size: 22,
          ),
          suffixIcon: _searchQuery.isNotEmpty
              ? GestureDetector(
                  onTap: () {
                    _searchController.clear();
                    setState(() => _searchQuery = '');
                  },
                  child: Icon(
                    Icons.clear_rounded,
                    color: AppColors.primary.withValues(alpha: 0.4),
                    size: 20,
                  ),
                )
              : null,
          border: InputBorder.none,
          contentPadding:
              const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // FİLTRE BUTONLARI
  // ═══════════════════════════════════════════════════

  Widget _buildFilterChipGroup({
    required String label,
    required List<String> options,
    required String? selected,
    required ValueChanged<String> onSelected,
    String Function(String)? displayName,
  }) {
    final isActive = selected != null && selected != 'Tümü';
    final displayLabel = displayName != null && selected != null
        ? displayName(selected)
        : selected ?? label;

    return GestureDetector(
      onTap: () => _showFilterMenu(
        label: label,
        options: options,
        selected: selected,
        onSelected: onSelected,
        displayName: displayName,
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isActive
              ? AppColors.primary.withValues(alpha: 0.15)
              : AppColors.surfaceHigh,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isActive
                ? AppColors.primary.withValues(alpha: 0.4)
                : AppColors.primary.withValues(alpha: 0.1),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              displayLabel,
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: isActive
                    ? Colors.white
                    : AppColors.primary.withValues(alpha: 0.6),
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 18,
              color: isActive
                  ? Colors.white
                  : AppColors.primary.withValues(alpha: 0.4),
            ),
          ],
        ),
      ),
    );
  }

  void _showFilterMenu({
    required String label,
    required List<String> options,
    required String? selected,
    required ValueChanged<String> onSelected,
    String Function(String)? displayName,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceHighest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.7,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Tutamaç
              Container(
                margin: const EdgeInsets.only(top: 12, bottom: 16),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Text(
                label,
                style: GoogleFonts.outfit(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 16),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ...options.map((option) {
                        final isSelected = option == selected;
                        return ListTile(
                          title: Text(
                            displayName != null ? displayName(option) : option,
                            style: GoogleFonts.inter(
                              color: isSelected ? Colors.white : AppColors.primary,
                              fontWeight:
                                  isSelected ? FontWeight.w600 : FontWeight.w400,
                            ),
                          ),
                          trailing: isSelected
                              ? const Icon(Icons.check_rounded,
                                  color: AppColors.primary, size: 20)
                              : null,
                          onTap: () {
                            onSelected(option);
                            Navigator.of(ctx).pop();
                          },
                        );
                      }),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // FAVORİLER TOGGLE BUTONU
  // ═══════════════════════════════════════════════════

  Widget _buildFavoritesToggle() {
    return GestureDetector(
      onTap: () => setState(() => _isFavoritesActive = !_isFavoritesActive),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: _isFavoritesActive
              ? Colors.red.withValues(alpha: 0.15)
              : AppColors.surfaceHigh,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: _isFavoritesActive
                ? Colors.red.withValues(alpha: 0.5)
                : AppColors.primary.withValues(alpha: 0.1),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _isFavoritesActive
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              size: 16,
              color: _isFavoritesActive
                  ? Colors.red
                  : AppColors.primary.withValues(alpha: 0.5),
            ),
            const SizedBox(width: 6),
            Text(
              'Favoriler',
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: _isFavoritesActive
                    ? Colors.white
                    : AppColors.primary.withValues(alpha: 0.6),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // EGZERSİZ SATIRI
  // ═══════════════════════════════════════════════════

  Widget _buildExerciseRow(ExerciseModel exercise) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          // ── Sol: Placeholder görsel ──
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppColors.surfaceHigh,
              borderRadius: BorderRadius.circular(12),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: exercise.safeImageUrl != null
                  ? CachedImage(
                      imageUrl: exercise.safeImageUrl!,
                      width: 52, height: 52,
                      fit: BoxFit.cover,
                      errorWidget: const Icon(
                        Icons.fitness_center_rounded,
                        color: AppColors.primary,
                        size: 22,
                      ))
                  : const Icon(
                      Icons.fitness_center_rounded,
                      color: AppColors.primary,
                      size: 22,
                    ),
            ),
          ),
          const SizedBox(width: 14),

          // ── Orta: İsim + Kas grubu ──
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  exercise.name.toTitleCase,
                  style: GoogleFonts.outfit(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${MuscleMapper.getLocalizedName(exercise.target)} • ${exercise.equipment.toTitleCase}',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: AppColors.primary.withValues(alpha: 0.5),
                  ),
                ),
              ],
            ),
          ),

          // ── Sağ: Info + Ekle butonları ──
          GestureDetector(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ExerciseDetailScreen(
                    exerciseId: exercise.id,
                    initialExercise: exercise,
                  ),
                ),
              );
            },
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.surfaceHigh,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.info_outline_rounded,
                color: AppColors.primary.withValues(alpha: 0.5),
                size: 20,
              ),
            ),
          ),
          const SizedBox(width: 8),
          // ── + Ekle butonu ──
          GestureDetector(
            onTap: () => Navigator.of(context).pop(exercise),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.add_rounded,
                color: AppColors.primary,
                size: 22,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // BOŞ ARAMA SONUCU
  // ═══════════════════════════════════════════════════

  Widget _buildEmptySearch() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.search_off_rounded,
            size: 48,
            color: AppColors.primary.withValues(alpha: 0.25),
          ),
          const SizedBox(height: 12),
          Text(
            'Sonuç bulunamadı',
            style: GoogleFonts.inter(
              fontSize: 15,
              color: AppColors.primary.withValues(alpha: 0.4),
            ),
          ),
        ],
      ),
    );
  }
}
