// ─────────────────────────────────────────────────────
// Just One+ — Benim Oluşturduklarım (My Workouts)
// SegmentedControl ile Antrenman/Programlar sekmeleri.
// Empty State + In-memory antrenman listesi.
// Pure Black/White/Silver premium tasarım dili.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/router.dart';
import '../../../../core/presentation/widgets/custom_confirm_dialog.dart';
import '../../../../shared/widgets/workout_routine_card.dart';
import '../../data/mock_workout_data.dart';
import 'create_workout_screen.dart';
import 'workout_detail_screen.dart';

class MyWorkoutsScreen extends StatefulWidget {
  const MyWorkoutsScreen({super.key});

  @override
  State<MyWorkoutsScreen> createState() => _MyWorkoutsScreenState();
}

class _MyWorkoutsScreenState extends State<MyWorkoutsScreen> {
  int _selectedTab = 0; // 0 = Antrenman, 1 = Programlar

  // ── Arama (Live Search) ──
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() => _searchQuery = _searchController.text);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
            const SizedBox(height: 16),
            // ── Arama Çubuğu (Sadece Antrenman sekmesinde göster) ──
            if (_selectedTab == 0 && MockWorkoutData.myWorkouts.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                child: _buildSearchBar(),
              ),
            Expanded(
              child: _selectedTab == 0
                  ? _buildAntrenmanTab()
                  : _buildProgramlarTab(),
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // HEADER — Geri + Başlık
  // ═══════════════════════════════════════════════════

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
          Text('Kendi Rutinim',
              style: GoogleFonts.outfit(fontSize: 22, fontWeight: FontWeight.w700, color: Colors.white)),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // SEGMENTED CONTROL — Antrenman / Programlar
  // ═══════════════════════════════════════════════════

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
            color: isSelected ? AppColors.surfaceHighest : Colors.transparent,
            borderRadius: BorderRadius.circular(9)),
          child: Center(
            child: Text(label,
                style: GoogleFonts.inter(fontSize: 14,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                    color: isSelected ? Colors.white : AppColors.primary.withOpacity(0.5))),
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // ANTRENMAN SEKMESİ — Empty State / Liste
  // ═══════════════════════════════════════════════════

  Widget _buildAntrenmanTab() {
    final workouts = MockWorkoutData.myWorkouts;

    if (workouts.isEmpty) {
      return _buildEmptyState();
    }

    // ── Filtreleme (case-insensitive) ──
    final query = _searchQuery.toLowerCase();
    final filteredList = query.isEmpty
        ? workouts.reversed.toList()
        : workouts.reversed
            .where((w) => (w['name'] as String? ?? '').toLowerCase().contains(query))
            .toList();

    return Column(
      children: [
        // Üst kısımda yeni oluştur butonu
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: GestureDetector(
            onTap: () async {
              await context.push(AppRoutes.createWorkout);
              if (mounted) setState(() {}); // Listeyi yenile
            },
            child: Container(
              width: double.infinity, height: 48,
              decoration: BoxDecoration(
                color: Colors.white, borderRadius: BorderRadius.circular(12)),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.add_rounded, color: Colors.black, size: 20),
                  const SizedBox(width: 8),
                  Text('YENİ ANTRENMAN',
                      style: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.w700,
                          color: Colors.black, letterSpacing: 1)),
                ],
              ),
            ),
          ),
        ),
        // Antrenman listesi veya boş sonuç
        Expanded(
          child: filteredList.isEmpty
              ? _buildEmptySearchState()
              : ListView.builder(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  itemCount: filteredList.length,
                  itemBuilder: (context, index) {
                    final workout = filteredList[index];
                    final name = workout['name'] as String? ?? 'İsimsiz Antrenman';
                    final workoutType = workout['workoutType'];
                    final exercises = workout['exercises'] as List<dynamic>?;
                    final exerciseCount = exercises?.where((e) => e['type'] == 'exercise').length ?? 0;

                    final bgImages = ['assets/images/bg1.jpg', 'assets/images/bg2.jpg', 'assets/images/bg3.jpg'];
                    final bgImage = bgImages[index % bgImages.length];

                    String typeLabel;
                    IconData typeIcon;
                    if (workoutType == 1 || workoutType == 'Sıralı (Klasik)') {
                      typeLabel = 'SIRALI';
                      typeIcon = Icons.format_list_numbered;
                    } else {
                      typeLabel = 'LİSTE';
                      typeIcon = Icons.format_list_bulleted;
                    }

                    return Slidable(
                      endActionPane: ActionPane(
                        motion: const BehindMotion(),
                        extentRatio: 0.4,
                        children: [
                          SlidableAction(
                            onPressed: (_) => _editWorkout(workout),
                            backgroundColor: AppColors.surfaceHighest,
                            foregroundColor: Colors.white,
                            icon: Icons.edit_rounded,
                            label: 'Düzenle',
                            borderRadius: const BorderRadius.only(
                              topLeft: Radius.circular(12),
                              bottomLeft: Radius.circular(12),
                            ),
                          ),
                          SlidableAction(
                            onPressed: (_) => _confirmDelete(workout, name),
                            backgroundColor: Colors.red[800]!,
                            foregroundColor: Colors.white,
                            icon: Icons.delete_outline_rounded,
                            label: 'Sil',
                            borderRadius: const BorderRadius.only(
                              topRight: Radius.circular(12),
                              bottomRight: Radius.circular(12),
                            ),
                          ),
                        ],
                      ),
                      child: WorkoutRoutineCard(
                      title: name,
                      backgroundImage: bgImage,
                      durationMinutes: workout['sure'] as int?,
                      difficulty: workout['seviye'] as String?,
                      exerciseCount: exerciseCount > 0 ? exerciseCount : null,
                      typeLabel: typeLabel,
                      typeIcon: typeIcon,
                      isFavorited: MockWorkoutData.favoriteWorkoutNames.contains(name),
                      showFavoriteButton: true,
                      onFavoriteTap: () => _toggleWorkoutFavorite(name),
                      onTap: () {
                        workout['coverImage'] = bgImage;
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => WorkoutDetailScreen(workout: workout),
                          ),
                        );
                      },
                    ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════
  // ARAMA ÇUBUĞU — Premium Dark Search Bar
  // ═══════════════════════════════════════════════════

  Widget _buildSearchBar() {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: AppColors.surfaceHigh,
        borderRadius: BorderRadius.circular(12),
      ),
      child: TextField(
        controller: _searchController,
        style: GoogleFonts.inter(fontSize: 14, color: Colors.white, fontWeight: FontWeight.w400),
        cursorColor: AppColors.primary,
        decoration: InputDecoration(
          hintText: 'Antrenman Ara...',
          hintStyle: GoogleFonts.inter(fontSize: 14, color: AppColors.primary.withOpacity(0.35)),
          prefixIcon: Icon(Icons.search_rounded, color: AppColors.primary.withOpacity(0.4), size: 22),
          suffixIcon: _searchQuery.isNotEmpty
              ? GestureDetector(
                  onTap: () => _searchController.clear(),
                  child: Icon(Icons.close_rounded, color: AppColors.primary.withOpacity(0.5), size: 20),
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // EMPTY STATE
  // ═══════════════════════════════════════════════════

  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          const Spacer(),
          Icon(Icons.fitness_center_rounded, size: 64,
              color: AppColors.primary.withOpacity(0.12)),
          const SizedBox(height: 20),
          Text('Henüz kendi rutinini\noluşturmadın.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(fontSize: 15,
                  color: AppColors.primary.withOpacity(0.4),
                  fontWeight: FontWeight.w400, height: 1.5)),
          const SizedBox(height: 28),
          GestureDetector(
            onTap: () async {
              await context.push(AppRoutes.createWorkout);
              if (mounted) setState(() {}); // Geri dönünce listeyi yenile
            },
            child: Container(
              width: double.infinity, height: 54,
              decoration: BoxDecoration(
                color: Colors.white, borderRadius: BorderRadius.circular(14)),
              child: Center(
                child: Text('ANTRENMAN OLUŞTUR',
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

  // ═══════════════════════════════════════════════════
  // ARAMA SONUCU BOŞ DURUMU
  // ═══════════════════════════════════════════════════

  Widget _buildEmptySearchState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.search_off_rounded, size: 56,
              color: AppColors.primary.withOpacity(0.15)),
          const SizedBox(height: 16),
          Text('Aranan antrenman bulunamadı.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(fontSize: 15,
                  color: AppColors.primary.withOpacity(0.4),
                  fontWeight: FontWeight.w400)),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // ANTRENMAN KARTI — Premium beyaz kart
  // ═══════════════════════════════════════════════════


  // ═══════════════════════════════════════════════════
  // FAVORİ TOGGLE — Kalp ikonu tıklama
  // ═══════════════════════════════════════════════════

  void _toggleWorkoutFavorite(String workoutName) {
    setState(() {
      if (MockWorkoutData.favoriteWorkoutNames.contains(workoutName)) {
        MockWorkoutData.favoriteWorkoutNames.remove(workoutName);
        _showFavSnackBar('Favorilerden çıkarıldı', Icons.heart_broken_rounded);
      } else {
        MockWorkoutData.favoriteWorkoutNames.add(workoutName);
        _showFavSnackBar('Favorilere eklendi', Icons.favorite_rounded);
      }
    });
  }

  void _showFavSnackBar(String message, IconData icon) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(icon, color: Colors.white, size: 18),
            const SizedBox(width: 10),
            Text(message, style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500)),
          ],
        ),
        backgroundColor: AppColors.surfaceHighest,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // DÜZENLE — Edit Mode ile CreateWorkoutScreen'e git
  // ═══════════════════════════════════════════════════

  void _editWorkout(Map<String, dynamic> workout) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CreateWorkoutScreen(
          isEditMode: true,
          existingWorkout: workout,
        ),
      ),
    ).then((_) {
      if (mounted) setState(() {});
    });
  }

  // ═══════════════════════════════════════════════════
  // SİL — Onay Modalı
  // ═══════════════════════════════════════════════════

  Future<void> _confirmDelete(Map<String, dynamic> workout, String name) async {
    await showCustomConfirmDialog(
      context: context,
      title: 'Antrenmanı Sil',
      subtitle: '"$name" antrenmanını silmek\nistediğine emin misin?',
      primaryButtonText: 'SİL',
      onPrimaryPressed: () {
        setState(() {
          MockWorkoutData.myWorkouts.remove(workout);
        });
        _showFavSnackBar('$name silindi', Icons.delete_outline_rounded);
      },
    );
  }



  // ═══════════════════════════════════════════════════
  // PROGRAMLAR SEKMESİ — Placeholder
  // ═══════════════════════════════════════════════════

  Widget _buildProgramlarTab() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 80, height: 80,
            decoration: BoxDecoration(
              color: AppColors.surfaceHigh, borderRadius: BorderRadius.circular(20)),
            child: Icon(Icons.schedule_rounded, size: 40,
                color: AppColors.primary.withOpacity(0.3)),
          ),
          const SizedBox(height: 20),
          Text('Çok Yakında',
              style: GoogleFonts.outfit(fontSize: 22, fontWeight: FontWeight.w700, color: Colors.white)),
          const SizedBox(height: 8),
          Text('Programlar modülü üzerinde çalışıyoruz.\nKısa sürede burada olacak!',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(fontSize: 14,
                  color: AppColors.primary.withOpacity(0.4), height: 1.5)),
        ],
      ),
    );
  }
}
