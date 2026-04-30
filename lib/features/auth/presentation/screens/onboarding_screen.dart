// ─────────────────────────────────────────────────────
// Just One+ — Premium Onboarding Ekranı
// B&W minimalist lüks tasarım — Pure Black + Pure White
// Midnight Blue sadece accent (focus border) olarak kullanılır.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/constants/onboarding_constants.dart';
import '../../../../shared/widgets/just_plus_loader_widget.dart';
import '../providers/auth_provider.dart';
import '../widgets/auth_bottom_sheet.dart';

/// Premium onboarding ekranı.
/// 3 sayfalık tam ekran görsel + gradient overlay + logo + CTA.
/// Login sırasında Glassmorphism loader gösterir.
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

  // ── Pre-caching: Tüm görselleri ekran açılırken belleğe yükle ──
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    for (final item in OnboardingConstants.onboardingItems) {
      precacheImage(AssetImage(item.imageUrl), context);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Auth state'i dinle — loading sırasında loader göster
    final authState = ref.watch(authControllerProvider);
    const items = OnboardingConstants.onboardingItems;
    final size = MediaQuery.of(context).size;

    // ── Login sırasında (AuthStatus.loading) → Premium loader göster ──
    if (authState.status == AuthStatus.loading) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: JustPlusLoaderWidget(),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // ── Tam Ekran PageView ──
          PageView.builder(
            controller: _pageController,
            itemCount: items.length,
            allowImplicitScrolling: true, // Komşu sayfaları önceden renderla
            onPageChanged: (index) {
              setState(() => _currentPage = index);
            },
            itemBuilder: (context, index) {
              final item = items[index];
              return Stack(
                fit: StackFit.expand,
                children: [
                  // Arka plan görseli
                  Image.asset(
                    item.imageUrl,
                    fit: BoxFit.cover,
                    width: double.infinity,
                    height: double.infinity,
                  ),

                  // Siyah gradient overlay (aşağıdan yukarı koyulaşan)
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withOpacity(0.3),
                          Colors.black.withOpacity(0.5),
                          Colors.black.withOpacity(0.85),
                          Colors.black,
                        ],
                        stops: const [0.0, 0.4, 0.7, 1.0],
                      ),
                    ),
                  ),

                  // Sayfa içeriği — başlık + açıklama (alt kısımda)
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
                              color: Colors.white.withOpacity(0.75),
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

          // ── Alt kısım: Indicator + CTA Butonu ──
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
                    // Sayfa göstergesi
                    SmoothPageIndicator(
                      controller: _pageController,
                      count: items.length,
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

                    // "Hemen Başla" butonu — Pure White bg, Pure Black text
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: () => showAuthBottomSheet(context),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: Colors.black,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: Text(
                          'Hemen Başla',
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

  /// Just One+ PNG logo — ekran genişliğine oranlı dinamik boyut.
  Widget _buildLogo(double screenWidth) {
    return Image.asset(
      'assets/images/logo.png',
      width: screenWidth * 0.55,
      fit: BoxFit.contain,
    );
  }
}
