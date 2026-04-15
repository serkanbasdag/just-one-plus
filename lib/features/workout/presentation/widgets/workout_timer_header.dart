// ─────────────────────────────────────────────────────
// Just One+ — Workout Session Timer Header
// ValueNotifier ile izole edilen kronometre + ilerleme.
// Timer rebuild'leri sadece bu widget içinde kalır.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/theme/app_colors.dart';

/// Antrenman oturumu üst başlığı.
///
/// [elapsedNotifier] her saniye güncellenir ancak sadece bu widget
/// içindeki [ValueListenableBuilder] rebuild olur — egzersiz listesi
/// dokunulmaz.
class WorkoutTimerHeader extends StatelessWidget {
  /// Formatlanmış kronometre değeri ("00:05:23").
  final ValueNotifier<String> elapsedNotifier;

  /// Tamamlanan egzersiz sayısı.
  final int completedCount;

  /// Toplam egzersiz sayısı.
  final int totalCount;

  /// Antrenman başlığı.
  final String title;

  const WorkoutTimerHeader({
    super.key,
    required this.elapsedNotifier,
    required this.completedCount,
    required this.totalCount,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    final progress = totalCount > 0 ? completedCount / totalCount : 0.0;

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
                  color: AppColors.primary.withOpacity(0.5),
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 12),

              // ── Devasa Kronometre — ValueListenableBuilder ile izole ──
              ValueListenableBuilder<String>(
                valueListenable: elapsedNotifier,
                builder: (_, elapsed, __) {
                  return Text(
                    elapsed,
                    style: GoogleFonts.outfit(
                      fontSize: 48,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: 3,
                      height: 1.0,
                    ),
                  );
                },
              ),
              const SizedBox(height: 14),

              // ── İlerleme Metni ──
              Text(
                '$completedCount / $totalCount EGZERSİZ',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary.withOpacity(0.5),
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
                  backgroundColor: Colors.white.withOpacity(0.08),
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
