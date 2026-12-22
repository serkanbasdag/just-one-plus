// ─────────────────────────────────────────────────────
// Just One+ — Route Error Screen (Savunma Derinliği)
// Router'da state.extra null olduğunda gösterilir.
// Process kill sonrası route restore + deep link senaryoları.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../app/router.dart';
import '../../../features/auth/presentation/providers/auth_provider.dart';

/// state.extra null/yanlış tip olduğunda gösterilen güvenli fallback ekranı.
/// Uygulamanın çökmesi yerine kullanıcıyı ana sayfaya yönlendirir.
class RouteErrorScreen extends ConsumerWidget {
  const RouteErrorScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void safeGoHome() {
      final role = ref.read(authControllerProvider).role;
      context.go(role == 'trainer'
          ? AppRoutes.trainerDashboard
          : AppRoutes.memberHome);
    }

    return PopScope(
      canPop: context.canPop(),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) safeGoHome();
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // ── İkon ──
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.05),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.route_outlined,
                      color: Colors.white.withValues(alpha: 0.3),
                      size: 40,
                    ),
                  ),
                  const SizedBox(height: 24),

                  // ── Başlık ──
                  Text(
                    'Oturum Süresi Doldu',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.outfit(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // ── Açıklama ──
                  Text(
                    'Bu sayfa için gerekli veriler artık mevcut değil.\n'
                    'Lütfen ana sayfaya dönerek tekrar deneyin.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      color: Colors.white.withValues(alpha: 0.45),
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 36),

                  // ── Ana Sayfaya Dön Butonu ──
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: () => safeGoHome(),
                      icon: const Icon(Icons.home_rounded, size: 20),
                      label: Text(
                        'Ana Sayfaya Dön',
                        style: GoogleFonts.outfit(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: Colors.black,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
