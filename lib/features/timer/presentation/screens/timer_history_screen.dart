// ─────────────────────────────────────────────────────
// Just One+ — Timer History Screen
// SaaS-style analytics dashboard.
// At-a-glance stats, filter chips, expandable tree cards.
// ─────────────────────────────────────────────────────

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/router.dart';
import '../../domain/models/timer_mode.dart';
import '../../domain/models/timer_summary_data.dart';
import '../../data/models/timer_session_model.dart';
import '../../data/repositories/timer_history_repository.dart';

class TimerHistoryScreen extends ConsumerStatefulWidget {
  final String? initialMode;
  const TimerHistoryScreen({super.key, this.initialMode});

  @override
  ConsumerState<TimerHistoryScreen> createState() => _TimerHistoryScreenState();
}

class _TimerHistoryScreenState extends ConsumerState<TimerHistoryScreen> {
  TimerMode? _selectedMode;

  @override
  void initState() {
    super.initState();
    if (widget.initialMode != null) {
      _selectedMode = TimerMode.values.cast<TimerMode?>().firstWhere(
        (m) => m?.name == widget.initialMode,
        orElse: () => null,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final sessionsAsync = ref.watch(timerSessionsProvider(_selectedMode));
    final statsAsync = ref.watch(timerOverallStatsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: Text('Antrenman Geçmişi', style: GoogleFonts.outfit(
          fontSize: 18, fontWeight: FontWeight.w700,
          color: Colors.white, letterSpacing: 1.0,
        )),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: Colors.white, size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Column(children: [
        // At-a-glance stats
        statsAsync.when(
          data: (stats) => _statsBar(stats),
          loading: () => const SizedBox(height: 72),
          error: (_, __) => const SizedBox(height: 72),
        ),
        // Filter chips
        _filterChips(),
        const Divider(color: AppColors.divider, height: 1),
        // Session list (with pull-to-refresh)
        Expanded(
          child: sessionsAsync.when(
            data: (sessions) => sessions.isEmpty
                ? _emptyState()
                : _sessionList(sessions),
            loading: () => const Center(
              child: CupertinoActivityIndicator(color: Colors.white),
            ),
            error: (e, _) => Center(child: Text('Hata: $e',
              style: GoogleFonts.inter(color: Colors.white54))),
          ),
        ),
      ]),
    );
  }

  // ── At-a-Glance Stats ──

  Widget _statsBar(TimerOverallStats stats) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 8, 20, 12),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Row(children: [
        _statItem(
          icon: CupertinoIcons.flame,
          label: 'Antrenman',
          value: '${stats.totalSessions}',
          color: const Color(0xFFFF6B35),
        ),
        Container(width: 1, height: 32,
          color: Colors.white.withValues(alpha: 0.08)),
        _statItem(
          icon: CupertinoIcons.timer,
          label: 'Toplam Süre',
          value: stats.formattedTotalDuration,
          color: const Color(0xFF2196F3),
        ),
      ]),
    );
  }

  Widget _statItem({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Expanded(child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 36, height: 36,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 18),
        ),
        const SizedBox(width: 10),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(value, style: GoogleFonts.outfit(
            fontSize: 18, fontWeight: FontWeight.w800, color: Colors.white)),
          Text(label, style: GoogleFonts.inter(
            fontSize: 11, fontWeight: FontWeight.w400,
            color: Colors.white.withValues(alpha: 0.4))),
        ]),
      ],
    ));
  }

  // ── Filter Chips ──

  Widget _filterChips() {
    final filters = <TimerMode?>[null, ...TimerMode.values];
    return SizedBox(
      height: 48,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        scrollDirection: Axis.horizontal,
        itemCount: filters.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (ctx, i) {
          final mode = filters[i];
          final isActive = _selectedMode == mode;
          final label = mode?.label ?? 'Tümü';
          final color = mode?.accentColor ?? Colors.white;

          return GestureDetector(
            onTap: () => setState(() {
              _selectedMode = mode;
              ref.invalidate(timerSessionsProvider(_selectedMode));
            }),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: isActive ? color.withValues(alpha: 0.15) : Colors.transparent,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isActive ? color : Colors.white.withValues(alpha: 0.1),
                  width: 1,
                ),
              ),
              alignment: Alignment.center,
              child: Text(label, style: GoogleFonts.inter(
                fontSize: 13, fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                color: isActive ? color : Colors.white.withValues(alpha: 0.5),
              )),
            ),
          );
        },
      ),
    );
  }

  // ── Session List (Pull-to-Refresh) ──

  Widget _sessionList(List<TimerSession> sessions) {
    return RefreshIndicator(
      color: const Color(0xFFFF6B35),
      backgroundColor: AppColors.surface,
      onRefresh: () async {
        ref.invalidate(timerSessionsProvider(_selectedMode));
        ref.invalidate(timerOverallStatsProvider);
        // Provider’ın yeniden yüklemesini bekle
        await ref.read(timerSessionsProvider(_selectedMode).future);
      },
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        itemCount: sessions.length,
        itemBuilder: (ctx, i) => _sessionCard(sessions[i]),
      ),
    );
  }

  Widget _sessionCard(TimerSession session) {
    final mode = session.timerMode;
    final accent = mode?.accentColor ?? Colors.white;
    final subtitle = '${session.formattedDuration} · ${session.roundCount} Tur · Ort: ${session.avgRoundSeconds.toStringAsFixed(1)}s';

    return GestureDetector(
      onTap: () {
        final summaryData = TimerSummaryData.fromHistory(session);
        context.push(AppRoutes.timerSummary, extra: summaryData);
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: accent.withValues(alpha: 0.1)),
        ),
        child: Row(children: [
          // Mode badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(mode?.label ?? session.moduleType, style: GoogleFonts.outfit(
              fontSize: 11, fontWeight: FontWeight.w700, color: accent)),
          ),
          const SizedBox(width: 12),
          // Info
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                session.workoutName ?? _formatDate(session.createdAt),
                style: GoogleFonts.inter(
                  fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white),
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: GoogleFonts.inter(
                  fontSize: 11, fontWeight: FontWeight.w400,
                  color: Colors.white.withValues(alpha: 0.4)),
              ),
            ],
          )),
          // Chevron
          Icon(Icons.chevron_right_rounded,
            size: 20, color: Colors.white.withValues(alpha: 0.2)),
        ]),
      ),
    );
  }

  // ── Empty State ──

  Widget _emptyState() {
    return Center(child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(CupertinoIcons.timer, size: 56,
          color: Colors.white.withValues(alpha: 0.08)),
        const SizedBox(height: 16),
        Text('Henüz antrenman kaydı yok', style: GoogleFonts.outfit(
          fontSize: 16, fontWeight: FontWeight.w600,
          color: Colors.white.withValues(alpha: 0.3))),
        const SizedBox(height: 6),
        Text('İlk antrenmanını tamamladığında\nburada görünecek.', textAlign: TextAlign.center,
          style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w400,
            color: Colors.white.withValues(alpha: 0.2))),
      ],
    ));
  }

  // ── Helpers ──

  String _formatDate(DateTime dt) {
    final months = ['Oca','Şub','Mar','Nis','May','Haz','Tem','Ağu','Eyl','Eki','Kas','Ara'];
    return '${dt.day} ${months[dt.month - 1]} ${dt.year} · ${dt.hour.toString().padLeft(2,'0')}:${dt.minute.toString().padLeft(2,'0')}';
  }
}
