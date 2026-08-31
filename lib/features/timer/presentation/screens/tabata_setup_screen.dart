// ─────────────────────────────────────────────────────
// Just One+ — TABATA Setup Ekranı
// Tur, Çalışma, Dinlenme + opsiyonel set ekleme.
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
import '../widgets/timer_block_card.dart';

/// TABATA konfigürasyon ekranı — Yeşil tema.
class TabataSetupScreen extends ConsumerWidget {
  const TabataSetupScreen({super.key});

  static const _mode = TimerMode.tabata;
  Color get _accent => _mode.accentColor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(timerConfigProvider(_mode));
    final notifier = ref.read(timerConfigProvider(_mode).notifier);

    final title = config.blocks.length > 1
        ? '${config.blocks.length} x TABATA'
        : 'TABATA';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: Text(
          title,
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
            onPressed: () => context.push('${AppRoutes.timerHistory}?mode=tabata'),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
              physics: const BouncingScrollPhysics(),
              itemCount: config.blocks.length + 1 + (config.blocks.length > 1 ? 1 : 0),
              itemBuilder: (context, listIndex) {
                // Setler arası dinlenme — son bloktan sonra, "Ekle" butonundan önce
                if (config.blocks.length > 1 && listIndex == config.blocks.length) {
                  return _buildRestBetweenSets(config, notifier);
                }

                // "+ Set Ekle" butonu
                final addButtonIndex = config.blocks.length > 1
                    ? config.blocks.length + 1
                    : config.blocks.length;
                if (listIndex == addButtonIndex) {
                  return _buildAddButton(notifier);
                }

                // Blok kartı
                return _buildBlockCard(
                  context,
                  config.blocks[listIndex],
                  listIndex,
                  config.blocks.length,
                  notifier,
                );
              },
            ),
          ),
          _buildStartButton(context, config),
        ],
      ),
    );
  }

  Widget _buildBlockCard(
    BuildContext context,
    TimerBlock block,
    int index,
    int totalBlocks,
    TimerConfigNotifier notifier,
  ) {
    return TimerBlockCard(
      blockIndex: index,
      totalBlocks: totalBlocks,
      accentColor: _accent,
      title: totalBlocks > 1 ? 'Set ${index + 1}' : 'TABATA',
      onDelete: () => notifier.removeBlock(index),
      children: [
        // Tur sayısı
        NumberPickerTile(
          label: 'Tur',
          value: block.rounds,
          accentColor: _accent,
          onChanged: (v) => notifier.updateBlock(
            index,
            block.copyWith(rounds: v),
          ),
          maxValue: 50,
        ),
        const SizedBox(height: 12),
        // Çalışma süresi
        TimerPickerTile(
          label: 'Çalışma',
          value: block.workDuration,
          accentColor: _accent,
          minimumDuration: const Duration(seconds: 10),
          onChanged: (d) => notifier.updateBlock(
            index,
            block.copyWith(workDuration: d),
          ),
        ),
        const SizedBox(height: 12),
        // Dinlenme süresi
        TimerPickerTile(
          label: 'Dinlenme',
          value: block.restDuration,
          accentColor: Colors.white.withValues(alpha: 0.5),
          onChanged: (d) => notifier.updateBlock(
            index,
            block.copyWith(restDuration: d),
          ),
        ),
      ],
    );
  }

  Widget _buildRestBetweenSets(TimerConfig config, TimerConfigNotifier notifier) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TimerPickerTile(
        label: 'Setler Arası Dinlenme',
        value: config.restBetweenBlocks,
        accentColor: Colors.white.withValues(alpha: 0.5),
        onChanged: (d) => notifier.updateRestBetweenBlocks(d),
      ),
    );
  }

  Widget _buildAddButton(TimerConfigNotifier notifier) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: GestureDetector(
        onTap: () => notifier.addBlock(),
        child: Container(
          height: 56,
          decoration: BoxDecoration(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: _accent.withValues(alpha: 0.3),
              width: 1.5,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.add_rounded, color: _accent, size: 22),
              const SizedBox(width: 8),
              Text(
                'Set Ekle (Opsiyonel)',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: _accent,
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ),
        ),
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
            color: _accent.withValues(alpha: 0.1),
            width: 1,
          ),
        ),
      ),
      child: GestureDetector(
        onTap: () {
          debugPrint('TABATA Config: $config');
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
