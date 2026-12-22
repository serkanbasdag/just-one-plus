// ─────────────────────────────────────────────────────
// Just One+ — Featured Carousel Widget
// Faz 12.1: Yatay kaydırılabilir öne çıkanlar bileşeni.
// Premium dark-theme tasarım dili.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../../app/router.dart';
import '../../data/models/featured_content_model.dart';
import '../../data/repositories/featured_content_repository.dart';

/// FeaturedCarousel — Yatay kaydırılabilir öne çıkan içerik kartları.
/// Supabase'den dinamik veri çeker, tıklama ile content_type'a göre yönlendirir.
class FeaturedCarousel extends ConsumerWidget {
  const FeaturedCarousel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final featuredAsync = ref.watch(featuredContentsProvider);

    return featuredAsync.when(
      loading: () => _buildShimmer(),
      error: (_, __) => const SizedBox.shrink(),
      data: (items) {
        if (items.isEmpty) return const SizedBox.shrink();
        return _buildSection(context, items);
      },
    );
  }

  /// Ana bölüm — Başlık + Yatay Liste
  Widget _buildSection(BuildContext context, List<FeaturedContent> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'JUST ONE\'DA ÖNE ÇIKANLAR',
          style: GoogleFonts.inter(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: Colors.white.withValues(alpha: 0.5),
            letterSpacing: 2.0,
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 165,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(width: 14),
            itemBuilder: (context, index) {
              return _FeaturedCard(item: items[index]);
            },
          ),
        ),
      ],
    );
  }

  /// Loading shimmer efekti
  Widget _buildShimmer() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 180,
          height: 12,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(6),
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 165,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 3,
            separatorBuilder: (_, __) => const SizedBox(width: 14),
            itemBuilder: (_, __) => Container(
              width: 280,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Tek bir öne çıkan kart — Dinamik routing ile.
class _FeaturedCard extends StatelessWidget {
  final FeaturedContent item;

  const _FeaturedCard({required this.item});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _handleTap(context),
      child: Container(
        width: 280,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.06),
            width: 0.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.white.withValues(alpha: 0.02),
              blurRadius: 20,
              spreadRadius: 0,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // ── Arka Plan Görseli ──
              _buildThumbnail(),

              // ── Gradient Overlay ──
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.15),
                        Colors.black.withValues(alpha: 0.75),
                        Colors.black.withValues(alpha: 0.92),
                      ],
                      stops: const [0.2, 0.45, 0.7, 1.0],
                    ),
                  ),
                ),
              ),

              // ── İçerik Türü Badge (sağ üst) ──
              Positioned(
                top: 12,
                right: 12,
                child: _buildTypeBadge(),
              ),

              // ── Sol Alt: Başlık + Alt Başlık ──
              Positioned(
                left: 16,
                right: 16,
                bottom: 16,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      item.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      item.subtitle,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        color: Colors.white.withValues(alpha: 0.55),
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

  /// Thumbnail — Network veya Asset image.
  Widget _buildThumbnail() {
    if (item.thumbnailUrl.startsWith('http')) {
      return CachedNetworkImage(
        memCacheWidth: 600, fadeInDuration: Duration.zero, fadeOutDuration: Duration.zero, placeholderFadeInDuration: Duration.zero,
        imageUrl: item.thumbnailUrl,
        fit: BoxFit.cover,
        placeholder: (_, __) => Container(
          color: Colors.white.withValues(alpha: 0.04),
        ),
        errorWidget: (_, __, ___) => Container(
          color: Colors.white.withValues(alpha: 0.06),
          child: const Icon(
            Icons.image_not_supported_outlined,
            color: Colors.white24,
            size: 32,
          ),
        ),
      );
    }
    return Image.asset(item.thumbnailUrl, fit: BoxFit.cover);
  }

  /// İçerik türü badge'i (sağ üst köşe).
  Widget _buildTypeBadge() {
    IconData icon;
    switch (item.contentType) {
      case FeaturedContentType.article:
        icon = Icons.article_outlined;
        break;
      case FeaturedContentType.workout:
        icon = Icons.fitness_center_rounded;
        break;
      case FeaturedContentType.externalLink:
        icon = Icons.play_circle_outline_rounded;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.08),
          width: 0.5,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white70, size: 12),
          const SizedBox(width: 4),
          Text(
            item.contentType.displayLabel,
            style: GoogleFonts.inter(
              fontSize: 10,
              fontWeight: FontWeight.w500,
              color: Colors.white70,
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // DİNAMİK YÖNLENDİRME (Routing)
  // content_type'a göre switch/case ile yönlendirir.
  // ═══════════════════════════════════════════════════

  void _handleTap(BuildContext context) {
    switch (item.contentType) {
      case FeaturedContentType.article:
        // Makale okuma sayfasına yönlendir — tüm FeaturedContent objesi geçirilir (Zero-Loading UX)
        context.push(AppRoutes.articleDetail, extra: item);
        break;

      case FeaturedContentType.workout:
        // Antrenman detay sayfasına yönlendir (target_id parametresiyle)
        if (item.targetId != null) {
          context.push(
            AppRoutes.workoutDetail,
            extra: {
              'id': item.targetId,
              'title': item.title,
              'source': 'featured',
            },
          );
        }
        break;

      case FeaturedContentType.externalLink:
        // url_launcher ile harici linki aç
        _launchExternalUrl();
        break;
    }
  }

  /// Harici URL'yi aç (YouTube, web vb.)
  Future<void> _launchExternalUrl() async {
    if (item.externalUrl == null || item.externalUrl!.isEmpty) return;

    final uri = Uri.parse(item.externalUrl!);
    if (await canLaunchUrl(uri)) {
      await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
    }
  }
}
