// ─────────────────────────────────────────────────────
// Just One+ — Benim Oluşturduklarım (My Workouts)
// SegmentedControl ile Antrenman/Programlar sekmeleri.
// Empty State + In-memory antrenman listesi.
// Pure Black/White/Silver premium tasarım dili.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/router.dart';
import '../../data/mock_workout_data.dart';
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
                    return _buildWorkoutCard(filteredList[index], index);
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

  Widget _buildWorkoutCard(Map<String, dynamic> workout, int index) {
    final name = workout['name'] as String? ?? 'İsimsiz Antrenman';
    final sure = workout['sure'] as int?;
    final seviye = workout['seviye'] as String?;
    final workoutType = workout['workoutType'];
    final exercises = workout['exercises'] as List<dynamic>?;
    final exerciseCount = exercises?.where((e) => e['type'] == 'exercise').length ?? 0;

    // Arka plan görseli — kartlara sırayla bg1, bg2, bg3 atanır
    final bgImages = ['assets/images/bg1.jpg', 'assets/images/bg2.jpg', 'assets/images/bg3.jpg'];
    final bgImage = bgImages[index % bgImages.length];

    // Antrenman tipi ikonu ve metni (workoutType int: 0=Liste, 1=Sıralı)
    String typeLabel;
    IconData typeIcon;
    if (workoutType == 1 || workoutType == 'Sıralı (Klasik)') {
      typeLabel = 'SIRALI';
      typeIcon = Icons.format_list_numbered;
    } else {
      typeLabel = 'LİSTE';
      typeIcon = Icons.format_list_bulleted;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: GestureDetector(
        onTap: () {
          workout['coverImage'] = bgImage;
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => WorkoutDetailScreen(workout: workout),
            ),
          );
        },
        child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
          height: 200,
          width: double.infinity,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // ── 1. Katman: Arka Plan Görseli ──
              Image.asset(
                bgImage,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(
                  color: AppColors.surfaceHigh,
                  child: const Center(
                    child: Icon(Icons.fitness_center_rounded, color: Colors.white24, size: 48),
                  ),
                ),
              ),

              // ── 2. Katman: Gradient Karartma ──
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [
                      Colors.black.withOpacity(0.92),
                      Colors.black.withOpacity(0.4),
                      Colors.transparent,
                    ],
                    stops: const [0.0, 0.55, 1.0],
                  ),
                ),
              ),

              // ── 4. Katman: Favori Kalp İkonu ──
              Positioned(
                top: 8,
                right: 8,
                child: GestureDetector(
                  onTap: () => _toggleWorkoutFavorite(name),
                  child: Container(
                    width: 36, height: 36,
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.35),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 250),
                        transitionBuilder: (child, anim) =>
                            ScaleTransition(scale: anim, child: child),
                        child: Icon(
                          MockWorkoutData.favoriteWorkoutNames.contains(name)
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          key: ValueKey(MockWorkoutData.favoriteWorkoutNames.contains(name)),
                          color: MockWorkoutData.favoriteWorkoutNames.contains(name)
                              ? Colors.red
                              : Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // ── 3. Katman: Veri Yerleşimi ──
              Positioned(
                bottom: 16,
                left: 16,
                right: 16,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Başlık
                    Text(
                      name,
                      style: GoogleFonts.outfit(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        height: 1.2,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 10),
                    // Dinamik bilgi satırı
                    Wrap(
                      spacing: 16,
                      runSpacing: 6,
                      children: [
                        // Tip
                        _buildInfoChip(typeIcon, typeLabel),
                        // Süre
                        if (sure != null)
                          _buildInfoChip(Icons.access_time_rounded, '$sure Dakika'),
                        // Seviye
                        if (seviye != null)
                          _buildInfoChip(Icons.signal_cellular_alt_rounded, seviye),
                        // Egzersiz Sayısı
                        if (exerciseCount > 0)
                          _buildInfoChip(Icons.fitness_center_rounded, '$exerciseCount Egzersiz'),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // BİLGİ ÇİPİ — İkon + Metin (Kart alt satırı)
  // ═══════════════════════════════════════════════════

  Widget _buildInfoChip(IconData icon, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: Colors.white.withOpacity(0.7)),
        const SizedBox(width: 4),
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: Colors.white.withOpacity(0.75),
            letterSpacing: 0.3,
          ),
        ),
      ],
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
