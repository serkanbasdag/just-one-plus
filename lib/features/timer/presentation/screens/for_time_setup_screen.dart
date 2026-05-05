// ─────────────────────────────────────────────────────
// Just One+ — FOR TIME Setup Ekranı
// Zaman Sınırı (Time Cap) + Tur seçimi.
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

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: Text(
          'FOR TIME',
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
                      'Belirlenen hareketi mümkün olan en kısa\nsürede tamamla.',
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
                  _buildTimeCapToggle(
                    context,
                    hasTimeCap,
                    block,
                    notifier,
                  ),
                  const SizedBox(height: 16),

                  // Time Cap süresi (aktifse)
                  if (hasTimeCap)
                    TimerPickerTile(
                      label: 'Zaman Sınırı',
                      value: block.workDuration,
                      accentColor: _accent,
                      onChanged: (d) => notifier.updateBlock(
                        0,
                        block.copyWith(workDuration: d),
                      ),
                    ),
                ],
              ),
            ),
          ),
          _buildStartButton(context, config, hasTimeCap),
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
          color: _accent.withOpacity(0.2),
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
                  color: Colors.white.withOpacity(0.7),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                hasTimeCap ? 'Aktif' : 'Sınırsız',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                  color: hasTimeCap
                      ? _accent.withOpacity(0.7)
                      : Colors.white.withOpacity(0.3),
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

  Widget _buildStartButton(
      BuildContext context, TimerConfig config, bool hasTimeCap) {
    final totalText = hasTimeCap
        ? formatDuration(config.totalDuration)
        : 'Sınırsız';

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
