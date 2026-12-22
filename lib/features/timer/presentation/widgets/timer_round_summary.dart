// ─────────────────────────────────────────────────────
// Just One+ — Timer Round Summary Widget
// Tree-structured round detail gösterimi.
// active_timer_screen'den extracted — reusable widget.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/theme/app_colors.dart';
import '../../domain/models/round_log.dart';

/// Tree-structured antrenman özeti.
///
/// Round log'ları blok etiketine göre gruplar,
/// delta analizini (tur-tur süre farkı) gösterir.
///
/// Hem [TimerSummaryScreen] hem de [ActiveTimerScreen]
/// tarafından kullanılır.
class TimerRoundSummary extends StatelessWidget {
  final List<RoundLog> logs;
  final Color accent;
  final double averageRoundSeconds;

  const TimerRoundSummary({
    super.key,
    required this.logs,
    required this.accent,
    required this.averageRoundSeconds,
  });

  @override
  Widget build(BuildContext context) {
    if (logs.isEmpty) return const SizedBox.shrink();

    // Logları blockLabel'a göre grupla
    final groups = <String, List<RoundLog>>{};
    for (final log in logs) {
      final key = log.blockLabel ?? 'Genel';
      groups.putIfAbsent(key, () => []);
      groups[key]!.add(log);
    }

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Column(children: [
        // Başlık
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.06),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(13)),
          ),
          child: Row(children: [
            Icon(Icons.analytics_outlined, color: accent, size: 18),
            const SizedBox(width: 8),
            Text('Antrenman Özeti', style: GoogleFonts.outfit(
              fontSize: 15, fontWeight: FontWeight.w700,
              color: Colors.white.withValues(alpha: 0.8))),
          ]),
        ),

        // Grup bazlı tree
        ...groups.entries.map((entry) =>
          _buildGroup(entry.key, entry.value, groups.length > 1)),

        // Genel ortalama
        if (logs.length > 1) ...[
          const Divider(color: AppColors.divider, height: 1),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(children: [
              const SizedBox(width: 24),
              Expanded(child: Text('Ortalama', style: GoogleFonts.inter(
                fontSize: 13, fontWeight: FontWeight.w700,
                color: Colors.white.withValues(alpha: 0.5)))),
              SizedBox(width: 56, child: Text(
                '${averageRoundSeconds.toStringAsFixed(1)}s',
                textAlign: TextAlign.right, style: GoogleFonts.outfit(
                  fontSize: 13, fontWeight: FontWeight.w700, color: accent),
              )),
              const SizedBox(width: 56),
            ]),
          ),
        ],
      ]),
    );
  }

  Widget _buildGroup(String title, List<RoundLog> groupLogs, bool showHeader) {
    return Column(children: [
      // Grup başlık (birden fazla grup varsa göster)
      if (showHeader) ...[
        const Divider(color: AppColors.divider, height: 1),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          color: accent.withValues(alpha: 0.04),
          child: Text(title, style: GoogleFonts.outfit(
            fontSize: 13, fontWeight: FontWeight.w700,
            color: accent, letterSpacing: 0.5)),
        ),
      ],
      // Sütun başlıkları
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        color: Colors.white.withValues(alpha: 0.02),
        child: Row(children: [
          SizedBox(width: 24, child: Text('#', style: _hdr(), textAlign: TextAlign.center)),
          const SizedBox(width: 8),
          Expanded(child: Text('Tur', style: _hdr())),
          SizedBox(width: 56, child: Text('Süre', style: _hdr(), textAlign: TextAlign.right)),
          SizedBox(width: 56, child: Text('Δ', style: _hdr(), textAlign: TextAlign.right)),
        ]),
      ),
      const Divider(color: AppColors.divider, height: 1),
      // Satırlar — delta aynı grup içinde hesaplanır
      ...List.generate(groupLogs.length, (i) {
        final log = groupLogs[i];
        final prev = i > 0 ? groupLogs[i - 1] : null;
        return _logRow(log, prev, i);
      }),
    ]);
  }

  Widget _logRow(RoundLog log, RoundLog? prev, int i) {
    String dt = '';
    Color dc = Colors.white.withValues(alpha: 0.3);
    if (prev != null) {
      final d = (log.splitTime - prev.splitTime).inSeconds;
      if (d > 0) { dt = '+${d}s'; dc = const Color(0xFFEF5350); }
      else if (d < 0) { dt = '${d}s'; dc = const Color(0xFF66BB6A); }
      else { dt = '0s'; }
    }
    final displayIndex = i + 1;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      color: i.isEven ? Colors.transparent : Colors.white.withValues(alpha: 0.015),
      child: Row(children: [
        SizedBox(width: 24, child: Text('$displayIndex', textAlign: TextAlign.center,
          style: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.w600,
            color: Colors.white.withValues(alpha: log.wasSkipped ? 0.2 : 0.4)))),
        const SizedBox(width: 8),
        Expanded(child: Row(children: [
          Flexible(child: Text(log.label, overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              fontSize: 13, fontWeight: FontWeight.w500,
              color: Colors.white.withValues(alpha: log.wasSkipped ? 0.3 : 0.7),
              decoration: log.wasSkipped ? TextDecoration.lineThrough : null,
              decorationColor: Colors.white.withValues(alpha: 0.3),
            ))),
          if (log.wasSkipped) ...[
            const SizedBox(width: 4),
            Text('GEÇ', style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w700,
              color: const Color(0xFFFFC107))),
          ],
        ])),
        SizedBox(width: 56, child: Text(_fmtSplit(log.splitTime), textAlign: TextAlign.right,
          style: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.w600,
            color: log.wasSkipped ? accent.withValues(alpha: 0.3) : accent))),
        SizedBox(width: 56, child: Text(dt, textAlign: TextAlign.right,
          style: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.w700, color: dc))),
      ]),
    );
  }

  TextStyle _hdr() => GoogleFonts.inter(
    fontSize: 11, fontWeight: FontWeight.w600,
    color: Colors.white.withValues(alpha: 0.3), letterSpacing: 0.5);

  /// Split süresini okunabilir formata çevirir.
  String _fmtSplit(Duration d) {
    final m = d.inMinutes.remainder(60);
    final s = d.inSeconds.remainder(60);
    return m > 0 ? '${m}dk ${s}s' : '${s}s';
  }
}
