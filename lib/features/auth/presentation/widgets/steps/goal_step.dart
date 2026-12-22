// ─────────────────────────────────────────────────────
// Just One+ — Adım 5: Ana Hedef Seçimi
// Çoklu seçim (multi-select) — neon glow seçim efekti.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

/// Ana fitness hedefi seçim adımı.
///
/// 4 kart: Yağ Kaybı / Kas Gelişimi / Güç & Performans / Kondisyon
/// Çoklu seçim (multi-select) — seçili kart → scale animasyon + neon glow.
class GoalStep extends StatefulWidget {
  final List<String>? initialGoals;
  final ValueChanged<List<String>> onChanged;
  final ValueChanged<bool> onValidChanged;

  const GoalStep({
    super.key,
    this.initialGoals,
    required this.onChanged,
    required this.onValidChanged,
  });

  @override
  State<GoalStep> createState() => _GoalStepState();
}

class _GoalStepState extends State<GoalStep>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  List<String> _selectedGoals = [];

  static const _goals = [
    (
      key: 'weight_loss',
      title: 'Yağ Kaybı',
      subtitle: 'Yağ oranını azalt, daha fit bir görünüm kazan',
      emoji: '🔥',
      color: Color(0xFFFF6B35),
    ),
    (
      key: 'muscle_gain',
      title: 'Kas Gelişimi',
      subtitle: 'Kas kütlesini ve gücünü artır',
      emoji: '💪',
      color: Color(0xFF4ECDC4),
    ),
    (
      key: 'strength_performance',
      title: 'Güç & Performans',
      subtitle: 'Gücünü ve performansını geliştir',
      emoji: '⚡',
      color: Color(0xFF45B7D1),
    ),
    (
      key: 'general_fitness',
      title: 'Kondisyon',
      subtitle: 'Dayanıklılığını ve kondisyonunu geliştir',
      emoji: '🏃',
      color: Color(0xFF7C4DFF),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _selectedGoals = widget.initialGoals != null ? List<String>.from(widget.initialGoals!) : [];
  }

  void _select(String goal) {
    HapticFeedback.mediumImpact();
    setState(() {
      if (_selectedGoals.contains(goal)) {
        _selectedGoals.remove(goal);
      } else {
        _selectedGoals.add(goal);
      }
    });
    widget.onValidChanged(_selectedGoals.isNotEmpty);
    widget.onChanged(List<String>.from(_selectedGoals));
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 32),

          Text(
            'Ana Hedefin',
            style: GoogleFonts.outfit(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Programını hedefine göre şekillendirelim.',
            style: GoogleFonts.inter(
              fontSize: 15,
              color: Colors.white.withValues(alpha: 0.6),
              height: 1.5,
            ),
          ),
          const SizedBox(height: 24),

          ...List.generate(_goals.length, (index) {
            final goal = _goals[index];
            final isSelected = _selectedGoals.contains(goal.key);
            return Padding(
              padding: EdgeInsets.only(
                bottom: index < _goals.length - 1 ? 12 : 0,
              ),
              child: GestureDetector(
                onTap: () => _select(goal.key),
                child: AnimatedScale(
                  scale: isSelected ? 1.02 : 1.0,
                  duration: const Duration(milliseconds: 200),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeInOut,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? goal.color.withValues(alpha: 0.12)
                          : Colors.white.withValues(alpha: 0.04),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: isSelected
                            ? goal.color.withValues(alpha: 0.6)
                            : Colors.white.withValues(alpha: 0.08),
                        width: isSelected ? 1.5 : 1,
                      ),
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                color: goal.color.withValues(alpha: 0.15),
                                blurRadius: 20,
                                spreadRadius: 0,
                              ),
                            ]
                          : [],
                    ),
                    child: Row(
                      children: [
                        Text(
                          goal.emoji,
                          style: const TextStyle(fontSize: 36),
                        ),
                        const SizedBox(width: 18),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                goal.title,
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
                                goal.subtitle,
                                style: GoogleFonts.inter(
                                  fontSize: 13,
                                  color: Colors.white.withValues(alpha: 0.45),
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Seçim göstergesi
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isSelected
                                ? goal.color
                                : Colors.transparent,
                            border: Border.all(
                              color: isSelected
                                  ? goal.color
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
