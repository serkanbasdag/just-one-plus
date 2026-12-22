// ─────────────────────────────────────────────────────
// Just One+ — Premium Onboarding Ekranı (Dinamik)
// Supabase `app_settings` tablosundan gelen slaytları
// CachedNetworkImage ile render eder.
// Ağ/veri hatalarında statik fallback kullanılır.
// B&W minimalist lüks tasarım — Pure Black + Pure White
// ─────────────────────────────────────────────────────

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../shared/widgets/just_plus_loader_widget.dart';
import '../providers/auth_provider.dart';
import '../providers/onboarding_slides_provider.dart';
import '../widgets/auth_bottom_sheet.dart';

/// Premium onboarding ekranı — Dinamik slaytlar.
///
/// Supabase'den çekilen slaytları tam ekran CachedNetworkImage ile
/// gösterir. Veri yüklenirken premium shimmer/pulse animasyonu,
/// hata durumunda statik fallback slaytları kullanılır.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _pageController = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Auth state'i dinle — loading sırasında loader göster
    final authState = ref.watch(authControllerProvider);

    // ── Login sırasında (AuthStatus.loading) → Premium loader göster ──
    if (authState.status == AuthStatus.loading) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: JustPlusLoaderWidget(),
      );
    }

    // ── Onboarding slaytlarını dinle ──
    final slidesAsync = ref.watch(onboardingSlidesProvider);

    return slidesAsync.when(
      loading: () => _buildLoadingScreen(),
      error: (_, __) => const SizedBox.shrink(), // Provider zaten fallback döner, buraya düşmez
      data: (slides) => _buildOnboardingView(slides),
    );
  }

  // ═══════════════════════════════════════════════════
  // LOADING EKRANI — Premium shimmer/pulse animasyonu
  // ═══════════════════════════════════════════════════

  Widget _buildLoadingScreen() {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Pulsing logo
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.6, end: 1.0),
              duration: const Duration(milliseconds: 1200),
              curve: Curves.easeInOut,
              builder: (context, value, child) {
                return Opacity(
                  opacity: value,
                  child: Transform.scale(
                    scale: value,
                    child: child,
                  ),
                );
              },
              child: Image.asset(
                'assets/images/logo.png',
                width: MediaQuery.of(context).size.width * 0.45,
                fit: BoxFit.contain,
              ),
            ),
            const SizedBox(height: 40),
            // Subtle loading indicator
            SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                valueColor: AlwaysStoppedAnimation<Color>(
                  Colors.white.withValues(alpha: 0.4),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // ANA ONBOARDING VIEW — Dinamik slaytlar
  // ═══════════════════════════════════════════════════

  Widget _buildOnboardingView(List slides) {
    final size = MediaQuery.of(context).size;
    final isLastPage = _currentPage == slides.length - 1;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // ── Tam Ekran PageView ──
          PageView.builder(
            controller: _pageController,
            itemCount: slides.length,
            allowImplicitScrolling: true,
            onPageChanged: (index) {
              setState(() => _currentPage = index);
            },
            itemBuilder: (context, index) {
              final item = slides[index];
              return Stack(
                fit: StackFit.expand,
                children: [
                  // ── Arka plan görseli (Network veya Asset fallback) ──
                  _buildSlideImage(item.imageUrl),

                  // ── Siyah gradient overlay (aşağıdan yukarı koyulaşan) ──
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.3),
                          Colors.black.withValues(alpha: 0.5),
                          Colors.black.withValues(alpha: 0.85),
                          Colors.black,
                        ],
                        stops: const [0.0, 0.4, 0.7, 1.0],
                      ),
                    ),
                  ),

                  // ── Sayfa içeriği — başlık + alt metin (alt kısımda) ──
                  Positioned(
                    bottom: size.height * 0.22,
                    left: 32,
                    right: 32,
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 400),
                      opacity: _currentPage == index ? 1.0 : 0.0,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.title,
                            style: GoogleFonts.outfit(
                              fontSize: 34,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              letterSpacing: -0.5,
                              height: 1.1,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            item.description,
                            style: GoogleFonts.inter(
                              fontSize: 16,
                              fontWeight: FontWeight.w400,
                              color: Colors.white.withValues(alpha: 0.75),
                              height: 1.55,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),

          // ── Logo — Üst ortada (SafeArea + ekranın en tepesine hizalı) ──
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Center(
                  child: _buildLogo(size.width),
                ),
              ),
            ),
          ),

          // ── Alt kısım: Indicator + CTA Butonu (Gradient üzerinde, Z-index en üstte) ──
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Sayfa göstergesi (dot indicator)
                    SmoothPageIndicator(
                      controller: _pageController,
                      count: slides.length,
                      effect: const ExpandingDotsEffect(
                        dotHeight: 8,
                        dotWidth: 8,
                        expansionFactor: 3,
                        spacing: 6,
                        activeDotColor: Colors.white,
                        dotColor: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 32),

                    // CTA Butonu — Son sayfa: "Hemen Başla", diğerleri: "Devam Et"
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: () {
                          if (isLastPage) {
                            showAuthBottomSheet(context);
                          } else {
                            _pageController.nextPage(
                              duration: const Duration(milliseconds: 400),
                              curve: Curves.easeInOut,
                            );
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: Colors.black,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: Text(
                          isLastPage ? 'Hemen Başla' : 'Devam Et',
                          style: GoogleFonts.outfit(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: Colors.black,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // SLAYT GÖRSELİ — Network veya Asset fallback
  // ═══════════════════════════════════════════════════

  /// Görsel URL'si http/https ile başlıyorsa [CachedNetworkImage] kullanır,
  /// aksi halde yerel asset olarak yükler (fallback senaryosu).
  Widget _buildSlideImage(String imageUrl) {
    if (imageUrl.startsWith('http')) {
      return CachedNetworkImage(
        imageUrl: imageUrl,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        fadeInDuration: const Duration(milliseconds: 300),
        fadeOutDuration: Duration.zero,
        placeholder: (_, __) => Container(
          color: AppColors.surface,
          child: Center(
            child: SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(
                  Colors.white.withValues(alpha: 0.3),
                ),
              ),
            ),
          ),
        ),
        errorWidget: (_, __, ___) => Container(
          color: AppColors.surface,
          child: Icon(
            Icons.image_not_supported_outlined,
            color: Colors.white.withValues(alpha: 0.2),
            size: 48,
          ),
        ),
      );
    }

    // Fallback — yerel asset görseli (eksik asset koruması ile)
    // Boş URL = statik fallback verisi yok → gradient placeholder göster
    if (imageUrl.isEmpty) {
      return Container(
        color: AppColors.surface,
        child: Icon(
          Icons.image_not_supported_outlined,
          color: Colors.white.withValues(alpha: 0.2),
          size: 48,
        ),
      );
    }

    return Image.asset(
      imageUrl,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      errorBuilder: (_, __, ___) => Container(
        color: AppColors.surface,
        child: Icon(
          Icons.image_not_supported_outlined,
          color: Colors.white.withValues(alpha: 0.2),
          size: 48,
        ),
      ),
    );
  }

  /// Just One+ PNG logo — ekran genişliğine oranlı dinamik boyut.
  Widget _buildLogo(double screenWidth) {
    return Image.asset(
      'assets/images/logo.png',
      width: screenWidth * 0.55,
      fit: BoxFit.contain,
    );
  }
}
