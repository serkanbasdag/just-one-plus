// ─────────────────────────────────────────────────────
// Just One+ — Assigned Exercise Card Widget
// Eğitmenin atadığı tekil egzersiz kartı.
// Premium tasarım — Animasyonlu completion checkbox.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../../../app/theme/app_colors.dart';
import '../../data/models/assigned_workout_exercise_model.dart';

/// Atanmış antrenman egzersiz kartı.
///
/// Premium dark-theme tasarım:
/// - Sol: Egzersiz thumbnail (56x56 rounded)
/// - Orta: Egzersiz adı + eğitmenin atadığı özel değerler
/// - Sağ: Animasyonlu tamamlama checkbox'ı
///
/// Tamamlanma durumunda:
/// - Kart arka planı yeşil tint alır
/// - Egzersiz adı üstü çizili olur
/// - Opacity azalır (soft fade)
class AssignedExerciseCard extends StatelessWidget {
  /// Egzersiz verisi (model).
  final AssignedWorkoutExerciseModel exerciseData;

  /// Checkbox tıklama callback'i.
  final VoidCallback onToggleComplete;

  /// Liste sırası (stagger animasyonu için).
  final int index;

  const AssignedExerciseCard({
    super.key,
    required this.exerciseData,
    required this.onToggleComplete,
    required this.index,
  });

  @override
  Widget build(BuildContext context) {
    final isCompleted = exerciseData.isCompleted;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isCompleted
            ? const Color(0xFF0A1F10) // Tamamlanmış — yumuşak yeşil tint
            : AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isCompleted
              ? const Color(0xFF1A4A2A) // Yeşil kenarlık
              : AppColors.border,
          width: 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            // Haptic feedback — premium his
            HapticFeedback.lightImpact();
            onToggleComplete();
          },
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 250),
            opacity: isCompleted ? 0.7 : 1.0,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  // ── Egzersiz Thumbnail ──
                  _buildThumbnail(),
                  const SizedBox(width: 14),

                  // ── Egzersiz Bilgileri ──
                  Expanded(child: _buildInfo(isCompleted)),

                  const SizedBox(width: 12),

                  // ── Tamamlama Checkbox ──
                  _buildCheckbox(isCompleted),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Egzersiz küçük görseli — CachedNetworkImage ile.
  Widget _buildThumbnail() {
    final imageUrl = exerciseData.imageUrl;

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          color: AppColors.surfaceHigh,
          borderRadius: BorderRadius.circular(12),
        ),
        child: imageUrl != null && imageUrl.isNotEmpty
            ? CachedNetworkImage(
                memCacheWidth: 600, fadeInDuration: Duration.zero, fadeOutDuration: Duration.zero, placeholderFadeInDuration: Duration.zero,
                imageUrl: imageUrl,
                width: 56,
                height: 56,
                fit: BoxFit.cover,
                placeholder: (context, url) => Container(
                  color: AppColors.surfaceHigh,
                  child: const Center(
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        color: Color(0xFF00E5FF),
                        strokeWidth: 1.5,
                      ),
                    ),
                  ),
                ),
                errorWidget: (context, url, error) => _buildPlaceholderIcon(),
              )
            : _buildPlaceholderIcon(),
      ),
    );
  }

  /// Görseli olmayan egzersizler için placeholder ikon.
  Widget _buildPlaceholderIcon() {
    return Container(
      width: 56,
      height: 56,
      color: AppColors.surfaceHigh,
      child: Icon(
        Icons.fitness_center_rounded,
        color: Colors.white.withValues(alpha: 0.2),
        size: 24,
      ),
    );
  }

  /// Egzersiz adı + eğitmenin atadığı özel değerler.
  Widget _buildInfo(bool isCompleted) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Egzersiz adı
        Text(
          exerciseData.exerciseName,
          style: GoogleFonts.outfit(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: AppColors.onBackground,
            decoration: isCompleted ? TextDecoration.lineThrough : null,
            decorationColor: Colors.white38,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 5),

        // Set • Tekrar • Ağırlık • Dinlenme
        Text(
          exerciseData.subtitle,
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w400,
            color: AppColors.onBackgroundSubtle,
            height: 1.3,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  /// Premium animasyonlu tamamlama checkbox'ı.
  ///
  /// Unchecked: Boş daire kenarlık (subtle beyaz)
  /// Checked: Yeşil gradient daire + beyaz onay ikonu + scale animasyonu
  Widget _buildCheckbox(bool isCompleted) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: isCompleted
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF2ECC71), Color(0xFF27AE60)],
              )
            : null,
        color: isCompleted ? null : Colors.transparent,
        border: Border.all(
          color: isCompleted
              ? Colors.transparent
              : Colors.white.withValues(alpha: 0.2),
          width: 1.5,
        ),
        boxShadow: isCompleted
            ? [
                BoxShadow(
                  color: const Color(0xFF2ECC71).withValues(alpha: 0.3),
                  blurRadius: 8,
                  spreadRadius: 0,
                ),
              ]
            : null,
      ),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        transitionBuilder: (child, animation) {
          return ScaleTransition(scale: animation, child: child);
        },
        child: isCompleted
            ? const Icon(
                Icons.check_rounded,
                key: ValueKey('checked'),
                color: Colors.white,
                size: 18,
              )
            : const SizedBox.shrink(key: ValueKey('unchecked')),
      ),
    );
  }
}
