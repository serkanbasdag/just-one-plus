// ─────────────────────────────────────────────────────
// Just One+ — EMOM Setup Ekranı
// "Her" (Every) aralığı + "Tur" (For) sayısı.
// Opsiyonel: Set Ekle, Death By (∞ Yapılabildiği Kadar).
// Toplam = Every × Tur.
// ─────────────────────────────────────────────────────

import 'package:flutter/cupertino.dart';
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

    final hasSets = config.blocks.length > 1;
    final isDeathBy = config.isDeathBy;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: Text(
          hasSets ? '${config.blocks.length} x EMOM' : 'EMOM',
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
        actions: [
          IconButton(
            icon: Icon(CupertinoIcons.chart_bar,
                color: _accent.withValues(alpha: 0.6), size: 22),
            onPressed: () => context.push('${AppRoutes.timerHistory}?mode=emom'),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
              physics: const BouncingScrollPhysics(),
              child: Column(
                children: [
                  // Açıklama
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: _accent.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: _accent.withValues(alpha: 0.12),
                        width: 1,
                      ),
                    ),
                    child: Text(
                      isDeathBy
                          ? 'Her periyotta artan iş yükü.\nDurana kadar devam et.'
                          : 'Her periyodun başında hareketi yap,\nkalan süre dinlenme.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                        color: Colors.white.withValues(alpha: 0.5),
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
                    minimumDuration: const Duration(seconds: 10),
                    onChanged: (d) => notifier.updateBlock(
                      0,
                      block.copyWith(workDuration: d),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // "Tur" (For) — Death By aktifse pasif/gizli
                  if (!isDeathBy)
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
                  if (!isDeathBy) const SizedBox(height: 24),

                  // Toplam süre gösterimi
                  _buildTotalPreview(config),
                  const SizedBox(height: 20),

                  // ── Death By Toggle ──
                  _buildDeathByToggle(isDeathBy, notifier),
                  const SizedBox(height: 16),

                  // ── Opsiyonel Set Bölümü ──
                  if (hasSets) ...[
                    _buildSetsSection(config, notifier),
                    const SizedBox(height: 12),
                  ],

                  // ── Opsiyonel Butonlar ──
                  if (!hasSets && !isDeathBy)
                    _buildOptionalButton(
                      label: 'Set Ekle (Opsiyonel)',
                      icon: Icons.repeat_rounded,
                      onTap: () {
                        notifier.addBlock();
                        notifier.updateRestBetweenBlocks(
                            const Duration(minutes: 2));
                      },
                    ),
                  const SizedBox(height: 16),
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
    final isDeathBy = config.isDeathBy;
    final totalText = isDeathBy ? '∞' : formatDuration(config.totalDuration);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _accent.withValues(alpha: 0.15),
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
              color: Colors.white.withValues(alpha: 0.4),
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

  /// Death By toggle — aktif olunca tur gizlenir, sonsuz döngü.
  Widget _buildDeathByToggle(bool isDeathBy, TimerConfigNotifier notifier) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: isDeathBy
            ? _accent.withValues(alpha: 0.08)
            : AppColors.surfaceHigh,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDeathBy
              ? _accent.withValues(alpha: 0.3)
              : _accent.withValues(alpha: 0.12),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      '∞',
                      style: GoogleFonts.outfit(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: isDeathBy ? _accent : Colors.white.withValues(alpha: 0.4),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Yapılabildiği Kadar (Death By)',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: isDeathBy
                            ? Colors.white.withValues(alpha: 0.8)
                            : Colors.white.withValues(alpha: 0.5),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  'Durana kadar devam et',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w400,
                    color: Colors.white.withValues(alpha: 0.3),
                  ),
                ),
              ],
            ),
          ),
          CupertinoSwitch(
            value: isDeathBy,
            activeTrackColor: _accent,
            onChanged: (val) => notifier.toggleDeathBy(val),
          ),
        ],
      ),
    );
  }

  /// Set eklendikten sonra: set sayısı, setler arası dinlenme, set silme
  Widget _buildSetsSection(TimerConfig config, TimerConfigNotifier notifier) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _accent.withValues(alpha: 0.15), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.repeat_rounded, color: _accent, size: 18),
              const SizedBox(width: 8),
              Text(
                'Setler',
                style: GoogleFonts.outfit(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: Colors.white.withValues(alpha: 0.8),
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () {
                  while (config.blocks.length > 1) {
                    notifier.removeBlock(config.blocks.length - 1);
                  }
                  notifier.updateRestBetweenBlocks(Duration.zero);
                },
                child: Icon(
                  Icons.close_rounded,
                  color: Colors.white.withValues(alpha: 0.4),
                  size: 20,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          NumberPickerTile(
            label: 'Set Sayısı',
            value: config.blocks.length,
            accentColor: _accent,
            onChanged: (v) {
              final current = config.blocks.length;
              if (v > current) {
                for (int i = 0; i < v - current; i++) {
                  notifier.addBlock();
                }
              } else if (v < current && v >= 1) {
                for (int i = 0; i < current - v; i++) {
                  notifier.removeBlock(config.blocks.length - 1);
                }
              }
            },
            maxValue: 20,
          ),
          const SizedBox(height: 12),
          TimerPickerTile(
            label: 'Setler Arası Dinlenme',
            value: config.restBetweenBlocks,
            accentColor: Colors.white.withValues(alpha: 0.5),
            onChanged: (d) => notifier.updateRestBetweenBlocks(d),
          ),
        ],
      ),
    );
  }

  /// Opsiyonel özellik ekleme butonu.
  Widget _buildOptionalButton({
    required String label,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        height: 52,
        decoration: BoxDecoration(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: _accent.withValues(alpha: 0.2),
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: _accent.withValues(alpha: 0.7), size: 18),
            const SizedBox(width: 8),
            Text(
              '+ $label',
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: _accent.withValues(alpha: 0.7),
                letterSpacing: 0.2,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStartButton(BuildContext context, TimerConfig config) {
    final isDeathBy = config.isDeathBy;
    final totalText = isDeathBy ? '∞' : formatDuration(config.totalDuration);

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      decoration: BoxDecoration(
        color: AppColors.background,
        border: Border(
          top: BorderSide(
            color: _accent.withValues(alpha: 0.1),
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
                color: _accent.withValues(alpha: 0.3),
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
                  color: Colors.white.withValues(alpha: 0.7),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
