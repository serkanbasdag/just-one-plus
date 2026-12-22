// ─────────────────────────────────────────────────────
// Just One+ — Premium Liderlik Tablosu Ekranı
// Faz 9.25.2: Elite UI/UX — Monokrom, minimalist,
// tipografi-odaklı Claude Design prensibi.
// ─────────────────────────────────────────────────────

import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/theme/app_colors.dart';
import '../../data/ranking_service.dart';
import '../../../../shared/utils/mask_name.dart';
import '../../../../features/profile/data/profile_stats_repository.dart';
import '../../../../core/network/supabase_client_provider.dart';
import '../../../../features/league/presentation/screens/league_screen.dart';
import '../../../../features/league/data/repositories/league_repository.dart';

// ═══════════════════════════════════════════════════
// PERIOD ENUM
// ═══════════════════════════════════════════════════

enum LeaderboardPeriod { monthly, yearly, allTime }

extension LeaderboardPeriodX on LeaderboardPeriod {
  String get label {
    switch (this) {
      case LeaderboardPeriod.monthly:
        return 'Aylık';
      case LeaderboardPeriod.yearly:
        return 'Yıllık';
      case LeaderboardPeriod.allTime:
        return 'Tüm Zamanlar';
    }
  }

  String get apiKey {
    switch (this) {
      case LeaderboardPeriod.monthly:
        return 'monthly';
      case LeaderboardPeriod.yearly:
        return 'yearly';
      case LeaderboardPeriod.allTime:
        return 'allTime';
    }
  }
}

// ═══════════════════════════════════════════════════
// INITIALS HELPER
// ═══════════════════════════════════════════════════

String _getInitials(String fullName) {
  final parts = fullName.trim().split(RegExp(r'\s+'));
  if (parts.length >= 2) {
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }
  return parts[0].isNotEmpty ? parts[0][0].toUpperCase() : '?';
}

// ═══════════════════════════════════════════════════
// RANKING SCREEN
// ═══════════════════════════════════════════════════

class RankingScreen extends ConsumerStatefulWidget {
  const RankingScreen({super.key});

  @override
  ConsumerState<RankingScreen> createState() => _RankingScreenState();
}

class _RankingScreenState extends ConsumerState<RankingScreen>
    with SingleTickerProviderStateMixin {
  LeaderboardPeriod _selectedPeriod = LeaderboardPeriod.monthly;
  late DateTime _selectedDate;
  LeaderboardResult? _result;
  bool _isLoading = true;
  // Kullanıcının gerçek sıralaması (top 100 dışı için)
  UserRankResult? _userRank;

  static const _monthNames = [
    '', 'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran',
    'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık',
  ];

  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    final now = DateTime.now();
    _selectedDate = DateTime(now.year, now.month);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    final service = ref.read(rankingServiceProvider);
    final dateStr = _selectedPeriod == LeaderboardPeriod.monthly
        ? '${_selectedDate.year}-${_selectedDate.month.toString().padLeft(2, '0')}'
        : _selectedPeriod == LeaderboardPeriod.yearly
            ? '${_selectedDate.year}'
            : null;

    final client = ref.read(supabaseClientProvider);
    final userId = client.auth.currentUser?.id;

    // Her iki sorguyu paralel başlat
    final leaderboardFuture =
        service.getLeaderboard(_selectedPeriod.apiKey, dateStr);

    final rankFuture = userId != null
        ? client.rpc('get_user_rank', params: {
            'p_user_id': userId,
            'p_period': _selectedPeriod.apiKey,
            'p_date': dateStr,
          })
        : Future<dynamic>.value(null);

    // Paralel bekle
    final result = await leaderboardFuture;
    final rankResponse = await rankFuture;

    // Kullanıcı sıralamasını parse et
    UserRankResult? userRank;
    if (rankResponse is List && rankResponse.isNotEmpty) {
      final row = rankResponse.first as Map<String, dynamic>;
      userRank = UserRankResult(
        rank: (row['user_rank'] as num?)?.toInt() ?? 0,
        score: (row['user_score'] as num?)?.toInt() ?? 0,
        totalPlayers: (row['total_players'] as num?)?.toInt() ?? 0,
      );
    }

    if (mounted) {
      setState(() {
        _result = result;
        _userRank = userRank;
        _isLoading = false;
      });
    }
  }

  void _changePeriod(LeaderboardPeriod period) {
    setState(() => _selectedPeriod = period);
    _loadData();
  }

  void _navigateDate(int direction) {
    setState(() {
      if (_selectedPeriod == LeaderboardPeriod.monthly) {
        _selectedDate = DateTime(
          _selectedDate.year + (_selectedDate.month + direction > 12 ? 1 : (_selectedDate.month + direction < 1 ? -1 : 0)),
          (_selectedDate.month + direction - 1) % 12 + 1,
        );
      } else if (_selectedPeriod == LeaderboardPeriod.yearly) {
        _selectedDate = DateTime(_selectedDate.year + direction);
      }
    });
    _loadData();
  }

  String get _dateLabel {
    switch (_selectedPeriod) {
      case LeaderboardPeriod.monthly:
        return '${_monthNames[_selectedDate.month]} ${_selectedDate.year}';
      case LeaderboardPeriod.yearly:
        return '${_selectedDate.year}';
      case LeaderboardPeriod.allTime:
        return 'Tüm Zamanlar';
    }
  }

  void _showInfoSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _InfoBottomSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Pushed route mu yoksa tab mı olduğunu tespit et
    final isPushed = context.canPop();

    return PopScope(
      canPop: isPushed,
      child: Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        toolbarHeight: 0,
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: SafeArea(
        child: Column(
          children: [
            _buildAppBar(isPushed: isPushed),
            _buildTabBar(),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  const LeagueScreen(),
                  _buildGenelSiralamaTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
    );
  }

  Widget _buildTabBar() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceHighest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
      child: TabBar(
        controller: _tabController,
        dividerColor: Colors.transparent,
        indicator: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border, width: 0.5),
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        labelColor: Colors.white,
        unselectedLabelColor: AppColors.onBackgroundMuted,
        labelStyle: GoogleFonts.inter(
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelStyle: GoogleFonts.inter(
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        padding: const EdgeInsets.all(4),
        tabs: const [
          Tab(text: 'Lig'),
          Tab(text: 'Genel Sıralama'),
        ],
      ),
    );
  }

  Widget _buildGenelSiralamaTab() {
    return Stack(
      children: [
        Column(
          children: [
            const SizedBox(height: 16),
            _buildSegmentedControl(),
            const SizedBox(height: 12),
            if (_selectedPeriod != LeaderboardPeriod.allTime)
              _buildDateSelector(),
            const SizedBox(height: 4),
            Expanded(
              child: _isLoading
                  ? _buildLoadingState()
                  : _buildLeaderboardList(),
            ),
          ],
        ),
        if (_result != null && !_isLoading)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _buildStickyCard(),
          ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════
  // APP BAR
  // ═══════════════════════════════════════════════════

  Widget _buildAppBar({bool isPushed = false}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        children: [
          // ── Geri / Kapat Butonu ──
          // Push ile gelindiyse geri, deep-link ile gelindiyse ana sayfaya
          GestureDetector(
            onTap: () {
              if (isPushed) {
                context.pop();
              } else {
                context.go('/member-home');
              }
            },
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.surfaceHigh,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border, width: 0.5),
              ),
              child: Icon(
                isPushed ? Icons.arrow_back_ios_new_rounded : Icons.close,
                color: AppColors.onBackgroundSubtle,
                size: 16,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Liderlik Tablosu',
              style: GoogleFonts.outfit(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
          GestureDetector(
            onTap: _showInfoSheet,
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.surfaceHigh,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border, width: 0.5),
              ),
              child: const Icon(Icons.info_outline_rounded,
                  color: AppColors.onBackgroundSubtle, size: 18),
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // SEGMENTED CONTROL
  // ═══════════════════════════════════════════════════

  Widget _buildSegmentedControl() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        height: 44,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border, width: 0.6),
        ),
        child: Row(
          children: LeaderboardPeriod.values.map((period) {
            final isSelected = _selectedPeriod == period;
            return Expanded(
              child: GestureDetector(
                onTap: () => _changePeriod(period),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeInOut,
                  margin: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.surfaceHighest
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(11),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: const Color(0xFF00072D).withValues(alpha: 0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ]
                        : null,
                    border: isSelected
                        ? Border.all(
                            color:
                                AppColors.onBackgroundMuted.withValues(alpha: 0.15),
                            width: 0.5,
                          )
                        : null,
                  ),
                  child: Center(
                    child: Text(
                      period.label,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight:
                            isSelected ? FontWeight.w600 : FontWeight.w400,
                        color: isSelected
                            ? Colors.white
                            : AppColors.onBackgroundMuted,
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // DATE SELECTOR
  // ═══════════════════════════════════════════════════

  Widget _buildDateSelector() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _dateArrow(Icons.chevron_left_rounded, () => _navigateDate(-1)),
          const SizedBox(width: 16),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            transitionBuilder: (child, animation) =>
                FadeTransition(opacity: animation, child: child),
            child: Text(
              _dateLabel,
              key: ValueKey(_dateLabel),
              style: GoogleFonts.outfit(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.onBackgroundMedium,
                letterSpacing: 0.3,
              ),
            ),
          ),
          const SizedBox(width: 16),
          _dateArrow(Icons.chevron_right_rounded, () => _navigateDate(1)),
        ],
      ),
    );
  }

  Widget _dateArrow(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: AppColors.surfaceHigh,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border, width: 0.5),
        ),
        child: Icon(icon, color: AppColors.onBackgroundSubtle, size: 20),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // STICKY BOTTOM CARD — Minimalist Glassmorphism
  // ═══════════════════════════════════════════════════

  Widget _buildStickyCard() {
    // Profil bilgisi — currentProfileProvider'dan
    final profileAsync = ref.watch(currentProfileProvider);
    final profile = profileAsync.valueOrNull ?? UserProfile.placeholder;

    // Sıralama bilgisi — get_user_rank RPC'den (aktif tab'a göre)
    final rank = _userRank?.rank ?? 0;
    final score = _userRank?.score ?? 0;

    // Motivasyon: bir üst sıradaki puanı hesapla
    final user = _result?.currentUser;
    final pointsToNext = user?.pointsToNextRank ?? 0;

    // Avatar entry'si — profile-based
    final avatarEntry = LeaderboardEntry(
      userId: profile.id,
      fullName: profile.fullName,
      rank: rank,
      score: score,
      isMasked: profile.isPrivacyEnabled,
      trend: 'stable',
      trendValue: 0,
    );

    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          // Bottom padding 40 = 14 (normal) + 26 (JUST+ logo protrusion clearance)
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 40),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.03),
            border: const Border(
              top: BorderSide(
                color: Color(0xFF222222),
                width: 0.3,
              ),
            ),
          ),
          child: Row(
              children: [
                // Avatar
                _buildAvatar(avatarEntry, radius: 19),
                const SizedBox(width: 12),
                // İsim + Motivasyon
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Text(
                            rank > 0 ? '#$rank' : '—',
                            style: GoogleFonts.outfit(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Colors.grey[600],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              profile.fullName,
                              style: GoogleFonts.outfit(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      if (pointsToNext > 0) ...[
                        const SizedBox(height: 3),
                        Text(
                          'Bir üst sıraya çıkmak için $pointsToNext puan kaldı',
                          style: GoogleFonts.inter(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w400,
                            fontStyle: FontStyle.italic,
                            color: Colors.grey[600],
                            height: 1.3,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                // Puan
                Text(
                  '$score',
                  style: GoogleFonts.outfit(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ],
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // LEADERBOARD LIST
  // ═══════════════════════════════════════════════════

  Widget _buildLeaderboardList() {
    final entries = _result?.entries ?? [];
    if (entries.isEmpty) {
      return Center(
        child: Text(
          'Henüz veri yok',
          style: GoogleFonts.inter(
            fontSize: 14,
            color: AppColors.onBackgroundMuted,
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
      physics: const BouncingScrollPhysics(),
      itemCount: entries.length,
      itemBuilder: (context, index) {
        final entry = entries[index];
        return _LeaderboardTile(
          entry: entry,
          index: index,
          isLast: index == entries.length - 1,
        );
      },
    );
  }

  // ═══════════════════════════════════════════════════
  // LOADING STATE
  // ═══════════════════════════════════════════════════

  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 32,
            height: 32,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              valueColor: AlwaysStoppedAnimation(
                AppColors.onBackgroundMuted.withValues(alpha: 0.4),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Sıralama yükleniyor...',
            style: GoogleFonts.inter(
              fontSize: 13,
              color: AppColors.onBackgroundMuted,
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // AVATAR — Monokrom Baş Harf
  // ═══════════════════════════════════════════════════

  Widget _buildAvatar(LeaderboardEntry entry, {double radius = 20}) {
    if (!entry.isMasked && entry.avatarUrl != null) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: Colors.grey[900],
        backgroundImage: ResizeImage(
          NetworkImage(entry.avatarUrl!),
          width: (radius * 2 * 2).toInt(), // 2x retina
        ),
      );
    }

    final initials = entry.isMasked ? '?' : _getInitials(entry.fullName);

    return Container(
      width: radius * 2,
      height: radius * 2,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFF161616),
        border: Border.all(
          color: const Color(0xFF2A2A2A),
          width: 0.5,
        ),
      ),
      child: Center(
        child: Text(
          initials,
          style: GoogleFonts.outfit(
            fontSize: radius * 0.72,
            fontWeight: FontWeight.w500,
            color: Colors.white.withValues(alpha: 0.75),
            letterSpacing: 0.5,
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════
// LEADERBOARD TILE — Elite Minimalist
// ═══════════════════════════════════════════════════

class _LeaderboardTile extends StatelessWidget {
  final LeaderboardEntry entry;
  final int index;
  final bool isLast;

  const _LeaderboardTile({
    required this.entry,
    required this.index,
    required this.isLast,
  });

  @override
  Widget build(BuildContext context) {
    final displayName =
        entry.isMasked ? maskName(entry.fullName) : entry.fullName;
    final initials = entry.isMasked ? '?' : _getInitials(entry.fullName);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 11),
          child: Row(
            children: [
              // ── Sıra numarası (sadece tipografi) ──
              SizedBox(
                width: 30,
                child: Text(
                  (index + 1).toString().padLeft(2, '0'),
                  style: GoogleFonts.outfit(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: _rankTextColor(index),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // ── Monokrom Avatar ──
              _buildMonoAvatar(entry, initials),
              const SizedBox(width: 12),
              // ── İsim ──
              Expanded(
                child: Text(
                  displayName,
                  style: GoogleFonts.outfit(
                    fontSize: 14,
                    fontWeight: index < 3 ? FontWeight.w600 : FontWeight.w500,
                    color: entry.isMasked
                        ? Colors.grey[600]
                        : Colors.white.withValues(alpha: index < 3 ? 1.0 : 0.85),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              // ── Puan + Trend (sağ taraf) ──
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${entry.score}',
                    style: GoogleFonts.outfit(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Colors.white.withValues(alpha: 0.9),
                    ),
                  ),
                  const SizedBox(height: 2),
                  _buildTrend(entry.trend, entry.trendValue),
                ],
              ),
            ],
          ),
        ),
        if (!isLast)
          Divider(
            height: 1,
            thickness: 0.3,
            color: Colors.white.withValues(alpha: 0.04),
          ),
      ],
    );
  }

  /// Sıra numarası rengi — sadece top 3 için soluk metalik tonlar.
  Color _rankTextColor(int index) {
    switch (index) {
      case 0:
        return const Color(0xFFCDB46C); // Soluk altın
      case 1:
        return const Color(0xFF9A9A9A); // Soluk gümüş
      case 2:
        return const Color(0xFF9A7B56); // Soluk bronz
      default:
        return Colors.grey[700]!;
    }
  }

  /// Monokrom baş harf avatarı.
  Widget _buildMonoAvatar(LeaderboardEntry entry, String initials) {
    if (!entry.isMasked && entry.avatarUrl != null) {
      return CircleAvatar(
        radius: 18,
        backgroundColor: Colors.grey[900],
        backgroundImage: ResizeImage(
          NetworkImage(entry.avatarUrl!),
          width: 72, // 18 × 2 × 2x retina
        ),
      );
    }

    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFF161616),
        border: Border.all(
          color: const Color(0xFF2A2A2A),
          width: 0.5,
        ),
      ),
      child: Center(
        child: Text(
          initials,
          style: GoogleFonts.outfit(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: Colors.white.withValues(alpha: 0.75),
            letterSpacing: 0.5,
          ),
        ),
      ),
    );
  }

  /// Trend oku — arka plansız, sadece soluk renkli yazı.
  Widget _buildTrend(String trend, int trendValue) {
    if (trend == 'stable' || trendValue == 0) {
      return Text(
        '—',
        style: GoogleFonts.inter(
          fontSize: 10,
          color: Colors.grey[700],
        ),
      );
    }

    final isUp = trend == 'up';
    final color = isUp ? Colors.green[400]! : Colors.red[400]!;
    final arrow = isUp ? '↑' : '↓';

    return Text(
      '$arrow $trendValue',
      style: GoogleFonts.inter(
        fontSize: 10,
        fontWeight: FontWeight.w600,
        color: color,
        letterSpacing: 0.5,
      ),
    );
  }
}

// ═══════════════════════════════════════════════════
// INFO BOTTOM SHEET — Birleştirilmiş Rehber
// ═══════════════════════════════════════════════════

class _InfoBottomSheet extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statusAsync = ref.watch(leagueStatusProvider);
    final promoteTop = statusAsync.valueOrNull?.league?.promoteTop ?? 0;
    final relegateBottom = statusAsync.valueOrNull?.league?.relegateBottom ?? 0;

    // Terfi / düşme metnini dinamik oluştur
    final terfiParts = <String>[];
    if (promoteTop > 0) {
      terfiParts.add('Bulunduğun ligden her hafta en az 100 puan toplayarak ilk $promoteTop sıraya giren sporcular bir üst lige terfi eder.');
    } else {
      terfiParts.add('Bulunduğun lig en üst lig olduğu için terfi bulunmaz.');
    }
    if (relegateBottom > 0) {
      terfiParts.add('Son $relegateBottom kişi bir alt lige düşer.');
    } else {
      terfiParts.add('Bulunduğun lig en alt lig olduğu için düşme bulunmaz.');
    }
    terfiParts.add('Arada kalan kullanıcılar liglerinde kalır.');
    final terfiText = terfiParts.join(' ');

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surfaceHighest,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.onBackgroundMuted.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Rehber',
            style: GoogleFonts.outfit(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 24),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
              physics: const BouncingScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ────────────────────────────────────────
                  // BÖLÜM 1: Nasıl Puan Kazanılır?
                  // ────────────────────────────────────────
                  Text(
                    'Nasıl Puan Kazanılır?',
                    style: GoogleFonts.outfit(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildSection(
                    Icons.fitness_center_rounded,
                    'Antrenman & Sayaç',
                    'Antrenman veya sayaç oturumu tamamladığında süre, yoğunluk ve hacme göre puan kazanırsın. Minimum 10 dakika ve en az 1 egzersiz gerekir.',
                  ),
                  _buildSection(
                    Icons.water_drop_rounded,
                    'Su Takibi',
                    'Günlük su hedefine ulaştığında puan kazanırsın. Günde en fazla 1 su puanı alabilirsin.',
                  ),
                  _buildSection(
                    Icons.straighten_rounded,
                    'Vücut Ölçümleri',
                    'Vücut ölçümlerini kaydettiğinde puan kazanırsın. 7 günde en fazla 1 ölçüm puanı alabilirsin.',
                  ),
                  _buildSection(
                    Icons.local_fire_department_rounded,
                    'Aktif Seri (Streak)',
                    'Her gün antrenman yaparak seri bonusu toplarsın. Seri uzadıkça haftalık bonus artar.',
                  ),
                  const SizedBox(height: 8),
                  _buildSection(
                    Icons.workspace_premium_rounded,
                    'Rozetler',
                    'Çeşitli başarılar için rozetler kazanabilirsin. Her rozet ek puan sağlar. Profil → Rozetler sayfasından tüm rozetleri görüntüleyebilirsin.',
                  ),

                  // ────────────────────────────────────────
                  // AYIRICI
                  // ────────────────────────────────────────
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Divider(
                      color: AppColors.border,
                      thickness: 0.5,
                    ),
                  ),

                  // ────────────────────────────────────────
                  // BÖLÜM 2: Lig Sistemi ve Kurallar
                  // ────────────────────────────────────────
                  Text(
                    'Lig Sistemi ve Kurallar',
                    style: GoogleFonts.outfit(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildSection(
                    Icons.shield_outlined,
                    'Ligler',
                    'En alttan en üste doğru 4 lig bulunur: Momentum, Katalizör, Elit ve Zirve. Haftalık sıralaman bulunduğun lig içinde belirlenir.',
                  ),
                  _buildSection(
                    Icons.swap_vert_rounded,
                    'Terfi ve Düşme',
                    terfiText,
                  ),
                  _buildSection(
                    Icons.star_outline_rounded,
                    'Puanlama',
                    'Antrenman ve sayaç oturumları, günlük su hedefini tamamlama, vücut ölçümü girişi ve aktif antrenman serileri (streak) üzerinden puan kazanırsın. Süre, yoğunluk ve toplam hacim gibi faktörler puanını doğrudan etkiler.',
                  ),
                  _buildSection(
                    Icons.trending_down_rounded,
                    'Hareketsizlik Cezası',
                    '7 günden fazla puan kazanmadan beklersen, mevcut puanın üzerinden günlük %2 çürüme (decay) cezası uygulanır. Aktif kaldığın sürece bu ceza devreye girmez.',
                  ),
                  _buildSection(
                    Icons.calendar_today_outlined,
                    'Sezonlar',
                    'Her sezon 12 hafta sürer. Sezon sonunda Zirve ligini birinci bitiren kullanıcılar kalıcı "Sezon Şampiyonu" rozeti kazanır. Ardından puanlar sıfırlanır ve yeni sezona herkes yerleştirme aşamasından başlar.',
                  ),

                  const SizedBox(height: 8),

                  // ── Anti-Cheat Bilgilendirme ──
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border, width: 0.5),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.verified_user_outlined,
                            color: Color(0xFF00E5BF), size: 16),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Adil bir rekabet ortamı için, sadece 10 dakikadan '
                            'uzun süren ve en az bir egzersiz içeren '
                            'antrenmanlardan puan kazanabilirsin.',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              color: Colors.grey[500],
                              height: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),

                  // ── Gizlilik Bilgilendirme ──
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border, width: 0.5),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.shield_outlined,
                            color: Colors.grey[600], size: 16),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Gizlilik ayarlarından hesabını maskeleyebilirsin. '
                            'Maskelenmiş hesaplar listede anonim görünür.',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              color: Colors.grey[600],
                              height: 1.5,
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
        ],
      ),
    );
  }

  Widget _buildSection(IconData icon, String title, String description,
      {Color iconColor = const Color(0xFF00E5BF)}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.outfit(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    color: Colors.white.withValues(alpha: 0.7),
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
