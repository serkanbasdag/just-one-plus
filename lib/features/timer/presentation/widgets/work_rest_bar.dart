// ─────────────────────────────────────────────────────
// Just One+ — Work/Rest Bar Widget
// EMOM & TABATA için Horizontal Stacked Bar.
// Aktif çalışma vs dinlenme oranını görselleştirir.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../domain/models/timer_mode.dart';
import '../../domain/models/timer_summary_data.dart';

/// EMOM & TABATA için yatay çalışma/dinlenme oranı çubuğu.
///
/// Sol taraf accent renkte (work), sağ taraf gri (rest).
/// Üstte yüzde etiketi, altta süre detayları.
class WorkRestBar extends StatelessWidget {
  final TimerSummaryData data;

  const WorkRestBar({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    // Sadece EMOM ve TABATA için gösterilir
    final (workSec, restSec, workLabel, restLabel) = _resolve();
    if (workSec == 0 && restSec == 0) return const SizedBox.shrink();

    final total = workSec + restSec;
    final workRatio = total > 0 ? workSec / total : 0.0;
    final workPercent = (workRatio * 100).round();
    final accent = data.mode.accentColor;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Üst etiket
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Aktif Çalışma',
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Colors.white.withValues(alpha: 0.4),
                ),
              ),
              Text(
                '%$workPercent',
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Stacked bar
          Container(
            height: 14,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(7),
            ),
            child: Row(children: [
              // Work segment
              Expanded(
                flex: (workRatio * 100).round().clamp(1, 100),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [accent, accent.withValues(alpha: 0.7)],
                    ),
                  ),
                ),
              ),
              // Rest segment
              if (workPercent < 100)
                Expanded(
                  flex: (100 - workPercent).clamp(1, 100),
                  child: Container(
                    color: Colors.white.withValues(alpha: 0.08),
                  ),
                ),
            ]),
          ),
          const SizedBox(height: 8),

          // Alt etiketler
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  workLabel,
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: Colors.white.withValues(alpha: 0.5),
                  ),
                ),
              ]),
              Row(children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  restLabel,
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: Colors.white.withValues(alpha: 0.35),
                  ),
                ),
              ]),
            ],
          ),
        ],
      ),
    );
  }

  /// Timer türüne göre work/rest sürelerini çözümler.
  (int workSec, int restSec, String workLabel, String restLabel) _resolve() {
    return switch (data) {
      TabataSummaryData(:final totalWorkTime, :final totalRestTime, :final config) => (
          totalWorkTime.inSeconds,
          totalRestTime.inSeconds,
          '${config.blocks.isNotEmpty ? config.blocks.first.workDuration.inSeconds : 0}s Çalışma',
          '${config.blocks.isNotEmpty ? config.blocks.first.restDuration.inSeconds : 0}s Dinlenme',
        ),
      EmomSummaryData(:final config) => () {
          // EMOM: Her dakikanın çalışma süresi bilinmez, ama config'den tahmin
          // work = dakika × tur sayısı (toplam), rest = 0 (EMOM'da explicit rest yok)
          final totalWork = config.blocks.fold<int>(
            0,
            (sum, b) => sum + b.workDuration.inSeconds * b.rounds,
          );
          final totalRest = config.blocks.fold<int>(
            0,
            (sum, b) => sum + b.restDuration.inSeconds * (b.rounds > 0 ? b.rounds - 1 : 0),
          );
          return (
            totalWork,
            totalRest,
            '${config.blocks.isNotEmpty ? config.blocks.first.workDuration.inSeconds : 0}s/dk',
            totalRest > 0 ? 'Dinlenme' : 'Sürekli',
          );
        }(),
      _ => (0, 0, '', ''),
    };
  }
}
