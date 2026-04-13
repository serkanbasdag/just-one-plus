// ─────────────────────────────────────────────────────
// Just One+ — GoRouter Yapılandırması
// Feature-First yapısına uygun route tanımları.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import 'theme/app_colors.dart';
import '../features/auth/presentation/screens/onboarding_screen.dart';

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
      builder: (context, state) => const OnboardingScreen(),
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
      builder: (context, state) => Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.check_circle_outline_rounded,
                color: Colors.white,
                size: 64,
              ),
              const SizedBox(height: 20),
              Text(
                'Hoş Geldin!',
                style: GoogleFonts.outfit(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Ana Sayfa — Yakında',
                style: GoogleFonts.inter(
                  fontSize: 15,
                  color: Colors.white54,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  ],

  // TODO: Auth redirect guard eklenecek
  // redirect: (context, state) { ... },
);
