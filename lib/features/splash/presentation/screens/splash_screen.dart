// ─────────────────────────────────────────────────────
// Just One+ — Splash / Initializer Screen
// Uygulama açılışında Premium Glassmorphism GIF
// animasyonu gösterir, ardından doğru ekrana yönlendirir.
// Her cold/warm start'ta güvenli şekilde çalışır.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../app/router.dart';
import '../../../../shared/widgets/just_plus_loader_widget.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

/// Uygulama başlangıç ekranı — Premium loader + Auth kontrolü.
///
/// Her açılışta (cold/warm start) çalışır:
/// 1. 1.8 saniye boyunca premium GIF animasyonunu gösterir.
/// 2. Auth durumunu kontrol eder.
/// 3. Güvenli şekilde doğru ekrana yönlendirir.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    _safeInitialize();
  }

  Future<void> _safeInitialize() async {
    // Widget ağacının mount olmasını bekle
    await Future.delayed(Duration.zero);

    if (!mounted || _navigated) return;

    try {
      // ── Premium animasyon süresi ──
      await Future.delayed(const Duration(milliseconds: 1800));

      if (!mounted || _navigated) return;

      // ── Auth durumu kontrolü ──
      final authState = ref.read(authControllerProvider);

      if (authState.status == AuthStatus.authenticated) {
        _navigateTo(
          authState.role == 'trainer'
              ? AppRoutes.trainerDashboard
              : AppRoutes.memberHome,
        );
      } else {
        // Supabase session kontrolü (gelecekte gerçek auth için)
        try {
          final session = Supabase.instance.client.auth.currentSession;
          if (session != null && mounted && !_navigated) {
            // Session var ama Riverpod state senkronize olmamış
            _navigateTo(AppRoutes.onboarding);
            return;
          }
        } catch (_) {}

        if (mounted && !_navigated) {
          _navigateTo(AppRoutes.onboarding);
        }
      }
    } catch (e) {
      debugPrint('[Splash] Error: $e');
      if (mounted && !_navigated) {
        _navigateTo(AppRoutes.onboarding);
      }
    }
  }

  void _navigateTo(String route) {
    if (_navigated || !mounted) return;
    _navigated = true;
    context.go(route);
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.black,
      body: JustPlusLoaderWidget(),
    );
  }
}
