// ─────────────────────────────────────────────────────
// Just One+ — FOR TIME Setup Ekranı
// Zaman Sınırı (Time Cap) + Tur seçimi.
// Opsiyonel: Set Ekle, Aralık Sinyali.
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

/// FOR TIME konfigürasyon ekranı — Mavi tema.
class ForTimeSetupScreen extends ConsumerWidget {
  const ForTimeSetupScreen({super.key});

  static const _mode = TimerMode.forTime;
  Color get _accent => _mode.accentColor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(timerConfigProvider(_mode));
    final notifier = ref.read(timerConfigProvider(_mode).notifier);
    final block = config.blocks.isNotEmpty
        ? config.blocks.first
        : const TimerBlock(workDuration: Duration.zero, rounds: 1);

    final hasTimeCap = block.workDuration > Duration.zero;
    final hasSets = config.blocks.length > 1;
    final hasInterval = config.intervalSignal != null;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: Text(
          hasSets ? '${config.blocks.length} x FOR TIME' : 'FOR TIME',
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
            onPressed: () => context.push('${AppRoutes.timerHistory}?mode=forTime'),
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
                      'Belirlenen hareketi mümkün olan en kısa\nsürede tamamla.',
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

                  // Tur sayısı
                  NumberPickerTile(
                    label: 'Tur',
                    value: block.rounds,
                    accentColor: _accent,
                    onChanged: (v) => notifier.updateBlock(
                      0,
                      block.copyWith(rounds: v),
                    ),
                    maxValue: 50,
                  ),
                  const SizedBox(height: 16),

                  // Zaman Sınırı toggle
                  _buildTimeCapToggle(context, hasTimeCap, block, notifier),
                  const SizedBox(height: 16),

                  // Time Cap süresi (aktifse)
                  if (hasTimeCap) ...[
                    TimerPickerTile(
                      label: 'Zaman Sınırı',
                      value: block.workDuration,
                      accentColor: _accent,
                      minimumDuration: const Duration(seconds: 10),
                      onChanged: (d) => notifier.updateBlock(
                        0,
                        block.copyWith(workDuration: d),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // ── Opsiyonel Set Bölümü ──
                  if (hasSets) ...[
                    _buildSetsSection(config, notifier),
                    const SizedBox(height: 12),
                  ],

                  // ── Opsiyonel Aralık Sinyali Bölümü ──
                  if (hasInterval) ...[
                    _buildIntervalSection(config, notifier),
                    const SizedBox(height: 12),
                  ],

                  // ── Opsiyonel Butonlar ──
                  const SizedBox(height: 8),
                  if (!hasSets) _buildOptionalButton(
                    label: 'Set Ekle (Opsiyonel)',
                    icon: Icons.repeat_rounded,
                    onTap: () {
                      notifier.addBlock();
                      notifier.updateRestBetweenBlocks(
                          const Duration(minutes: 2));
                    },
                  ),
                  if (!hasSets) const SizedBox(height: 12),
                  if (!hasInterval) _buildOptionalButton(
                    label: 'Aralık Sinyali (Opsiyonel)',
                    icon: Icons.notifications_active_rounded,
                    onTap: () {
                      notifier.updateIntervalSignal(
                          const Duration(minutes: 1, seconds: 30));
                    },
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
          _buildStartButton(context, config, hasTimeCap),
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
                  // Tüm ekstra setleri sil, sadece ilk bloğu bırak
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

  /// Aralık sinyali bölümü
  Widget _buildIntervalSection(
      TimerConfig config, TimerConfigNotifier notifier) {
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
              Icon(Icons.notifications_active_rounded,
                  color: _accent, size: 18),
              const SizedBox(width: 8),
              Text(
                'Aralık Sinyali',
                style: GoogleFonts.outfit(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: Colors.white.withValues(alpha: 0.8),
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () => notifier.updateIntervalSignal(null),
                child: Icon(
                  Icons.close_rounded,
                  color: Colors.white.withValues(alpha: 0.4),
                  size: 20,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TimerPickerTile(
            label: 'Her',
            value: config.intervalSignal ?? Duration.zero,
            accentColor: _accent,
            onChanged: (d) => notifier.updateIntervalSignal(d),
          ),
        ],
      ),
    );
  }

  Widget _buildTimeCapToggle(
    BuildContext context,
    bool hasTimeCap,
    TimerBlock block,
    TimerConfigNotifier notifier,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.surfaceHigh,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _accent.withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Zaman Sınırı',
                style: GoogleFonts.inter(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: Colors.white.withValues(alpha: 0.7),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                hasTimeCap ? 'Aktif' : 'Sınırsız',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                  color: hasTimeCap
                      ? _accent.withValues(alpha: 0.7)
                      : Colors.white.withValues(alpha: 0.3),
                ),
              ),
            ],
          ),
          CupertinoSwitch(
            value: hasTimeCap,
            activeTrackColor: _accent,
            onChanged: (val) {
              if (val) {
                notifier.updateBlock(
                  0,
                  block.copyWith(workDuration: const Duration(minutes: 10)),
                );
              } else {
                notifier.updateBlock(
                  0,
                  block.copyWith(workDuration: Duration.zero),
                );
              }
            },
          ),
        ],
      ),
    );
  }

  /// Opsiyonel özellik ekleme butonu (dashed border stili).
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

  Widget _buildStartButton(
      BuildContext context, TimerConfig config, bool hasTimeCap) {
    String totalText;
    if (!hasTimeCap) {
      totalText = 'Sınırsız';
    } else {
      totalText = formatDuration(config.totalDuration);
    }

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
          debugPrint('FOR TIME Config: $config');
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
