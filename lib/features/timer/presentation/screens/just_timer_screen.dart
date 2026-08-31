// ─────────────────────────────────────────────────────
// Just One+ — JUST TIMER Ana Menü Ekranı
// Premium 2x2 Grid: AMRAP, FOR TIME, EMOM, TABATA.
// Alt kısımda full-width "Antrenman Geçmişi" butonu.
// ─────────────────────────────────────────────────────

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/router.dart';
import '../../domain/models/timer_mode.dart';

/// JUST TIMER — Premium 2x2 Grid ana menü.
class JustTimerScreen extends StatelessWidget {
  const JustTimerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: Text(
          'JUST TIMER',
          style: GoogleFonts.outfit(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: Colors.white,
            letterSpacing: 2.0,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: Colors.white, size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
          child: Column(
            children: [
              // 2x2 Grid
              Expanded(
                child: _buildModeGrid(context),
              ),
              const SizedBox(height: 20),
              // Antrenman Geçmişi butonu
              _buildHistoryButton(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildModeGrid(BuildContext context) {
    const modes = TimerMode.values;

    return GridView.count(
      crossAxisCount: 2,
      mainAxisSpacing: 16,
      crossAxisSpacing: 16,
      childAspectRatio: 1.0,
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      children: modes.map((mode) => _buildModeCard(context, mode)).toList(),
    );
  }

  Widget _buildModeCard(BuildContext context, TimerMode mode) {
    final route = switch (mode) {
      TimerMode.amrap => AppRoutes.timerSetupAmrap,
      TimerMode.forTime => AppRoutes.timerSetupForTime,
      TimerMode.emom => AppRoutes.timerSetupEmom,
      TimerMode.tabata => AppRoutes.timerSetupTabata,
    };

    return GestureDetector(
      onTap: () => context.push(route),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: mode.accentColor.withValues(alpha: 0.25),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: mode.accentColor.withValues(alpha: 0.08),
              blurRadius: 20,
              spreadRadius: 0,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Stack(
          children: [
            // Arka plan ikon
            Positioned(
              right: -8,
              bottom: -8,
              child: Icon(
                mode.icon,
                size: 80,
                color: mode.accentColor.withValues(alpha: 0.06),
              ),
            ),
            // İçerik
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Üst: ikon
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: mode.accentColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      mode.icon,
                      color: mode.accentColor,
                      size: 24,
                    ),
                  ),
                  // Alt: başlık + alt açıklama
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        mode.label,
                        style: GoogleFonts.outfit(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: 1.0,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        mode.subtitle,
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w400,
                          color: Colors.white.withValues(alpha: 0.45),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryButton(BuildContext context) {
    return GestureDetector(
      onTap: () {
        context.push(AppRoutes.timerHistory);
      },
      child: Container(
        width: double.infinity,
        height: 72,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: AppColors.primary.withValues(alpha: 0.15),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              CupertinoIcons.clock_fill,
              color: AppColors.primary.withValues(alpha: 0.6),
              size: 22,
            ),
            const SizedBox(width: 12),
            Text(
              'Antrenman Geçmişi',
              style: GoogleFonts.outfit(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.white.withValues(alpha: 0.7),
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              CupertinoIcons.chevron_right,
              color: Colors.white.withValues(alpha: 0.3),
              size: 16,
            ),
          ],
        ),
      ),
    );
  }
}
