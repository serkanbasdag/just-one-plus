import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/theme/app_colors.dart';
import '../../data/models/league_status_model.dart';
import '../../data/repositories/league_repository.dart';
import '../widgets/league_leaderboard.dart';
import '../widgets/league_header_card.dart';
import '../widgets/league_info_sheet.dart';

// ═══════════════════════════════════════════════════
// INITIALS HELPER
// ═══════════════════════════════════════════════════

// ═══════════════════════════════════════════════════
// LEAGUE SCREEN
// ═══════════════════════════════════════════════════

class LeagueScreen extends ConsumerStatefulWidget {
  const LeagueScreen({super.key});

  @override
  ConsumerState<LeagueScreen> createState() => _LeagueScreenState();
}

class _LeagueScreenState extends ConsumerState<LeagueScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Uygulama foreground'a döndüğünde lig verilerini yenile
      ref.invalidate(leagueStatusProvider);
      ref.invalidate(leagueLeaderboardProvider);
    }
  }

  /// Pull-to-refresh — tüm lig provider'larını invalidate eder.
  Future<void> _onRefresh() async {
    ref.invalidate(leagueStatusProvider);
    ref.invalidate(leagueLeaderboardProvider);
    // Provider'ların yeniden fetch etmesini bekle
    await Future.delayed(const Duration(milliseconds: 400));
  }

  @override
  Widget build(BuildContext context) {
    final statusAsync = ref.watch(leagueStatusProvider);
    final leaderboardAsync = ref.watch(leagueLeaderboardProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: statusAsync.when(
        data: (status) {
          if (status.status == 'placement') {
            return _buildPlacementState(status);
          }

          if (status.status == 'no_membership' || status.league == null) {
            return _buildNoMembershipState();
          }

          return RefreshIndicator(
            onRefresh: _onRefresh,
            color: AppColors.primary,
            backgroundColor: AppColors.surfaceHighest,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Column(
                      children: [
                        LeagueHeaderCard(status: status),
                        const SizedBox(height: 24),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Lig Sıralaması',
                              style: GoogleFonts.outfit(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                            GestureDetector(
                              onTap: () {
                                showModalBottomSheet(
                                  context: context,
                                  backgroundColor: Colors.transparent,
                                  isScrollControlled: true,
                                  builder: (_) => const LeagueInfoSheet(),
                                );
                              },
                              child: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceHigh,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: AppColors.border, width: 0.5),
                                ),
                                child: const Icon(
                                  Icons.info_outline_rounded,
                                  color: AppColors.onBackgroundSubtle,
                                  size: 16,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                ),
                leaderboardAsync.when(
                  data: (entries) {
                    return LeagueLeaderboard(
                      entries: entries,
                      promoteTop: status.league?.promoteTop ?? 0,
                      relegateBottom: status.league?.relegateBottom ?? 0,
                    );
                  },
                  loading: () => SliverToBoxAdapter(child: _buildLoadingState()),
                  error: (e, _) => SliverToBoxAdapter(
                    child: Center(
                      child: Text('Liderlik tablosu yüklenemedi.',
                          style: GoogleFonts.inter(color: AppColors.error)),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
        loading: () => _buildLoadingState(),
        error: (e, _) => Center(
          child: Text('Lig durumu yüklenemedi.',
              style: GoogleFonts.inter(color: AppColors.error)),
        ),
      ),
    );
  }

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
            'Lig verileri yükleniyor...',
            style: GoogleFonts.inter(
              fontSize: 13,
              color: AppColors.onBackgroundMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlacementState(LeagueStatusModel status) {
    return RefreshIndicator(
      onRefresh: _onRefresh,
      color: AppColors.primary,
      backgroundColor: AppColors.surfaceHighest,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        children: [
          SizedBox(height: MediaQuery.of(context).size.height * 0.25),
          Center(
            child: Padding(
              padding: const EdgeInsets.all(32.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.surfaceHigh,
                      border: Border.all(color: AppColors.border),
                    ),
                    child: const Icon(
                      Icons.hourglass_empty_rounded,
                      size: 32,
                      color: AppColors.onBackgroundMedium,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Yerleştirme Aşamasındasınız',
                    style: GoogleFonts.outfit(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Gelecek hafta uygun bir lige yerleştirileceksiniz. Antrenman yapmaya devam edin!',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      color: AppColors.onBackgroundSubtle,
                      height: 1.5,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoMembershipState() {
    return RefreshIndicator(
      onRefresh: _onRefresh,
      color: AppColors.primary,
      backgroundColor: AppColors.surfaceHighest,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        children: [
          SizedBox(height: MediaQuery.of(context).size.height * 0.25),
          Center(
            child: Padding(
              padding: const EdgeInsets.all(32.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.surfaceHigh,
                      border: Border.all(color: AppColors.border),
                    ),
                    child: const Icon(
                      Icons.emoji_events_outlined,
                      size: 32,
                      color: AppColors.onBackgroundMedium,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Lig Sistemine Hoş Geldiniz',
                    style: GoogleFonts.outfit(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Liglere katılmak için düzenli aktivite göstermelisiniz. Aktiviteniz tespit edildiğinde yerleştirme aşamasına alınacaksınız.',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      color: AppColors.onBackgroundSubtle,
                      height: 1.5,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
