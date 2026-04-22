// ─────────────────────────────────────────────────────
// Just One+ — Smart Data Entry Drawer (Bottom Sheet)
// Stepper bazlı veri girişi: Tekrar/Süre/Mesafe + Ağırlık.
// Beyaz arka planlı, dokunmatik dostu premium tasarım.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Egzersiz tipi — veri giriş alanlarını belirler.
enum ExerciseInputType { reps, duration, distance }

/// Drawer'dan dönen veri.
class ExerciseEntryResult {
  final ExerciseInputType type;
  final int sets; // Set sayısı
  final int primaryValue; // Tekrar sayısı, saniye veya metre
  final double weight; // Kg

  const ExerciseEntryResult({
    required this.type,
    this.sets = 1,
    required this.primaryValue,
    required this.weight,
  });

  /// Kart özet metni (ör: "3 set × 12 tekrar | 30 kg")
  String get summaryText {
    switch (type) {
      case ExerciseInputType.reps:
        return '$sets set × $primaryValue tekrar | ${weight.toStringAsFixed(0)} kg';
      case ExerciseInputType.duration:
        final min = primaryValue ~/ 60;
        final sec = primaryValue % 60;
        return '$sets set × ${min.toString().padLeft(2, '0')}:${sec.toString().padLeft(2, '0')}';
      case ExerciseInputType.distance:
        final km = (primaryValue / 1000).toStringAsFixed(1);
        return '$km km';
    }
  }
}

/// Smart Data Entry Drawer'ını açar.
///
/// Seçilen hareketin adı ve mevcut verileri parametre olarak alır.
/// Kullanıcı "KAYDET"e bastığında [ExerciseEntryResult] döner.
Future<ExerciseEntryResult?> showDataEntryDrawer(
  BuildContext context, {
  required String exerciseName,
  ExerciseEntryResult? currentData,
}) {
  return showModalBottomSheet<ExerciseEntryResult>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _DataEntryDrawer(
      exerciseName: exerciseName,
      initialData: currentData,
    ),
  );
}

class _DataEntryDrawer extends StatefulWidget {
  final String exerciseName;
  final ExerciseEntryResult? initialData;

  const _DataEntryDrawer({
    required this.exerciseName,
    this.initialData,
  });

  @override
  State<_DataEntryDrawer> createState() => _DataEntryDrawerState();
}

class _DataEntryDrawerState extends State<_DataEntryDrawer> {
  late ExerciseInputType _selectedType;
  late int _sets;
  late int _primaryValue;
  late double _weight;

  @override
  void initState() {
    super.initState();
    _selectedType = widget.initialData?.type ?? ExerciseInputType.reps;
    _sets = widget.initialData?.sets ?? 3;
    _primaryValue = widget.initialData?.primaryValue ?? 12;
    _weight = widget.initialData?.weight ?? 20;
  }

  void _save() {
    Navigator.of(context).pop(
      ExerciseEntryResult(
        type: _selectedType,
        sets: _sets,
        primaryValue: _primaryValue,
        weight: _weight,
      ),
    );
  }

  void _showLimitWarning() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Maksimum limite ulaşıldı',
          style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
        backgroundColor: Colors.red.shade600,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A1A),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(
          top: BorderSide(color: Colors.white.withOpacity(0.06)),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            24,
            0,
            24,
            MediaQuery.of(context).viewInsets.bottom + 16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ── Tutamaç ──
              Center(
                child: Container(
                  margin: const EdgeInsets.only(top: 12, bottom: 12),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              // ── Üst Bar: Kapat + Başlık ──
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const SizedBox(width: 36),
                  Expanded(
                    child: Text(
                      widget.exerciseName,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.outfit(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.06),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.close_rounded,
                        color: Colors.white.withOpacity(0.5),
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),

              // ── Egzersiz Tipi Segmenti ──
              _buildTypeSegment(),
              const SizedBox(height: 32),

              // ── Set Sayısı (sadece Tekrar için) ──
              if (_selectedType == ExerciseInputType.reps) ...[
                _buildSetSection(),
                const SizedBox(height: 28),
              ],

              // ── Birincil Veri (Tekrar / Süre / Mesafe) ──
              _buildPrimarySection(),
              const SizedBox(height: 28),

              // ── Ağırlık (sadece Tekrar için) ──
              if (_selectedType == ExerciseInputType.reps) ...[
                _buildWeightSection(),
                const SizedBox(height: 32),
              ],

              // ── Kaydet Butonu ──
              _buildSaveButton(),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // TİP SEÇİMİ — 3 segment
  // ═══════════════════════════════════════════════════

  Widget _buildTypeSegment() {
    return Row(
      children: ExerciseInputType.values.map((type) {
        final isSelected = type == _selectedType;
        return Expanded(
          child: GestureDetector(
            onTap: () => setState(() => _selectedType = type),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: EdgeInsets.only(
                right: type != ExerciseInputType.distance ? 8 : 0,
              ),
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: isSelected ? Colors.white : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected
                      ? Colors.white
                      : Colors.white.withOpacity(0.15),
                  width: 1.5,
                ),
              ),
              child: Text(
                _typeLabel(type),
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: isSelected ? Colors.black : Colors.white54,
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  String _typeLabel(ExerciseInputType type) {
    switch (type) {
      case ExerciseInputType.reps:
        return 'Tekrar';
      case ExerciseInputType.duration:
        return 'Süre';
      case ExerciseInputType.distance:
        return 'Mesafe';
    }
  }

  // ═══════════════════════════════════════════════════
  // BİRİNCİL VERİ — Stepper
  // ═══════════════════════════════════════════════════

  Widget _buildPrimarySection() {
    String label;
    String displayValue;
    int step;

    switch (_selectedType) {
      case ExerciseInputType.reps:
        label = 'TEKRAR SAYISI';
        displayValue = '$_primaryValue';
        step = 1;
      case ExerciseInputType.duration:
        label = 'SÜRE (SANİYE)';
        final min = _primaryValue ~/ 60;
        final sec = _primaryValue % 60;
        displayValue =
            '${min.toString().padLeft(2, '0')}:${sec.toString().padLeft(2, '0')}';
        step = 5;
      case ExerciseInputType.distance:
        label = 'MESAFE (KM)';
        final km = (_primaryValue / 1000).toStringAsFixed(1);
        displayValue = km;
        step = 100;
    }

    // Tip bazlı limitler
    int maxVal;
    switch (_selectedType) {
      case ExerciseInputType.reps:
        maxVal = 100;
      case ExerciseInputType.duration:
        maxVal = 3600; // 60 dakika
      case ExerciseInputType.distance:
        maxVal = 50000; // 50 km
    }

    return _buildStepperRow(
      label: label,
      displayValue: displayValue,
      onDecrement: () {
        setState(() {
          _primaryValue = (_primaryValue - step).clamp(0, maxVal);
        });
      },
      onIncrement: () {
        final newVal = _primaryValue + step;
        if (newVal > maxVal) {
          _showLimitWarning();
          return;
        }
        setState(() {
          _primaryValue = newVal.clamp(0, maxVal);
        });
      },
    );
  }

  // ═══════════════════════════════════════════════════
  // SET SAYISI — Stepper
  // ═══════════════════════════════════════════════════

  Widget _buildSetSection() {
    return _buildStepperRow(
      label: 'SET SAYISI',
      displayValue: '$_sets',
      onDecrement: () {
        setState(() {
          _sets = (_sets - 1).clamp(1, 20);
        });
      },
      onIncrement: () {
        final newVal = _sets + 1;
        if (newVal > 20) {
          _showLimitWarning();
          return;
        }
        setState(() {
          _sets = newVal.clamp(1, 20);
        });
      },
    );
  }

  // ═══════════════════════════════════════════════════
  // AĞIRLIK — Stepper
  // ═══════════════════════════════════════════════════

  Widget _buildWeightSection() {
    return _buildStepperRow(
      label: 'AĞIRLIK (KG)',
      displayValue: _weight.toStringAsFixed(1),
      onDecrement: () {
        setState(() {
          _weight = (_weight - 2.5).clamp(0, 500);
        });
      },
      onIncrement: () {
        final newVal = _weight + 2.5;
        if (newVal > 500) {
          _showLimitWarning();
          return;
        }
        setState(() {
          _weight = newVal.clamp(0, 500);
        });
      },
    );
  }

  // ═══════════════════════════════════════════════════
  // GENERİK STEPPER ROW
  // ═══════════════════════════════════════════════════

  Widget _buildStepperRow({
    required String label,
    required String displayValue,
    required VoidCallback onDecrement,
    required VoidCallback onIncrement,
  }) {
    return Column(
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: Colors.white.withOpacity(0.4),
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // ── (-) butonu ──
            _buildRoundButton(
              icon: Icons.remove_rounded,
              onTap: onDecrement,
              color: Colors.red.shade600,
            ),
            const SizedBox(width: 32),

            // ── Değer ──
            SizedBox(
              width: 120,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  displayValue,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.outfit(
                    fontSize: 48,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: -1,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 32),

            // ── (+) butonu ──
            _buildRoundButton(
              icon: Icons.add_rounded,
              onTap: onIncrement,
              color: Colors.black,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildRoundButton({
    required IconData icon,
    required VoidCallback onTap,
    required Color color,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.3),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Icon(icon, color: Colors.white, size: 28),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // KAYDET BUTONU
  // ═══════════════════════════════════════════════════

  Widget _buildSaveButton() {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: _save,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: Colors.black,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: Text(
          'KAYDET',
          style: GoogleFonts.outfit(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            letterSpacing: 1,
          ),
        ),
      ),
    );
  }
}
