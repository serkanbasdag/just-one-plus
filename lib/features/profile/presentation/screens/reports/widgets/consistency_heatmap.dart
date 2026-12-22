// ─────────────────────────────────────────────────────
// Just One+ — Consistency Heatmap (GitHub-style)
// Son N aylık antrenman günlerini kare grid olarak gösterir.
// CustomPaint ile yüksek performanslı render.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../providers/reports_provider.dart';
import '../../../../data/reports/reports_models.dart';

class ConsistencyHeatmap extends ConsumerWidget {
  final int monthsToShow;
  const ConsistencyHeatmap({super.key, this.monthsToShow = 3});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final heatmapAsync = ref.watch(
      workoutHeatmapProvider(DateTime.now().year),
    );

    return heatmapAsync.when(
      loading: () => _shimmerCard(),
      error: (_, __) => const SizedBox.shrink(),
      data: (heatmap) => _buildCard(heatmap),
    );
  }

  Widget _buildCard(HeatmapData data) {
    final now = DateTime.now();
    final startDate = DateTime(now.year, now.month - monthsToShow + 1, 1);

    // Aktif gün sayısı hesapla
    int activeDays = 0;
    data.dateCounts.forEach((date, count) {
      if (!date.isBefore(startDate) && count > 0) activeDays++;
    });

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF141414),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.06),
          width: 0.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Başlık ──
          Row(
            children: [
              Icon(
                Icons.local_fire_department_rounded,
                size: 16,
                color: const Color(0xFF39D353).withValues(alpha: 0.7),
              ),
              const SizedBox(width: 8),
              Text(
                'ANTRENMAN TAKVİMİ',
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Colors.white.withValues(alpha: 0.4),
                  letterSpacing: 1.0,
                ),
              ),
              const Spacer(),
              Text(
                '$activeDays aktif gün',
                style: GoogleFonts.inter(
                  fontSize: 10,
                  color: Colors.white.withValues(alpha: 0.25),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // ── Heatmap Grid ──
          SizedBox(
            height: 7 * 14.0, // 7 gün × (cellSize + gap)
            child: LayoutBuilder(
              builder: (context, constraints) {
                return CustomPaint(
                  size: Size(constraints.maxWidth, 7 * 14.0),
                  painter: _HeatmapPainter(
                    data: data,
                    startDate: startDate,
                    endDate: now,
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 10),

          // ── Alt: Ay etiketleri + Renk skalası ──
          Row(
            children: [
              // Ay etiketleri
              ...List.generate(monthsToShow, (i) {
                final month = DateTime(now.year, now.month - monthsToShow + 1 + i, 1);
                const aylar = ['', 'Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz',
                  'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara'];
                return Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Text(
                    aylar[month.month],
                    style: GoogleFonts.inter(
                      fontSize: 9,
                      color: Colors.white.withValues(alpha: 0.25),
                    ),
                  ),
                );
              }),
              const Spacer(),
              // Renk skalası
              Text(
                'Az',
                style: GoogleFonts.inter(
                  fontSize: 8,
                  color: Colors.white.withValues(alpha: 0.2),
                ),
              ),
              const SizedBox(width: 4),
              ...[
                const Color(0xFF1A1A1A),
                const Color(0xFF0E4429),
                const Color(0xFF006D32),
                const Color(0xFF26A641),
                const Color(0xFF39D353),
              ].map((c) => Container(
                width: 10, height: 10,
                margin: const EdgeInsets.only(right: 2),
                decoration: BoxDecoration(
                  color: c,
                  borderRadius: BorderRadius.circular(2),
                ),
              )),
              const SizedBox(width: 2),
              Text(
                'Çok',
                style: GoogleFonts.inter(
                  fontSize: 8,
                  color: Colors.white.withValues(alpha: 0.2),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _shimmerCard() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      height: 140,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(18),
      ),
    );
  }
}

/// GitHub-style heatmap grid painter.
class _HeatmapPainter extends CustomPainter {
  final HeatmapData data;
  final DateTime startDate;
  final DateTime endDate;

  static const double cellSize = 11;
  static const double cellGap = 3;

  _HeatmapPainter({
    required this.data,
    required this.startDate,
    required this.endDate,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;

    // Pazartesi'den başla
    var current = startDate;
    // Haftanın başına (Pazartesi) hizala
    while (current.weekday != DateTime.monday) {
      current = current.subtract(const Duration(days: 1));
    }

    int col = 0;
    while (!current.isAfter(endDate)) {
      for (int row = 0; row < 7; row++) {
        final day = current.add(Duration(days: row));
        if (day.isAfter(endDate)) break;

        final count = data.dateCounts[DateTime(day.year, day.month, day.day)] ?? 0;
        paint.color = _colorForCount(count, day.isAfter(DateTime.now()));

        final rect = RRect.fromRectAndRadius(
          Rect.fromLTWH(
            col * (cellSize + cellGap),
            row * (cellSize + cellGap),
            cellSize,
            cellSize,
          ),
          const Radius.circular(2),
        );
        canvas.drawRRect(rect, paint);
      }
      current = current.add(const Duration(days: 7));
      col++;
    }
  }

  Color _colorForCount(int count, bool isFuture) {
    if (isFuture) return const Color(0xFF0D0D0D);
    if (count == 0) return const Color(0xFF1A1A1A);
    if (count == 1) return const Color(0xFF0E4429);
    if (count == 2) return const Color(0xFF006D32);
    if (count == 3) return const Color(0xFF26A641);
    return const Color(0xFF39D353);
  }

  @override
  bool shouldRepaint(covariant _HeatmapPainter oldDelegate) =>
      oldDelegate.data != data;
}
