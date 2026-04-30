// ─────────────────────────────────────────────────────
// Just One+ — Splash / Initializer Screen
// Uygulama açılışında Supabase bağlantısını ve Auth
// durumunu kontrol eder. Premium Glassmorphism GIF
// animasyonu gösterir, ardından doğru ekrana yönlendirir.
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
/// 1. Supabase session'ı kontrol eder.
/// 2. Aktif oturum varsa → rol bazlı ana ekrana yönlendirir.
/// 3. Oturum yoksa → Onboarding ekranına yönlendirir.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  @override
  void initState() {
    super.initState();
    // İlk frame çizildikten sonra navigasyonu başlat
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _initializeAndNavigate();
      }
    });
  }

  Future<void> _initializeAndNavigate() async {
    try {
      // ── 1. Minimum splash süresi — Premium animasyonun görünmesi için ──
      await Future.delayed(const Duration(milliseconds: 1800));

      if (!mounted) return;

      // ── 2. Supabase session kontrolü ──
      Session? session;
      try {
        session = Supabase.instance.client.auth.currentSession;
      } catch (e) {
        debugPrint('[Splash] Supabase session check failed: $e');
        session = null;
      }

      if (!mounted) return;

      // ── 3. Auth state bazlı güvenli yönlendirme ──
      if (session != null) {
        final authState = ref.read(authControllerProvider);

        if (authState.status == AuthStatus.authenticated) {
          if (authState.role == 'trainer') {
            context.go(AppRoutes.trainerDashboard);
          } else {
            context.go(AppRoutes.memberHome);
          }
        } else {
          context.go(AppRoutes.onboarding);
        }
      } else {
        context.go(AppRoutes.onboarding);
      }
    } catch (e) {
      debugPrint('[Splash] Initialization error: $e');
      if (mounted) {
        context.go(AppRoutes.onboarding);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.black,
      body: JustPlusLoaderWidget(),
    );
  }
}
