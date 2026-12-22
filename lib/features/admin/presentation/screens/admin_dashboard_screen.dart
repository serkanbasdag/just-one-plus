// ─────────────────────────────────────────────────────
// Just One+ — Admin Dashboard (Mock UI)
// Geçici admin paneli ekranı — rol bazlı yönlendirme testi.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

/// Admin Dashboard — Geçici scaffold.
/// Sadece rol bazlı yönlendirmeyi doğrulamak için kullanılır.
class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Admin ikonu ──
            const Icon(
              Icons.admin_panel_settings_rounded,
              color: Colors.white,
              size: 64,
            ),
            const SizedBox(height: 24),

            // ── Başlık ──
            Text(
              'Admin Paneline Hoş Geldin',
              style: GoogleFonts.outfit(
                fontSize: 26,
                fontWeight: FontWeight.w700,
                color: Colors.white,
                letterSpacing: 0.3,
              ),
            ),
            const SizedBox(height: 8),

            // ── Alt açıklama ──
            Text(
              'Yönetim araçları yakında burada olacak.',
              style: GoogleFonts.inter(
                fontSize: 15,
                color: Colors.white.withValues(alpha: 0.5),
              ),
            ),
            const SizedBox(height: 48),

            // ── Çıkış Yap butonu ──
            SizedBox(
              width: 200,
              height: 52,
              child: OutlinedButton.icon(
                onPressed: () {
                  ref.read(authControllerProvider.notifier).logout();
                },
                icon: const Icon(Icons.logout_rounded, size: 20),
                label: Text(
                  'Çıkış Yap',
                  style: GoogleFonts.outfit(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: BorderSide(
                    color: Colors.white.withValues(alpha: 0.3),
                    width: 1,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
