// ─────────────────────────────────────────────────────
// Just One+ — Premium Liderlik Tablosu Ekranı
// Faz 9.25.1: Glassmorphism, baş harf avatarlar,
// podyum stili ve premium dark mode cila.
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

/// Kullanıcının ad-soyadından baş harfleri üretir.
/// Örn: "Serkan Başdağ" → "SB", "Emre" → "E"
String _getInitials(String fullName) {
  final parts = fullName.trim().split(RegExp(r'\s+'));
  if (parts.length >= 2) {
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }
  return parts[0].isNotEmpty ? parts[0][0].toUpperCase() : '?';
}

/// Baş harfe göre tutarlı gradient rengi döner.
const _avatarGradients = [
  [Color(0xFF1A3A5C), Color(0xFF0D1F33)], // Koyu mavi
  [Color(0xFF2D1B4E), Color(0xFF1A0F2E)], // Koyu mor
  [Color(0xFF1B3A2F), Color(0xFF0F2A1E)], // Koyu yeşil
  [Color(0xFF3A1B2D), Color(0xFF2E0F1A)], // Koyu bordo
  [Color(0xFF2D3A1B), Color(0xFF1E2A0F)], // Koyu zeytin
  [Color(0xFF1B2D3A), Color(0xFF0F1E2E)], // Koyu çelik
];

List<Color> _avatarGradientFor(String name) {
  final index = name.hashCode.abs() % _avatarGradients.length;
  return _avatarGradients[index];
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
        child: Stack(
          children: [
            // ── Ana İçerik ──
            Column(
              children: [
                // ── App Bar ──
                _buildAppBar(),

                // ── Segmented Control ──
                _buildSegmentedControl(),

                const SizedBox(height: 12),

                // ── Tarih Seçici ──
                if (_selectedPeriod != LeaderboardPeriod.allTime)
                  _buildDateSelector(),

                const SizedBox(height: 4),

                // ── Liderlik Listesi ──
                Expanded(
                  child: _isLoading
                      ? _buildLoadingState()
                      : _buildLeaderboardList(),
                ),
              ],
            ),

            // ── Alt Sabit Glassmorphism Kullanıcı Kartı ──
            if (_result != null && !_isLoading)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: _buildGlassUserCard(),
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
  // GLASSMORPHISM BOTTOM STICKY USER CARD
  // ═══════════════════════════════════════════════════

  Widget _buildGlassUserCard() {
    final user = _result!.currentUser;
    final entry = user.entry;

    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.04),
            border: Border(
              top: BorderSide(
                color: const Color(0xFF2DD4BF).withOpacity(0.2),
                width: 0.5,
              ),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Row(
              children: [
                // Sıra numarası
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.06),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: const Color(0xFF2DD4BF).withOpacity(0.12),
                      width: 0.5,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      '#${entry.rank}',
                      style: GoogleFonts.outfit(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // Avatar
                _buildAvatar(entry, radius: 19),
                const SizedBox(width: 10),
                // İsim + Motivasyon
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        entry.fullName,
                        style: GoogleFonts.outfit(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      if (user.pointsToNextRank > 0) ...[
                        const SizedBox(height: 3),
                        Text(
                          'Bir üst sıraya çıkmak için ${user.pointsToNextRank} puan kaldı!',
                          style: GoogleFonts.inter(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w400,
                            fontStyle: FontStyle.italic,
                            color: Colors.white.withOpacity(0.3),
                            height: 1.3,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                // Puan + Trend
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${entry.score}',
                      style: GoogleFonts.outfit(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF2DD4BF),
                      ),
                    ),
                    const SizedBox(height: 2),
                    _buildTrendBadge(entry.trend, entry.trendValue),
                  ],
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
      // Alt sticky kart için boşluk bırak
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
      physics: const BouncingScrollPhysics(),
      itemCount: entries.length,
      itemBuilder: (context, index) {
        final entry = entries[index];
        return _LeaderboardTile(
          entry: entry,
          index: index,
          isLast: index == entries.length - 1,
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
  // AVATAR BUILDER — Baş Harf Avatarları
  // ═══════════════════════════════════════════════════

  Widget _buildAvatar(LeaderboardEntry entry, {double radius = 20}) {
    // Gerçek fotoğraf varsa ve maskelenmemişse göster
    if (!entry.isMasked && entry.avatarUrl != null) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: AppColors.surfaceHigh,
        backgroundImage: NetworkImage(entry.avatarUrl!),
      );
    }

    // Baş harf avatarı
    final displayName =
        entry.isMasked ? maskName(entry.fullName) : entry.fullName;
    final initials = entry.isMasked ? '?' : _getInitials(entry.fullName);
    final gradient = _avatarGradientFor(displayName);

    return Container(
      width: radius * 2,
      height: radius * 2,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradient,
        ),
        border: Border.all(
          color: Colors.white.withOpacity(0.06),
          width: 0.5,
        ),
      ),
      child: Center(
        child: Text(
          initials,
          style: GoogleFonts.outfit(
            fontSize: radius * 0.75,
            fontWeight: FontWeight.w700,
            color: Colors.white.withOpacity(0.7),
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // TREND BADGE — Kompakt
  // ═══════════════════════════════════════════════════

  Widget _buildTrendBadge(String trend, int trendValue,
      {bool isLarge = false}) {
    if (trend == 'stable' || trendValue == 0) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.horizontal_rule_rounded,
            size: 10,
            color: AppColors.onBackgroundMuted.withOpacity(0.35),
          ),
        ],
      );
    }

    final isUp = trend == 'up';
    final color = isUp ? const Color(0xFF2DD4BF) : const Color(0xFFEF4444);
    final icon = isUp
        ? Icons.arrow_upward_rounded
        : Icons.arrow_downward_rounded;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 11, color: color),
        const SizedBox(width: 1),
        Text(
          '$trendValue',
          style: GoogleFonts.inter(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════
// LEADERBOARD TILE — Temiz, divider-ayrımlı tasarım
// ═══════════════════════════════════════════════════

class _LeaderboardTile extends StatelessWidget {
  final LeaderboardEntry entry;
  final int index;
  final bool isLast;
  final Widget Function(LeaderboardEntry, {double radius}) buildAvatar;
  final Widget Function(String, int, {bool isLarge}) buildTrendBadge;

  const _LeaderboardTile({
    required this.entry,
    required this.index,
    required this.isLast,
    required this.buildAvatar,
    required this.buildTrendBadge,
  });

  @override
  Widget build(BuildContext context) {
    final isTopThree = index < 3;
    final displayName =
        entry.isMasked ? maskName(entry.fullName) : entry.fullName;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              // ── Sıra numarası ──
              SizedBox(
                width: 32,
                child: Center(child: _buildRankNumber(index)),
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
              const SizedBox(width: 8),
              // ── Puan + Trend (sağ tarafa taşındı) ──
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${entry.score}',
                    style: GoogleFonts.outfit(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: isTopThree
                          ? _medalColor(index)
                          : AppColors.onBackgroundMedium,
                    ),
                  ),
                  const SizedBox(height: 1),
                  buildTrendBadge(entry.trend, entry.trendValue),
                ],
              ),
            ],
          ),
        ),
        // ── İnce Divider ──
        if (!isLast)
          Divider(
            height: 1,
            thickness: 0.4,
            color: AppColors.onBackgroundMuted.withOpacity(0.08),
          ),
      ],
    );
  }

  Widget _buildRankNumber(int index) {
    if (index < 3) {
      // ── Premium Podyum Madalyaları ──
      final colors = _medalGradient(index);
      return Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: colors,
          ),
          shape: BoxShape.circle,
          boxShadow: [
            // Dış ışıma — madalyanın parlaması
            BoxShadow(
              color: colors[0].withOpacity(0.35),
              blurRadius: 10,
              spreadRadius: 1,
              offset: const Offset(0, 2),
            ),
            BoxShadow(
              color: colors[0].withOpacity(0.15),
              blurRadius: 20,
              spreadRadius: -2,
            ),
          ],
        ),
        child: Center(
          child: Text(
            '${index + 1}',
            style: GoogleFonts.outfit(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: index == 1 ? const Color(0xFF1A1A1A) : Colors.black,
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

  List<Color> _medalGradient(int index) {
    switch (index) {
      case 0: // Altın — parlak, sıcak
        return const [
          Color(0xFFFFE066),
          Color(0xFFFFD700),
          Color(0xFFDAA520),
        ];
      case 1: // Gümüş — soğuk parlaklık
        return const [
          Color(0xFFE8E8E8),
          Color(0xFFC0C0C0),
          Color(0xFF9A9A9A),
        ];
      case 2: // Bronz — zengin bakır
        return const [
          Color(0xFFE8A96C),
          Color(0xFFCD7F32),
          Color(0xFFA0622E),
        ];
      default:
        return [AppColors.onBackgroundMuted, AppColors.onBackgroundMuted];
    }
  }

  Color _medalColor(int index) {
    switch (index) {
      case 0:
        return const Color(0xFFFFD700);
      case 1:
        return const Color(0xFFC0C0C0);
      case 2:
        return const Color(0xFFCD7F32);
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
