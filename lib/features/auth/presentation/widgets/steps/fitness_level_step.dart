// ─────────────────────────────────────────────────────
// Just One+ — Adım 4: Fitness Seviyesi
// 4 seçenekli premium kartlar — neon glow seçim efekti.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

/// Antrenman seviyesi seçim adımı.
///
/// 4 kart: Başlangıç / Orta Seviye / İleri Seviye / İleri Düzey Sporcu
/// Seçili kart → neon border glow + haptic feedback.
class FitnessLevelStep extends StatefulWidget {
  final String? initialLevel;
  final ValueChanged<String> onChanged;
  final ValueChanged<bool> onValidChanged;

  const FitnessLevelStep({
    super.key,
    this.initialLevel,
    required this.onChanged,
    required this.onValidChanged,
  });

  @override
  State<FitnessLevelStep> createState() => _FitnessLevelStepState();
}

class _FitnessLevelStepState extends State<FitnessLevelStep>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  String? _selectedLevel;

  static const _levels = [
    (
      key: 'beginner',
      title: 'Başlangıç',
      subtitle: 'Spora yeni başlıyorum',
      emoji: '🌱',
    ),
    (
      key: 'intermediate',
      title: 'Orta Seviye',
      subtitle: 'Düzenli olarak antrenman yapıyorum',
      emoji: '💪',
    ),
    (
      key: 'advanced',
      title: 'İleri Seviye',
      subtitle: 'Uzun süredir düzenli antrenman yapıyorum',
      emoji: '🔥',
    ),
    (
      key: 'elite',
      title: 'İleri Düzey Sporcu',
      subtitle: 'Yüksek antrenman deneyimine sahibim',
      emoji: '🏆',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _selectedLevel = widget.initialLevel;
  }

  void _select(String level) {
    HapticFeedback.selectionClick();
    setState(() => _selectedLevel = level);
    widget.onValidChanged(true);
    widget.onChanged(level);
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
            'Antrenman Seviyen',
            style: GoogleFonts.outfit(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Programını deneyimine ve seviyene göre şekillendirelim.',
            style: GoogleFonts.inter(
              fontSize: 15,
              color: Colors.white.withValues(alpha: 0.6),
              height: 1.5,
            ),
          ),
          const SizedBox(height: 28),

          ...List.generate(_levels.length, (index) {
            final level = _levels[index];
            final isSelected = _selectedLevel == level.key;
            return Padding(
              padding: EdgeInsets.only(
                bottom: index < _levels.length - 1 ? 12 : 0,
              ),
              child: _SelectionCard(
                emoji: level.emoji,
                title: level.title,
                subtitle: level.subtitle,
                isSelected: isSelected,
                onTap: () => _select(level.key),
              ),
            );
          }),
        ],
      ),
    );
  }
}

/// Tekrar kullanılabilir premium seçim kartı.
class _SelectionCard extends StatelessWidget {
  final String emoji;
  final String title;
  final String subtitle;
  final bool isSelected;
  final VoidCallback onTap;

  const _SelectionCard({
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: isSelected
              ? Colors.white.withValues(alpha: 0.1)
              : Colors.white.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? Colors.white : Colors.white.withValues(alpha: 0.08),
            width: isSelected ? 1.5 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.white.withValues(alpha: 0.08),
                    blurRadius: 16,
                    spreadRadius: 0,
                  ),
                ]
              : [],
        ),
        child: Row(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 28)),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.outfit(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: isSelected
                          ? Colors.white
                          : Colors.white.withValues(alpha: 0.8),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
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
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected
                      ? Colors.white
                      : Colors.white.withValues(alpha: 0.2),
                  width: isSelected ? 6 : 1.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
