// ─────────────────────────────────────────────────────
// Just One+ — Adım 6: Haftalık Müsaitlik
// 1-7 gün arası seçim — interactive numara kartları.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

/// Haftalık antrenman günü seçim adımı.
///
/// 1-7 arası numara kartları — seçili gün vurgulanır.
class AvailabilityStep extends StatefulWidget {
  final int? initialDays;
  final ValueChanged<int> onChanged;
  final ValueChanged<bool> onValidChanged;

  const AvailabilityStep({
    super.key,
    this.initialDays,
    required this.onChanged,
    required this.onValidChanged,
  });

  @override
  State<AvailabilityStep> createState() => _AvailabilityStepState();
}

class _AvailabilityStepState extends State<AvailabilityStep>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  int? _selectedDays;

  static const _dayLabels = {
    1: 'Haftada 1 gün',
    2: 'Haftada 2 gün',
    3: 'Haftada 3 gün — Önerilen',
    4: 'Haftada 4 gün',
    5: 'Haftada 5 gün',
    6: 'Haftada 6 gün',
    7: 'Her gün',
  };

  @override
  void initState() {
    super.initState();
    _selectedDays = widget.initialDays;
  }

  void _select(int days) {
    HapticFeedback.selectionClick();
    setState(() => _selectedDays = days);
    widget.onValidChanged(true);
    widget.onChanged(days);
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
            'Müsaitliğin',
            style: GoogleFonts.outfit(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Haftada kaç gün antrenman yapabilirsin?',
            style: GoogleFonts.inter(
              fontSize: 15,
              color: Colors.white.withValues(alpha: 0.6),
              height: 1.5,
            ),
          ),
          const SizedBox(height: 28),

          // ── Gün Sayısı Kartları ──
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: List.generate(7, (index) {
              final day = index + 1;
              final isSelected = _selectedDays == day;
              final isRecommended = day == 3;

              return GestureDetector(
                onTap: () => _select(day),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: (MediaQuery.of(context).size.width - 48 - 30) / 4,
                  height: 64,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? Colors.white.withValues(alpha: 0.15)
                        : Colors.white.withValues(alpha: 0.04),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isSelected
                          ? Colors.white
                          : Colors.white.withValues(alpha: 0.08),
                      width: isSelected ? 1.5 : 1,
                    ),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: Colors.white.withValues(alpha: 0.08),
                              blurRadius: 12,
                            ),
                          ]
                        : [],
                  ),
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: [
                      Text(
                        '$day',
                        style: GoogleFonts.outfit(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: isSelected
                              ? Colors.white
                              : Colors.white.withValues(alpha: 0.6),
                        ),
                      ),
                      if (isRecommended)
                        Positioned(
                          top: -4,
                          right: -4,
                          child: Text(
                            '⭐',
                            style: GoogleFonts.inter(fontSize: 10),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            }),
          ),

          const SizedBox(height: 24),

          // ── Seçili gün açıklaması ──
          if (_selectedDays != null)
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Container(
                key: ValueKey(_selectedDays),
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.calendar_today_rounded,
                      color: Colors.white54,
                      size: 18,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      _dayLabels[_selectedDays] ?? '',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        color: Colors.white.withValues(alpha: 0.7),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
