// ─────────────────────────────────────────────────────
// Just One+ — Premium Liderlik Tablosu Ekranı
// Faz 9.25: Dinamik filtreli, trend oklu, kişi bazlı
// maskeleme ve motivasyon destekli premium leaderboard.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/theme/app_colors.dart';
import '../../data/ranking_service.dart';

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
// RANKING SCREEN
// ═══════════════════════════════════════════════════

class RankingScreen extends ConsumerStatefulWidget {
  const RankingScreen({super.key});

  @override
  ConsumerState<RankingScreen> createState() => _RankingScreenState();
}

class _RankingScreenState extends ConsumerState<RankingScreen>
    with SingleTickerProviderStateMixin {
  // ── State ──
  LeaderboardPeriod _selectedPeriod = LeaderboardPeriod.monthly;
  DateTime _selectedDate = DateTime(2026, 4); // Nisan 2026
  LeaderboardResult? _result;
  bool _isLoading = true;

  // ── Ay isimleri ──
  static const _monthNames = [
    '', 'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran',
    'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık',
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    final service = ref.read(rankingServiceProvider);
    final dateStr = _selectedPeriod == LeaderboardPeriod.monthly
        ? '${_selectedDate.year}-${_selectedDate.month.toString().padLeft(2, '0')}'
        : _selectedPeriod == LeaderboardPeriod.yearly
            ? '${_selectedDate.year}'
            : null;
    final result =
        await service.getLeaderboard(_selectedPeriod.apiKey, dateStr);
    if (mounted) {
      setState(() {
        _result = result;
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

  // ── "Nasıl Puan Kazanılır?" bottom sheet ──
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
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // ── App Bar ──
            _buildAppBar(),

            // ── Segmented Control ──
            _buildSegmentedControl(),

            const SizedBox(height: 12),

            // ── Tarih Seçici ──
            if (_selectedPeriod != LeaderboardPeriod.allTime)
              _buildDateSelector(),

            const SizedBox(height: 8),

            // ── Sabit Kullanıcı Kartı ──
            if (_result != null && !_isLoading) _buildCurrentUserCard(),

            // ── Liderlik Listesi ──
            Expanded(
              child: _isLoading ? _buildLoadingState() : _buildLeaderboardList(),
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // APP BAR
  // ═══════════════════════════════════════════════════

  Widget _buildAppBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        children: [
          // Geri butonu
          GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.surfaceHigh,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.border,
                  width: 0.5,
                ),
              ),
              child: const Icon(
                Icons.arrow_back_ios_new_rounded,
                color: Colors.white,
                size: 16,
              ),
            ),
          ),
          const SizedBox(width: 14),
          // Başlık
          Expanded(
            child: Row(
              children: [
                const Icon(Icons.emoji_events_rounded,
                    color: Color(0xFFFFD700), size: 22),
                const SizedBox(width: 8),
                Text(
                  'Liderlik Tablosu',
                  style: GoogleFonts.outfit(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          // Bilgi butonu
          GestureDetector(
            onTap: _showInfoSheet,
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.surfaceHigh,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.border,
                  width: 0.5,
                ),
              ),
              child: const Icon(
                Icons.info_outline_rounded,
                color: AppColors.onBackgroundSubtle,
                size: 18,
              ),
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
                              color: const Color(0xFF00072D).withOpacity(0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ]
                        : null,
                    border: isSelected
                        ? Border.all(
                            color:
                                AppColors.onBackgroundMuted.withOpacity(0.15),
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
  // CURRENT USER STICKY CARD
  // ═══════════════════════════════════════════════════

  Widget _buildCurrentUserCard() {
    final user = _result!.currentUser;
    final entry = user.entry;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF0A1A4A),
            Color(0xFF050E2D),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFF1A2E6A).withOpacity(0.5),
          width: 0.8,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF00072D).withOpacity(0.5),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
          BoxShadow(
            color: const Color(0xFF1A3A8A).withOpacity(0.08),
            blurRadius: 40,
            spreadRadius: -4,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Sıra numarası
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                '#${entry.rank}',
                style: GoogleFonts.outfit(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          // Avatar
          _buildAvatar(entry, radius: 22),
          const SizedBox(width: 12),
          // İsim + Motivasyon
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.fullName,
                  style: GoogleFonts.outfit(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${entry.score} puan',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.onBackgroundSubtle,
                  ),
                ),
                if (user.pointsToNextRank > 0) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Bir üst sıraya çıkmak için ${user.pointsToNextRank} puan kaldı!',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w400,
                      fontStyle: FontStyle.italic,
                      color: const Color(0xFF5B8DEF).withOpacity(0.7),
                    ),
                  ),
                ],
              ],
            ),
          ),
          // Trend oku
          _buildTrendBadge(entry.trend, entry.trendValue, isLarge: true),
        ],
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
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      physics: const BouncingScrollPhysics(),
      itemCount: entries.length,
      itemBuilder: (context, index) {
        final entry = entries[index];
        return _LeaderboardTile(
          entry: entry,
          index: index,
          buildAvatar: _buildAvatar,
          buildTrendBadge: _buildTrendBadge,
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
                AppColors.onBackgroundMuted.withOpacity(0.4),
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
  // AVATAR BUILDER
  // ═══════════════════════════════════════════════════

  Widget _buildAvatar(LeaderboardEntry entry, {double radius = 20}) {
    // Masked → varsayılan silüet ikon
    if (entry.isMasked || entry.avatarUrl == null) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: AppColors.surfaceHigh,
        child: Icon(
          Icons.person_rounded,
          size: radius * 1.1,
          color: AppColors.onBackgroundMuted.withOpacity(0.4),
        ),
      );
    }

    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.surfaceHigh,
      backgroundImage: NetworkImage(entry.avatarUrl!),
    );
  }

  // ═══════════════════════════════════════════════════
  // TREND BADGE
  // ═══════════════════════════════════════════════════

  Widget _buildTrendBadge(String trend, int trendValue,
      {bool isLarge = false}) {
    if (trend == 'stable' || trendValue == 0) {
      return Container(
        padding: EdgeInsets.symmetric(
          horizontal: isLarge ? 8 : 6,
          vertical: isLarge ? 4 : 2,
        ),
        decoration: BoxDecoration(
          color: AppColors.onBackgroundMuted.withOpacity(0.08),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          Icons.remove_rounded,
          size: isLarge ? 16 : 12,
          color: AppColors.onBackgroundMuted.withOpacity(0.5),
        ),
      );
    }

    final isUp = trend == 'up';
    final color = isUp ? const Color(0xFF2DD4BF) : const Color(0xFFEF4444);
    final icon = isUp
        ? Icons.arrow_upward_rounded
        : Icons.arrow_downward_rounded;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isLarge ? 8 : 6,
        vertical: isLarge ? 4 : 3,
      ),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.15), width: 0.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: isLarge ? 14 : 11, color: color),
          const SizedBox(width: 2),
          Text(
            '$trendValue',
            style: GoogleFonts.inter(
              fontSize: isLarge ? 12 : 10,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════
// LEADERBOARD TILE (Extracted Widget)
// ═══════════════════════════════════════════════════

class _LeaderboardTile extends StatelessWidget {
  final LeaderboardEntry entry;
  final int index;
  final Widget Function(LeaderboardEntry, {double radius}) buildAvatar;
  final Widget Function(String, int, {bool isLarge}) buildTrendBadge;

  const _LeaderboardTile({
    required this.entry,
    required this.index,
    required this.buildAvatar,
    required this.buildTrendBadge,
  });

  @override
  Widget build(BuildContext context) {
    final isTopThree = index < 3;
    final displayName =
        entry.isMasked ? maskName(entry.fullName) : entry.fullName;

    return AnimatedContainer(
      duration: Duration(milliseconds: 300 + index * 20),
      curve: Curves.easeOut,
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isTopThree
            ? AppColors.surfaceHighest.withOpacity(0.7)
            : AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isTopThree
              ? _medalColor(index).withOpacity(0.15)
              : AppColors.border.withOpacity(0.4),
          width: 0.6,
        ),
      ),
      child: Row(
        children: [
          // ── Sıra numarası + Trend ──
          SizedBox(
            width: 36,
            child: Column(
              children: [
                _buildRankNumber(index),
                const SizedBox(height: 3),
                buildTrendBadge(entry.trend, entry.trendValue),
              ],
            ),
          ),
          const SizedBox(width: 12),
          // ── Avatar ──
          buildAvatar(entry, radius: 20),
          const SizedBox(width: 12),
          // ── İsim ──
          Expanded(
            child: Text(
              displayName,
              style: GoogleFonts.outfit(
                fontSize: 14,
                fontWeight: isTopThree ? FontWeight.w700 : FontWeight.w500,
                color: entry.isMasked
                    ? AppColors.onBackgroundMuted
                    : Colors.white,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          // ── Puan ──
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.04),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '${entry.score}',
              style: GoogleFonts.outfit(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: isTopThree
                    ? _medalColor(index)
                    : AppColors.onBackgroundSubtle,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRankNumber(int index) {
    if (index < 3) {
      // Altın / Gümüş / Bronz madalya
      return Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              _medalColor(index),
              _medalColor(index).withOpacity(0.6),
            ],
          ),
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: _medalColor(index).withOpacity(0.3),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Center(
          child: Text(
            '${index + 1}',
            style: GoogleFonts.outfit(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: Colors.black,
            ),
          ),
        ),
      );
    }

    return Text(
      '${entry.rank}',
      style: GoogleFonts.outfit(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: AppColors.onBackgroundMuted,
      ),
    );
  }

  Color _medalColor(int index) {
    switch (index) {
      case 0:
        return const Color(0xFFFFD700); // Altın
      case 1:
        return const Color(0xFFC0C0C0); // Gümüş
      case 2:
        return const Color(0xFFCD7F32); // Bronz
      default:
        return AppColors.onBackgroundMuted;
    }
  }
}

// ═══════════════════════════════════════════════════
// INFO BOTTOM SHEET
// ═══════════════════════════════════════════════════

class _InfoBottomSheet extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.65,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surfaceHighest,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.onBackgroundMuted.withOpacity(0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),

          // Başlık
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.emoji_events_rounded,
                  color: Color(0xFFFFD700), size: 22),
              const SizedBox(width: 8),
              Text(
                'Nasıl Puan Kazanılır?',
                style: GoogleFonts.outfit(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Puan listesi
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
              physics: const BouncingScrollPhysics(),
              child: Column(
                children: [
                  _infoRow(Icons.fitness_center_rounded,
                      'Antrenman Tamamla', '+50 puan',
                      color: const Color(0xFF2DD4BF)),
                  _infoRow(Icons.local_fire_department_rounded,
                      'Günlük Streak Koru', '+20 puan',
                      color: const Color(0xFFFF6B6B)),
                  _infoRow(Icons.water_drop_rounded,
                      'Su Hedefini Tamamla', '+10 puan',
                      color: const Color(0xFF60A5FA)),
                  _infoRow(Icons.straighten_rounded,
                      'Ölçüm Girişi Yap', '+15 puan',
                      color: const Color(0xFFA78BFA)),
                  _infoRow(Icons.task_alt_rounded,
                      'Görev Tamamla', '+25 puan',
                      color: const Color(0xFFFBBF24)),
                  _infoRow(Icons.calendar_month_rounded,
                      'Aylık Mücadele Kazan', '+100 puan',
                      color: const Color(0xFF34D399)),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.border,
                        width: 0.5,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.shield_rounded,
                            color: AppColors.onBackgroundMuted.withOpacity(0.5),
                            size: 18),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Gizlilik ayarlarından hesabını maskeleyebilirsin. '
                            'Maskelenmiş hesaplar listede anonim görünür.',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              color: AppColors.onBackgroundMuted,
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

  Widget _infoRow(IconData icon, String title, String points,
      {required Color color}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: color.withOpacity(0.1),
            width: 0.6,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppColors.onBackgroundMedium,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: color.withOpacity(0.08),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                points,
                style: GoogleFonts.outfit(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
