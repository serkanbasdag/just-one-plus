// ─────────────────────────────────────────────────────
// Just One+ — Premium Member Home Screen
// Faz 9.30: Elite Dashboard + Mikro Cila
// Apple Fitness+ / Equinox tasarım dili.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/router.dart';
import '../../../workout/presentation/screens/workout_screen.dart';
import '../widgets/premium_quick_actions_fab.dart';
import '../../../home/presentation/widgets/dashboard_stat_card.dart';
import '../../../profile/presentation/screens/profile_screen.dart';
import '../../../home/presentation/screens/ranking_screen.dart';
import '../widgets/activity_rings_painter.dart';
import '../widgets/weekly_strip_card.dart';
import '../../../home/presentation/widgets/featured_carousel.dart';
import '../../../events/presentation/widgets/community_events_section.dart';
import '../../../workout/data/repositories/workout_repository.dart';
import '../../../events/presentation/providers/event_providers.dart';
import '../../../workout/data/models/workout_model.dart';
import '../../../home/presentation/providers/daily_metrics_provider.dart';
import '../../../profile/data/profile_stats_repository.dart';
import '../../../home/presentation/providers/streak_provider.dart';
import '../../../home/data/ranking_service.dart';
import '../../../league/data/repositories/league_repository.dart';
import '../../../league/presentation/providers/gamification_listener.dart';
import '../../../badges/data/repositories/badge_repository.dart';
import '../../../../core/network/supabase_client_provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../notifications/presentation/providers/notification_provider.dart';
import '../../../../core/services/workout_draft_service.dart';
import '../../../../shared/widgets/recovery_dialog.dart';
import '../../../timer/domain/models/timer_mode.dart';
import '../../../timer/domain/models/timer_config.dart';
import '../../../workout/domain/models/workout_session_model.dart';
import '../../../../core/utils/app_logger.dart';

/// Member Home — Elite Premium Dashboard.
class MemberHomeScreen extends ConsumerStatefulWidget {
  const MemberHomeScreen({super.key});

  @override
  ConsumerState<MemberHomeScreen> createState() => _MemberHomeScreenState();
}

class _MemberHomeScreenState extends ConsumerState<MemberHomeScreen> {
  int _currentNavIndex = 0;

  // ── Draft Recovery ──
  final _draftService = WorkoutDraftService();

  // ── Gamification Realtime Listener ──
  GamificationListenerService? _gamificationListener;

  @override
  void initState() {
    super.initState();
    // İlk frame sonrası başlat
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkForWorkoutDraft();
      _startGamificationListener();
    });
  }

  @override
  void dispose() {
    _gamificationListener?.dispose();
    super.dispose();
  }

  /// Gamification Realtime dinleyicisini başlatır.
  void _startGamificationListener() {
    final client = ref.read(supabaseClientProvider);
    _gamificationListener = GamificationListenerService(
      client,
      () => context,
      onBadgeEarned: () {
        // Yeni rozet kazanıldığında badge provider'larını invalidate et
        ref.invalidate(allBadgesProvider);
        ref.invalidate(userBadgesProvider);
      },
    );
    _gamificationListener!.start();
  }

  /// Yarım kalmış antrenman kontrolü.
  Future<void> _checkForWorkoutDraft() async {
    final draft = await _draftService.loadDraft();
    if (draft == null || !mounted) return;

    // 24 saat yaş limiti
    if (draft.isExpired) {
      await _draftService.clearDraft();
      return;
    }

    if (!mounted) return;
    RecoveryDialog.show(
      context,
      draft: draft,
      onResume: () => _resumeDraft(draft),
      onDiscard: () => _draftService.clearDraft(),
    );
  }

  /// Draft tipine göre ilgili ekrana yönlendir.
  void _resumeDraft(DraftData draft) {
    // NOT: Draft'ı burada temizleme — ekran açıldığında kendisi okuyup temizleyecek.

    switch (draft.type) {
      case DraftType.planned:
        // Planlı antrenman — draft'taki workout JSON'dan model oluştur
        final workoutJson = draft.data['workoutJson'] as Map<String, dynamic>?;
        if (workoutJson != null) {
          final workout = WorkoutSessionModel.fromJson(workoutJson);
          context.push(AppRoutes.workoutSession, extra: workout);
        } else {
          debugPrint('⚠️ [Recovery] Planned draft has no workoutJson, skipping.');
        }
        break;
      case DraftType.free:
        // Serbest antrenman — direkt aç
        context.push(AppRoutes.activeWorkout);
        break;
      case DraftType.timer:
        // Timer oturumu — config’den TimerConfig oluştur
        final configJson = draft.data['config'] as Map<String, dynamic>?;
        if (configJson != null) {
          final config = _timerConfigFromJson(configJson);
          context.push(AppRoutes.activeTimer, extra: config);
        }
        break;
    }
  }

  /// JSON’dan TimerConfig oluşturur (recovery için).
  TimerConfig _timerConfigFromJson(Map<String, dynamic> json) {
    final modeIndex = json['mode'] as int? ?? 0;
    final blocksJson = json['blocks'] as List<dynamic>? ?? [];
    final blocks = blocksJson.map((b) {
      final map = b as Map<String, dynamic>;
      return TimerBlock(
        workDuration: Duration(milliseconds: map['workDurationMs'] as int? ?? 0),
        restDuration: Duration(milliseconds: map['restDurationMs'] as int? ?? 0),
        rounds: map['rounds'] as int? ?? 1,
      );
    }).toList();

    return TimerConfig(
      mode: TimerMode.values[modeIndex],
      blocks: blocks,
      restBetweenBlocks: Duration(
        milliseconds: json['restBetweenBlocksMs'] as int? ?? 0,
      ),
      isDeathBy: json['isDeathBy'] as bool? ?? false,
      intervalSignal: json['intervalSignalMs'] != null
          ? Duration(milliseconds: json['intervalSignalMs'] as int)
          : null,
    );
  }

  // ── Türkçe günün karşılama metni ──
  String _greeting(String firstName) {
    final hour = DateTime.now().hour;
    final name = firstName.isNotEmpty ? firstName : 'Kullanıcı';
    if (hour < 12) return 'Günaydın, $name.';
    if (hour < 18) return 'İyi Günler, $name.';
    return 'İyi Akşamlar, $name.';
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
      floatingActionButton: const PremiumQuickActionsFab(),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: _buildBottomBar(),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    // OOM Fix v6: IndexedStack yerine lazy switch.
    // IndexedStack 4 tab'ı aynı anda build eder → 924MB spike.
    // Switch sadece aktif tab'ı build eder → ~300MB.
    switch (_currentNavIndex) {
      case 0:
        return _buildHomeContent();
      case 1:
        return const WorkoutScreen();
      case 2:
        return const RankingScreen();
      case 3:
        return const ProfileScreen();
      default:
        return _buildHomeContent();
    }
  }

  // ═══════════════════════════════════════════════════
  // HOME CONTENT
  // ═══════════════════════════════════════════════════

  /// Pull-to-refresh — tüm ana sayfa provider'larını sıfırlar.
  Future<void> _onRefresh() async {
    ref.invalidate(workoutOfTheDayProvider);
    ref.invalidate(upcomingEventsProvider);
    ref.invalidate(weeklyMetricsProvider);
    ref.invalidate(streakProvider);
    ref.invalidate(homeMonthlyRankProvider);
    ref.invalidate(leagueStatusProvider);
    // Bildirim sayısını da yenile
    ref.read(notificationsProvider.notifier).fetchAll();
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
              const WeeklyStripCard(),
              const SizedBox(height: 24),
              _buildActivityPanel(),
              const SizedBox(height: 24),
              _buildStatCards(),
              const SizedBox(height: 28),
              _buildProgramSection(),
              const SizedBox(height: 28),
              const CommunityEventsSection(),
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
    final profileAsync = ref.watch(currentProfileProvider);
    final profile = profileAsync.valueOrNull ?? UserProfile.placeholder;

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
                style: AppTextStyles.inter11w600.copyWith(
                  color: Colors.grey[500],
                  letterSpacing: 2.5,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _greeting(profile.firstName),
                style: AppTextStyles.outfit26w800.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),

        // ── Sağ: Bildirim ikonu + Badge ──
        _buildNotificationBell(),
      ],
    );
  }

  /// Bildirim zil ikonu — okunmamış sayısıyla badge gösterir.
  Widget _buildNotificationBell() {
    final unreadCount = ref.watch(unreadNotificationCountProvider);

    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: AppColors.surface,
        shape: BoxShape.circle,
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.15),
          width: 1,
        ),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          IconButton(
            onPressed: () => context.push(AppRoutes.notifications),
            icon: const Icon(
              Icons.notifications_none_rounded,
              color: AppColors.primary,
              size: 22,
            ),
            padding: EdgeInsets.zero,
          ),

          // ── Okunmamış badge ──
          if (unreadCount > 0)
            Positioned(
              right: 2,
              top: 2,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 5,
                  vertical: 1,
                ),
                decoration: BoxDecoration(
                  color: AppColors.error,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.error.withValues(alpha: 0.4),
                      blurRadius: 6,
                      spreadRadius: 0,
                    ),
                  ],
                ),
                constraints: const BoxConstraints(
                  minWidth: 16,
                  minHeight: 16,
                ),
                child: Text(
                  unreadCount > 99 ? '99+' : '$unreadCount',
                  style: AppTextStyles.inter9w600.copyWith(
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // HAFTALIK TAKVİM — WeeklyStripCard widget'ına taşındı
  // ═══════════════════════════════════════════════════

  // ═══════════════════════════════════════════════════
  // AKTİVİTE PANELİ — Halkalar + Sayısal Değerler
  // ═══════════════════════════════════════════════════

  Widget _buildActivityPanel() {
    final metrics = ref.watch(selectedDayMetricsProvider);
    final selectedDate = ref.watch(selectedDateProvider);

    // Animasyonları gün değiştiğinde yeniden tetiklemek için
    // benzersiz key kullanıyoruz.
    final animKey = ValueKey(
      '${selectedDate.year}-${selectedDate.month}-${selectedDate.day}',
    );

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.04),
          width: 0.5,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF00E5BF).withValues(alpha: 0.04),
            blurRadius: 32,
            spreadRadius: 0,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: TweenAnimationBuilder<double>(
        key: animKey,
        tween: Tween(begin: 0.0, end: 1.0),
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeOut,
        builder: (context, animValue, _) {
          final workoutProg = metrics.workoutProgress * animValue;
          final calProg = metrics.caloriesProgress * animValue;
          final waterProg = metrics.waterProgress * animValue;

          final workoutVal = (metrics.workoutMinutes * animValue).toInt();
          final calVal = (metrics.caloriesBurned * animValue).toInt();
          final waterVal = (metrics.waterLiters * 1000 * animValue).toInt();

          return Row(
            children: [
              // ── Sol: Aktivite Halkaları ──
              SizedBox(
                width: 130,
                height: 130,
                child: CustomPaint(
                  painter: ActivityRingsPainter(
                    workout: workoutProg,
                    calories: calProg,
                    water: waterProg,
                  ),
                ),
              ),
              const SizedBox(width: 28),

              // ── Sağ: Sayısal Değerler (sayaç efektiyle) ──
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildRingStat(
                      color: const Color(0xFFFF2D55),
                      label: 'Antrenman',
                      value: '$workoutVal',
                      unit: '/ ${metrics.workoutGoal} dk',
                    ),
                    const SizedBox(height: 18),
                    _buildRingStat(
                      color: const Color(0xFF00E5BF),
                      label: 'Kalori',
                      value: '$calVal',
                      unit: '/ ${metrics.caloriesGoal} kcal',
                    ),
                    const SizedBox(height: 18),
                    _buildRingStat(
                      color: const Color(0xFF007AFF),
                      label: 'Su',
                      value: '$waterVal',
                      unit: '/ ${(metrics.waterGoal * 1000).toInt()} ml',
                    ),
                  ],
                ),
              ),
            ],
          );
        },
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
                color: color.withValues(alpha: 0.5),
                blurRadius: 6,
              ),
            ],
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: AppTextStyles.inter11w400.copyWith(
                  color: Colors.white.withValues(alpha: 0.45),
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
                    style: AppTextStyles.outfit22w700.copyWith(
                      fontWeight: FontWeight.w600,
                      height: 1.0,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      unit,
                      style: AppTextStyles.inter12w400.copyWith(
                        fontWeight: FontWeight.w300,
                        color: Colors.white.withValues(alpha: 0.30),
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════
  // STAT KARTLARI — 3 kompakt yatay kart
  // ═══════════════════════════════════════════════════

  Widget _buildStatCards() {
    // ── Streak (Seri) verisi ──
    final streakAsync = ref.watch(streakProvider);
    final streak = streakAsync.valueOrNull ?? StreakResult.empty;

    // ── Aylık sıralama verisi ──
    final rankAsync = ref.watch(homeMonthlyRankProvider);
    final rank = rankAsync.valueOrNull ?? UserRankResult.empty;

    return Row(
      children: [
        // ── Haftalık Seri — Canlı Veri ──
        Expanded(
          child: DashboardStatCard(
            icon: Icons.local_fire_department_outlined,
            value: '${streak.currentStreak}',
            title: 'HAFTALIK SERİ',
            onTap: () {
              ScaffoldMessenger.of(context).clearSnackBars();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Seri için min. 10 dk antrenman yapmalısın 🔥',
                    style: AppTextStyles.inter13w600,
                  ),
                  backgroundColor: Colors.grey[850],
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  duration: const Duration(seconds: 3),
                  elevation: 0,
                ),
              );
            },
            onInfoTap: () => showStatInfoModal(
              context,
              title: 'Haftalık Seri',
              icon: Icons.local_fire_department_outlined,
              description:
                  'Haftalık antrenman serini koru!\nHer gün en az bir antrenman yaparak serini sürdür ve rekorunu kır.',
            ),
          ),
        ),

        // ─────────────────────────────────────────────
        // GÖREVLER KARTI — İleri faza ertelendi.
        // Kart UI'ı korunuyor, sadece render edilmiyor.
        // ─────────────────────────────────────────────
        // const SizedBox(width: 10),
        // Expanded(
        //   child: DashboardStatCard(
        //     icon: Icons.check_circle_outline_rounded,
        //     value: '3 / 7',
        //     title: 'GÖREVLER',
        //     onTap: () => context.push(AppRoutes.quests),
        //     onInfoTap: () => showStatInfoModal(
        //       context,
        //       title: 'Görevler',
        //       icon: Icons.check_circle_outline_rounded,
        //       description:
        //           'Haftalık görevlerini tamamla, ödüller kazan!\n7 görevin 3\'ünü tamamladın, harika gidiyorsun!',
        //     ),
        //   ),
        // ),

        const SizedBox(width: 10),

        // ── Lig Durumu — Haftalık Canlı Veri ──
        Expanded(
          child: _buildLeagueCard(rank),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════
  // LIG DURUM KARTI — Home Dashboard
  // ═══════════════════════════════════════════════════

  Widget _buildLeagueCard(UserRankResult rank) {
    final leagueAsync = ref.watch(leagueStatusProvider);

    return leagueAsync.when(
      data: (status) {
        String value;
        String title;
        IconData icon;

        if (status.status == 'placement') {
          value = '${status.daysRemaining ?? 7}g';
          title = 'GÖZLEM';
          icon = Icons.hourglass_top_rounded;
        } else if (status.status == 'active' && status.league != null) {
          value = status.rank != null ? '#${status.rank}' : '—';
          title = status.league!.displayName.toUpperCase();
          icon = Icons.emoji_events_outlined;
        } else {
          // Fallback to classic rank
          value = rank.rank > 0 ? '${rank.rank}' : '—';
          title = 'SIRALAMA';
          icon = Icons.emoji_events_outlined;
        }

        return DashboardStatCard(
          icon: icon,
          value: value,
          title: title,
          onTap: () => context.push(AppRoutes.ranking),
          onInfoTap: () => showStatInfoModal(
            context,
            title: 'Lig Sistemi',
            icon: Icons.emoji_events_outlined,
            description:
                'Haftalık lig sisteminde yarış!\n100 kişilik odanda ilk 10\'a girersen bir üst lige terfi edersin.',
          ),
        );
      },
      loading: () => DashboardStatCard(
        icon: Icons.emoji_events_outlined,
        value: rank.rank > 0 ? '${rank.rank}' : '—',
        title: 'SIRALAMA',
        onTap: () => context.push(AppRoutes.ranking),
        onInfoTap: null,
      ),
      error: (_, __) => DashboardStatCard(
        icon: Icons.emoji_events_outlined,
        value: rank.rank > 0 ? '${rank.rank}' : '—',
        title: 'SIRALAMA',
        onTap: () => context.push(AppRoutes.ranking),
        onInfoTap: null,
      ),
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
          color: Colors.white.withValues(alpha: 0.04),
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
                      color: Colors.white.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    width: 200,
                    height: 24,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: 130,
                    height: 16,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    height: 42,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.06),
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
        AppLogger.warn(() => '[WotD] Provider error: $error');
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
        height: 320,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: Colors.white.withValues(alpha: 0.05),
          boxShadow: [
            BoxShadow(
              color: Colors.white.withValues(alpha: 0.03),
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
                  memCacheWidth: 600, fadeInDuration: Duration.zero, fadeOutDuration: Duration.zero, placeholderFadeInDuration: Duration.zero,
                  imageUrl: workout.thumbnailUrl!,
                  fit: BoxFit.cover,
                  placeholder: (_, __) => Container(
                    color: Colors.white.withValues(alpha: 0.04),
                  ),
                  errorWidget: (_, __, ___) => Container(
                    color: Colors.white.withValues(alpha: 0.04),
                    child: const Icon(
                      Icons.fitness_center_rounded,
                      color: Colors.white24,
                      size: 48,
                    ),
                  ),
                )
              else
                Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFF1A1A2E),
                        Color(0xFF16213E),
                        Color(0xFF0F3460),
                      ],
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
                      Colors.black.withValues(alpha: 0.15),
                      Colors.black.withValues(alpha: 0.55),
                      Colors.black.withValues(alpha: 0.92),
                    ],
                    stops: const [0.15, 0.4, 0.65, 1.0],
                  ),
                ),
              ),

              // ── Üst etiket — Sol üst köşe (Positioned) ──
              Positioned(
                top: 16,
                left: 16,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.08),
                      width: 0.5,
                    ),
                  ),
                  child: Text(
                    'GÜNÜN ANTRENMANI',
                    style: AppTextStyles.inter10w600.copyWith(
                      color: const Color(0xFF00E5BF),
                      letterSpacing: 2.0,
                    ),
                  ),
                ),
              ),

              // ── Alt içerik ──
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Başlık ──
                    Text(
                      workout.title,
                      style: AppTextStyles.outfit22w700.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),

                    // ── Meta bilgiler: süre + seviye ──
                    Text(
                      '${workout.durationMinutes} dk  •  ${workout.level}',
                      style: AppTextStyles.inter13w400.copyWith(
                        color: Colors.white.withValues(alpha: 0.6),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // ── Başla butonu ──
                    SizedBox(
                      width: double.infinity,
                      height: 46,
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
                          backgroundColor: Colors.white.withValues(alpha: 0.08),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: Text(
                          'Başla',
                          style: AppTextStyles.outfit15w600,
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
        color: Colors.white.withValues(alpha: 0.04),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.06),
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
              color: const Color(0xFF00E5BF).withValues(alpha: 0.08),
              border: Border.all(
                color: const Color(0xFF00E5BF).withValues(alpha: 0.15),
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
            style: AppTextStyles.outfit16w600.copyWith(
              fontWeight: FontWeight.w500,
              color: Colors.white.withValues(alpha: 0.5),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Eğitmenin yakında günün antrenmanını seçecek',
            style: AppTextStyles.inter12w400.copyWith(
              color: Colors.white.withValues(alpha: 0.25),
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
      notchMargin: 6.0,
      elevation: 0,
      padding: EdgeInsets.zero,
      height: 64,
      clipBehavior: Clip.antiAlias,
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
        onTap: () {
          // Sıralama sekmesine geçişte lig verilerini yenile
          if (index == 2 && _currentNavIndex != 2) {
            ref.invalidate(leagueStatusProvider);
            ref.invalidate(leagueLeaderboardProvider);
          }
          setState(() => _currentNavIndex = index);
        },
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: isSelected ? Colors.white : AppColors.primary.withValues(alpha: 0.5),
              size: 24,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: (isSelected ? AppTextStyles.inter10w600 : AppTextStyles.inter10w500).copyWith(
                color: isSelected ? Colors.white : AppColors.primary.withValues(alpha: 0.5),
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
                Colors.white.withValues(alpha: 0.0),
                Colors.white.withValues(alpha: 0.04),
                Colors.white.withValues(alpha: 0.0),
              ],
            ),
          ),
        );
      },
    );
  }
}
