// ─────────────────────────────────────────────────────
// Just One+ — Premium Member Home Screen
// Pure Black/White/Silver dashboard + BottomAppBar + RadialMenu.
// Streak takvimi + kompakt stat kartları.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/router.dart';
import '../../../workout/presentation/screens/workout_screen.dart';
import '../widgets/premium_radial_menu.dart';
import '../../../home/presentation/widgets/dashboard_stat_card.dart';
import '../../../profile/presentation/screens/profile_screen.dart';

/// Member Home — Premium dashboard ekranı.
class MemberHomeScreen extends ConsumerStatefulWidget {
  const MemberHomeScreen({super.key});

  @override
  ConsumerState<MemberHomeScreen> createState() => _MemberHomeScreenState();
}

class _MemberHomeScreenState extends ConsumerState<MemberHomeScreen> {
  int _currentNavIndex = 0;

  // ── Mock streak verisi — Hangi günler antrenman yapıldı ──
  // Pazartesi'den Pazar'a: true = yapıldı, false = yapılmadı
  final List<bool> _streakDays = const [true, true, false, true, true, false, false];
  final List<String> _dayLabels = const ['P', 'S', 'Ç', 'P', 'C', 'C', 'P'];

  // Bugün haftanın kaçıncı günü (0 = Pazartesi, mock: Çarşamba = 2 → yarın)
  int get _todayIndex => DateTime.now().weekday - 1; // 0-indexed

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      extendBody: true,

      // ── Radial Menu FAB (Center Docked) ──
      floatingActionButton: const PremiumRadialMenu(),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,

      // ── Premium Bottom Navigation ──
      bottomNavigationBar: _buildBottomBar(),

      // ── Dashboard Body ──
      body: _buildBody(),
    );
  }

  // ═══════════════════════════════════════════════════
  // BODY — IndexedStack ile kalıcı sekme durumu
  // ═══════════════════════════════════════════════════

  Widget _buildBody() {
    return IndexedStack(
      index: _currentNavIndex,
      children: [
        _buildHomeContent(),       // 0: Ana Sayfa
        const WorkoutScreen(),     // 1: Antrenman
        _buildCalendarPlaceholder(), // 2: Takvim (Placeholder)
        const ProfileScreen(),     // 3: Profil
      ],
    );
  }

  Widget _buildCalendarPlaceholder() {
    return const SafeArea(
      child: Center(
        child: Text(
          'Takvim — Yakında',
          style: TextStyle(color: Colors.white54, fontSize: 16),
        ),
      ),
    );
  }

  /// Ana Sayfa dashboard içeriği.
  Widget _buildHomeContent() {
    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            const SizedBox(height: 20),
            _buildStreakCalendar(),
            const SizedBox(height: 24),
            _buildStatCards(),
            const SizedBox(height: 28),
            _buildProgramSection(),
            const SizedBox(height: 28),
            _buildFeaturedSection(),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // HEADER — Merhaba + Bildirim
  // ═══════════════════════════════════════════════════

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // ── Sol: Selamlama (tek satır) ──
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: 'Merhaba ',
                style: GoogleFonts.inter(
                  fontSize: 22,
                  fontWeight: FontWeight.w400,
                  color: AppColors.primary,
                ),
              ),
              TextSpan(
                text: 'Serkan',
                style: GoogleFonts.outfit(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              // El sallama ikonu kaldırıldı — premium minimalizm
            ],
          ),
        ),

        // ── Sağ: Bildirim ikonu ──
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: AppColors.surface,
            shape: BoxShape.circle,
            border: Border.all(
              color: AppColors.primary.withOpacity(0.15),
              width: 1,
            ),
          ),
          child: IconButton(
            onPressed: () {},
            icon: const Icon(
              Icons.notifications_none_rounded,
              color: AppColors.primary,
              size: 22,
            ),
            padding: EdgeInsets.zero,
          ),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════
  // STREAK TAKVİMİ — 7 günlük devamlılık
  // ═══════════════════════════════════════════════════

  Widget _buildStreakCalendar() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.primary.withOpacity(0.06),
          width: 0.5,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: List.generate(7, (index) {
          final isCompleted = _streakDays[index];
          final isToday = index == _todayIndex;

          return _buildStreakDay(
            label: _dayLabels[index],
            isCompleted: isCompleted,
            isToday: isToday,
          );
        }),
      ),
    );
  }

  Widget _buildStreakDay({
    required String label,
    required bool isCompleted,
    required bool isToday,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // ── Gün harfi ──
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
            color: isToday ? Colors.white : AppColors.primary.withOpacity(0.5),
          ),
        ),
        const SizedBox(height: 8),

        // ── Streak dairesi ── (%15 küçültülmüş)
        Container(
          width: isToday ? 27 : 24,
          height: isToday ? 27 : 24,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isCompleted ? AppColors.primary : Colors.transparent,
            border: Border.all(
              color: isToday
                  ? Colors.white
                  : isCompleted
                      ? AppColors.primary
                      : AppColors.primary.withOpacity(0.25),
              width: isToday ? 2 : 1,
            ),
          ),
          child: isCompleted
              ? Icon(
                  Icons.check_rounded,
                  size: isToday ? 13 : 11,
                  color: Colors.black,
                  weight: 300,
                )
              : null,
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════
  // STAT KARTLARI — 3 kompakt yatay kart
  // ═══════════════════════════════════════════════════

  Widget _buildStatCards() {
    return Row(
      children: [
        Expanded(
          child: DashboardStatCard(
            icon: Icons.local_fire_department_outlined,
            value: '5',
            title: 'HAFTALIK SERİ',
            onTap: () => context.push(AppRoutes.streak),
            onInfoTap: () => showStatInfoModal(
              context,
              title: 'Haftalık Seri',
              icon: Icons.local_fire_department_outlined,
              description:
                  'Haftalık antrenman serini koru!\nHer hafta en az bir antrenman yaparak serini sürdür ve rekorunu kır.',
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: DashboardStatCard(
            icon: Icons.check_circle_outline_rounded,
            value: '3/7',
            title: 'GÖREVLER',
            onTap: () => context.push(AppRoutes.quests),
            onInfoTap: () => showStatInfoModal(
              context,
              title: 'Görevler',
              icon: Icons.check_circle_outline_rounded,
              description:
                  'Haftalık görevlerini tamamla, ödüller kazan!\n7 görevin 3\'ünü tamamladın, harika gidiyorsun!',
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: DashboardStatCard(
            icon: Icons.emoji_events_outlined,
            value: '#12',
            title: 'SIRALAMA',
            onTap: () => context.push(AppRoutes.ranking),
            onInfoTap: () => showStatInfoModal(
              context,
              title: 'Sıralama',
              icon: Icons.emoji_events_outlined,
              description:
                  'Topluluktaki sıralamana göz at!\nDaha çok antrenman yaparak zirveye tırman.',
            ),
          ),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════
  // PROGRAM BÖLÜMÜ — Büyük antrenman kartı
  // ═══════════════════════════════════════════════════

  Widget _buildProgramSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Başlık ──
        Text(
          'SENİN PROGRAMIN',
          style: GoogleFonts.outfit(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Colors.white,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 16),

        // ── Büyük antrenman kartı ──
        Container(
          width: double.infinity,
          height: 260,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            image: const DecorationImage(
              image: AssetImage('assets/images/bg1.jpg'),
              fit: BoxFit.cover,
            ),
          ),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              // Alt kısma doğru güçlü karartma gradienti — premium okunabilirlik
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  Colors.black.withOpacity(0.15),
                  Colors.black.withOpacity(0.55),
                  Colors.black.withOpacity(0.92),
                ],
                stops: const [0.15, 0.4, 0.65, 1.0],
              ),
            ),
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Kart başlığı ──
                Text(
                  'Günün Antrenmanı',
                  style: GoogleFonts.outfit(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Üst Vücut • 45 dk • Orta Seviye',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w400,
                    color: Colors.white.withOpacity(0.7),
                  ),
                ),
                const SizedBox(height: 16),

                // ── Başla butonu (premium outline) ──
                SizedBox(
                  width: double.infinity,
                  height: 42,
                  child: OutlinedButton(
                    onPressed: () {},
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(
                        color: Colors.white24,
                        width: 1,
                      ),
                      backgroundColor: Colors.white.withOpacity(0.08),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Text(
                      'Başla',
                      style: GoogleFonts.outfit(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════
  // ÖNE ÇIKANLAR — Yatay kaydırmalı içerik carousel
  // ═══════════════════════════════════════════════════

  /// Mock featured içerik verisi.
  static const List<Map<String, String>> _featuredItems = [
    {
      'title': 'Beslenmede Doğru Bilinen Yanlışlar',
      'subtitle': 'Makale • 5 dk okuma',
      'image': 'assets/images/bg1.jpg',
    },
    {
      'title': 'Esneklik İçin 10 Dakikalık Rutin',
      'subtitle': 'Video • 10 dk',
      'image': 'assets/images/bg2.jpg',
    },
    {
      'title': 'Uyku Kaliteni Artırmanın 7 Yolu',
      'subtitle': 'Makale • 4 dk okuma',
      'image': 'assets/images/bg3.jpg',
    },
  ];

  Widget _buildFeaturedSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Başlık ──
        Text(
          'JUST ONE\'DA ÖNE ÇIKANLAR',
          style: GoogleFonts.outfit(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Colors.white,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 16),

        // ── Yatay kaydırmalı kart listesi ──
        SizedBox(
          height: 240,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: _featuredItems.length,
            separatorBuilder: (_, __) => const SizedBox(width: 14),
            itemBuilder: (context, index) {
              final item = _featuredItems[index];
              return _buildFeaturedCard(
                title: item['title']!,
                subtitle: item['subtitle']!,
                imagePath: item['image']!,
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildFeaturedCard({
    required String title,
    required String subtitle,
    required String imagePath,
  }) {
    return Container(
      width: 260,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withOpacity(0.06),
          width: 0.5,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // ── Tam kaplama görsel ──
            Image.asset(
              imagePath,
              fit: BoxFit.cover,
            ),

            // ── Alt gradient overlay — metin okunabilirliği ──
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withOpacity(0.15),
                      Colors.black.withOpacity(0.75),
                      Colors.black.withOpacity(0.92),
                    ],
                    stops: const [0.2, 0.45, 0.7, 1.0],
                  ),
                ),
              ),
            ),

            // ── Alt: Başlık + alt açıklama (görsel üzerinde) ──
            Positioned(
              left: 16,
              right: 16,
              bottom: 16,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.outfit(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    subtitle,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      color: Colors.white.withOpacity(0.55),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // BOTTOM APP BAR — 4 ikon + ortada FAB çentiği
  // ═══════════════════════════════════════════════════

  Widget _buildBottomBar() {
    return BottomAppBar(
      color: AppColors.surface,
      shape: const CircularNotchedRectangle(),
      notchMargin: 8.0,
      elevation: 0,
      padding: EdgeInsets.zero,
      height: 64,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          // ── Sol 2 ikon ──
          _buildNavItem(Icons.home_rounded, 'Ana Sayfa', 0),
          _buildNavItem(Icons.fitness_center_rounded, 'Antrenman', 1),

          // ── Ortada FAB boşluğu ──
          const SizedBox(width: 48),

          // ── Sağ 2 ikon ──
          _buildNavItem(Icons.calendar_today_rounded, 'Takvim', 2),
          _buildNavItem(Icons.person_outline_rounded, 'Profil', 3),
        ],
      ),
    );
  }

  Widget _buildNavItem(IconData icon, String label, int index) {
    final isSelected = _currentNavIndex == index;

    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _currentNavIndex = index),
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: isSelected ? Colors.white : AppColors.primary.withOpacity(0.5),
              size: 24,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                color: isSelected ? Colors.white : AppColors.primary.withOpacity(0.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
