// ─────────────────────────────────────────────────────
// Just One+ — Global Custom Confirm Dialog
// Proje genelinde kullanılan standardize "Emin misin?"
// dialog bileşeni. Beyaz, oval köşeli, premium tasarım.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Proje genelinde tutarlı tasarıma sahip onay dialogu gösterir.
///
/// Kullanım:
/// ```dart
/// showCustomConfirmDialog(
///   context: context,
///   title: 'Emin misin?',
///   subtitle: 'Kaydetmeden çıkış yapılacak.',
///   primaryButtonText: 'KAYDETMEDEN ÇIK',
///   onPrimaryPressed: () => Navigator.of(context).pop(),
/// );
/// ```
Future<void> showCustomConfirmDialog({
  required BuildContext context,
  required String title,
  required String subtitle,
  required String primaryButtonText,
  required VoidCallback onPrimaryPressed,
  String secondaryButtonText = 'Vazgeç',
}) {
  return showDialog(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.5),
    builder: (ctx) => Dialog(
      backgroundColor: const Color(0xFF1E1E1E),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 32, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Başlık ──
            Text(
              title,
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 10),

            // ── Alt Metin ──
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 14,
                color: Colors.white54,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 28),

            // ── Ana Buton (Açık Gri Arka Plan, Siyah Bold Metin) ──
            SizedBox(
              width: double.infinity,
              height: 50,
              child: TextButton(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  onPrimaryPressed();
                },
                style: TextButton.styleFrom(
                  backgroundColor: Colors.white.withValues(alpha: 0.1),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  primaryButtonText,
                  style: GoogleFonts.outfit(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // ── İkincil Buton (Gri, Altı Çizili Metin) ──
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(
                secondaryButtonText,
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                  color: Colors.white38,
                  decoration: TextDecoration.underline,
                  decorationColor: Colors.white24,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
