// ─────────────────────────────────────────────────────
// Just One+ — Dashboard İstatistik Kartı
// Reusable premium stat card — Hanzel Wide tipografi.
// Dark mode uyumlu, info pop-up destekli.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/theme/app_colors.dart';

/// Dashboard'daki kompakt istatistik kartı.
///
/// [title] — Üst başlık (Ör: "HAFTALIK SERİ")
/// [value] — Büyük rakam (Ör: "5", "3/7", "#12")
/// [icon] — Sol ikon
/// [subValue] — Alt metin (opsiyonel, Ör: "Rekorun: 4")
/// [onTap] — Kart tıklanınca tetiklenir
/// [onInfoTap] — (i) ikonuna tıklanınca tetiklenir
class DashboardStatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final String? subValue;
  final VoidCallback? onTap;
  final VoidCallback? onInfoTap;

  const DashboardStatCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    this.subValue,
    this.onTap,
    this.onInfoTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.grey[900],
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Üst: İkon + Info Butonu ──
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, color: AppColors.primary, size: 18),
                if (onInfoTap != null)
                  GestureDetector(
                    onTap: onInfoTap,
                    child: Icon(
                      Icons.info_outline_rounded,
                      color: AppColors.primary.withOpacity(0.3),
                      size: 16,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),

            // ── Değer — Hanzel Wide fontu ──
            Text(
              value,
              style: const TextStyle(
                fontFamily: 'Hanzel Wide',
                fontStyle: FontStyle.italic,
                fontWeight: FontWeight.bold,
                fontSize: 20,
                color: Colors.white,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 2),

            // ── Başlık ──
            Text(
              title,
              style: GoogleFonts.inter(
                fontSize: 10,
                fontWeight: FontWeight.w500,
                color: AppColors.primary.withOpacity(0.6),
              ),
            ),

            // ── Alt metin (opsiyonel) ──
            if (subValue != null) ...[
              const SizedBox(height: 4),
              Text(
                subValue!,
                style: GoogleFonts.inter(
                  fontSize: 9,
                  fontWeight: FontWeight.w400,
                  color: AppColors.primary.withOpacity(0.35),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════
// STAT INFO MODAL — Bilgi pop-up mekanizması
// ═══════════════════════════════════════════════════

/// İstatistik kartlarındaki (i) ikonuna tıklandığında
/// açılacak bilgilendirme bottom sheet'i.
void showStatInfoModal(
  BuildContext context, {
  required String title,
  required IconData icon,
  required String description,
}) {
  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: false,
    builder: (ctx) {
      return Container(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
        decoration: BoxDecoration(
          color: Colors.grey[900],
          borderRadius:
              const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Drag Handle ──
            Container(
              margin: const EdgeInsets.only(top: 4, bottom: 20),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.15),
                borderRadius: BorderRadius.circular(2),
              ),
            ),

            // ── İkon ──
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppColors.surfaceHigh,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, size: 28, color: AppColors.primary),
            ),
            const SizedBox(height: 16),

            // ── Başlık ──
            Text(
              title,
              style: GoogleFonts.outfit(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Colors.white,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 10),

            // ── Açıklama ──
            Text(
              description,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w400,
                color: AppColors.primary.withOpacity(0.6),
                height: 1.6,
              ),
            ),
            const SizedBox(height: 24),

            // ── Kapat Butonu ──
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: () => Navigator.of(ctx).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.surfaceHigh,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  'ANLADIM',
                  style: GoogleFonts.outfit(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}
