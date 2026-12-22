// ─────────────────────────────────────────────────────
// Just One+ — Profil Ekranı
// Premium dark mode, kompakt header, ID kopyalama,
// Hanzel Wide istatistik kartları, işlemler menüsü.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/theme/app_text_styles.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/router.dart';
import '../../data/profile_stats_repository.dart';
import '../../data/beta_feedback_repository.dart';
import 'package:feedback/feedback.dart';
import '../providers/reports_provider.dart';
import '../../../league/data/repositories/league_repository.dart';

/// Son ölçüm tarihini asenkron çeken FutureProvider.
/// measurementHistoryProvider'a bağımlıdır — ölçüm eklenince/silinince otomatik güncellenir.
final _lastMeasurementDateProvider = FutureProvider<String?>((ref) async {
  final history = await ref.watch(measurementHistoryProvider.future);
  if (history.isEmpty) return null;
  return history.first.shortDate;
});

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(profileStatsProvider);
            ref.invalidate(currentProfileProvider);
            ref.invalidate(_lastMeasurementDateProvider);
            await Future.delayed(const Duration(milliseconds: 500));
          },
          color: const Color(0xFFB8FF6E),
          backgroundColor: const Color(0xFF1C1C1E),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Üst Bar: Başlık + Ayarlar ──
                _buildTopBar(context),
                const SizedBox(height: 24),

                // ── Kompakt Header ──
                _buildProfileHeader(context, ref),
                const SizedBox(height: 28),

                // ── İstatistik Kartları ──
                _buildSectionTitle('İSTATİSTİKLER'),
                const SizedBox(height: 12),
                _buildStatCards(ref),
                const SizedBox(height: 28),

                // ── İşlemler Menüsü ──
                _buildSectionTitle('İŞLEMLER'),
                const SizedBox(height: 12),
                _buildActionsMenu(context, ref, ref.watch(_lastMeasurementDateProvider)),
                const SizedBox(height: 28),

                // ── Uygulamayı Paylaş Banner ──
                _buildShareBanner(context),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // ÜST BAR
  // ═══════════════════════════════════════════════════

  Widget _buildTopBar(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          'Profil',
          style: AppTextStyles.outfit28w800.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -0.5,
          ),
        ),
        GestureDetector(
          onTap: () => context.push(AppRoutes.settings),
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.grey[900],
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.settings_outlined,
              color: Colors.white70,
              size: 22,
            ),
          ),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════
  // KOMPAKT HEADER — Avatar + İsim + ID Kopyalama
  // ═══════════════════════════════════════════════════

  Widget _buildProfileHeader(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(currentProfileProvider);
    final profile = profileAsync.valueOrNull ?? UserProfile.placeholder;

    // Sezon şampiyonluğu kontrolü
    final championBadges = ref.watch(seasonChampionBadgesProvider);
    final hasSeasonChampion = championBadges.valueOrNull?.isNotEmpty ?? false;

    return Row(
      children: [
        // ── Avatar + Şampiyon İkonu ──
        Stack(
          clipBehavior: Clip.none,
          children: [
            CircleAvatar(
              radius: 40,
              backgroundColor: Colors.grey[850] ?? const Color(0xFF252525),
              child: Text(
                profile.initials,
                style: AppTextStyles.outfit24w700.copyWith(
                  letterSpacing: 1,
                ),
              ),
            ),
            if (hasSeasonChampion)
              Positioned(
                right: -2,
                bottom: -2,
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFC0C0C0), // Gümüş — marka paleti
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.black, width: 1.5),
                  ),
                  child: const Icon(
                    Icons.workspace_premium,
                    size: 14,
                    color: Colors.black,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(width: 16),

        // ── İsim + ID ──
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                profile.fullName,
                style: AppTextStyles.outfit20w700.copyWith(
                  letterSpacing: -0.3,
                ),
              ),

            ],
          ),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════
  // SECTION TITLE
  // ═══════════════════════════════════════════════════

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: AppTextStyles.outfit13w700.copyWith(
        color: Colors.grey[600],
        letterSpacing: 1.5,
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // İSTATİSTİK KARTLARI — Hanzel Wide Tipografi
  // ═══════════════════════════════════════════════════

  Widget _buildStatCards(WidgetRef ref) {
    final statsAsync = ref.watch(profileStatsProvider);
    final stats = statsAsync.valueOrNull ?? ProfileStats.empty;

    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            title: 'Antrenman',
            value: '${stats.totalWorkouts}',
            valueColor: Colors.white,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildStatCard(
            title: 'Kalori (Kcal)',
            value: _formatNumber(stats.totalCalories),
            valueColor: Colors.white.withValues(alpha: 0.7),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildStatCard(
            title: 'Süre (Dk)',
            value: _formatNumber(stats.totalDurationMinutes),
            valueColor: Colors.white,
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    required Color valueColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 14),
      decoration: BoxDecoration(
        color: Colors.grey[900],
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.inter11w600.copyWith(
              color: Colors.grey[500],
            ),
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                fontFamily: 'Hanzel Wide',
                fontStyle: FontStyle.italic,
                fontWeight: FontWeight.bold,
                fontSize: 26,
                color: valueColor,
                height: 1.0,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Büyük sayıları formatlar: 15400 → "15.4K"
  String _formatNumber(int number) {
    if (number >= 10000) {
      final k = number / 1000;
      return '${k.toStringAsFixed(1)}K';
    }
    return number.toString();
  }

  // ═══════════════════════════════════════════════════
  // İŞLEMLER MENÜSÜ
  // ═══════════════════════════════════════════════════

  Widget _buildActionsMenu(BuildContext context, WidgetRef ref, AsyncValue<String?> lastDateAsync) {
    // ── Beta tester kontrolü ──
    final profileAsync = ref.watch(currentProfileProvider);
    final isBetaTester = profileAsync.valueOrNull?.isBetaTester ?? false;

    final items = [
      const _ActionItem(
        icon: Icons.card_membership_outlined,
        title: 'Üyelik Bilgilerim',
        route: AppRoutes.membership,
      ),
      const _ActionItem(
        icon: Icons.assessment_outlined,
        title: 'Raporlarım',
        route: AppRoutes.reports,
      ),
      _ActionItem(
        icon: Icons.straighten_outlined,
        title: 'Ölçümlerim',
        route: AppRoutes.measurements,
        subtitle: lastDateAsync.when(
          data: (date) => date != null ? 'Son Ölçüm: $date' : null,
          loading: () => null,
          error: (_, __) => null,
        ),
      ),
      const _ActionItem(
        icon: Icons.track_changes_outlined,
        title: 'Hedeflerim',
        route: AppRoutes.goals,
        subtitle: 'Antrenman, Kalori & Su',
      ),
      const _ActionItem(
        icon: Icons.emoji_events_outlined,
        title: 'Sıralama & Topluluk',
        route: AppRoutes.ranking,
      ),
      const _ActionItem(
        icon: Icons.workspace_premium_rounded,
        title: 'Başarılarım',
        route: AppRoutes.badges,
        subtitle: 'Rozet koleksiyonun',
      ),
      // ── Beta Feedback (sadece beta tester'lara görünür) ──
      if (isBetaTester)
        const _ActionItem(
          icon: Icons.bug_report_rounded,
          title: 'Hata Bildir / Feedback',
          route: '', // Route kullanılmaz, özel onTap
          isFeedback: true,
          subtitle: 'Beta',
        ),
    ];

    return Container(
      decoration: BoxDecoration(
        color: Colors.grey[900],
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: List.generate(items.length, (index) {
          final item = items[index];
          final isLast = index == items.length - 1;

          return Column(
            children: [
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () {
                    if (item.isFeedback) {
                      _showBetaFeedback(context, ref);
                    } else {
                      context.push(item.route);
                    }
                  },
                  borderRadius: BorderRadius.vertical(
                    top: index == 0
                        ? const Radius.circular(16)
                        : Radius.zero,
                    bottom: isLast
                        ? const Radius.circular(16)
                        : Radius.zero,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: Colors.grey[850] ??
                                const Color(0xFF252525),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            item.icon,
                            size: 18,
                            color: Colors.white70,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            item.title,
                            style: AppTextStyles.inter15w500.copyWith(
                              color: Colors.white.withValues(alpha: 0.9),
                            ),
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (item.subtitle != null) ...[
                              Text(
                                item.subtitle!,
                                style: AppTextStyles.inter12w400.copyWith(
                                  color: Colors.grey[600],
                                ),
                              ),
                              const SizedBox(width: 8),
                            ],
                            Icon(
                              Icons.chevron_right_rounded,
                              size: 22,
                              color: Colors.grey[600],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (!isLast)
                Divider(
                  height: 0.5,
                  thickness: 0.5,
                  indent: 66,
                  color: Colors.grey[800],
                ),
            ],
          );
        }),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // UYGULAMAYI PAYLAŞ BANNER
  // ═══════════════════════════════════════════════════

  Widget _buildShareBanner(BuildContext context) {
    return Builder(
      builder: (bannerContext) {
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            // TODO: Domain değiştiğinde (justoneplus.com) bu linki güncelle.
            final RenderBox? box =
                bannerContext.findRenderObject() as RenderBox?;
            final Rect? origin = box != null
                ? (box.localToGlobal(Offset.zero) & box.size)
                : null;
            Share.share(
              'Just One+ ile hedeflerime ulaşıyorum! '
              'Sen de bana katıl ve birlikte antrenman yapalım. '
              'Uygulamayı keşfet: https://just-one-plus.web.app',
              sharePositionOrigin: origin,
            );
          },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [
              Color(0xFFD32F2F), // Kırmızı
              Color(0xFF8B0000), // Koyu Kırmızı
              Color(0xFF2C0000), // Çok Koyu Kırmızı/Siyah
            ],
            stops: [0.0, 0.55, 1.0],
          ),
        ),
        child: Row(
          children: [
            // ── Sol: Metin ──
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'UYGULAMAYI PAYLAŞ',
                    style: AppTextStyles.outfit17w700.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.0,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Arkadaşlarınla birlikte antrenman yap!',
                    style: AppTextStyles.inter12w400.copyWith(
                      color: Colors.white.withValues(alpha: 0.7),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),

            // ── Sağ: İkon ──
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.share_rounded,
                size: 24,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );   // GestureDetector
      }, // Builder.builder
    );   // Builder
  }

  // ═══════════════════════════════════════════════════
  // BETA FEEDBACK — Hata Bildir
  // ═══════════════════════════════════════════════════

  /// BetterFeedback akışını başlatır: screenshot çiz → mesaj yaz → gönder.
  void _showBetaFeedback(BuildContext context, WidgetRef ref) {
    BetterFeedback.of(context).show((feedback) async {
      final repo = ref.read(betaFeedbackRepositoryProvider);

      // 1. Screenshot'u Storage'a yükle (path döner, URL değil)
      final screenshotPath = await repo.uploadScreenshot(feedback.screenshot);

      // 2. Feedback'i veritabanına kaydet
      final success = await repo.submitFeedback(
        message: feedback.text,
        screenshotPath: screenshotPath,
      );

      // 3. Sonucu kullanıcıya bildir
      if (context.mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(
                  success ? Icons.check_circle_rounded : Icons.error_rounded,
                  color: Colors.white70,
                  size: 18,
                ),
                const SizedBox(width: 10),
                Text(
                  success
                      ? 'Geri bildirim gönderildi. Teşekkürler! 🙏'
                      : 'Geri bildirim gönderilemedi. Tekrar deneyin.',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            backgroundColor: success ? Colors.green[800] : Colors.red[800],
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            duration: const Duration(seconds: 3),
            elevation: 0,
          ),
        );
      }
    });
  }
}

// ═══════════════════════════════════════════════════
// YARDIMCI MODEL
// ═══════════════════════════════════════════════════

class _ActionItem {
  final IconData icon;
  final String title;
  final String route;
  final String? subtitle;
  final bool isFeedback;

  const _ActionItem({
    required this.icon,
    required this.title,
    required this.route,
    this.subtitle,
    this.isFeedback = false,
  });
}
