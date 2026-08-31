// ─────────────────────────────────────────────────────
// Just One+ — Article Detail Screen (Premium HTML)
// Öne Çıkanlar'dan makale türündeki içeriklerin
// zengin HTML gövdesini Athletic Luxury temasında render eder.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_widget_from_html/flutter_widget_from_html.dart';
import '../../../../app/theme/app_colors.dart';
import '../../data/models/featured_content_model.dart';

/// Makale detay ekranı — Premium HTML okuma deneyimi.
/// Collapsing hero kapak görseli + Athletic Luxury temalı HTML render.
class ArticleDetailScreen extends StatelessWidget {
  final FeaturedContent article;

  const ArticleDetailScreen({
    super.key,
    required this.article,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          // ── Collapsing Hero — Kapak Görseli + Başlık ──
          _buildSliverAppBar(context),

          // ── HTML İçerik Gövdesi ──
          SliverToBoxAdapter(
            child: _buildArticleBody(),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // SLIVER APP BAR — Collapsing Hero Kapak Görseli
  // ═══════════════════════════════════════════════════

  SliverAppBar _buildSliverAppBar(BuildContext context) {
    return SliverAppBar(
      expandedHeight: 340,
      pinned: true,
      stretch: true,
      backgroundColor: Colors.black,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,

      // ── Geri Butonu ──
      leading: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.45),
            shape: BoxShape.circle,
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.1),
              width: 0.5,
            ),
          ),
          child: IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              size: 18,
              color: Colors.white,
            ),
            padding: EdgeInsets.zero,
          ),
        ),
      ),

      // ── Collapsed Title ──
      title: AnimatedOpacity(
        opacity: 1.0,
        duration: const Duration(milliseconds: 200),
        child: Text(
          'Makale',
          style: GoogleFonts.outfit(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ),
      centerTitle: true,

      // ── Expanded Hero Area ──
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.parallax,
        stretchModes: const [
          StretchMode.zoomBackground,
          StretchMode.blurBackground,
        ],
        background: Stack(
          fit: StackFit.expand,
          children: [
            // ── Kapak Görseli ──
            _buildCoverImage(),

            // ── Gradient Overlay ──
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.3),
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.2),
                    Colors.black.withValues(alpha: 0.85),
                    Colors.black,
                  ],
                  stops: const [0.0, 0.2, 0.5, 0.8, 1.0],
                ),
              ),
            ),

            // ── Alt: Başlık + Meta Bilgi ──
            Positioned(
              left: 24,
              right: 24,
              bottom: 24,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // ── İçerik Türü Badge ──
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.2),
                        width: 0.5,
                      ),
                    ),
                    child: Text(
                      article.subtitle.toUpperCase(),
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // ── Makale Başlığı ──
                  Text(
                    article.title,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.outfit(
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      height: 1.25,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Kapak görseli — imageUrl > thumbnailUrl fallback.
  Widget _buildCoverImage() {
    final url = article.coverImageUrl;

    if (url.startsWith('http')) {
      return CachedNetworkImage(
        memCacheWidth: 600, fadeInDuration: Duration.zero, fadeOutDuration: Duration.zero, placeholderFadeInDuration: Duration.zero,
        imageUrl: url,
        fit: BoxFit.cover,
        placeholder: (_, __) => Container(
          color: AppColors.surface,
          child: Center(
            child: SizedBox(
              width: 32,
              height: 32,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.primary.withValues(alpha: 0.3),
              ),
            ),
          ),
        ),
        errorWidget: (_, __, ___) => Container(
          color: AppColors.surface,
          child: Icon(
            Icons.image_not_supported_outlined,
            color: Colors.white.withValues(alpha: 0.15),
            size: 48,
          ),
        ),
      );
    }
    return Image.asset(url, fit: BoxFit.cover);
  }

  // ═══════════════════════════════════════════════════
  // HTML ARTICLE BODY
  // ═══════════════════════════════════════════════════

  Widget _buildArticleBody() {
    final htmlContent = article.content;

    // İçerik yoksa placeholder göster
    if (htmlContent == null || htmlContent.isEmpty) {
      return _buildEmptyContent();
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 64),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Dekoratif Divider ──
          Container(
            width: 40,
            height: 3,
            margin: const EdgeInsets.only(bottom: 28),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // ── HTML İçerik ──
          HtmlWidget(
            htmlContent,
            // ── Athletic Luxury Tema Stilleri ──
            customStylesBuilder: (element) {
              final tag = element.localName;

              switch (tag) {
                // ── Paragraf ──
                case 'p':
                  return {
                    'color': 'rgba(255, 255, 255, 0.85)',
                    'font-size': '15.5px',
                    'line-height': '1.75',
                    'margin-bottom': '16px',
                    'font-family': 'Inter',
                  };

                // ── Başlıklar ──
                case 'h1':
                  return {
                    'color': '#FFFFFF',
                    'font-size': '26px',
                    'font-weight': '700',
                    'margin-top': '32px',
                    'margin-bottom': '16px',
                    'font-family': 'Outfit',
                    'line-height': '1.3',
                  };
                case 'h2':
                  return {
                    'color': '#FFFFFF',
                    'font-size': '22px',
                    'font-weight': '600',
                    'margin-top': '28px',
                    'margin-bottom': '14px',
                    'font-family': 'Outfit',
                    'line-height': '1.3',
                  };
                case 'h3':
                  return {
                    'color': 'rgba(255, 255, 255, 0.92)',
                    'font-size': '18px',
                    'font-weight': '600',
                    'margin-top': '24px',
                    'margin-bottom': '12px',
                    'font-family': 'Outfit',
                    'line-height': '1.35',
                  };

                // ── Kalın ──
                case 'strong':
                case 'b':
                  return {
                    'color': '#FFFFFF',
                    'font-weight': '700',
                  };

                // ── İtalik ──
                case 'em':
                case 'i':
                  return {
                    'color': 'rgba(255, 255, 255, 0.80)',
                    'font-style': 'italic',
                  };

                // ── Bağlantılar ──
                case 'a':
                  return {
                    'color': '#3498DB',
                    'text-decoration': 'underline',
                  };

                // ── Alıntı ──
                case 'blockquote':
                  return {
                    'border-left': '3px solid rgba(192, 192, 192, 0.3)',
                    'padding-left': '16px',
                    'margin-left': '0px',
                    'margin-top': '20px',
                    'margin-bottom': '20px',
                    'color': 'rgba(255, 255, 255, 0.6)',
                    'font-style': 'italic',
                    'font-size': '14.5px',
                    'line-height': '1.7',
                  };

                // ── Liste Öğeleri ──
                case 'li':
                  return {
                    'color': 'rgba(255, 255, 255, 0.82)',
                    'font-size': '15px',
                    'line-height': '1.7',
                    'margin-bottom': '8px',
                    'font-family': 'Inter',
                  };

                // ── Sıralı / Sırasız Listeler ──
                case 'ul':
                case 'ol':
                  return {
                    'margin-top': '12px',
                    'margin-bottom': '16px',
                    'padding-left': '20px',
                  };

                // ── Görseller ──
                case 'img':
                  return {
                    'border-radius': '12px',
                    'margin-top': '16px',
                    'margin-bottom': '16px',
                    'max-width': '100%',
                  };

                default:
                  return null;
              }
            },

            // ── Genel render seçenekleri ──
            textStyle: GoogleFonts.inter(
              fontSize: 15.5,
              color: Colors.white.withValues(alpha: 0.85),
              height: 1.75,
            ),
          ),

          // ── Alt Boşluk ──
          const SizedBox(height: 32),

          // ── Alt Divider ──
          Center(
            child: Container(
              width: 60,
              height: 2,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(1),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // EMPTY STATE — İçerik henüz eklenmemiş
  // ═══════════════════════════════════════════════════

  Widget _buildEmptyContent() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.06),
            width: 0.5,
          ),
        ),
        child: Column(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primary.withValues(alpha: 0.08),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.15),
                  width: 1,
                ),
              ),
              child: Icon(
                Icons.article_outlined,
                color: AppColors.primary.withValues(alpha: 0.5),
                size: 26,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'İçerik hazırlanıyor...',
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                fontSize: 17,
                fontWeight: FontWeight.w500,
                color: Colors.white.withValues(alpha: 0.5),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Bu makale için içerik yakında eklenecek.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w400,
                color: Colors.white.withValues(alpha: 0.25),
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
