// ─────────────────────────────────────────────────────
// Just One+ — GoRouter Yapılandırması
// Sayfa yönlendirme tanımları ve auth guard'ları.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Route sabitleri — Sihirli string kullanımını önler
abstract final class AppRoutes {
  static const String onboarding = '/onboarding';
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
/// Auth durumu ve misafir modu kontrolü burada yapılır.
final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.onboarding,
  debugLogDiagnostics: true,
  routes: [
    // TODO: Onboarding, Auth ve Ana ekran route'ları eklenecek
    GoRoute(
      path: AppRoutes.onboarding,
      name: 'onboarding',
      builder: (context, state) => const Scaffold(
        body: Center(
          child: Text('Onboarding — Yakında'),
        ),
      ),
    ),
    GoRoute(
      path: AppRoutes.home,
      name: 'home',
      builder: (context, state) => const Scaffold(
        body: Center(
          child: Text('Ana Sayfa — Yakında'),
        ),
      ),
    ),
  ],
  // TODO: Auth redirect guard eklenecek
  // redirect: (context, state) { ... },
);
