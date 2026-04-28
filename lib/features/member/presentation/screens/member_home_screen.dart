// ─────────────────────────────────────────────────────
// Just One+ — Premium Member Home Screen
// Faz 9.30: Elite Dashboard + Mikro Cila
// Apple Fitness+ / Equinox tasarım dili.
// ─────────────────────────────────────────────────────

import 'dart:ui';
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
import '../../../home/presentation/screens/ranking_screen.dart';
import '../widgets/activity_rings_painter.dart';
import '../../../home/presentation/widgets/featured_carousel.dart';
import '../../../workout/presentation/widgets/top10_workout_carousel.dart';
import '../../../workout/data/repositories/workout_repository.dart';
import '../../../workout/data/models/workout_model.dart';
import 'package:cached_network_image/cached_network_image.dart';

/// Member Home — Elite Premium Dashboard.
class MemberHomeScreen extends ConsumerStatefulWidget {
  const MemberHomeScreen({super.key});

  @override
  ConsumerState<MemberHomeScreen> createState() => _MemberHomeScreenState();
}

class _MemberHomeScreenState extends ConsumerState<MemberHomeScreen> {
  int _currentNavIndex = 0;

  // ── Mock streak verisi ──
  final List<bool> _streakDays = const [true, true, false, true, true, false, false];

  int get _todayIndex => DateTime.now().weekday - 1;

  // ── Haftalık takvim verileri ──
  List<Map<String, dynamic>> get _weekDays {
    final now = DateTime.now();
    final monday = now.subtract(Duration(days: now.weekday - 1));
    const labels = ['P', 'S', 'Ç', 'P', 'C', 'C', 'P'];
    return List.generate(7, (i) {
      final day = monday.add(Duration(days: i));
      return {
        'label': labels[i],
        'date': day.day,
        'completed': _streakDays[i],
        'isToday': i == _todayIndex,
      };
    });
  }

  // ── Türkçe günün karşılama metni ──
  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Günaydın, Serkan.';
    if (hour < 18) return 'İyi Günler, Serkan.';
    return 'İyi Akşamlar, Serkan.';
  }

  // ── Türkçe tarih ──
  String get _formattedDate {
    final now = DateTime.now();
    const days = ['PAZARTESİ', 'SALI', 'ÇARŞAMBA', 'PERŞEMBE', 'CUMA', 'CUMARTESİ', 'PAZAR'];
    const months = [
      '', 'OCAK', 'ŞUBAT', 'MART', 'NİSAN', 'MAYIS', 'HAZİRAN',
      'TEMMUZ', 'AĞUSTOS', 'EYLÜL', 'EKİM', 'KASIM', 'ARALIK',
    ];
    return '${days[now.weekday - 1]}, ${now.day} ${months[now.month]}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      extendBody: true,
      floatingActionButton: const PremiumRadialMenu(),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: _buildBottomBar(),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    return IndexedStack(
      index: _currentNavIndex,
      children: [
        _buildHomeContent(),
        const WorkoutScreen(),
        const RankingScreen(),
        const ProfileScreen(),
      ],
    );
  }

  // ═══════════════════════════════════════════════════
  // HOME CONTENT
  // ═══════════════════════════════════════════════════

  /// Pull-to-refresh — tüm ana sayfa provider'larını sıfırlar.
  Future<void> _onRefresh() async {
    ref.invalidate(workoutOfTheDayProvider);
    ref.invalidate(top10WorkoutsProvider);
    // Provider'ların yeniden fetch etmesini bekle
    await Future.delayed(const Duration(milliseconds: 600));
  }

  Widget _buildHomeContent() {
    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: _onRefresh,
        color: const Color(0xFFB8FF6E),
        backgroundColor: const Color(0xFF1C1C1E),
        displacement: 40,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 24),
              _buildWeeklyCalendar(),
              const SizedBox(height: 24),
              _buildActivityPanel(),
              const SizedBox(height: 24),
              _buildStatCards(),
              const SizedBox(height: 28),
              _buildProgramSection(),
              const SizedBox(height: 28),
              const Top10WorkoutCarousel(),
              const SizedBox(height: 28),
              const FeaturedCarousel(),
            ],
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // HEADER — Tarih + Karşılama
  // ═══════════════════════════════════════════════════

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Sol: Tarih + Selamlama ──
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _formattedDate,
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[500],
                  letterSpacing: 2.5,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _greeting,
                style: GoogleFonts.outfit(
                  fontSize: 26,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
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
  // HAFTALIK TAKVİM — Lüks Pill/Sütun Yapısı
  // ═══════════════════════════════════════════════════

  Widget _buildWeeklyCalendar() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withOpacity(0.04),
          width: 0.5,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: _weekDays.map((day) {
          return _buildCalendarDay(
            label: day['label'] as String,
            date: day['date'] as int,
            isCompleted: day['completed'] as bool,
            isToday: day['isToday'] as bool,
          );
        }).toList(),
      ),
    );
  }

  Widget _buildCalendarDay({
    required String label,
    required int date,
    required bool isCompleted,
    required bool isToday,
  }) {
    return Container(
      width: 40,
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
      decoration: BoxDecoration(
        color: isToday ? Colors.white.withOpacity(0.08) : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Gün harfi ──
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: isToday ? Colors.white : Colors.white.withOpacity(0.35),
            ),
          ),
          const SizedBox(height: 8),
          // ── Gün rakamı ──
          Text(
            '$date',
            style: GoogleFonts.outfit(
              fontSize: 16,
              fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
              color: isToday ? Colors.white : Colors.white.withOpacity(0.6),
            ),
          ),
          const SizedBox(height: 8),
          // ── Tamamlanma noktaları ──
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildDot(isCompleted ? const Color(0xFFFF2D55) : Colors.white.withOpacity(0.1)),
              const SizedBox(width: 3),
              _buildDot(isCompleted ? const Color(0xFF00E5BF) : Colors.white.withOpacity(0.1)),
              const SizedBox(width: 3),
              _buildDot(isCompleted ? const Color(0xFF007AFF) : Colors.white.withOpacity(0.1)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDot(Color color) {
    return Container(
      width: 5,
      height: 5,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: [
          if (color.opacity > 0.5)
            BoxShadow(
              color: color.withOpacity(0.6),
              blurRadius: 4,
              spreadRadius: 1,
            ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // AKTİVİTE PANELİ — Halkalar + Sayısal Değerler
  // ═══════════════════════════════════════════════════

  Widget _buildActivityPanel() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withOpacity(0.04),
          width: 0.5,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF00E5BF).withOpacity(0.04),
            blurRadius: 32,
            spreadRadius: 0,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          // ── Sol: Aktivite Halkaları ──
          SizedBox(
            width: 130,
            height: 130,
            child: CustomPaint(
              painter: ActivityRingsPainter(
                workout: 0.75,
                calories: 0.70,
                water: 0.40,
              ),
            ),
          ),
          const SizedBox(width: 28),

          // ── Sağ: Sayısal Değerler ──
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildRingStat(
                  color: const Color(0xFFFF2D55),
                  label: 'Antrenman',
                  value: '45',
                  unit: '/ 60 dk',
                ),
                const SizedBox(height: 18),
                _buildRingStat(
                  color: const Color(0xFF00E5BF),
                  label: 'Kalori',
                  value: '350',
                  unit: '/ 500 kcal',
                ),
                const SizedBox(height: 18),
                _buildRingStat(
                  color: const Color(0xFF007AFF),
                  label: 'Su',
                  value: '1.2',
                  unit: '/ 3 L',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRingStat({
    required Color color,
    required String label,
    required String value,
    required String unit,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        // ── Renk noktası ──
        Container(
          width: 8,
          height: 8,
          margin: const EdgeInsets.only(bottom: 4, right: 10),
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.5),
                blurRadius: 6,
              ),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w400,
                color: Colors.white.withOpacity(0.45),
                letterSpacing: 0.3,
              ),
            ),
            const SizedBox(height: 2),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  value,
                  style: GoogleFonts.outfit(
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                    height: 1.0,
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  unit,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w300,
                    color: Colors.white.withOpacity(0.30),
                  ),
                ),
              ],
            ),
          ],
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
            value: '3 / 7',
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
            value: '12',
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
  // GÜNÜN ANTRENMANI — Öne Çıkanlar'ın hemen üstünde
  // ═══════════════════════════════════════════════════

  Widget _buildProgramSection() {
    final wotdAsync = ref.watch(workoutOfTheDayProvider);

    return wotdAsync.when(
      // ── Loading State — Shimmer Skeleton ──
      loading: () => Container(
        width: double.infinity,
        height: 240,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: Colors.white.withOpacity(0.04),
        ),
        child: Stack(
          children: [
            // Shimmer efekti
            Positioned.fill(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: _ShimmerEffect(),
              ),
            ),
            // Skeleton içerik
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 140,
                    height: 22,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.06),
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    width: 200,
                    height: 24,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: 130,
                    height: 16,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    height: 42,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.06),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),

      // ── Error State ──
      error: (error, stack) {
        // ignore: avoid_print
        print('[WotD] Provider error: $error');
        return _buildWotdEmptyState();
      },

      // ── Data State ──
      data: (workout) {
        if (workout == null) return _buildWotdEmptyState();
        return _buildWotdCard(workout);
      },
    );
  }



  // ═══════════════════════════════════════════════════
  // GÜNÜN ANTRENMANI — Dinamik Kart
  // ═══════════════════════════════════════════════════

  Widget _buildWotdCard(WorkoutModel workout) {
    return GestureDetector(
      onTap: () => context.push(
        AppRoutes.workoutDetail,
        extra: workout.toMap(),
      ),
      child: Container(
        width: double.infinity,
        height: 240,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: Colors.white.withOpacity(0.05),
          boxShadow: [
            BoxShadow(
              color: Colors.white.withOpacity(0.03),
              blurRadius: 24,
              spreadRadius: 0,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // ── Arka plan görseli ──
              if (workout.thumbnailUrl != null && workout.thumbnailUrl!.isNotEmpty)
                CachedNetworkImage(
                  imageUrl: workout.thumbnailUrl!,
                  fit: BoxFit.cover,
                  placeholder: (_, __) => Container(
                    color: Colors.white.withOpacity(0.04),
                  ),
                  errorWidget: (_, __, ___) => Container(
                    color: Colors.white.withOpacity(0.04),
                    child: const Icon(
                      Icons.fitness_center_rounded,
                      color: Colors.white24,
                      size: 48,
                    ),
                  ),
                )
              else
                const DecoratedBox(
                  decoration: BoxDecoration(
                    image: DecorationImage(
                      image: AssetImage('assets/images/bg1.jpg'),
                      fit: BoxFit.cover,
                    ),
                  ),
                ),

              // ── Gradient overlay ──
              Container(
                decoration: BoxDecoration(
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
              ),

              // ── İçerik ──
              Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Üst etiket — Buzlu cam pill ──
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.45),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.08),
                              width: 0.5,
                            ),
                          ),
                          child: Text(
                            'GÜNÜN ANTRENMANI',
                            style: GoogleFonts.inter(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF00E5BF),
                              letterSpacing: 2.0,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),

                    // ── Başlık ──
                    Text(
                      workout.title,
                      style: GoogleFonts.outfit(
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),

                    // ── Meta bilgiler: süre + seviye ──
                    Text(
                      '${workout.durationMinutes} dk  •  ${workout.level}',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                        color: Colors.white.withOpacity(0.6),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // ── Başla butonu ──
                    SizedBox(
                      width: double.infinity,
                      height: 42,
                      child: OutlinedButton(
                        onPressed: () => context.push(
                          AppRoutes.workoutDetail,
                          extra: workout.toMap(),
                        ),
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
            ],
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // GÜNÜN ANTRENMANI — Boş / Hata Durumu
  // ═══════════════════════════════════════════════════

  Widget _buildWotdEmptyState() {
    return Container(
      width: double.infinity,
      height: 240,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: Colors.white.withOpacity(0.04),
        border: Border.all(
          color: Colors.white.withOpacity(0.06),
          width: 0.5,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // ── Animasyonlu ikon ──
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF00E5BF).withOpacity(0.08),
              border: Border.all(
                color: const Color(0xFF00E5BF).withOpacity(0.15),
                width: 1,
              ),
            ),
            child: const Icon(
              Icons.fitness_center_rounded,
              color: Color(0xFF00E5BF),
              size: 26,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Bugün için antrenman hazırlanıyor...',
            style: GoogleFonts.outfit(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: Colors.white.withOpacity(0.5),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Eğitmenin yakında günün antrenmanını seçecek',
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w400,
              color: Colors.white.withOpacity(0.25),
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // BOTTOM APP BAR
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
          _buildNavItem(Icons.home_rounded, 'Ana Sayfa', 0),
          _buildNavItem(Icons.fitness_center_rounded, 'Antrenman', 1),
          const SizedBox(width: 48),
          _buildNavItem(Icons.leaderboard_outlined, 'Sıralama', 2),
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

// ═══════════════════════════════════════════════════
// SHIMMER EFEKTİ — Loading Skeleton
// ═══════════════════════════════════════════════════

class _ShimmerEffect extends StatefulWidget {
  @override
  State<_ShimmerEffect> createState() => _ShimmerEffectState();
}

class _ShimmerEffectState extends State<_ShimmerEffect>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (_, __) {
        return Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment(-1.0 + 2.0 * _controller.value, 0),
              end: Alignment(-0.5 + 2.0 * _controller.value, 0),
              colors: [
                Colors.white.withOpacity(0.0),
                Colors.white.withOpacity(0.04),
                Colors.white.withOpacity(0.0),
              ],
            ),
          ),
        );
      },
    );
  }
}
