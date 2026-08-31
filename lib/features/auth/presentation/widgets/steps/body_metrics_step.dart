// ─────────────────────────────────────────────────────
// Just One+ — Adım 3: Cinsiyet, Boy & Kilo
// Cupertino-style wheel picker'lar ile biometrik veri.
// Birim tercihi: Metrik (kg/cm) veya Imperial (lbs/ft'in").
// ─────────────────────────────────────────────────────

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../../core/utils/unit_converter.dart';

/// Cinsiyet seçimi + Boy/Kilo Cupertino wheel picker'ları.
/// Birim sistemi toggle'ı ile Metrik / Imperial destek.
class BodyMetricsStep extends StatefulWidget {
  final String? initialGender;
  final double? initialHeight;
  final double? initialWeight;
  final String? initialWeightUnit;
  final String? initialDistanceUnit;
  final ValueChanged<({String gender, double height, double weight, String weightUnit, String distanceUnit})> onChanged;
  final ValueChanged<bool> onValidChanged;

  const BodyMetricsStep({
    super.key,
    this.initialGender,
    this.initialHeight,
    this.initialWeight,
    this.initialWeightUnit,
    this.initialDistanceUnit,
    required this.onChanged,
    required this.onValidChanged,
  });

  @override
  State<BodyMetricsStep> createState() => _BodyMetricsStepState();
}

class _BodyMetricsStepState extends State<BodyMetricsStep>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  String? _selectedGender;
  late double _heightCm;
  late double _weightKg;

  // ── Birim sistemi state ──
  bool _isImperial = false;

  // Picker değerleri
  late FixedExtentScrollController _heightController;
  late FixedExtentScrollController _weightController;

  // ── Metrik aralıklar ──
  static const double _minHeightCm = 140;
  static const double _maxHeightCm = 220;
  static const double _minWeightKg = 40;
  static const double _maxWeightKg = 200;

  // ── Imperial aralıklar ──
  static const double _minHeightIn = 55;  // ~140 cm
  static const double _maxHeightIn = 87;  // ~220 cm
  static const double _minWeightLbs = 88; // ~40 kg
  static const double _maxWeightLbs = 440; // ~200 kg

  double get _activeMinHeight => _isImperial ? _minHeightIn : _minHeightCm;
  double get _activeMaxHeight => _isImperial ? _maxHeightIn : _maxHeightCm;
  double get _activeMinWeight => _isImperial ? _minWeightLbs : _minWeightKg;
  double get _activeMaxWeight => _isImperial ? _maxWeightLbs : _maxWeightKg;

  /// Gösterim değeri — picker'da gösterilen değer.
  double get _displayHeight => _isImperial
      ? UnitConverter.cmToInch(_heightCm)
      : _heightCm;

  double get _displayWeight => _isImperial
      ? UnitConverter.kgToLbs(_weightKg)
      : _weightKg;

  String get _heightUnit => _isImperial ? 'in' : 'cm';
  String get _weightUnit => _isImperial ? 'lbs' : 'kg';

  @override
  void initState() {
    super.initState();
    _selectedGender = widget.initialGender;
    _heightCm = widget.initialHeight ?? 175;
    _weightKg = widget.initialWeight ?? 70;
    _isImperial = widget.initialWeightUnit == 'lbs';

    _heightController = FixedExtentScrollController(
      initialItem: (_displayHeight - _activeMinHeight).round().clamp(0, (_activeMaxHeight - _activeMinHeight).toInt()),
    );
    _weightController = FixedExtentScrollController(
      initialItem: (_displayWeight - _activeMinWeight).round().clamp(0, (_activeMaxWeight - _activeMinWeight).toInt()),
    );
    // İlk değerlerle validate et
    WidgetsBinding.instance.addPostFrameCallback((_) => _validate());
  }

  @override
  void dispose() {
    _heightController.dispose();
    _weightController.dispose();
    super.dispose();
  }

  void _validate() {
    final isValid = _selectedGender != null;
    widget.onValidChanged(isValid);
    if (isValid) {
      widget.onChanged((
        gender: _selectedGender!,
        height: _heightCm,
        weight: _weightKg,
        weightUnit: _isImperial ? 'lbs' : 'kg',
        distanceUnit: _isImperial ? 'mi' : 'km',
      ));
    }
  }

  void _selectGender(String gender) {
    HapticFeedback.selectionClick();
    setState(() => _selectedGender = gender);
    _validate();
  }

  /// Birim sistemi değiştiğinde picker'ları yeniden oluştur.
  void _toggleUnitSystem(bool imperial) {
    if (_isImperial == imperial) return;
    HapticFeedback.mediumImpact();
    setState(() {
      _isImperial = imperial;
      // Picker controller'ları yeniden oluştur
      _heightController.dispose();
      _weightController.dispose();
      _heightController = FixedExtentScrollController(
        initialItem: (_displayHeight - _activeMinHeight).round().clamp(0, (_activeMaxHeight - _activeMinHeight).toInt()),
      );
      _weightController = FixedExtentScrollController(
        initialItem: (_displayWeight - _activeMinWeight).round().clamp(0, (_activeMaxWeight - _activeMinWeight).toInt()),
      );
    });
    _validate();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 40),

          Text(
            'Fiziksel Bilgilerin',
            style: GoogleFonts.outfit(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Antrenman programını kişiselleştirmek için kullanılır.',
            style: GoogleFonts.inter(
              fontSize: 15,
              color: Colors.white.withValues(alpha: 0.6),
              height: 1.5,
            ),
          ),
          const SizedBox(height: 20),

          // ── Birim Sistemi Toggle ──
          _buildUnitToggle(),
          const SizedBox(height: 20),

          // ── Cinsiyet Seçimi ──
          Row(
            children: [
              _buildGenderCard('male', 'Erkek', Icons.male_rounded),
              const SizedBox(width: 12),
              _buildGenderCard('female', 'Kadın', Icons.female_rounded),
              const SizedBox(width: 12),
              _buildGenderCard('prefer_not_to_say', 'Belirtmek\nİstemiyorum', Icons.person_off_rounded),
            ],
          ),
          const SizedBox(height: 28),

          // ── Boy & Kilo Picker'ları ──
          Row(
            children: [
              // Boy
              Expanded(
                child: _buildWheelPicker(
                  label: 'Boy',
                  unit: _heightUnit,
                  controller: _heightController,
                  min: _activeMinHeight,
                  max: _activeMaxHeight,
                  currentValue: _displayHeight.roundToDouble(),
                  onChanged: (value) {
                    final displayVal = _activeMinHeight + value;
                    setState(() {
                      _heightCm = _isImperial
                          ? UnitConverter.inchToCm(displayVal)
                          : displayVal;
                    });
                    _validate();
                  },
                ),
              ),
              const SizedBox(width: 16),
              // Kilo
              Expanded(
                child: _buildWheelPicker(
                  label: 'Kilo',
                  unit: _weightUnit,
                  controller: _weightController,
                  min: _activeMinWeight,
                  max: _activeMaxWeight,
                  currentValue: _displayWeight.roundToDouble(),
                  onChanged: (value) {
                    final displayVal = _activeMinWeight + value;
                    setState(() {
                      _weightKg = _isImperial
                          ? UnitConverter.lbsToKg(displayVal)
                          : displayVal;
                    });
                    _validate();
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // BİRİM SİSTEMİ TOGGLE
  // ═══════════════════════════════════════════════════

  Widget _buildUnitToggle() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          _buildToggleOption(
            label: 'Metrik (kg/cm)',
            isSelected: !_isImperial,
            onTap: () => _toggleUnitSystem(false),
          ),
          _buildToggleOption(
            label: 'Imperial (lbs/in)',
            isSelected: _isImperial,
            onTap: () => _toggleUnitSystem(true),
          ),
        ],
      ),
    );
  }

  Widget _buildToggleOption({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeInOut,
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected
                ? Colors.white.withValues(alpha: 0.12)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Center(
            child: Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                color: isSelected
                    ? Colors.white
                    : Colors.white.withValues(alpha: 0.4),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGenderCard(String value, String label, IconData icon) {
    final isSelected = _selectedGender == value;
    return Expanded(
      child: GestureDetector(
        onTap: () => _selectGender(value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeInOut,
          padding: const EdgeInsets.symmetric(vertical: 18),
          decoration: BoxDecoration(
            color: isSelected
                ? Colors.white.withValues(alpha: 0.12)
                : Colors.white.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected ? Colors.white : Colors.transparent,
              width: isSelected ? 1.5 : 0,
            ),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: Colors.white.withValues(alpha: 0.1),
                      blurRadius: 12,
                      spreadRadius: 0,
                    ),
                  ]
                : [],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                color: isSelected
                    ? Colors.white
                    : Colors.white.withValues(alpha: 0.4),
                size: 28,
              ),
              const SizedBox(height: 6),
              Text(
                label,
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  color: isSelected
                      ? Colors.white
                      : Colors.white.withValues(alpha: 0.5),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWheelPicker({
    required String label,
    required String unit,
    required FixedExtentScrollController controller,
    required double min,
    required double max,
    required double currentValue,
    required ValueChanged<int> onChanged,
  }) {
    final count = (max - min).toInt() + 1;
    return Column(
      children: [
        // Etiket + Değer
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 13,
                color: Colors.white.withValues(alpha: 0.5),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${currentValue.toInt()} $unit',
              style: GoogleFonts.outfit(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        // Wheel Picker
        Container(
          height: 150,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(14),
          ),
          child: CupertinoTheme(
            data: const CupertinoThemeData(brightness: Brightness.dark),
            child: CupertinoPicker(
              scrollController: controller,
              itemExtent: 36,
              magnification: 1.1,
              squeeze: 1.2,
              diameterRatio: 1.5,
              selectionOverlay: Container(
                decoration: BoxDecoration(
                  border: Border.symmetric(
                    horizontal: BorderSide(
                      color: Colors.white.withValues(alpha: 0.2),
                      width: 0.5,
                    ),
                  ),
                ),
              ),
              onSelectedItemChanged: (index) {
                HapticFeedback.selectionClick();
                onChanged(index);
              },
              children: List.generate(count, (index) {
                final value = (min + index).toInt();
                return Center(
                  child: Text(
                    '$value',
                    style: GoogleFonts.outfit(
                      fontSize: 20,
                      fontWeight: FontWeight.w500,
                      color: Colors.white.withValues(alpha: 0.9),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ],
    );
  }
}
