// ─────────────────────────────────────────────────────
// Just One+ — Favorilerim Ekranı
// 3'lü SegmentedControl: Antrenman / Programlar / Egzersizler.
// Supabase kalıcı favoriler + in-memory legacy.
// Pure Black/White/Silver premium tasarım dili.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/extensions/string_extensions.dart';
import '../../../../app/router.dart';
import '../../../../core/presentation/widgets/cached_image.dart';
import '../../../../shared/widgets/workout_routine_card.dart';
import '../../data/repositories/workout_repository.dart';
import '../../domain/models/exercise_model.dart';
import '../../domain/models/muscle_mapper.dart';
import '../providers/showcase_images_provider.dart';
import 'exercise_detail_screen.dart';
import 'workout_detail_screen.dart';

class FavoritesScreen extends ConsumerStatefulWidget {
  const FavoritesScreen({super.key});

  @override
  ConsumerState<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends ConsumerState<FavoritesScreen> {
  int _selectedTab = 0; // 0 = Antrenman, 1 = Programlar, 2 = Egzersizler

  // ── Egzersizler sekmesi filtreleme state'leri ──
  final TextEditingController _exerciseSearchController = TextEditingController();
  String _exerciseSearchQuery = '';
  String? _selectedMuscle;
  String? _selectedEquipment;

  // ── Filtre seçenekleri (exercise_selection_sheet.dart referansından) ──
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

  /// Favori egzersiz listesi üzerinde in-memory filtreleme.
  List<ExerciseModel> _applyExerciseFilters(List<ExerciseModel> exercises) {
    return exercises.where((e) {
      // Arama filtresi (isim + lokalize kas adı)
      if (_exerciseSearchQuery.isNotEmpty &&
          !e.name.toLowerCase().contains(_exerciseSearchQuery.toLowerCase()) &&
          !MuscleMapper.getLocalizedName(e.target)
              .toLowerCase()
              .contains(_exerciseSearchQuery.toLowerCase())) {
        return false;
      }
      // Kas grubu filtresi
      if (_selectedMuscle != null && _selectedMuscle != 'Tümü') {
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
      return true;
    }).toList();
  }

  @override
  void dispose() {
    _exerciseSearchController.dispose();
    super.dispose();
  }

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

    // Favori antrenman toggle hata dinleyicisi
    ref.listen<AsyncValue<Set<String>>>(favoriteWorkoutIdsProvider, (prev, next) {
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

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _buildSegmentedControl(),
            ),
            const SizedBox(height: 24),
            Expanded(child: _buildTabContent()),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: Container(
              width: 38, height: 38,
              decoration: BoxDecoration(
                color: AppColors.surfaceHigh, borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 16),
            ),
          ),
          const SizedBox(width: 14),
          Text('Favorilerim',
              style: GoogleFonts.outfit(fontSize: 22, fontWeight: FontWeight.w700, color: Colors.white)),
        ],
      ),
    );
  }

  Widget _buildSegmentedControl() {
    return Container(
      height: 44,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.surfaceHigh, borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          _buildSegmentTab('Antrenman', 0),
          _buildSegmentTab('Programlar', 1),
          _buildSegmentTab('Egzersizler', 2),
        ],
      ),
    );
  }

  Widget _buildSegmentTab(String label, int index) {
    final isSelected = _selectedTab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedTab = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
          decoration: BoxDecoration(
            color: isSelected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(9)),
          child: Center(
            child: Text(label,
                style: GoogleFonts.inter(fontSize: 13,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                    color: isSelected ? Colors.black : AppColors.primary.withValues(alpha: 0.5))),
          ),
        ),
      ),
    );
  }

  Widget _buildTabContent() {
    switch (_selectedTab) {
      case 0:
        return _buildAntrenmanTab();
      case 1:
        return _buildProgramlarEmpty();
      case 2:
        return _buildEgzersizlerTab();
      default:
        return const SizedBox.shrink();
    }
  }

  // ═══════════════════════════════════════════════════
  // ANTRENMAN SEKMESİ — Supabase Kalıcı Favoriler
  // ═══════════════════════════════════════════════════

  Widget _buildAntrenmanTab() {
    final favDetailsAsync = ref.watch(favoriteWorkoutDetailsProvider);

    return favDetailsAsync.when(
      loading: () => const Center(
          child: CircularProgressIndicator(color: Colors.white)),
      error: (_, __) => _buildAntrenmanEmpty(),
      data: (favWorkouts) {
        if (favWorkouts.isEmpty) {
          return _buildAntrenmanEmpty();
        }

        // Showcase varsayılan antrenman kartı görseli
        final showcase = ref.watch(showcaseImagesProvider).valueOrNull;
        final defaultCardImageUrl = showcase?.defaultWorkoutCardUrl;

        return ListView.builder(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          itemCount: favWorkouts.length,
          itemBuilder: (context, index) {
            final w = favWorkouts[index];
            final title = w['title'] as String? ?? 'İsimsiz';
            final wId = w['id']?.toString() ?? '';
            final thumbnailUrl = w['thumbnail_url'] as String?;
            final durationMinutes = w['duration_minutes'] as int? ?? 0;
            final level = w['level'] as String? ?? 'Orta';
            final source = w['workout_source'] as String? ?? 'template';
            final isUserWorkout = source == 'user_workout';

            return WorkoutRoutineCard(
              title: title,
              imageUrl: thumbnailUrl ?? defaultCardImageUrl,
              durationMinutes: durationMinutes,
              difficulty: level,
              typeLabel: isUserWorkout ? 'Kendi Rutinim' : 'Hazır Program',
              typeIcon: isUserWorkout
                  ? Icons.person_rounded
                  : Icons.fitness_center_rounded,
              isFavorited: true,
              showFavoriteButton: true,
              onFavoriteTap: () {
                ref.read(favoriteWorkoutIdsProvider.notifier).toggle(
                      wId,
                      source: source,
                    );
                // Legacy provider'ı da güncelle
                ref.read(favoriteWorkoutNamesProvider.notifier)
                    .update((s) => {...s}..remove(title));
                ScaffoldMessenger.of(context).hideCurrentSnackBar();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Row(children: [
                      const Icon(Icons.heart_broken_rounded,
                          color: Colors.white, size: 18),
                      const SizedBox(width: 10),
                      Text(
                        '$title favorilerden çıkarıldı',
                        style: GoogleFonts.inter(
                            fontSize: 13, fontWeight: FontWeight.w500),
                      ),
                    ]),
                    backgroundColor: AppColors.surfaceHighest,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    duration: const Duration(seconds: 2),
                  ),
                );
              },
              onTap: () {
                if (isUserWorkout) {
                  // Sahiplik kontrolü: bu antrenman mevcut kullanıcının mı?
                  final currentUserId = Supabase.instance.client.auth.currentUser?.id;
                  final ownerUserId = w['owner_user_id'] as String?;
                  final isOwnWorkout = currentUserId != null && ownerUserId == currentUserId;

                  if (isOwnWorkout) {
                    // Kendi antrenmanı → standart detay ekranı
                    final workoutMap = <String, dynamic>{
                      'id': wId,
                      'name': title,
                      'description': w['description'],
                      'seviye': level,
                      'kategori': w['category'],
                      'hedef': w['goal'],
                      'sure': durationMinutes,
                      'isUserWorkout': true,
                    };
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            WorkoutDetailScreen(workout: workoutMap),
                      ),
                    );
                  } else {
                    // Başkasının antrenmanı → Shared Mod (deep link logic)
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => WorkoutDetailScreen(
                          workout: const {},
                          sharedWorkoutId: wId,
                        ),
                      ),
                    );
                  }
                } else {
                  // Template workout → standart detay ekranı
                  final workoutMap = <String, dynamic>{
                    'id': wId,
                    'title': title,
                    'description': w['description'],
                    'thumbnail_url': thumbnailUrl,
                    'duration_minutes': durationMinutes,
                    'level': level,
                    'category': w['category'],
                    'goal': w['goal'],
                  };
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          WorkoutDetailScreen(workout: workoutMap),
                    ),
                  );
                }
              },
            );
          },
        );
      },
    );
  }

  // ═══════════════════════════════════════════════════
  // EGZERSİZLER SEKMESİ — Supabase Kalıcı Favoriler
  // ═══════════════════════════════════════════════════

  Widget _buildEgzersizlerTab() {
    final favAsync = ref.watch(favoriteExerciseIdsProvider);

    return favAsync.when(
      loading: () => _buildEgzersizlerLoading(),
      error: (_, __) => _buildEgzersizlerEmpty(),
      data: (favIds) {
        if (favIds.isEmpty) {
          return _buildEgzersizlerEmpty();
        }

        final catalogAsync = ref.watch(exerciseCatalogProvider);

        return catalogAsync.when(
          loading: () => _buildEgzersizlerLoading(),
          error: (_, __) => _buildEgzersizlerEmpty(),
          data: (catalog) {
            final favExercises = catalog
                .where((e) => favIds.contains(e.id))
                .toList();

            if (favExercises.isEmpty) {
              return _buildEgzersizlerEmpty();
            }

            // Filtreleme uygula
            final filtered = _applyExerciseFilters(favExercises);

            return Column(
              children: [
                // ── Arama Çubuğu ──
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: _buildExerciseSearchBar(),
                ),
                const SizedBox(height: 12),

                // ── Filtre Chipleri ──
                SizedBox(
                  height: 36,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    children: [
                      _buildExerciseFilterChipGroup(
                        label: 'Odak Bölge',
                        options: _muscleFilterKeys,
                        selected: _selectedMuscle,
                        displayName: (k) => _muscleDisplayNames[k] ?? k,
                        onSelected: (val) =>
                            setState(() => _selectedMuscle = val),
                      ),
                      const SizedBox(width: 10),
                      _buildExerciseFilterChipGroup(
                        label: 'Ekipman',
                        options: _equipmentFilters,
                        selected: _selectedEquipment,
                        displayName: (k) => k.toTitleCase,
                        onSelected: (val) =>
                            setState(() => _selectedEquipment = val),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // ── Filtrelenmiş Egzersiz Listesi ──
                Expanded(
                  child: filtered.isEmpty
                      ? _buildExerciseEmptyFilter()
                      : ListView.builder(
                          physics: const BouncingScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                          itemCount: filtered.length,
                          itemBuilder: (context, index) {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _buildExerciseCard(filtered[index]),
                            );
                          },
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  /// Skeleton loading widget — favoriler yüklenirken gösterilir.
  Widget _buildEgzersizlerLoading() {
    return ListView.builder(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      itemCount: 4,
      itemBuilder: (context, index) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Container(
            height: 76,
            decoration: BoxDecoration(
              color: AppColors.surfaceHigh,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const SizedBox(width: 12),
                Container(
                  width: 52, height: 52,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceHighest,
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 140, height: 14,
                        decoration: BoxDecoration(
                          color: AppColors.surfaceHighest,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        width: 90, height: 10,
                        decoration: BoxDecoration(
                          color: AppColors.surfaceHighest,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ═══════════════════════════════════════════════════
  // EGZERSİZ ARAMA & FİLTRE WİDGET'LARI
  // ═══════════════════════════════════════════════════

  Widget _buildExerciseSearchBar() {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: AppColors.surfaceHigh,
        borderRadius: BorderRadius.circular(14),
      ),
      child: TextField(
        controller: _exerciseSearchController,
        onChanged: (val) => setState(() => _exerciseSearchQuery = val),
        style: GoogleFonts.inter(color: Colors.white, fontSize: 15),
        cursorColor: AppColors.primary,
        decoration: InputDecoration(
          hintText: 'Favori egzersiz ara...',
          hintStyle: GoogleFonts.inter(
            color: AppColors.primary.withValues(alpha: 0.35),
            fontSize: 15,
          ),
          prefixIcon: Icon(
            Icons.search_rounded,
            color: AppColors.primary.withValues(alpha: 0.4),
            size: 22,
          ),
          suffixIcon: _exerciseSearchQuery.isNotEmpty
              ? GestureDetector(
                  onTap: () {
                    _exerciseSearchController.clear();
                    setState(() => _exerciseSearchQuery = '');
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

  Widget _buildExerciseFilterChipGroup({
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
      onTap: () => _showExerciseFilterMenu(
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

  void _showExerciseFilterMenu({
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
                              color:
                                  isSelected ? Colors.white : AppColors.primary,
                              fontWeight: isSelected
                                  ? FontWeight.w600
                                  : FontWeight.w400,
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

  Widget _buildExerciseEmptyFilter() {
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
            'Aramanızla eşleşen favori\negzersiz bulunamadı',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 15,
              color: AppColors.primary.withValues(alpha: 0.4),
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // EGZERSİZ KARTI
  // ═══════════════════════════════════════════════════

  Widget _buildExerciseCard(ExerciseModel exercise) {
    return GestureDetector(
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
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Container(
              width: 52, height: 52,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: exercise.safeImageUrl != null
                    ? CachedImage(
                        imageUrl: exercise.safeImageUrl!, width: 52, height: 52, fit: BoxFit.cover,
                        errorWidget: Icon(Icons.fitness_center_rounded,
                            color: AppColors.primary.withValues(alpha: 0.5), size: 22))
                    : Icon(Icons.fitness_center_rounded,
                        color: AppColors.primary.withValues(alpha: 0.5), size: 22),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(exercise.name.toTitleCase,
                      style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.black)),
                  const SizedBox(height: 3),
                  Row(children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100, borderRadius: BorderRadius.circular(6)),
                      child: Text(MuscleMapper.getLocalizedName(exercise.target),
                          style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w500,
                              color: Colors.grey.shade600)),
                    ),
                    const SizedBox(width: 6),
                    Text(exercise.equipment.toTitleCase,
                        style: GoogleFonts.inter(fontSize: 11, color: Colors.grey.shade500)),
                  ]),
                ],
              ),
            ),
            // ── Info ikonu — Detay sayfasına yönlendirme ──
            GestureDetector(
              behavior: HitTestBehavior.opaque,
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
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Icon(Icons.info_outline_rounded,
                    color: Colors.grey.shade400, size: 20),
              ),
            ),
            const SizedBox(width: 8),
            // ── Kalp ikonu — Favoriden çıkarma (izole HitTest) ──
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                ref.read(favoriteExerciseIdsProvider.notifier).toggle(exercise.id);
                ScaffoldMessenger.of(context).hideCurrentSnackBar();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Row(children: [
                      const Icon(Icons.heart_broken_rounded, color: Colors.white, size: 18),
                      const SizedBox(width: 10),
                      Text('${exercise.name.toTitleCase} favorilerden çıkarıldı',
                          style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500)),
                    ]),
                    backgroundColor: AppColors.surfaceHighest,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    duration: const Duration(seconds: 2),
                  ),
                );
              },
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(Icons.favorite_rounded, color: Colors.red, size: 22),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // EMPTY STATES
  // ═══════════════════════════════════════════════════

  Widget _buildAntrenmanEmpty() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          const Spacer(),
          Icon(Icons.search_rounded, size: 60,
              color: AppColors.primary.withValues(alpha: 0.12)),
          const SizedBox(height: 20),
          Text('Favori antrenman\nbulunmamaktadır.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(fontSize: 15,
                  color: AppColors.primary.withValues(alpha: 0.4),
                  fontWeight: FontWeight.w400, height: 1.5)),
          const SizedBox(height: 28),
          GestureDetector(
            onTap: () => context.push(AppRoutes.myWorkouts),
            child: Container(
              width: double.infinity, height: 54,
              decoration: BoxDecoration(
                color: Colors.white, borderRadius: BorderRadius.circular(14)),
              child: Center(
                child: Text('ANTRENMANLAR',
                    style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.w700,
                        color: Colors.black, letterSpacing: 1.2)),
              ),
            ),
          ),
          const Spacer(flex: 2),
        ],
      ),
    );
  }

  Widget _buildProgramlarEmpty() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 80, height: 80,
            decoration: BoxDecoration(
              color: AppColors.surfaceHigh, borderRadius: BorderRadius.circular(20)),
            child: Icon(Icons.schedule_rounded, size: 40,
                color: AppColors.primary.withValues(alpha: 0.3)),
          ),
          const SizedBox(height: 20),
          Text('Çok Yakında',
              style: GoogleFonts.outfit(fontSize: 22, fontWeight: FontWeight.w700, color: Colors.white)),
          const SizedBox(height: 8),
          Text('Programlar modülü üzerinde çalışıyoruz.\nKısa sürede burada olacak!',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(fontSize: 14,
                  color: AppColors.primary.withValues(alpha: 0.4), height: 1.5)),
        ],
      ),
    );
  }

  Widget _buildEgzersizlerEmpty() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          const Spacer(),
          Icon(Icons.search_rounded, size: 60,
              color: AppColors.primary.withValues(alpha: 0.12)),
          const SizedBox(height: 20),
          Text('Favori egzersiz\nbulunmamaktadır.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(fontSize: 15,
                  color: AppColors.primary.withValues(alpha: 0.4),
                  fontWeight: FontWeight.w400, height: 1.5)),
          const SizedBox(height: 28),
          GestureDetector(
            onTap: () => context.push(AppRoutes.exerciseLibrary),
            child: Container(
              width: double.infinity, height: 54,
              decoration: BoxDecoration(
                color: Colors.white, borderRadius: BorderRadius.circular(14)),
              child: Center(
                child: Text('KÜTÜPHANEYE GİT',
                    style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.w700,
                        color: Colors.black, letterSpacing: 1.2)),
              ),
            ),
          ),
          const Spacer(flex: 2),
        ],
      ),
    );
  }
}
