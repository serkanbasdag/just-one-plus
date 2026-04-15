// ─────────────────────────────────────────────────────
// Just One+ — Workout Summary Screen (Post-Workout Özet)
// Antrenman sonrası detaylı istatistik, anatomi haritası
// ve tamamlanan egzersiz listesi.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../../domain/models/workout_session_model.dart';
import '../widgets/data_entry_drawer.dart';

/// Özet ekranına aktarılan veri paketi.
class WorkoutSummaryData {
  final WorkoutSessionModel workout;
  final Duration elapsed;
  final Set<String> completedExerciseIds;
  final Map<String, ExerciseEntryResult> exerciseData;

  const WorkoutSummaryData({
    required this.workout,
    required this.elapsed,
    required this.completedExerciseIds,
    required this.exerciseData,
  });
}

class WorkoutSummaryScreen extends StatefulWidget {
  final WorkoutSummaryData data;

  const WorkoutSummaryScreen({super.key, required this.data});

  @override
  State<WorkoutSummaryScreen> createState() => _WorkoutSummaryScreenState();
}

class _WorkoutSummaryScreenState extends State<WorkoutSummaryScreen> {
  String _selectedLocation = 'Kulüpte';

  WorkoutSummaryData get _d => widget.data;

  // ── Tamamlanan egzersizler ──
  List<ExerciseWithSets> get _completedExercises {
    return _d.workout.exercises
        .where((ews) => _d.completedExerciseIds.contains(ews.exercise.id))
        .toList();
  }

  // ── Kas grubu yüzdeleri ──
  Map<String, double> get _musclePercentages {
    final completed = _completedExercises;
    if (completed.isEmpty) return {};

    final counts = <String, int>{};
    for (final ews in completed) {
      final muscle = ews.exercise.targetMuscle;
      counts[muscle] = (counts[muscle] ?? 0) + 1;
    }

    final total = completed.length;
    return counts.map((k, v) => MapEntry(k, (v / total) * 100));
  }

  // ── Toplam ağırlık ──
  double get _totalWeight {
    double total = 0;
    for (final entry in _d.exerciseData.values) {
      if (entry.type == ExerciseInputType.reps) {
        total += entry.primaryValue * entry.weight;
      }
    }
    return total;
  }

  // ── Mekan seçimi ──
  void _showLocationSheet() {
    final options = ['Kulüpte', 'Evde', 'Dışarıda'];
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Tutamaç
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                width: 40, height: 4,
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: Text(
                'Antrenmanı nerede yaptın?',
                style: GoogleFonts.outfit(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Colors.black,
                ),
              ),
            ),
            ...options.map((opt) => ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 24),
              title: Text(
                opt,
                style: GoogleFonts.inter(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: Colors.black,
                ),
              ),
              trailing: Radio<String>(
                value: opt,
                groupValue: _selectedLocation,
                activeColor: const Color(0xFFE53935),
                onChanged: (v) {
                  setState(() => _selectedLocation = v!);
                  Navigator.of(ctx).pop();
                },
              ),
              onTap: () {
                setState(() => _selectedLocation = opt);
                Navigator.of(ctx).pop();
              },
            )),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: Text(
          'Özet',
          style: GoogleFonts.outfit(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Colors.black,
          ),
        ),
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.close_rounded, color: Colors.black, size: 22),
        ),
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            _buildStatsRow(),
            _buildLocationAndShare(),
            _buildMuscleSection(),
            _buildExercisesList(),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // HEADER — Kapak + İsim + Tarih
  // ═══════════════════════════════════════════════════

  Widget _buildHeader() {
    final now = DateTime.now();
    final dateStr = DateFormat("d MMMM EEEE, HH:mm", 'tr_TR').format(now).toUpperCase();

    return Container(
      color: Colors.white,
      child: Column(
        children: [
          // ── Kapak Görseli ──
          if (_d.workout.imageAsset != null)
            SizedBox(
              width: double.infinity,
              height: 180,
              child: Image.asset(
                _d.workout.imageAsset!,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  color: Colors.grey.shade200,
                  child: Icon(Icons.fitness_center, size: 48, color: Colors.grey.shade400),
                ),
              ),
            )
          else
            Container(
              width: double.infinity,
              height: 120,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.grey.shade300, Colors.grey.shade200],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Icon(Icons.fitness_center_rounded, size: 48, color: Colors.grey.shade400),
            ),

          // ── Başlık + Tarih ──
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
            child: Column(
              children: [
                Text(
                  _d.workout.title,
                  style: GoogleFonts.outfit(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: Colors.black,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                Text(
                  dateStr,
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey.shade500,
                    letterSpacing: 1,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // İSTATİSTİKLER — 3 Sütun
  // ═══════════════════════════════════════════════════

  Widget _buildStatsRow() {
    final minutes = _d.elapsed.inMinutes;

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: const Color(0xFFF8F8F8),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            _buildStatItem('KALORİ', '-', Colors.black),
            _verticalDivider(),
            _buildStatItem('SÜRE (DK)', '$minutes', const Color(0xFFE53935)),
            _verticalDivider(),
            _buildStatItem('PUAN', '0', Colors.black),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(String label, String value, Color valueColor) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: GoogleFonts.outfit(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: valueColor,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade500,
              letterSpacing: 1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _verticalDivider() {
    return Container(width: 1, height: 36, color: Colors.grey.shade300);
  }

  // ═══════════════════════════════════════════════════
  // MEKAN SEÇİMİ + PAYLAŞ
  // ═══════════════════════════════════════════════════

  Widget _buildLocationAndShare() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        children: [
          // ── Mekan Seçici ──
          GestureDetector(
            onTap: _showLocationSheet,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFF8F8F8),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _selectedLocation == 'Kulüpte'
                        ? Icons.fitness_center_rounded
                        : _selectedLocation == 'Evde'
                            ? Icons.home_rounded
                            : Icons.park_rounded,
                    size: 18,
                    color: Colors.black54,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _selectedLocation,
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.black,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 20,
                    color: Colors.grey.shade500,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // ── PAYLAŞ Butonu ──
          SizedBox(
            height: 44,
            child: ElevatedButton.icon(
              onPressed: () {
                final elapsed = _formatDuration(_d.elapsed);
                Share.share(
                  'Just One+ ile "${_d.workout.title}" antrenmanını tamamladım! '
                  'Süre: $elapsed, Ağırlık: ${_totalWeight.toStringAsFixed(0)} Kg 💪🔥',
                );
              },
              icon: const Icon(Icons.ios_share_rounded, size: 16),
              label: Text(
                'PAYLAŞ',
                style: GoogleFonts.outfit(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.black,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 24),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // ÇALIŞTIRILAN BÖLGELER — Anatomi + Yüzde Kartları
  // ═══════════════════════════════════════════════════

  Widget _buildMuscleSection() {
    final percentages = _musclePercentages;
    if (percentages.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 12),
        _sectionTitle('ÇALIŞTIRILAN BÖLGELER'),

        // ── Anatomi Haritası ──
        Container(
          width: double.infinity,
          margin: const EdgeInsets.symmetric(horizontal: 16),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              // Basit anatomi görseli (CustomPaint ile stilize vücut)
              SizedBox(
                height: 260,
                child: _AnatomyMap(
                  highlightedMuscles: percentages.keys.toSet(),
                ),
              ),
              const SizedBox(height: 16),

              // ── Yüzde Kartları ──
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: percentages.entries.map((entry) {
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE53935).withOpacity(0.08),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: const Color(0xFFE53935).withOpacity(0.15),
                      ),
                    ),
                    child: Text(
                      '${entry.key} %${entry.value.toStringAsFixed(0)}',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFFE53935),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════
  // EGZERSİZLER — Tamamlanan Liste
  // ═══════════════════════════════════════════════════

  Widget _buildExercisesList() {
    final completed = _completedExercises;
    if (completed.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 12),
        _sectionTitle('EGZERSİZLER'),

        ...completed.map((ews) {
          final data = _d.exerciseData[ews.exercise.id];
          return Container(
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                // ── Check İkonu ──
                Container(
                  width: 32,
                  height: 32,
                  decoration: const BoxDecoration(
                    color: Color(0xFFE53935),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 14),

                // ── Egzersiz Adı ──
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ews.exercise.name,
                        style: GoogleFonts.outfit(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Colors.black,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (data != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          data.summaryText,
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: Colors.grey.shade500,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                // ── Target Muscle Badge ──
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    ews.exercise.targetMuscle,
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  // ═══════════════════════════════════════════════════
  // YARDIMCI
  // ═══════════════════════════════════════════════════

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
      child: Text(
        title,
        style: GoogleFonts.inter(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: Colors.grey.shade500,
          letterSpacing: 1.5,
        ),
      ),
    );
  }

  String _formatDuration(Duration d) {
    final hours = d.inHours.toString().padLeft(2, '0');
    final minutes = (d.inMinutes % 60).toString().padLeft(2, '0');
    final seconds = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$hours:$minutes:$seconds';
  }
}

// ═══════════════════════════════════════════════════
// DİNAMİK ANATOMİ HARİTASI (CustomPaint)
// ═══════════════════════════════════════════════════

/// Stilize insan vücut silüeti üzerinde çalıştırılan
/// kas gruplarını kırmızı ile boyayan hafif bir widget.
class _AnatomyMap extends StatelessWidget {
  final Set<String> highlightedMuscles;

  const _AnatomyMap({required this.highlightedMuscles});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(200, 260),
      painter: _AnatomyPainter(highlightedMuscles: highlightedMuscles),
    );
  }
}

class _AnatomyPainter extends CustomPainter {
  final Set<String> highlightedMuscles;

  _AnatomyPainter({required this.highlightedMuscles});

  // Kas grubu → Vücut bölgesi eşleştirme
  static const _muscleToRegion = <String, String>{
    'Göğüs': 'chest',
    'Sırt': 'back',
    'Omuz': 'shoulders',
    'Ön Kol': 'arms',
    'Arka Kol': 'arms',
    'Biceps': 'arms',
    'Triceps': 'arms',
    'Kol': 'arms',
    'Ön Bacak': 'legs',
    'Arka Bacak': 'legs',
    'Bacak': 'legs',
    'Baldır': 'legs',
    'Kalça': 'glutes',
    'Karın': 'core',
    'Core': 'core',
    'Trapez': 'shoulders',
    'Alt Sırt': 'back',
    'Ön Omuz': 'shoulders',
    'Arka Omuz': 'shoulders',
    'Yan Omuz': 'shoulders',
    'İç Bacak': 'legs',
  };

  Set<String> get _activeRegions {
    final regions = <String>{};
    for (final muscle in highlightedMuscles) {
      final region = _muscleToRegion[muscle];
      if (region != null) regions.add(region);
    }
    return regions;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final active = _activeRegions;
    final cx = size.width / 2;
    final scale = size.height / 260;

    final defaultPaint = Paint()
      ..color = const Color(0xFFE0E0E0)
      ..style = PaintingStyle.fill;

    final activePaint = Paint()
      ..color = const Color(0xFFE53935).withOpacity(0.7)
      ..style = PaintingStyle.fill;

    final outlinePaint = Paint()
      ..color = const Color(0xFFBDBDBD)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    // ── Kafa ──
    canvas.drawCircle(
      Offset(cx, 22 * scale),
      16 * scale,
      defaultPaint,
    );
    canvas.drawCircle(
      Offset(cx, 22 * scale),
      16 * scale,
      outlinePaint,
    );

    // ── Boyun ──
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(cx, 42 * scale),
        width: 14 * scale,
        height: 8 * scale,
      ),
      defaultPaint,
    );

    // ── Omuzlar ──
    final shoulderPaint = active.contains('shoulders') ? activePaint : defaultPaint;
    // Sol omuz
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - 56 * scale, 46 * scale, 22 * scale, 18 * scale),
        Radius.circular(6 * scale),
      ),
      shoulderPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - 56 * scale, 46 * scale, 22 * scale, 18 * scale),
        Radius.circular(6 * scale),
      ),
      outlinePaint,
    );
    // Sağ omuz
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx + 34 * scale, 46 * scale, 22 * scale, 18 * scale),
        Radius.circular(6 * scale),
      ),
      shoulderPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx + 34 * scale, 46 * scale, 22 * scale, 18 * scale),
        Radius.circular(6 * scale),
      ),
      outlinePaint,
    );

    // ── Göğüs ──
    final chestPaint = active.contains('chest') ? activePaint : defaultPaint;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - 34 * scale, 46 * scale, 68 * scale, 32 * scale),
        Radius.circular(8 * scale),
      ),
      chestPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - 34 * scale, 46 * scale, 68 * scale, 32 * scale),
        Radius.circular(8 * scale),
      ),
      outlinePaint,
    );

    // ── Karın/Core ──
    final corePaint = active.contains('core') ? activePaint : defaultPaint;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - 28 * scale, 80 * scale, 56 * scale, 44 * scale),
        Radius.circular(6 * scale),
      ),
      corePaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - 28 * scale, 80 * scale, 56 * scale, 44 * scale),
        Radius.circular(6 * scale),
      ),
      outlinePaint,
    );

    // ── Kollar ──
    final armPaint = active.contains('arms') ? activePaint : defaultPaint;
    // Sol kol
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - 62 * scale, 66 * scale, 16 * scale, 52 * scale),
        Radius.circular(8 * scale),
      ),
      armPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - 62 * scale, 66 * scale, 16 * scale, 52 * scale),
        Radius.circular(8 * scale),
      ),
      outlinePaint,
    );
    // Sağ kol
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx + 46 * scale, 66 * scale, 16 * scale, 52 * scale),
        Radius.circular(8 * scale),
      ),
      armPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx + 46 * scale, 66 * scale, 16 * scale, 52 * scale),
        Radius.circular(8 * scale),
      ),
      outlinePaint,
    );

    // ── Kalça / Glutes ──
    final glutePaint = active.contains('glutes') ? activePaint : defaultPaint;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - 32 * scale, 126 * scale, 64 * scale, 22 * scale),
        Radius.circular(8 * scale),
      ),
      glutePaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - 32 * scale, 126 * scale, 64 * scale, 22 * scale),
        Radius.circular(8 * scale),
      ),
      outlinePaint,
    );

    // ── Bacaklar ──
    final legPaint = active.contains('legs') ? activePaint : defaultPaint;
    // Sol bacak
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - 28 * scale, 150 * scale, 22 * scale, 70 * scale),
        Radius.circular(8 * scale),
      ),
      legPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - 28 * scale, 150 * scale, 22 * scale, 70 * scale),
        Radius.circular(8 * scale),
      ),
      outlinePaint,
    );
    // Sağ bacak
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx + 6 * scale, 150 * scale, 22 * scale, 70 * scale),
        Radius.circular(8 * scale),
      ),
      legPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx + 6 * scale, 150 * scale, 22 * scale, 70 * scale),
        Radius.circular(8 * scale),
      ),
      outlinePaint,
    );

    // ── Sırt (arka gölgeleme olarak göğsün arkasında biraz daha geniş) ──
    if (active.contains('back')) {
      final backPaint = Paint()
        ..color = const Color(0xFFE53935).withOpacity(0.35)
        ..style = PaintingStyle.fill;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - 36 * scale, 48 * scale, 72 * scale, 76 * scale),
          Radius.circular(10 * scale),
        ),
        backPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _AnatomyPainter oldDelegate) {
    return oldDelegate.highlightedMuscles != highlightedMuscles;
  }
}
