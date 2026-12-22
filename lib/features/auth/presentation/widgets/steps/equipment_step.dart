// ─────────────────────────────────────────────────────
// Just One+ — Adım 7: Antrenman Ortamı
// Son adım — 3 kart: Spor Salonu / Ev Antrenmanı / Açık Hava.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

/// Antrenman ortamı seçim adımı (son adım).
///
/// 3 kart: Spor Salonu / Ev Antrenmanı / Açık Hava — çoklu seçim (multi-select).
class EquipmentStep extends StatefulWidget {
  final List<String>? initialEquipment;
  final ValueChanged<List<String>> onChanged;
  final ValueChanged<bool> onValidChanged;

  const EquipmentStep({
    super.key,
    this.initialEquipment,
    required this.onChanged,
    required this.onValidChanged,
  });

  @override
  State<EquipmentStep> createState() => _EquipmentStepState();
}

class _EquipmentStepState extends State<EquipmentStep>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  List<String> _selectedEquipment = [];

  static const _options = [
    (
      key: 'gym',
      title: 'Spor Salonu',
      subtitle: 'Serbest ağırlıklar ve makinelere tam erişim',
      emoji: '🏋️',
      color: Color(0xFFA855F7),
    ),
    (
      key: 'home',
      title: 'Ev Antrenmanı',
      subtitle: 'Dambıl, direnç bandı veya vücut ağırlığı',
      emoji: '🏠',
      color: Color(0xFF22D3EE),
    ),
    (
      key: 'outdoor',
      title: 'Açık Hava',
      subtitle: 'Açık alan, koşu ve vücut ağırlığı egzersizleri',
      emoji: '🌲',
      color: Color(0xFF4ADE80),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _selectedEquipment = widget.initialEquipment != null ? List<String>.from(widget.initialEquipment!) : [];
  }

  void _select(String equipment) {
    HapticFeedback.mediumImpact();
    setState(() {
      if (_selectedEquipment.contains(equipment)) {
        _selectedEquipment.remove(equipment);
      } else {
        _selectedEquipment.add(equipment);
      }
    });
    widget.onValidChanged(_selectedEquipment.isNotEmpty);
    widget.onChanged(List<String>.from(_selectedEquipment));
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
            'Antrenman Ortamın',
            style: GoogleFonts.outfit(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Programını çalışacağın ortama ve ekipmanlarına göre uyarlayalım.',
            style: GoogleFonts.inter(
              fontSize: 15,
              color: Colors.white.withValues(alpha: 0.6),
              height: 1.5,
            ),
          ),
          const SizedBox(height: 28),

          ...List.generate(_options.length, (index) {
            final opt = _options[index];
            final isSelected = _selectedEquipment.contains(opt.key);
            return Padding(
              padding: EdgeInsets.only(
                bottom: index < _options.length - 1 ? 14 : 0,
              ),
              child: GestureDetector(
                onTap: () => _select(opt.key),
                child: AnimatedScale(
                  scale: isSelected ? 1.02 : 1.0,
                  duration: const Duration(milliseconds: 200),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeInOut,
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? opt.color.withValues(alpha: 0.12)
                          : Colors.white.withValues(alpha: 0.04),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: isSelected
                            ? opt.color.withValues(alpha: 0.6)
                            : Colors.white.withValues(alpha: 0.08),
                        width: isSelected ? 1.5 : 1,
                      ),
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                color: opt.color.withValues(alpha: 0.15),
                                blurRadius: 20,
                                spreadRadius: 0,
                              ),
                            ]
                          : [],
                    ),
                    child: Row(
                      children: [
                        Text(
                          opt.emoji,
                          style: const TextStyle(fontSize: 36),
                        ),
                        const SizedBox(width: 18),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                opt.title,
                                style: GoogleFonts.outfit(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w700,
                                  color: isSelected
                                      ? Colors.white
                                      : Colors.white.withValues(alpha: 0.8),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                opt.subtitle,
                                style: GoogleFonts.inter(
                                  fontSize: 13,
                                  color: Colors.white.withValues(alpha: 0.45),
                                ),
                              ),
                            ],
                          ),
                        ),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isSelected ? opt.color : Colors.transparent,
                            border: Border.all(
                              color: isSelected
                                  ? opt.color
                                  : Colors.white.withValues(alpha: 0.2),
                              width: 2,
                            ),
                          ),
                          child: isSelected
                              ? const Icon(
                                  Icons.check_rounded,
                                  color: Colors.white,
                                  size: 16,
                                )
                              : null,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
