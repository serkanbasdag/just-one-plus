// ─────────────────────────────────────────────────────
// Just One+ — Notification Empty State Widget
// Bildirim listesi boşken gösterilecek premium UI.
// MemberHomeScreen._buildWotdEmptyState() stilistik
// pattern'ine uygun tasarlanmıştır.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/theme/app_colors.dart';

/// Bildirim listesi boşken gösterilecek estetik boşluk durumu.
class NotificationEmptyState extends StatelessWidget {
  const NotificationEmptyState({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // ── Animasyonlu ikon container ──
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.info.withValues(alpha: 0.08),
                border: Border.all(
                  color: AppColors.info.withValues(alpha: 0.15),
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.info.withValues(alpha: 0.06),
                    blurRadius: 24,
                    spreadRadius: 0,
                  ),
                ],
              ),
              child: const Icon(
                Icons.notifications_off_outlined,
                color: AppColors.info,
                size: 32,
              ),
            ),
            const SizedBox(height: 24),

            // ── Başlık ──
            Text(
              'Şu an için her şey sakin',
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                fontSize: 18,
                fontWeight: FontWeight.w500,
                color: Colors.white.withValues(alpha: 0.5),
              ),
            ),
            const SizedBox(height: 8),

            // ── Alt metin ──
            Text(
              'Yeni bildirimler geldiğinde\nburada görünecek',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w400,
                color: Colors.white.withValues(alpha: 0.25),
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
