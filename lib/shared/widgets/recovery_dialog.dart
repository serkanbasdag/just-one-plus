// ─────────────────────────────────────────────────────
// Just One+ — Workout Recovery Dialog
// Premium dark mode — yarım kalmış antrenman kurtarma.
// Crash/kill sonrası MemberHomeScreen'de gösterilir.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/services/workout_draft_service.dart';

/// Yarım kalmış antrenman kurtarma dialogu.
///
/// Premium dark mode tasarım — projenin mevcut dili ile uyumlu.
/// [onResume] → İlgili ekrana yönlendirme callback'i.
/// [onDiscard] → Draft silme callback'i.
class RecoveryDialog extends StatelessWidget {
  final DraftData draft;
  final VoidCallback onResume;
  final VoidCallback onDiscard;

  const RecoveryDialog({
    super.key,
    required this.draft,
    required this.onResume,
    required this.onDiscard,
  });

  /// Dialog'u gösterir.
  static Future<void> show(
    BuildContext context, {
    required DraftData draft,
    required VoidCallback onResume,
    required VoidCallback onDiscard,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.85),
      builder: (_) => RecoveryDialog(
        draft: draft,
        onResume: onResume,
        onDiscard: onDiscard,
      ),
    );
  }

  /// Draft tipine göre ikon.
  IconData get _icon {
    switch (draft.type) {
      case DraftType.planned:
        return Icons.fitness_center_rounded;
      case DraftType.free:
        return Icons.sports_gymnastics_rounded;
      case DraftType.timer:
        return Icons.timer_rounded;
    }
  }

  /// Draft tipine göre alt başlık.
  String get _subtitle {
    switch (draft.type) {
      case DraftType.planned:
        return 'Planlı Antrenman';
      case DraftType.free:
        return 'Serbest Antrenman';
      case DraftType.timer:
        return 'Just Timer';
    }
  }

  /// Formatlı saat.
  String get _savedTime {
    final h = draft.savedAt.hour.toString().padLeft(2, '0');
    final m = draft.savedAt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: Container(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
        decoration: BoxDecoration(
          color: const Color(0xFF1A1A1A),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.06),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFE53935).withValues(alpha: 0.12),
              blurRadius: 40,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Gradient İkon ──
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFE53935), Color(0xFFFF7043)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFE53935).withValues(alpha: 0.35),
                    blurRadius: 20,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Icon(_icon, color: Colors.white, size: 28),
            ),
            const SizedBox(height: 20),

            // ── Başlık ──
            Text(
              'Yarım Kalmış Antrenman',
              style: GoogleFonts.outfit(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 6),

            // ── Alt başlık ──
            Text(
              _subtitle,
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: Colors.white.withValues(alpha: 0.4),
              ),
            ),
            const SizedBox(height: 20),

            // ── Bilgi Kartı ──
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.06),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Antrenman adı
                  Text(
                    draft.displayName,
                    style: GoogleFonts.outfit(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Süre ve zaman bilgisi
                  Row(
                    children: [
                      _infoChip(
                        Icons.schedule_rounded,
                        draft.formattedDuration,
                      ),
                      const SizedBox(width: 12),
                      _infoChip(
                        Icons.save_rounded,
                        'Son kayıt: $_savedTime',
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // ── 1. KALDIĞIN YERDEN DEVAM ET (Kırmızı gradient buton) ──
            SizedBox(
              width: double.infinity,
              height: 52,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFE53935), Color(0xFFFF5252)],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFE53935).withValues(alpha: 0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    onResume();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    foregroundColor: Colors.white,
                    shadowColor: Colors.transparent,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    'KALDIĞIN YERDEN DEVAM ET',
                    style: GoogleFonts.outfit(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),

            // ── 2. TASLAĞI SİL (Outlined buton) ──
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  onDiscard();
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white.withValues(alpha: 0.6),
                  side: BorderSide(
                    color: Colors.white.withValues(alpha: 0.12),
                    width: 1.5,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  'TASLAĞI SİL',
                  style: GoogleFonts.outfit(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Mini bilgi chip'i.
  Widget _infoChip(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: Colors.white.withValues(alpha: 0.4)),
        const SizedBox(width: 4),
        Text(
          text,
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: Colors.white.withValues(alpha: 0.5),
          ),
        ),
      ],
    );
  }
}
