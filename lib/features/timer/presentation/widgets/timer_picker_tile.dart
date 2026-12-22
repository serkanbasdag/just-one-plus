// ─────────────────────────────────────────────────────
// Just One+ — Timer Picker Tile
// CupertinoTimerPicker / ListWheelScrollView sarmalayıcı.
// Tıklanınca modal açar — klavye ASLA açılmaz.
// "Diğer" seçeneği ile custom sayı girişi.
// ─────────────────────────────────────────────────────

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/theme/app_colors.dart';

/// Süre gösterim formatlayıcı.
String formatDuration(Duration d) {
  final hours = d.inHours;
  final minutes = d.inMinutes.remainder(60);
  final seconds = d.inSeconds.remainder(60);

  if (hours > 0) {
    return '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }
  return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
}

/// Tıklanınca CupertinoTimerPicker açan premium tile.
class TimerPickerTile extends StatelessWidget {
  final String label;
  final Duration value;
  final Color accentColor;
  final ValueChanged<Duration> onChanged;
  final CupertinoTimerPickerMode pickerMode;
  final Duration? minimumDuration;

  const TimerPickerTile({
    super.key,
    required this.label,
    required this.value,
    required this.accentColor,
    required this.onChanged,
    this.pickerMode = CupertinoTimerPickerMode.ms,
    this.minimumDuration,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _showPicker(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: AppColors.surfaceHigh,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: accentColor.withValues(alpha: 0.2),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: Colors.white.withValues(alpha: 0.7),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: accentColor.withValues(alpha: 0.3),
                  width: 1,
                ),
              ),
              child: Text(
                formatDuration(value),
                style: GoogleFonts.outfit(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: accentColor,
                  letterSpacing: 1.0,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showPicker(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _SmartDurationPicker(
        label: label,
        initialValue: value,
        accentColor: accentColor,
        minimumDuration: minimumDuration,
        pickerMode: pickerMode,
        onConfirm: (d) {
          onChanged(d);
          Navigator.of(ctx).pop();
        },
      ),
    );
  }
}

/// Custom duration picker with visual snap-back validation.
/// Kullanıcı minimum sürenin altına inerse tekerlek otomatik
/// olarak kayarak (animate) minimum değere geri çekilir.
class _SmartDurationPicker extends StatefulWidget {
  final String label;
  final Duration initialValue;
  final Color accentColor;
  final Duration? minimumDuration;
  final CupertinoTimerPickerMode pickerMode;
  final ValueChanged<Duration> onConfirm;

  const _SmartDurationPicker({
    required this.label,
    required this.initialValue,
    required this.accentColor,
    required this.onConfirm,
    this.minimumDuration,
    this.pickerMode = CupertinoTimerPickerMode.ms,
  });

  @override
  State<_SmartDurationPicker> createState() => _SmartDurationPickerState();
}

class _SmartDurationPickerState extends State<_SmartDurationPicker> {
  late FixedExtentScrollController _minCtrl;
  late FixedExtentScrollController _secCtrl;
  late int _minutes;
  late int _seconds;
  bool _isSnapping = false;

  @override
  void initState() {
    super.initState();
    _minutes = widget.initialValue.inMinutes.remainder(60);
    _seconds = widget.initialValue.inSeconds.remainder(60);
    _minCtrl = FixedExtentScrollController(initialItem: _minutes);
    _secCtrl = FixedExtentScrollController(initialItem: _seconds);
  }

  @override
  void dispose() {
    _minCtrl.dispose();
    _secCtrl.dispose();
    super.dispose();
  }

  Duration get _currentDuration =>
      Duration(minutes: _minutes, seconds: _seconds);

  void _checkAndSnap() {
    final min = widget.minimumDuration;
    if (min == null || _isSnapping) return;

    if (_currentDuration < min) {
      _isSnapping = true;
      final targetMin = min.inMinutes.remainder(60);
      final targetSec = min.inSeconds.remainder(60);

      // Animate back
      Future.delayed(const Duration(milliseconds: 200), () {
        if (!mounted) return;
        _minCtrl.animateToItem(
          targetMin,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOutBack,
        );
        _secCtrl.animateToItem(
          targetSec,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOutBack,
        );
        setState(() {
          _minutes = targetMin;
          _seconds = targetSec;
        });
        Future.delayed(const Duration(milliseconds: 400), () {
          _isSnapping = false;
        });
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 320,
      decoration: const BoxDecoration(
        color: AppColors.surfaceHighest,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(children: [
        const SizedBox(height: 12),
        Container(
          width: 40, height: 4,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        // Header
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(widget.label, style: GoogleFonts.outfit(
                fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white,
              )),
              GestureDetector(
                onTap: () => widget.onConfirm(_currentDuration),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: widget.accentColor,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text('Tamam', style: GoogleFonts.inter(
                    fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white,
                  )),
                ),
              ),
            ],
          ),
        ),
        const Divider(color: AppColors.divider, height: 1),
        // Dual wheel picker
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Minutes wheel
              SizedBox(
                width: 80,
                child: ListWheelScrollView.useDelegate(
                  controller: _minCtrl,
                  itemExtent: 44,
                  diameterRatio: 1.3,
                  perspective: 0.003,
                  physics: const FixedExtentScrollPhysics(),
                  onSelectedItemChanged: (i) {
                    _minutes = i;
                    _checkAndSnap();
                  },
                  childDelegate: ListWheelChildBuilderDelegate(
                    childCount: 60,
                    builder: (ctx, i) => Center(child: Text(
                      '$i',
                      style: GoogleFonts.outfit(
                        fontSize: i == _minutes ? 28 : 20,
                        fontWeight: i == _minutes ? FontWeight.w800 : FontWeight.w400,
                        color: i == _minutes
                            ? widget.accentColor
                            : Colors.white.withValues(alpha: 0.25),
                      ),
                    )),
                  ),
                ),
              ),
              // "dk." label
              Text('dk.', style: GoogleFonts.inter(
                fontSize: 14, fontWeight: FontWeight.w600,
                color: Colors.white.withValues(alpha: 0.4),
              )),
              const SizedBox(width: 24),
              // Seconds wheel
              SizedBox(
                width: 80,
                child: ListWheelScrollView.useDelegate(
                  controller: _secCtrl,
                  itemExtent: 44,
                  diameterRatio: 1.3,
                  perspective: 0.003,
                  physics: const FixedExtentScrollPhysics(),
                  onSelectedItemChanged: (i) {
                    _seconds = i;
                    _checkAndSnap();
                  },
                  childDelegate: ListWheelChildBuilderDelegate(
                    childCount: 60,
                    builder: (ctx, i) => Center(child: Text(
                      '$i',
                      style: GoogleFonts.outfit(
                        fontSize: i == _seconds ? 28 : 20,
                        fontWeight: i == _seconds ? FontWeight.w800 : FontWeight.w400,
                        color: i == _seconds
                            ? widget.accentColor
                            : Colors.white.withValues(alpha: 0.25),
                      ),
                    )),
                  ),
                ),
              ),
              Text('sn.', style: GoogleFonts.inter(
                fontSize: 14, fontWeight: FontWeight.w600,
                color: Colors.white.withValues(alpha: 0.4),
              )),
            ],
          ),
        ),
      ]),
    );
  }
}

/// Sayı (Rounds/Tur) seçmek için wheel picker tile.
/// Gelişmiş merkez vizör + "Diğer" custom giriş.
class NumberPickerTile extends StatelessWidget {
  final String label;
  final int value;
  final Color accentColor;
  final ValueChanged<int> onChanged;
  final int minValue;
  final int maxValue;

  const NumberPickerTile({
    super.key,
    required this.label,
    required this.value,
    required this.accentColor,
    required this.onChanged,
    this.minValue = 1,
    this.maxValue = 100,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _showPicker(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: AppColors.surfaceHigh,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: accentColor.withValues(alpha: 0.2),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: Colors.white.withValues(alpha: 0.7),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: accentColor.withValues(alpha: 0.3),
                  width: 1,
                ),
              ),
              child: Text(
                '$value',
                style: GoogleFonts.outfit(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: accentColor,
                  letterSpacing: 1.0,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showPicker(BuildContext context) {
    int tempValue = value;
    // +1 for "Diğer" entry at the end
    final totalItems = maxValue - minValue + 1 + 1;
    final initialItem = value - minValue;
    final controller =
        FixedExtentScrollController(initialItem: initialItem);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Container(
          height: 340,
          decoration: const BoxDecoration(
            color: AppColors.surfaceHighest,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      label,
                      style: GoogleFonts.outfit(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    GestureDetector(
                      onTap: () {
                        onChanged(tempValue);
                        Navigator.of(ctx).pop();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: accentColor,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'Tamam',
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(color: AppColors.divider, height: 1),
              // Enhanced wheel picker
              Expanded(
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Vizör — merkezdeki seçili alanı belirten kutu
                    Container(
                      height: 52,
                      margin: const EdgeInsets.symmetric(horizontal: 60),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: accentColor.withValues(alpha: 0.35),
                          width: 1.5,
                        ),
                        color: accentColor.withValues(alpha: 0.06),
                      ),
                    ),
                    // Wheel
                    ListWheelScrollView.useDelegate(
                      controller: controller,
                      itemExtent: 52,
                      diameterRatio: 1.3,
                      perspective: 0.003,
                      physics: const FixedExtentScrollPhysics(),
                      onSelectedItemChanged: (index) {
                        if (index < maxValue - minValue + 1) {
                          tempValue = index + minValue;
                        } else {
                          // "Diğer" seçildi — custom input aç
                          _showCustomInput(ctx, tempValue, (val) {
                            setModalState(() => tempValue = val);
                            onChanged(val);
                            Navigator.of(ctx).pop();
                          });
                        }
                      },
                      childDelegate: ListWheelChildBuilderDelegate(
                        childCount: totalItems,
                        builder: (context, index) {
                          if (index == totalItems - 1) {
                            // "Diğer" seçeneği
                            return Center(
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.edit_rounded,
                                    size: 16,
                                    color: accentColor.withValues(alpha: 0.6),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Diğer',
                                    style: GoogleFonts.inter(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w500,
                                      color: accentColor.withValues(alpha: 0.6),
                                      fontStyle: FontStyle.italic,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }

                          final num = index + minValue;
                          final isSelected = num == tempValue;
                          // Scale + opacity efekti
                          return Center(
                            child: AnimatedDefaultTextStyle(
                              duration: const Duration(milliseconds: 150),
                              style: GoogleFonts.outfit(
                                fontSize: isSelected ? 28 : 20,
                                fontWeight: isSelected
                                    ? FontWeight.w800
                                    : FontWeight.w400,
                                color: isSelected
                                    ? accentColor
                                    : Colors.white.withValues(alpha: 0.2),
                                letterSpacing: isSelected ? 1.0 : 0,
                              ),
                              child: Text('$num'),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// "Diğer" seçilince açılan minimalist custom input dialog.
  void _showCustomInput(
      BuildContext context, int currentVal, ValueChanged<int> onSubmit) {
    final textController = TextEditingController(text: '$currentVal');

    showDialog(
      context: context,
      barrierColor: Colors.black87,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceHighest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: Text(
          'Özel Değer',
          style: GoogleFonts.outfit(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        content: TextField(
          controller: textController,
          keyboardType: TextInputType.number,
          autofocus: true,
          textAlign: TextAlign.center,
          style: GoogleFonts.outfit(
            fontSize: 32,
            fontWeight: FontWeight.w800,
            color: accentColor,
          ),
          decoration: InputDecoration(
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: accentColor.withValues(alpha: 0.3),
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: accentColor.withValues(alpha: 0.2),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: accentColor,
                width: 2,
              ),
            ),
            filled: true,
            fillColor: accentColor.withValues(alpha: 0.05),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              'İptal',
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.white.withValues(alpha: 0.5),
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              final parsed = int.tryParse(textController.text);
              if (parsed != null && parsed >= 1) {
                Navigator.of(ctx).pop();
                onSubmit(parsed);
              }
            },
            child: Text(
              'Tamam',
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: accentColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
