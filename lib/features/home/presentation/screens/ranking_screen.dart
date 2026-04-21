// ─────────────────────────────────────────────────────
// Just One+ — Premium Liderlik Tablosu Ekranı
// Faz 9.25.2: Elite UI/UX — Monokrom, minimalist,
// tipografi-odaklı Claude Design prensibi.
// ─────────────────────────────────────────────────────

import 'dart:ui';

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
  DateTime _selectedDate = DateTime(2026, 4);
  LeaderboardResult? _result;
  bool _isLoading = true;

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
        child: Stack(
          children: [
            Column(
              children: [
                _buildAppBar(),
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
          GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.surfaceHigh,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border, width: 0.5),
              ),
              child: const Icon(Icons.arrow_back_ios_new_rounded,
                  color: Colors.white, size: 16),
            ),
          ),
          const SizedBox(width: 14),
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
  // STICKY BOTTOM CARD — Minimalist Glassmorphism
  // ═══════════════════════════════════════════════════

  Widget _buildStickyCard() {
    final user = _result!.currentUser;
    final entry = user.entry;

    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.03),
            border: const Border(
              top: BorderSide(
                color: Color(0xFF222222),
                width: 0.3,
              ),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Row(
              children: [
                // Avatar
                _buildAvatar(entry, radius: 19),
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
                            '#${entry.rank}',
                            style: GoogleFonts.outfit(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Colors.grey[600],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              entry.fullName,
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
                      if (user.pointsToNextRank > 0) ...[
                        const SizedBox(height: 3),
                        Text(
                          'Bir üst sıraya çıkmak için ${user.pointsToNextRank} puan kaldı',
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
                  '${entry.score}',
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
  // AVATAR — Monokrom Baş Harf
  // ═══════════════════════════════════════════════════

  Widget _buildAvatar(LeaderboardEntry entry, {double radius = 20}) {
    if (!entry.isMasked && entry.avatarUrl != null) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: Colors.grey[900],
        backgroundImage: NetworkImage(entry.avatarUrl!),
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
            color: Colors.white.withOpacity(0.75),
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
                        : Colors.white.withOpacity(index < 3 ? 1.0 : 0.85),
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
                      color: Colors.white.withOpacity(0.9),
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
            color: Colors.white.withOpacity(0.04),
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
        backgroundImage: NetworkImage(entry.avatarUrl!),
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
            color: Colors.white.withOpacity(0.75),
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
          Text(
            'Nasıl Puan Kazanılır?',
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
                children: [
                  _infoRow('Antrenman Tamamla', '+50'),
                  _infoRow('Günlük Streak Koru', '+20'),
                  _infoRow('Su Hedefini Tamamla', '+10'),
                  _infoRow('Ölçüm Girişi Yap', '+15'),
                  _infoRow('Görev Tamamla', '+25'),
                  _infoRow('Aylık Mücadele Kazan', '+100'),
                  const SizedBox(height: 16),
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

  Widget _infoRow(String title, String points) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                  color: Colors.white.withOpacity(0.7),
                ),
              ),
            ),
            Text(
              points,
              style: GoogleFonts.outfit(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: Colors.white.withOpacity(0.9),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
