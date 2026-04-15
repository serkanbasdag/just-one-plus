// ─────────────────────────────────────────────────────
// Just One+ — Favorilerim Ekranı
// 3'lü SegmentedControl: Antrenman / Programlar / Egzersizler.
// Empty State + İleride dinamik favori listesi.
// Pure Black/White/Silver premium tasarım dili.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/router.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  int _selectedTab = 0; // 0 = Antrenman, 1 = Programlar, 2 = Egzersizler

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
            Expanded(child: _buildTabContent()),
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
          Text('Favorilerim',
              style: GoogleFonts.outfit(fontSize: 22, fontWeight: FontWeight.w700, color: Colors.white)),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // SEGMENTED CONTROL — Antrenman / Programlar / Egzersizler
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
                    color: isSelected ? Colors.black : AppColors.primary.withOpacity(0.5))),
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // SEKME İÇERİĞİ
  // ═══════════════════════════════════════════════════

  Widget _buildTabContent() {
    switch (_selectedTab) {
      case 0:
        return _buildAntrenmanEmpty();
      case 1:
        return _buildProgramlarEmpty();
      case 2:
        return _buildEgzersizlerEmpty();
      default:
        return const SizedBox.shrink();
    }
  }

  // ═══════════════════════════════════════════════════
  // ANTRENMAN — Empty State
  // ═══════════════════════════════════════════════════

  Widget _buildAntrenmanEmpty() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          const Spacer(),
          Icon(Icons.search_rounded, size: 60,
              color: AppColors.primary.withOpacity(0.12)),
          const SizedBox(height: 20),
          Text('Favori antrenman\nbulunmamaktadır.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(fontSize: 15,
                  color: AppColors.primary.withOpacity(0.4),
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

  // ═══════════════════════════════════════════════════
  // PROGRAMLAR — Empty State (Çok Yakında)
  // ═══════════════════════════════════════════════════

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

  // ═══════════════════════════════════════════════════
  // EGZERSİZLER — Empty State
  // ═══════════════════════════════════════════════════

  Widget _buildEgzersizlerEmpty() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          const Spacer(),
          Icon(Icons.search_rounded, size: 60,
              color: AppColors.primary.withOpacity(0.12)),
          const SizedBox(height: 20),
          Text('Favori egzersiz\nbulunmamaktadır.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(fontSize: 15,
                  color: AppColors.primary.withOpacity(0.4),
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
