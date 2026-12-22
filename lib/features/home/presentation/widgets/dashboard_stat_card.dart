// ─────────────────────────────────────────────────────
// Just One+ — Dashboard İstatistik Kartı
// Reusable premium stat card — Outfit tipografi.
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
        height: 85,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.grey[900],
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.white.withValues(alpha: 0.03),
              blurRadius: 16,
              spreadRadius: 1,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.max,
          children: [
            // ── Üst Satır: Başlık + Info İkonu ──
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: Colors.white.withValues(alpha: 0.5),
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                if (onInfoTap != null)
                  GestureDetector(
                    onTap: onInfoTap,
                    child: Icon(
                      Icons.info_outline_rounded,
                      color: AppColors.primary.withValues(alpha: 0.3),
                      size: 16,
                    ),
                  ),
              ],
            ),

            const SizedBox(height: 8),

            // ── Alt Satır: İkon + Değer + SubValue ──
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Icon(icon, color: Colors.white.withValues(alpha: 0.45), size: 22),
                const SizedBox(width: 6),
                Text(
                  value,
                  style: GoogleFonts.outfit(
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                    height: 1.0,
                  ),
                ),
                const Spacer(),
                if (subValue != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: Text(
                      subValue!,
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        fontWeight: FontWeight.w400,
                        color: Colors.grey,
                      ),
                    ),
                  ),
              ],
            ),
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
                color: Colors.white.withValues(alpha: 0.15),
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
                color: AppColors.primary.withValues(alpha: 0.6),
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
