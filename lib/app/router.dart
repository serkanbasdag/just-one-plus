// ─────────────────────────────────────────────────────
// Just One+ — GoRouter Yapılandırması
// Feature-First yapısına uygun route tanımları.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import 'theme/app_colors.dart';

/// Route sabitleri — Sihirli string kullanımını önler.
/// Yeni ekranlar eklendikçe buraya eklenir.
abstract final class AppRoutes {
  static const String onboarding = '/';
  static const String login = '/login';
  static const String register = '/register';
  static const String home = '/home';
  static const String workouts = '/workouts';
  static const String workoutDetail = '/workouts/:id';
  static const String community = '/community';
  static const String profile = '/profile';
  static const String subscription = '/subscription';
  static const String paywall = '/subscription/paywall';
  static const String settings = '/settings';
}

/// Uygulama çapında navigasyon yönlendiricisi.
/// Başlangıç rotası OnboardingScreen olarak ayarlanmıştır.
final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.onboarding,
  debugLogDiagnostics: true,
  routes: [
    // ── Onboarding — Başlangıç ekranı ──
    GoRoute(
      path: AppRoutes.onboarding,
      name: 'onboarding',
      builder: (context, state) => const _OnboardingPlaceholder(),
    ),

    // ── Auth Route'ları ──
    GoRoute(
      path: AppRoutes.login,
      name: 'login',
      builder: (context, state) => const Scaffold(
        body: Center(child: Text('Giriş Ekranı — Yakında')),
      ),
    ),
    GoRoute(
      path: AppRoutes.register,
      name: 'register',
      builder: (context, state) => const Scaffold(
        body: Center(child: Text('Kayıt Ekranı — Yakında')),
      ),
    ),

    // ── Ana Ekran ──
    GoRoute(
      path: AppRoutes.home,
      name: 'home',
      builder: (context, state) => const Scaffold(
        body: Center(child: Text('Ana Sayfa — Yakında')),
      ),
    ),
  ],

  // TODO: Auth redirect guard eklenecek
  // redirect: (context, state) { ... },
);

/// Geçici onboarding placeholder widget'ı.
/// Premium gradient arka plan üzerinde "Just One+ Premium" yazısı.
/// Gerçek OnboardingScreen implementasyonu ile değiştirilecek.
class _OnboardingPlaceholder extends StatelessWidget {
  const _OnboardingPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: AppColors.premiumGradient,
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Uygulama adı
              Text(
                'Just One+',
                style: GoogleFonts.outfit(
                  fontSize: 42,
                  fontWeight: FontWeight.w700,
                  color: AppColors.onBackground,
                  letterSpacing: -1.0,
                ),
              ),
              const SizedBox(height: 8),
              // Premium etiketi
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  border: Border.all(
                    color: AppColors.primary,
                    width: 1,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'PREMIUM',
                  style: GoogleFonts.outfit(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.onBackgroundSubtle,
                    letterSpacing: 3.0,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
