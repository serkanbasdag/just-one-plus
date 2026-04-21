// ─────────────────────────────────────────────────────
// Just One+ — Profil Ekranı
// Premium dark mode, kompakt header, ID kopyalama,
// Hanzel Wide istatistik kartları, işlemler menüsü.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/router.dart';
import '../../data/mock_user_data.dart';
import '../../data/measurement_service.dart';

/// Son ölçüm tarihini asenkron çeken FutureProvider.
final _lastMeasurementDateProvider = FutureProvider<String?>((ref) async {
  final history = await ref.read(measurementServiceProvider).getMeasurementHistory();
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
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Üst Bar: Başlık + Ayarlar ──
              _buildTopBar(context),
              const SizedBox(height: 24),

              // ── Kompakt Header ──
              _buildProfileHeader(context),
              const SizedBox(height: 28),

              // ── İstatistik Kartları ──
              _buildSectionTitle('İSTATİSTİKLER'),
              const SizedBox(height: 12),
              _buildStatCards(),
              const SizedBox(height: 28),

              // ── İşlemler Menüsü ──
              _buildSectionTitle('İŞLEMLER'),
              const SizedBox(height: 12),
              _buildActionsMenu(context, ref.watch(_lastMeasurementDateProvider)),
              const SizedBox(height: 28),

              // ── Uygulamayı Paylaş Banner ──
              _buildShareBanner(context),
              const SizedBox(height: 20),
            ],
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
          style: GoogleFonts.outfit(
            fontSize: 28,
            fontWeight: FontWeight.w700,
            color: Colors.white,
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

  Widget _buildProfileHeader(BuildContext context) {
    return Row(
      children: [
        // ── Avatar ──
        CircleAvatar(
          radius: 40,
          backgroundColor: Colors.grey[850] ?? const Color(0xFF252525),
          child: Text(
            MockUserData.initials,
            style: GoogleFonts.outfit(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              letterSpacing: 1,
            ),
          ),
        ),
        const SizedBox(width: 16),

        // ── İsim + ID ──
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                MockUserData.name,
                style: GoogleFonts.outfit(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 4),
              _buildCopyableId(context),
            ],
          ),
        ),
      ],
    );
  }

  /// ID metni + kopyalama ikonu, tıklanınca panoya kopyalar.
  Widget _buildCopyableId(BuildContext context) {
    return GestureDetector(
      onTap: () => _copyIdToClipboard(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: Colors.grey[900],
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'ID: ${MockUserData.id}',
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Colors.grey[500],
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(width: 6),
            Icon(
              Icons.copy_rounded,
              size: 14,
              color: Colors.grey[600],
            ),
          ],
        ),
      ),
    );
  }

  /// Clipboard'a ID'yi kopyalar ve SnackBar gösterir.
  void _copyIdToClipboard(BuildContext context) {
    Clipboard.setData(const ClipboardData(text: MockUserData.id));
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded,
                color: Colors.white70, size: 18),
            const SizedBox(width: 10),
            Text(
              'ID Kopyalandı',
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ],
        ),
        backgroundColor: Colors.grey[850],
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        duration: const Duration(seconds: 2),
        elevation: 0,
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // SECTION TITLE
  // ═══════════════════════════════════════════════════

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: GoogleFonts.outfit(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: Colors.grey[600],
        letterSpacing: 1.5,
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // İSTATİSTİK KARTLARI — Hanzel Wide Tipografi
  // ═══════════════════════════════════════════════════

  Widget _buildStatCards() {
    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            title: 'Antrenman',
            value: '${MockUserData.totalWorkouts}',
            valueColor: Colors.white,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildStatCard(
            title: 'Kalori (Kcal)',
            value: _formatNumber(MockUserData.totalCalories),
            valueColor: Colors.white.withOpacity(0.7),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildStatCard(
            title: 'Süre (Dk)',
            value: _formatNumber(MockUserData.totalDurationMinutes),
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
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w600,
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

  Widget _buildActionsMenu(BuildContext context, AsyncValue<String?> lastDateAsync) {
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
        icon: Icons.emoji_events_outlined,
        title: 'Sıralama & Topluluk',
        route: AppRoutes.ranking,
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
                  onTap: () => context.push(item.route),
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
                            style: GoogleFonts.inter(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                              color: Colors.white.withOpacity(0.9),
                            ),
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (item.subtitle != null) ...[
                              Text(
                                item.subtitle!,
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w400,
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
    return GestureDetector(
      onTap: () {
        // TODO: Share Plus ile paylaşım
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
                    style: GoogleFonts.outfit(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: 1.0,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Arkadaşlarınla birlikte antrenman yap!',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      color: Colors.white.withOpacity(0.7),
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
                color: Colors.white.withOpacity(0.12),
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
    );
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

  const _ActionItem({
    required this.icon,
    required this.title,
    required this.route,
    this.subtitle,
  });
}
