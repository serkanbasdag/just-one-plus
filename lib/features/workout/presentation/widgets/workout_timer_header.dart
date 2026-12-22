// ─────────────────────────────────────────────────────
// Just One+ — Workout Session Timer Header (V2)
// Inline Pause/Resume + Dinlenme Sayacı + Progress Bar.
// ValueNotifier ile izole kronometre — minimal rebuild.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/theme/app_colors.dart';

/// Antrenman oturumu üst başlığı (V2).
///
/// Yenilikler:
/// - **Inline Pause**: Sayaca tıkla → durdur/devam.
///   Paused → amber renk + "⏸ Duraklatıldı" satırı.
class WorkoutTimerHeader extends StatelessWidget {
  /// Formatlanmış kronometre değeri ("00:05:23").
  final ValueNotifier<String> elapsedNotifier;

  /// Tamamlanan egzersiz sayısı.
  final int completedCount;

  /// Toplam egzersiz sayısı.
  final int totalCount;

  /// Antrenman başlığı.
  final String title;

  /// Inline pause durumu.
  final bool isPaused;

  /// Pause/Resume toggle callback.
  final VoidCallback onTogglePause;

  const WorkoutTimerHeader({
    super.key,
    required this.elapsedNotifier,
    required this.completedCount,
    required this.totalCount,
    required this.title,
    this.isPaused = false,
    required this.onTogglePause,
  });

  @override
  Widget build(BuildContext context) {
    final progress = totalCount > 0 ? completedCount / totalCount : 0.0;

    // Pause state renkleri
    const amberColor = Color(0xFFFFB300);
    final timerColor = isPaused ? amberColor : Colors.white;

    return Container(
      color: AppColors.surface,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
          child: Column(
            children: [
              // ── Antrenman Başlığı ──
              Text(
                title,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppColors.primary.withValues(alpha: 0.5),
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 12),

              // ── Devasa Kronometre — Tıkla → Pause/Resume ──
              GestureDetector(
                onTap: onTogglePause,
                behavior: HitTestBehavior.opaque,
                child: Column(
                  children: [
                    ValueListenableBuilder<String>(
                      valueListenable: elapsedNotifier,
                      builder: (_, elapsed, __) {
                        return AnimatedDefaultTextStyle(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeInOut,
                          style: GoogleFonts.outfit(
                            fontSize: 48,
                            fontWeight: FontWeight.w800,
                            color: timerColor,
                            letterSpacing: 3,
                            height: 1.0,
                          ),
                          child: Text(elapsed),
                        );
                      },
                    ),

                    // ── Duraklatıldı Göstergesi ──
                    AnimatedSize(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeInOut,
                      child: isPaused
                          ? Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.pause_rounded,
                                    color: amberColor.withValues(alpha: 0.7),
                                    size: 14,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Duraklatıldı',
                                    style: GoogleFonts.inter(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color:
                                          amberColor.withValues(alpha: 0.7),
                                      letterSpacing: 0.3,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // ── İlerleme Metni ──
              Text(
                '$completedCount / $totalCount EGZERSİZ',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary.withValues(alpha: 0.5),
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 10),

              // ── Progress Bar ──
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 4,
                  backgroundColor: Colors.white.withValues(alpha: 0.08),
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
