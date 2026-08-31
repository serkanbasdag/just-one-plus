// ─────────────────────────────────────────────────────
// Just One+ — Exercise List Item (Session Kartı)
// Beyaz kart tasarımlı tekil egzersiz öğesi.
// Check/Uncheck anında — onay modalı YOKTUR.
// ─── Title Case + Ağırlık Subtitle + Info Navigation ───
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/extensions/string_extensions.dart';
import '../../../../core/presentation/widgets/cached_image.dart';

import '../../domain/models/workout_session_model.dart';
import '../widgets/data_entry_drawer.dart';
import '../../presentation/screens/exercise_detail_screen.dart';

/// Antrenman oturumundaki tekil egzersiz kartı.
///
/// [onToggleComplete] çağrıldığında onay sorulmaz, anında toggle olur.
/// [onTapBody] çağrıldığında BottomSheet açılır.
class ExerciseListItem extends StatelessWidget {
  /// Egzersiz ve set bilgileri.
  final ExerciseWithSets exerciseWithSets;

  /// Bu egzersiz tamamlandı mı?
  final bool isCompleted;

  /// BottomSheet'ten girilen veri (opsiyonel).
  final ExerciseEntryResult? entryData;

  /// Tik toggle callback'i (onay sorulmaz).
  final VoidCallback onToggleComplete;

  /// Kart gövdesine tıklama callback'i (BottomSheet açar).
  final VoidCallback onTapBody;

  const ExerciseListItem({
    super.key,
    required this.exerciseWithSets,
    required this.isCompleted,
    required this.onToggleComplete,
    required this.onTapBody,
    this.entryData,
  });

  @override
  Widget build(BuildContext context) {
    final exercise = exerciseWithSets.exercise;
    final sets = exerciseWithSets.sets;
    final hasImage = exercise.safeImageUrl != null;

    // ── Subtitle: Girilen veri varsa onu, yoksa planlanan set bilgisini göster ──
    // entryData.summaryText zaten tip-aware: reps→"set×tekrar|kg", duration→"set×süre", distance→"set×km"
    String summaryText;
    if (entryData != null) {
      summaryText = entryData!.summaryText;
    } else {
      // Planlanan veriden subtitle oluştur
      // exercise_results'ta type bilgisi yoksa varsayılan olarak reps kabul et
      final plannedReps = sets.isNotEmpty ? sets.first.reps ?? 10 : 10;
      final plannedWeight = sets.isNotEmpty ? sets.first.weight : null;
      if (plannedWeight != null && plannedWeight > 0) {
        final weightStr = plannedWeight % 1 == 0
            ? plannedWeight.toInt().toString()
            : plannedWeight.toStringAsFixed(1);
        summaryText = '${sets.length} set × $plannedReps tekrar | $weightStr kg';
      } else {
        summaryText = '${sets.length} set × $plannedReps tekrar | Vücut Ağırlığı';
      }
    }

    return GestureDetector(
      onTap: onTapBody,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
        decoration: BoxDecoration(
          color: isCompleted
              ? const Color(0xFFC8E6C9)
              : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isCompleted
                ? const Color(0xFF66BB6A).withValues(alpha: 0.4)
                : Colors.transparent,
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.white.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // ── Sol: Egzersiz Görseli ──
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Container(
                width: 44,
                height: 44,
                color: Colors.black.withValues(alpha: 0.05),
                child: hasImage
                    ? CachedImage(
                        imageUrl: exercise.safeImageUrl!,
                        width: 44,
                        height: 44,
                        fit: BoxFit.cover,
                        errorWidget: _buildPlaceholderIcon(),
                      )
                    : _buildPlaceholderIcon(),
              ),
            ),
            const SizedBox(width: 10),

            // ── Orta: İsim (Title Case) + Özet (Ağırlıklı) ──
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    exercise.name.toTitleCase,
                    style: GoogleFonts.outfit(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: isCompleted
                          ? Colors.black54
                          : Colors.black,
                      decoration: isCompleted
                          ? TextDecoration.lineThrough
                          : null,
                      decorationColor: Colors.black38,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 1),
                  Text(
                    summaryText,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: entryData != null
                          ? FontWeight.w600
                          : FontWeight.w400,
                      color: entryData != null
                          ? Colors.black.withValues(alpha: 0.7)
                          : Colors.black.withValues(alpha: 0.35),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),

            // ── Info İkonu — Egzersiz Detay Navigasyonu ──
            GestureDetector(
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ExerciseDetailScreen(
                      exerciseId: exercise.id,
                      initialExercise: exercise,
                    ),
                  ),
                );
              },
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Icon(
                  Icons.info_outline_rounded,
                  color: Colors.grey.shade400,
                  size: 20,
                ),
              ),
            ),
            const SizedBox(width: 4),

            // ── Sağ: Check/Uncheck Toggle ──
            GestureDetector(
              onTap: onToggleComplete,
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  transitionBuilder: (child, anim) =>
                      ScaleTransition(scale: anim, child: child),
                  child: Icon(
                    isCompleted
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    key: ValueKey(isCompleted),
                    color: isCompleted
                        ? const Color(0xFFE53935)
                        : Colors.grey.shade300,
                    size: 24,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlaceholderIcon() {
    return Icon(
      Icons.fitness_center_rounded,
      color: Colors.black.withValues(alpha: 0.25),
      size: 18,
    );
  }
}

/// Egzersizler arasındaki dinlenme ayırıcısı.
class RestDivider extends StatelessWidget {
  final int seconds;

  const RestDivider({super.key, required this.seconds});

  String get _label {
    if (seconds >= 60) {
      final min = seconds ~/ 60;
      final sec = seconds % 60;
      return sec > 0 ? '$min dk $sec sn dinlen' : '$min dk dinlen';
    }
    return '$seconds sn dinlen';
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Divider(
              color: Colors.white.withValues(alpha: 0.08),
              thickness: 1,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.timer_outlined,
                  size: 14,
                  color: Colors.white.withValues(alpha: 0.25),
                ),
                const SizedBox(width: 6),
                Text(
                  _label,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: Colors.white.withValues(alpha: 0.3),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Divider(
              color: Colors.white.withValues(alpha: 0.08),
              thickness: 1,
            ),
          ),
        ],
      ),
    );
  }
}
