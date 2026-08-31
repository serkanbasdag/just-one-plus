// ─────────────────────────────────────────────────────
// Just One+ — Timer Stats Row Widget
// Timer türüne göre dinamik 3 sütunlu istatistik kartı.
// Mevcut WorkoutSummary _buildStatsCard() tasarımını takip eder.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../domain/models/timer_summary_data.dart';

/// Timer türüne göre 3 sütunlu glassmorphism istatistik kartı.
///
/// Mevcut [WorkoutSummaryScreen._buildStatsCard] ile birebir tutarlı
/// tasarım dili kullanır: `Colors.white.withValues(alpha: 0.06)` bg,
/// `BorderRadius.circular(16)`, büyük rakam + küçük etiket.
class TimerStatsRow extends StatelessWidget {
  final TimerSummaryData data;

  /// Gösterilecek kalori değeri (tahmini veya kullanıcı girişi).
  final int? displayCalories;

  const TimerStatsRow({
    super.key,
    required this.data,
    this.displayCalories,
  });

  @override
  Widget build(BuildContext context) {
    final items = _resolveItems();

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(vertical: 20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: _buildColumns(items),
      ),
    );
  }

  /// Timer türüne göre 3 sütun verisini belirler.
  List<_StatItem> _resolveItems() {
    final calText = displayCalories != null ? '$displayCalories' : '-';

    return switch (data) {
      AmrapSummaryData(:final averageRoundSeconds) => [
          _StatItem('KALORİ', calText, const Color(0xFF00E5BF)),
          _StatItem('SÜRE', data.formattedDuration, const Color(0xFFE53935)),
          _StatItem('ORT/TUR', '${averageRoundSeconds.toStringAsFixed(1)}s', Colors.white),
        ],
      ForTimeSummaryData(:final timeCapUsagePercent, :final roundCount) => [
          _StatItem('KALORİ', calText, const Color(0xFF00E5BF)),
          _StatItem('TUR', '$roundCount', const Color(0xFFE53935)),
          _StatItem(
            'CAP %',
            timeCapUsagePercent != null
                ? '${timeCapUsagePercent.toStringAsFixed(0)}%'
                : '∞',
            Colors.white,
          ),
        ],
      EmomSummaryData(:final skippedRounds, :final completionPercent) => [
          _StatItem('KALORİ', calText, const Color(0xFF00E5BF)),
          _StatItem('SÜRE', data.formattedDuration, const Color(0xFFE53935)),
          _StatItem(
            skippedRounds > 0 ? 'ATLANAN' : 'BAŞARI',
            skippedRounds > 0 ? '$skippedRounds' : '%$completionPercent',
            skippedRounds > 0 ? const Color(0xFFFFC107) : Colors.white,
          ),
        ],
      TabataSummaryData(:final totalSets, :final roundsPerSet) => [
          _StatItem('KALORİ', calText, const Color(0xFF00E5BF)),
          _StatItem('SÜRE', data.formattedDuration, const Color(0xFFE53935)),
          _StatItem('SET×TUR', '$totalSets×$roundsPerSet', Colors.white),
        ],
    };
  }

  List<Widget> _buildColumns(List<_StatItem> items) {
    final widgets = <Widget>[];
    for (int i = 0; i < items.length; i++) {
      if (i > 0) widgets.add(_verticalDivider());
      widgets.add(_buildStatColumn(items[i]));
    }
    return widgets;
  }

  Widget _buildStatColumn(_StatItem item) {
    return Expanded(
      child: Column(
        children: [
          Text(
            item.value,
            style: GoogleFonts.outfit(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: item.color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            item.label,
            style: GoogleFonts.inter(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: Colors.white.withValues(alpha: 0.35),
              letterSpacing: 1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _verticalDivider() {
    return Container(
      width: 1,
      height: 36,
      color: Colors.white.withValues(alpha: 0.08),
    );
  }
}

/// İç veri sınıfı — stats sütun bilgisi.
class _StatItem {
  final String label;
  final String value;
  final Color color;

  const _StatItem(this.label, this.value, this.color);
}
