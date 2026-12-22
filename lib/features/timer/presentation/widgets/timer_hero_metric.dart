// ─────────────────────────────────────────────────────
// Just One+ — Timer Hero Metric Widget
// Timer türüne göre dinamik hero metrik gösterimi.
// Sealed class pattern matching ile her mod ayrı UI alır.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../domain/models/timer_mode.dart';
import '../../domain/models/timer_summary_data.dart';

/// Timer türüne göre hero metrik widget'ını oluşturur.
///
/// - AMRAP → Büyük tur sayısı
/// - FOR TIME → Bitirme süresi + time cap bar
/// - EMOM → Tamamlama ring'i (X/Y)
/// - TABATA → Work/Rest stacked bar (hero olarak)
class TimerHeroMetric extends StatelessWidget {
  final TimerSummaryData data;

  const TimerHeroMetric({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    return switch (data) {
      AmrapSummaryData() => _AmrapHero(data: data as AmrapSummaryData),
      ForTimeSummaryData() => _ForTimeHero(data: data as ForTimeSummaryData),
      EmomSummaryData() => _EmomHero(data: data as EmomSummaryData),
      TabataSummaryData() => _TabataHero(data: data as TabataSummaryData),
    };
  }
}

// ═══════════════════════════════════════════════════
// AMRAP HERO — Büyük tur sayısı
// ═══════════════════════════════════════════════════

class _AmrapHero extends StatelessWidget {
  final AmrapSummaryData data;
  const _AmrapHero({required this.data});

  @override
  Widget build(BuildContext context) {
    final accent = data.mode.accentColor;
    return Column(children: [
      // Büyük tur sayısı
      Text(
        '${data.roundCount}',
        style: GoogleFonts.outfit(
          fontSize: 72,
          fontWeight: FontWeight.w900,
          color: accent,
          height: 1.0,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        'TUR',
        style: GoogleFonts.inter(
          fontSize: 14,
          fontWeight: FontWeight.w800,
          color: accent.withValues(alpha: 0.7),
          letterSpacing: 4,
        ),
      ),
      const SizedBox(height: 16),

      // En hızlı / En yavaş satırı
      if (data.fastestRound != null && data.slowestRound != null)
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _miniStat(
              icon: Icons.bolt_rounded,
              label: 'En Hızlı',
              value: data.formattedFastest!,
              color: const Color(0xFF66BB6A),
            ),
            Container(
              width: 1,
              height: 28,
              margin: const EdgeInsets.symmetric(horizontal: 20),
              color: Colors.white.withValues(alpha: 0.08),
            ),
            _miniStat(
              icon: Icons.hourglass_bottom_rounded,
              label: 'En Yavaş',
              value: data.formattedSlowest!,
              color: const Color(0xFFEF5350),
            ),
          ],
        ),
    ]);
  }

  Widget _miniStat({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Row(children: [
      Icon(icon, size: 16, color: color),
      const SizedBox(width: 6),
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: GoogleFonts.outfit(
            fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white)),
          Text(label, style: GoogleFonts.inter(
            fontSize: 10, fontWeight: FontWeight.w500,
            color: Colors.white.withValues(alpha: 0.4))),
        ],
      ),
    ]);
  }
}

// ═══════════════════════════════════════════════════
// FOR TIME HERO — Bitirme süresi + time cap bar
// ═══════════════════════════════════════════════════

class _ForTimeHero extends StatelessWidget {
  final ForTimeSummaryData data;
  const _ForTimeHero({required this.data});

  @override
  Widget build(BuildContext context) {
    final accent = data.mode.accentColor;
    return Column(children: [
      // Büyük süre
      Text(
        data.formattedDuration,
        style: GoogleFonts.outfit(
          fontSize: 56,
          fontWeight: FontWeight.w900,
          color: accent,
          height: 1.0,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        'BİTİRME SÜRESİ',
        style: GoogleFonts.inter(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: accent.withValues(alpha: 0.7),
          letterSpacing: 3,
        ),
      ),

      // Time cap progress bar
      if (data.hasTimeCap) ...[
        const SizedBox(height: 20),
        _timeCapBar(accent),
      ],
    ]);
  }

  Widget _timeCapBar(Color accent) {
    final usage = (data.timeCapUsagePercent ?? 0) / 100;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(children: [
        // Yüzde etiketi
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Time Cap Kullanımı',
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Colors.white.withValues(alpha: 0.4),
              ),
            ),
            Text(
              '%${data.timeCapUsagePercent?.toStringAsFixed(0) ?? '0'}',
              style: GoogleFonts.outfit(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: accent,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        // Progress bar
        Container(
          height: 10,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(5),
          ),
          child: FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: usage.clamp(0.0, 1.0),
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [accent, accent.withValues(alpha: 0.6)],
                ),
                borderRadius: BorderRadius.circular(5),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        // Alt metinler
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              data.formattedDuration,
              style: GoogleFonts.inter(
                fontSize: 10,
                fontWeight: FontWeight.w500,
                color: Colors.white.withValues(alpha: 0.3),
              ),
            ),
            if (data.formattedRemaining != null)
              Text(
                '${data.formattedRemaining} kaldı',
                style: GoogleFonts.inter(
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                  color: Colors.white.withValues(alpha: 0.3),
                ),
              ),
          ],
        ),
      ]),
    );
  }
}

// ═══════════════════════════════════════════════════
// EMOM HERO — Tamamlama ring'i
// ═══════════════════════════════════════════════════

class _EmomHero extends StatelessWidget {
  final EmomSummaryData data;
  const _EmomHero({required this.data});

  @override
  Widget build(BuildContext context) {
    final accent = data.mode.accentColor;
    return Column(children: [
      // Ring + merkez metin
      SizedBox(
        width: 140,
        height: 140,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Arka plan ring
            SizedBox(
              width: 140,
              height: 140,
              child: CircularProgressIndicator(
                value: 1.0,
                strokeWidth: 8,
                backgroundColor: Colors.transparent,
                valueColor: AlwaysStoppedAnimation(
                  Colors.white.withValues(alpha: 0.06),
                ),
              ),
            ),
            // İlerleme ring
            SizedBox(
              width: 140,
              height: 140,
              child: CircularProgressIndicator(
                value: data.completionRatio,
                strokeWidth: 8,
                strokeCap: StrokeCap.round,
                backgroundColor: Colors.transparent,
                valueColor: AlwaysStoppedAnimation(accent),
              ),
            ),
            // Merkez metin
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  data.formattedCompletion,
                  style: GoogleFonts.outfit(
                    fontSize: 32,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    height: 1.0,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  data.isDeathBy ? 'DEATH BY' : 'TUR',
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: accent.withValues(alpha: 0.7),
                    letterSpacing: 2,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),

      // Atlanan tur bilgisi
      if (data.skippedRounds > 0) ...[
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xFFFFC107).withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: const Color(0xFFFFC107).withValues(alpha: 0.2),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.skip_next_rounded,
                  size: 16, color: Color(0xFFFFC107)),
              const SizedBox(width: 4),
              Text(
                '${data.skippedRounds} tur atlandı',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFFFFC107),
                ),
              ),
            ],
          ),
        ),
      ],
    ]);
  }
}

// ═══════════════════════════════════════════════════
// TABATA HERO — Work/Rest bilgi + büyük set sayısı
// ═══════════════════════════════════════════════════

class _TabataHero extends StatelessWidget {
  final TabataSummaryData data;
  const _TabataHero({required this.data});

  @override
  Widget build(BuildContext context) {
    final accent = data.mode.accentColor;
    return Column(children: [
      // Büyük set × tur
      Text(
        data.formattedSetsRounds,
        style: GoogleFonts.outfit(
          fontSize: 42,
          fontWeight: FontWeight.w900,
          color: accent,
          height: 1.0,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        data.formattedWorkRest,
        style: GoogleFonts.inter(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: Colors.white.withValues(alpha: 0.5),
        ),
      ),
      const SizedBox(height: 4),
      Text(
        '%${data.workPercent} Aktif Çalışma',
        style: GoogleFonts.inter(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: accent.withValues(alpha: 0.8),
        ),
      ),
    ]);
  }
}
