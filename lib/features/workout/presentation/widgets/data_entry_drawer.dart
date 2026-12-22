// ─────────────────────────────────────────────────────
// Just One+ — Smart Data Entry Drawer (Bottom Sheet)
// Stepper bazlı veri girişi: Tekrar/Süre/Mesafe + Ağırlık.
// Beyaz arka planlı, dokunmatik dostu premium tasarım.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/extensions/string_extensions.dart';
import '../../../../core/utils/unit_converter.dart';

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
        final weightStr = weight % 1 == 0
            ? weight.toInt().toString()
            : weight.toStringAsFixed(1);
        return '$sets set × $primaryValue tekrar | $weightStr kg';
      case ExerciseInputType.duration:
        final min = primaryValue ~/ 60;
        final sec = primaryValue % 60;
        return '$sets set × ${min.toString().padLeft(2, '0')}:${sec.toString().padLeft(2, '0')}';
      case ExerciseInputType.distance:
        final km = (primaryValue / 1000).toStringAsFixed(1);
        // Note: weight and distance may be formatted by the caller with proper units.
        return '$sets set × $km km';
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
  required String weightUnit,
  required String distanceUnit,
}) {
  return showModalBottomSheet<ExerciseEntryResult>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _DataEntryDrawer(
      exerciseName: exerciseName,
      initialData: currentData,
      weightUnit: weightUnit,
      distanceUnit: distanceUnit,
    ),
  );
}

// ═══════════════════════════════════════════════════
// DECIMAL TEXT INPUT FORMATTER
// Virgülden önce max 3 basamak, sonra max 1 basamak (999.9)
// ═══════════════════════════════════════════════════

class _DecimalTextInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;

    // Boş metne izin ver
    if (text.isEmpty) return newValue;

    // Virgülü noktaya çevir
    final normalized = text.replaceAll(',', '.');

    // Regex: max 3 basamak + opsiyonel (nokta + max 1 basamak)
    final regex = RegExp(r'^\d{0,3}\.?\d{0,1}$');

    if (regex.hasMatch(normalized)) {
      // Metin değiştirilmişse (virgül → nokta) yeni değer döndür
      if (normalized != text) {
        return TextEditingValue(
          text: normalized,
          selection: TextSelection.collapsed(
            offset: normalized.length,
          ),
        );
      }
      return newValue;
    }

    // Geçersiz giriş — eski değeri koru
    return oldValue;
  }
}

// ═══════════════════════════════════════════════════
// INTEGER TEXT INPUT FORMATTER
// Sadece tam sayı, max 3 basamak (999)
// ═══════════════════════════════════════════════════

class _IntegerTextInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;

    // Boş metne izin ver
    if (text.isEmpty) return newValue;

    // Regex: max 3 basamak
    final regex = RegExp(r'^\d{0,3}$');

    if (regex.hasMatch(text)) {
      return newValue;
    }

    // Geçersiz giriş — eski değeri koru
    return oldValue;
  }
}

class _DataEntryDrawer extends StatefulWidget {
  final String exerciseName;
  final ExerciseEntryResult? initialData;
  final String weightUnit;
  final String distanceUnit;

  const _DataEntryDrawer({
    required this.exerciseName,
    this.initialData,
    required this.weightUnit,
    required this.distanceUnit,
  });

  @override
  State<_DataEntryDrawer> createState() => _DataEntryDrawerState();
}

class _DataEntryDrawerState extends State<_DataEntryDrawer> {
  late ExerciseInputType _selectedType;
  late int _sets;
  late int _primaryValue;
  late double _weight;

  // ── Text Controllers ──
  late final TextEditingController _setsController;
  late final TextEditingController _primaryValueController;
  late final TextEditingController _weightController;

  // ── Weight FocusNode (Madde 5: sondaki nokta düzeltmesi) ──
  late final FocusNode _weightFocusNode;

  @override
  void initState() {
    super.initState();
    _selectedType = widget.initialData?.type ?? ExerciseInputType.reps;
    _sets = widget.initialData?.sets ?? 3;
    _primaryValue = widget.initialData?.primaryValue ?? 12;
    _weight = widget.initialData?.weight ?? 20;
    _weight = widget.weightUnit == 'lbs' 
        ? _snapToStep(UnitConverter.kgToLbs(_weight), UnitConverter.weightStep(widget.weightUnit))
        : _weight;

    _setsController = TextEditingController(text: '$_sets');

    // Ağırlık focus kaybında sondaki nokta düzeltmesi
    _weightFocusNode = FocusNode();
    _weightFocusNode.addListener(_onWeightFocusChange);
    _primaryValueController = TextEditingController(text: '$_primaryValue');
    _weightController = TextEditingController(text: _weight.toStringAsFixed(1));
  }

  @override
  void dispose() {
    _weightFocusNode.removeListener(_onWeightFocusChange);
    _weightFocusNode.dispose();
    _setsController.dispose();
    _primaryValueController.dispose();
    _weightController.dispose();
    super.dispose();
  }

  /// Ağırlık alanı focus kaybettiğinde sondaki noktayı düzeltir.
  void _onWeightFocusChange() {
    if (!_weightFocusNode.hasFocus) {
      _sanitizeWeightInput();
    }
  }

  /// Ağırlık input'unu sanitize eder: sondaki "." → ".0", geçersiz → eski değer.
  void _sanitizeWeightInput() {
    var text = _weightController.text.trim();
    if (text.isEmpty) {
      _weightController.text = _weight.toStringAsFixed(1);
      return;
    }
    if (text.endsWith('.')) {
      text = '${text}0';
    }
    final parsed = double.tryParse(text);
    if (parsed != null) {
      setState(() => _weight = parsed.clamp(0, UnitConverter.weightMax(widget.weightUnit)));
      _weightController.text = _weight.toStringAsFixed(1);
    } else {
      _weightController.text = _weight.toStringAsFixed(1);
    }
  }

  /// Değeri en yakın step katına yuvarlar.
  /// Örn: _snapToStep(29.1, 5) → 30.0, _snapToStep(32.3, 2.5) → 32.5
  double _snapToStep(double value, double step) {
    if (step <= 0) return value;
    return (value / step).round() * step;
  }

  void _save() {
    // Klavyeyi kapat
    FocusScope.of(context).unfocus();
    // Kaydetmeden önce ağırlık değerini sanitize et
    _sanitizeWeightInput();

    // Weight: ensure kg
    final weightInKg = widget.weightUnit == 'lbs' 
        ? UnitConverter.lbsToKg(_weight) 
        : _weight;

    Navigator.of(context).pop(
      ExerciseEntryResult(
        type: _selectedType,
        sets: _sets,
        primaryValue: _primaryValue,
        weight: weightInKg,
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

  /// Controller metinlerini state'teki değerlerle senkronize eder.
  void _syncControllers() {
    _setsController.text = '$_sets';
    _weightController.text = _weight.toStringAsFixed(1);

    // Primary value display formatı tipe göre değişir
    switch (_selectedType) {
      case ExerciseInputType.reps:
        _primaryValueController.text = '$_primaryValue';
      case ExerciseInputType.duration:
        // Dakika cinsinden göster (klavyeyle düzenlenebilir)
        _primaryValueController.text = '${_primaryValue ~/ 60}';
      case ExerciseInputType.distance:
        _primaryValueController.text =
            UnitConverter.metersToDisplay(_primaryValue.toDouble(), widget.distanceUnit).toStringAsFixed(1);
    }
  }

  // ── Tip varsayılan değerleri ──
  static const _defaultPrimaryValues = {
    ExerciseInputType.reps: 12,       // 12 tekrar
    ExerciseInputType.duration: 60,   // 60 saniye (1 dakika)
    ExerciseInputType.distance: 1000, // 1000 metre (1 km)
  };

  /// Tip değiştiğinde state'i izole eder — cross-type sızıntıyı önler.
  void _onTypeChanged(ExerciseInputType newType) {
    setState(() {
      _selectedType = newType;
      // İzolasyon: her tip kendi varsayılanıyla başlar
      _primaryValue = _defaultPrimaryValues[newType]!;
      // Ağırlık sadece reps için anlamlı, diğer tiplerde sıfırla
      if (newType != ExerciseInputType.reps) {
        _weight = 0;
      } else if (_weight == 0) {
        _weight = widget.weightUnit == 'lbs' ? _snapToStep(UnitConverter.kgToLbs(20), UnitConverter.weightStep(widget.weightUnit)) : 20; // reps'e geri dönüldüğünde vars. ağırlık
      }
    });
    _syncControllers();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF1A1A1A),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border(
            top: BorderSide(color: Colors.white.withValues(alpha: 0.06)),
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
                      color: Colors.white.withValues(alpha: 0.12),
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
                        widget.exerciseName.toTitleCase,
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
                          color: Colors.white.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          Icons.close_rounded,
                          color: Colors.white.withValues(alpha: 0.5),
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

                // ── Set Sayısı (tüm tipler için) ──
                _buildSetSection(),
                const SizedBox(height: 28),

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
            onTap: () {
              if (type == _selectedType) return;
              _onTypeChanged(type);
            },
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
                      : Colors.white.withValues(alpha: 0.15),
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
  // BİRİNCİL VERİ — Stepper + TextField
  // ═══════════════════════════════════════════════════

  Widget _buildPrimarySection() {
    String label;
    int step;

    switch (_selectedType) {
      case ExerciseInputType.reps:
        label = 'TEKRAR SAYISI';
        step = 1;
      case ExerciseInputType.duration:
        label = 'SÜRE (DAKİKA)';
        step = 60; // 1 dakika artışla
      case ExerciseInputType.distance:
        label = 'MESAFE (${UnitConverter.distanceLabel(widget.distanceUnit).toUpperCase()})';
        step = UnitConverter.distanceStepMeters(widget.distanceUnit).toInt();
    }

    // Tip bazlı limitler
    int maxVal;
    switch (_selectedType) {
      case ExerciseInputType.reps:
        maxVal = 100;
      case ExerciseInputType.duration:
        maxVal = 3600; // 60 dakika
      case ExerciseInputType.distance:
        maxVal = UnitConverter.distanceMaxMeters(widget.distanceUnit).toInt();
    }

    // Duration ve Distance için display formatını güncelle
    _updatePrimaryDisplay();

    return _buildEditableStepperRow(
      label: label,
      controller: _primaryValueController,
      isDecimal: _selectedType == ExerciseInputType.distance,
      onDecrement: () {
        FocusScope.of(context).unfocus();
        setState(() {
          _primaryValue = (_primaryValue - step).clamp(0, maxVal);
        });
        _updatePrimaryDisplay();
      },
      onIncrement: () {
        FocusScope.of(context).unfocus();
        final newVal = _primaryValue + step;
        if (newVal > maxVal) {
          _showLimitWarning();
          return;
        }
        setState(() {
          _primaryValue = newVal.clamp(0, maxVal);
        });
        _updatePrimaryDisplay();
      },
      onChanged: (value) {
        if (value.isEmpty) return;
        switch (_selectedType) {
          case ExerciseInputType.reps:
            final parsed = int.tryParse(value);
            if (parsed != null) {
              setState(() => _primaryValue = parsed.clamp(0, maxVal));
            }
          case ExerciseInputType.duration:
            // Dakika cinsinden giriş → saniyeye çevir
            final parsed = int.tryParse(value);
            if (parsed != null) {
              setState(() => _primaryValue = (parsed * 60).clamp(0, maxVal));
            }
          case ExerciseInputType.distance:
            final parsed = double.tryParse(value);
            if (parsed != null) {
              final meters = widget.distanceUnit == 'mi'
                  ? UnitConverter.milesToMeters(parsed)
                  : parsed * 1000;
              setState(
                  () => _primaryValue = meters.toInt().clamp(0, maxVal));
            }
        }
      },
    );
  }

  void _updatePrimaryDisplay() {
    switch (_selectedType) {
      case ExerciseInputType.reps:
        _primaryValueController.text = '$_primaryValue';
      case ExerciseInputType.duration:
        // Dakika cinsinden göster (klavyeyle düzenlenebilir)
        _primaryValueController.text = '${_primaryValue ~/ 60}';
      case ExerciseInputType.distance:
        _primaryValueController.text =
            UnitConverter.metersToDisplay(_primaryValue.toDouble(), widget.distanceUnit).toStringAsFixed(1);
    }
  }

  // ═══════════════════════════════════════════════════
  // SET SAYISI — Stepper + TextField
  // ═══════════════════════════════════════════════════

  Widget _buildSetSection() {
    return _buildEditableStepperRow(
      label: 'SET SAYISI',
      controller: _setsController,
      isDecimal: false,
      onDecrement: () {
        FocusScope.of(context).unfocus();
        setState(() {
          _sets = (_sets - 1).clamp(1, 20);
        });
        _setsController.text = '$_sets';
      },
      onIncrement: () {
        FocusScope.of(context).unfocus();
        final newVal = _sets + 1;
        if (newVal > 20) {
          _showLimitWarning();
          return;
        }
        setState(() {
          _sets = newVal.clamp(1, 20);
        });
        _setsController.text = '$_sets';
      },
      onChanged: (value) {
        if (value.isEmpty) return;
        final parsed = int.tryParse(value);
        if (parsed != null) {
          setState(() => _sets = parsed.clamp(1, 20));
        }
      },
    );
  }

  // ═══════════════════════════════════════════════════
  // AĞIRLIK — Stepper + TextField
  // ═══════════════════════════════════════════════════

  Widget _buildWeightSection() {
    final step = UnitConverter.weightStep(widget.weightUnit);
    final maxWeight = UnitConverter.weightMax(widget.weightUnit);
    return _buildEditableStepperRow(
      label: 'AĞIRLIK (${widget.weightUnit.toUpperCase()})',
      controller: _weightController,
      isDecimal: true,
      focusNode: _weightFocusNode,
      onDecrement: () {
        FocusScope.of(context).unfocus();
        // Snap-to-step: önce bir alt step katına hizala
        final snapped = _snapToStep(_weight, step);
        final target = snapped >= _weight ? snapped - step : snapped;
        setState(() {
          _weight = target.clamp(0, maxWeight);
        });
        _weightController.text = _weight.toStringAsFixed(1);
      },
      onIncrement: () {
        FocusScope.of(context).unfocus();
        // Snap-to-step: önce bir üst step katına hizala
        final snapped = _snapToStep(_weight, step);
        final target = snapped <= _weight ? snapped + step : snapped;
        if (target > maxWeight) {
          _showLimitWarning();
          return;
        }
        setState(() {
          _weight = target.clamp(0, maxWeight);
        });
        _weightController.text = _weight.toStringAsFixed(1);
      },
      onChanged: (value) {
        if (value.isEmpty) return;
        final parsed = double.tryParse(value);
        if (parsed != null) {
          setState(() => _weight = parsed.clamp(0, maxWeight));
        }
      },
    );
  }

  // ═══════════════════════════════════════════════════
  // EDITABLE STEPPER ROW — TextField entegreli
  // ═══════════════════════════════════════════════════

  Widget _buildEditableStepperRow({
    required String label,
    required TextEditingController controller,
    required bool isDecimal,
    required VoidCallback onDecrement,
    required VoidCallback onIncrement,
    required ValueChanged<String> onChanged,
    bool readOnly = false,
    FocusNode? focusNode,
  }) {
    return Column(
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: Colors.white.withValues(alpha: 0.4),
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

            // ── Düzenlenebilir Değer (TextField) ──
            SizedBox(
              width: 120,
              child: TextField(
                controller: controller,
                readOnly: readOnly,
                focusNode: focusNode,
                textAlign: TextAlign.center,
                textInputAction: TextInputAction.done,
                keyboardType: isDecimal
                    ? const TextInputType.numberWithOptions(decimal: true)
                    : TextInputType.number,
                inputFormatters: readOnly
                    ? []
                    : isDecimal
                        ? [_DecimalTextInputFormatter()]
                        : [_IntegerTextInputFormatter()],
                onChanged: onChanged,
                onSubmitted: (_) => FocusScope.of(context).unfocus(),
                style: GoogleFonts.outfit(
                  fontSize: 36,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  letterSpacing: -1,
                ),
                cursorColor: Colors.white,
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                  isDense: true,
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
              color: color.withValues(alpha: 0.3),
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
