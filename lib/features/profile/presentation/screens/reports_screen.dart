// ─────────────────────────────────────────────────────
// Just One+ — Reports Screen (Raporlarım)
// 3 sekmeli TabBar + Sticky zaman filtresi.
// Premium dark mode, Fiori/SaaS tasarım dili.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../providers/reports_provider.dart';
import 'reports/widgets/period_selector.dart';
import 'reports/activity_tab.dart';
import 'reports/body_tab.dart';
import 'reports/progress_tab.dart';
import '../../../../shared/widgets/offline_banner.dart';

/// Raporlarım ana ekranı.
class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  DateTime? _lastRefresh;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Column(
        children: [
          SizedBox(height: topPad),
          const OfflineBanner(),
          const SizedBox(height: 4),

          // ── Header ──
          _buildHeader(),

          // ── Period Selector (Sticky) ──
          const SizedBox(height: 14),
          const PeriodSelector(),
          const SizedBox(height: 12),

          // ── TabBar ──
          _buildTabBar(),

          // ── Tab İçeriği ──
          Expanded(
            child: TabBarView(
              controller: _tabController,
              physics: const BouncingScrollPhysics(),
              children: const [
                ActivityTab(),
                BodyTab(),
                ProgressTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 12, 0),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => context.pop(),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: const Color(0xFF141414),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.06),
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
          Text(
            'Raporlarım',
            style: GoogleFonts.outfit(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const Spacer(),
          // ── Refresh ──
          IconButton(
            onPressed: _refreshAll,
            icon: Icon(
              Icons.refresh_rounded,
              color: Colors.white.withValues(alpha: 0.35),
              size: 22,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabBar() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: const Color(0xFF0C0C0C),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.06),
          width: 0.5,
        ),
      ),
      child: TabBar(
        controller: _tabController,
        onTap: (_) => HapticFeedback.selectionClick(),
        labelColor: Colors.white,
        unselectedLabelColor: Colors.white.withValues(alpha: 0.35),
        labelStyle: GoogleFonts.inter(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.3,
        ),
        unselectedLabelStyle: GoogleFonts.inter(
          fontSize: 12,
          fontWeight: FontWeight.w400,
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        indicator: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        indicatorPadding: const EdgeInsets.all(3),
        dividerHeight: 0,
        splashFactory: NoSplash.splashFactory,
        tabs: const [
          Tab(text: 'AKTİVİTE'),
          Tab(text: 'VÜCUT'),
          Tab(text: 'GELİŞİM'),
        ],
      ),
    );
  }

  void _refreshAll() {
    // Rate limiting — min 3 saniye arayla
    if (_lastRefresh != null &&
        DateTime.now().difference(_lastRefresh!) < const Duration(seconds: 3)) {
      return;
    }
    _lastRefresh = DateTime.now();
    HapticFeedback.mediumImpact();
    ref.invalidate(activityReportProvider);
    ref.invalidate(muscleDistributionProvider);
    ref.invalidate(volumeTrendProvider);
    ref.invalidate(weightTrendProvider);
    ref.invalidate(rankingTrendProvider);
    ref.invalidate(targetWeightProvider);
    ref.invalidate(personalRecordsProvider);
    ref.invalidate(insightsProvider);
  }
}
