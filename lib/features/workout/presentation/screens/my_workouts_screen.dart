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

class MyWorkoutsScreen extends StatefulWidget {
  const MyWorkoutsScreen({super.key});

  @override
  State<MyWorkoutsScreen> createState() => _MyWorkoutsScreenState();
}

class _MyWorkoutsScreenState extends State<MyWorkoutsScreen> {
  int _selectedTab = 0; // 0 = Antrenman, 1 = Programlar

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
            const SizedBox(height: 24),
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
          Text('Benim Oluşturduklarım',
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
        // Antrenman listesi
        Expanded(
          child: ListView.builder(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            itemCount: workouts.length,
            itemBuilder: (context, index) {
              // En son eklenen üstte
              final workout = workouts[workouts.length - 1 - index];
              return _buildWorkoutCard(workout);
            },
          ),
        ),
      ],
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
          Text('Oluşturduğun antrenman\nbulunmamaktadır.',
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
  // ANTRENMAN KARTI — Premium beyaz kart
  // ═══════════════════════════════════════════════════

  Widget _buildWorkoutCard(Map<String, dynamic> workout) {
    final name = workout['name'] as String? ?? 'İsimsiz Antrenman';
    final sure = workout['sure'] as int?;
    final seviye = workout['seviye'] as String?;
    final odakBolge = workout['odakBolge'] as List<dynamic>?;
    final kategori = workout['kategori'] as String?;
    final exercises = workout['exercises'] as List<dynamic>?;
    final exerciseCount = exercises?.where((e) => e['type'] == 'exercise').length ?? 0;

    // Etiket özet satırı
    final tags = <String>[];
    if (sure != null) tags.add('$sure dk');
    if (seviye != null) tags.add(seviye);
    if (odakBolge != null && odakBolge.isNotEmpty) tags.add(odakBolge.first as String);
    if (kategori != null) tags.add(kategori);
    final tagLine = tags.join(' • ');

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            // İkon
            Container(
              width: 48, height: 48,
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(12)),
              child: Icon(Icons.fitness_center_rounded,
                  color: Colors.grey.shade500, size: 22),
            ),
            const SizedBox(width: 14),
            // İsim + etiketler
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.black),
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 4),
                  Text(tagLine,
                      style: GoogleFonts.inter(fontSize: 12, color: Colors.grey.shade500),
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
            // Egzersiz sayısı badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8)),
              child: Text('$exerciseCount',
                  style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.black)),
            ),
          ],
        ),
      ),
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
