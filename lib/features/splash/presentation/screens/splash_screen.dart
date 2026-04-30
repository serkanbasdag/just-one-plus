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
    // Bir frame sonra navigasyonu tetikle (build tamamlansın)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeAndNavigate();
    });
  }

  Future<void> _initializeAndNavigate() async {
    try {
      // ── Minimum splash süresi (animasyonun görünmesi için) ──
      final minDelay = Future.delayed(const Duration(milliseconds: 1800));

      // ── Supabase session kontrolü ──
      final session = Supabase.instance.client.auth.currentSession;

      // Minimum süreyi bekle (animasyon UX'i için)
      await minDelay;

      if (!mounted) return;

      if (session != null) {
        // Aktif oturum var → Auth state'i güncelle ve yönlendir
        final authState = ref.read(authControllerProvider);

        if (authState.status == AuthStatus.authenticated) {
          // Zaten authenticated → rol bazlı yönlendir
          if (authState.role == 'trainer') {
            context.go(AppRoutes.trainerDashboard);
          } else {
            context.go(AppRoutes.memberHome);
          }
        } else {
          // Session var ama auth state henüz senkronize olmamış
          // → Onboarding'e yönlendir (kullanıcı tekrar login yapacak)
          context.go(AppRoutes.onboarding);
        }
      } else {
        // Oturum yok → Onboarding ekranına git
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
