// ─────────────────────────────────────────────────────
// Just One+ — EMOM Setup Ekranı
// "Her" (Every) aralığı + "Tur" (For) sayısı.
// Toplam = Every × Tur.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/router.dart';
import '../../domain/models/timer_mode.dart';
import '../../domain/models/timer_config.dart';
import '../providers/timer_config_provider.dart';
import '../widgets/timer_picker_tile.dart';

/// EMOM konfigürasyon ekranı — Mor tema.
class EmomSetupScreen extends ConsumerWidget {
  const EmomSetupScreen({super.key});

  static const _mode = TimerMode.emom;
  Color get _accent => _mode.accentColor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(timerConfigProvider(_mode));
    final notifier = ref.read(timerConfigProvider(_mode).notifier);
    final block = config.blocks.isNotEmpty
        ? config.blocks.first
        : const TimerBlock(workDuration: Duration(minutes: 1), rounds: 10);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: Text(
          'EMOM',
          style: GoogleFonts.outfit(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: _accent,
            letterSpacing: 1.5,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: Colors.white, size: 20),
          onPressed: () {
            notifier.reset();
            Navigator.of(context).pop();
          },
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
              child: Column(
                children: [
                  // Açıklama
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: _accent.withOpacity(0.06),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: _accent.withOpacity(0.12),
                        width: 1,
                      ),
                    ),
                    child: Text(
                      'Her periyodun başında hareketi yap,\nkalan süre dinlenme.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                        color: Colors.white.withOpacity(0.5),
                        height: 1.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),

                  // "Her" (Every) — aralık süresi
                  TimerPickerTile(
                    label: 'Her',
                    value: block.workDuration,
                    accentColor: _accent,
                    onChanged: (d) => notifier.updateBlock(
                      0,
                      block.copyWith(workDuration: d),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // "Tur" (For) — toplam tur
                  NumberPickerTile(
                    label: 'Tur',
                    value: block.rounds,
                    accentColor: _accent,
                    onChanged: (v) => notifier.updateBlock(
                      0,
                      block.copyWith(rounds: v),
                    ),
                    maxValue: 60,
                  ),
                  const SizedBox(height: 24),

                  // Toplam süre gösterimi — büyük
                  _buildTotalPreview(config),
                ],
              ),
            ),
          ),
          _buildStartButton(context, config),
        ],
      ),
    );
  }

  Widget _buildTotalPreview(TimerConfig config) {
    final total = config.totalDuration;
    final totalText = formatDuration(total);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _accent.withOpacity(0.15),
          width: 1,
        ),
      ),
      child: Column(
        children: [
          Text(
            'Toplam Süre',
            style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.w400,
              color: Colors.white.withOpacity(0.4),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            totalText,
            style: GoogleFonts.outfit(
              fontSize: 42,
              fontWeight: FontWeight.w800,
              color: _accent,
              letterSpacing: 2.0,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStartButton(BuildContext context, TimerConfig config) {
    final total = config.totalDuration;
    final totalText = formatDuration(total);

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      decoration: BoxDecoration(
        color: AppColors.background,
        border: Border(
          top: BorderSide(
            color: _accent.withOpacity(0.1),
            width: 1,
          ),
        ),
      ),
      child: GestureDetector(
        onTap: () {
          debugPrint('EMOM Config: $config');
          context.push(AppRoutes.activeTimer, extra: config);
        },
        child: Container(
          width: double.infinity,
          height: 60,
          decoration: BoxDecoration(
            color: _accent,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: _accent.withOpacity(0.3),
                blurRadius: 16,
                spreadRadius: 0,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'BAŞLAT',
                style: GoogleFonts.outfit(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  letterSpacing: 2.0,
                ),
              ),
              Text(
                'Toplam Süre: $totalText',
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: Colors.white.withOpacity(0.7),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
