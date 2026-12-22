// ─────────────────────────────────────────────────────
// Just One+ — Activity Log Card (Tappable)
// Premium dark-theme kart: Timer + Workout birleşik gösterim.
// Glanceable data (tip, süre, kalori, tarih).
// Kart tıklanınca WorkoutSummaryScreen'e yönlendirilir.
// Swipe-to-delete (Dismissible) desteği.
// ─────────────────────────────────────────────────────

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/theme/app_colors.dart';
import '../../data/models/activity_log_model.dart';
import '../../../../shared/widgets/delete_confirmation_dialog.dart';

class ActivityLogCard extends StatelessWidget {
  final ActivityLogEntry entry;
  final VoidCallback? onDelete;
  final VoidCallback? onTap;

  const ActivityLogCard({
    super.key,
    required this.entry,
    this.onDelete,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final accent = entry.typeAccentColor;

    return Dismissible(
      key: ValueKey(entry.id),
      direction: DismissDirection.endToStart,
      // ── Optimistic Delete ──
      // Silme onayı + state güncellemesi confirmDismiss içinde yapılır.
      // true döndüğünde Dismissible animasyonu başlar ve entry ZATEN
      // listeden çıkmış olur → "still part of the tree" hatası önlenir.
      confirmDismiss: (_) async {
        final confirmed = await _confirmDelete(context);
        if (confirmed && onDelete != null) {
          // State'i HEMEN güncelle (optimistic) — callback sync çalışır
          onDelete!();
        }
        return confirmed;
      },
      // onDismissed KULLANILMAZ — iş confirmDismiss'te zaten tamamlandı
      background: _buildDeleteBackground(),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: accent.withValues(alpha: 0.1)),
          ),
          child: Row(
            children: [
              // ── İçerik ──
              Expanded(child: _buildCardContent(accent)),
              // ── Chevron ──
              const SizedBox(width: 8),
              Icon(
                Icons.chevron_right_rounded,
                color: Colors.white.withValues(alpha: 0.2),
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // SWIPE-TO-DELETE ARKA PLANI
  // ═══════════════════════════════════════════════════

  Widget _buildDeleteBackground() {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFE53935),
        borderRadius: BorderRadius.circular(16),
      ),
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: 24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(CupertinoIcons.delete, color: Colors.white, size: 22),
          const SizedBox(height: 4),
          Text(
            'Sil',
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Future<bool> _confirmDelete(BuildContext context) async {
    return showDeleteConfirmationDialog(
      context,
      displayName: entry.displayName,
    );
  }

  // ═══════════════════════════════════════════════════
  // KART İÇERİĞİ — Glanceable Data
  // ═══════════════════════════════════════════════════

  Widget _buildCardContent(Color accent) {
    return Row(
      children: [
        // ── Tip Badge ──
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(entry.typeIcon, size: 12, color: accent),
              const SizedBox(width: 4),
              Text(
                entry.typeDisplayLabel,
                style: GoogleFonts.outfit(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: accent,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        // ── İsim + Subtitle ──
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                entry.displayName,
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 3),
              Row(
                children: [
                  // Tarih
                  Text(
                    _formatDate(entry.completedAt),
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w400,
                      color: Colors.white.withValues(alpha: 0.35),
                    ),
                  ),
                  // Ayırıcı
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Text(
                      '·',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.white.withValues(alpha: 0.2),
                      ),
                    ),
                  ),
                  // Süre + Metrik + Kalori
                  Expanded(
                    child: Text(
                      entry.subtitleText,
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w400,
                        color: Colors.white.withValues(alpha: 0.4),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════
  // YARDIMCI FONKSİYONLAR
  // ═══════════════════════════════════════════════════

  String _formatDate(DateTime dt) {
    const months = [
      'Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz',
      'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara',
    ];
    return '${dt.day} ${months[dt.month - 1]} · '
        '${dt.hour.toString().padLeft(2, '0')}:'
        '${dt.minute.toString().padLeft(2, '0')}';
  }
}
