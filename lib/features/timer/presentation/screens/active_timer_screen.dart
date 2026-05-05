// ─────────────────────────────────────────────────────
// Just One+ — Active Timer Placeholder Ekranı
// Faz 2'de geri sayım motoru eklenecek.
// Şimdilik config'i konsola yazdırır.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/theme/app_colors.dart';
import '../../domain/models/timer_mode.dart';
import '../../domain/models/timer_config.dart';
import '../widgets/timer_picker_tile.dart';

/// Active Timer — Placeholder.
class ActiveTimerScreen extends StatelessWidget {
  final TimerConfig config;

  const ActiveTimerScreen({super.key, required this.config});

  @override
  Widget build(BuildContext context) {
    final accent = config.mode.accentColor;
    final totalText = formatDuration(config.totalDuration);

    // Konsola yazdır
    debugPrint('═══════════════════════════════════════');
    debugPrint('ACTIVE TIMER — ${config.mode.label}');
    debugPrint('Config: $config');
    debugPrint('═══════════════════════════════════════');

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: Text(
          config.mode.label,
          style: GoogleFonts.outfit(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: accent,
            letterSpacing: 1.5,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: Colors.white, size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Büyük timer ikonu
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: accent.withOpacity(0.2),
                  width: 2,
                ),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    accent.withOpacity(0.1),
                    accent.withOpacity(0.02),
                  ],
                ),
              ),
              child: Icon(
                config.mode.icon,
                size: 52,
                color: accent.withOpacity(0.4),
              ),
            ),
            const SizedBox(height: 32),

            // Toplam süre — büyük display
            Text(
              totalText,
              style: GoogleFonts.outfit(
                fontSize: 56,
                fontWeight: FontWeight.w800,
                color: accent,
                letterSpacing: 3.0,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              config.mode.label,
              style: GoogleFonts.outfit(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.white.withOpacity(0.5),
                letterSpacing: 2.0,
              ),
            ),
            const SizedBox(height: 40),

            // Placeholder mesaj
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 40),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: accent.withOpacity(0.1),
                  width: 1,
                ),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.construction_rounded,
                    color: accent.withOpacity(0.4),
                    size: 28,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Geri Sayım Motoru — Faz 2',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: Colors.white.withOpacity(0.4),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Konfigürasyon konsola yazdırıldı.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      color: Colors.white.withOpacity(0.25),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
