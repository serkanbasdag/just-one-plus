// ─────────────────────────────────────────────────────
// Just One+ — Birleşik Egzersiz Kartı Widget (Unified Exercise Card)
// Uygulamanın TÜM egzersiz listelerinde kullanılacak tek kart tasarımı.
//
// Kullanım yerleri:
// 1. Antrenman Özeti (WorkoutSummaryScreen)
// 2. Egzersiz Dizilimi (WorkoutSeriesScreen)
// 3. Antrenman Oluşturucu / Düzenleyici (CreateWorkoutScreen)
//
// Opsiyonel parçalar:
// - showIndex: Sol taraftaki sıra numarası
// - showCheckmark: Sağdaki tamamlanma tiki + ok (Özet sayfasına özel)
// - showInfoButton: Sağdaki info ikonu (Detay sayfasına navigasyon)
// - showDragHandle: Sol taraftaki drag handle (Editor'a özel)
// - showCopyButton: Sağdaki kopyala ikonu (Editor'a özel)
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/extensions/string_extensions.dart';
import '../../../core/presentation/widgets/cached_image.dart';
import '../../../features/workout/domain/models/muscle_mapper.dart';
import '../../../features/workout/presentation/screens/exercise_detail_screen.dart';

/// Birleşik egzersiz kartı. Uygulamanın her yerinde aynı görsel yapıyı sağlar.
class UnifiedExerciseCard extends StatelessWidget {
  // ── Zorunlu alanlar ──
  /// Egzersiz adı (Title Case uygulanır).
  final String exerciseName;

  /// Kas grubu / hedef bölge key (İngilizce). MuscleMapper ile Türkçeye çevrilir.
  final String targetKey;

  /// Set × Tekrar × Ağırlık bilgisi formatlanmış string.
  /// Örn: "3 set × 12 tekrar │ 20 kg"
  final String subtitle;

  // ── Görsel ──
  /// Egzersiz görseli URL'i. null ise placeholder ikon gösterilir.
  final String? imageUrl;

  // ── Index ──
  /// Kartın solunda gösterilecek sıra numarası (1-indexed).
  final int? index;

  // ── Opsiyonel davranışlar ──
  /// Egzersiz ID'si (info butonuyla detay sayfasına navigasyon için).
  final String? exerciseId;

  /// Info butonuna basıldığında detay sayfasına navigasyon gösterilsin mi?
  final bool showInfoButton;

  /// Tamamlanma tiki + ok gösterilsin mi? (Antrenman Özeti'ne özel)
  final bool showCheckmark;

  /// Drag handle gösterilsin mi? (CreateWorkoutScreen'e özel)
  final bool showDragHandle;

  /// Kopyala butonu gösterilsin mi? (CreateWorkoutScreen'e özel)
  final bool showCopyButton;

  // ── Callback'ler ──
  /// Karta tıklandığında çalışır.
  final VoidCallback? onTap;

  /// Kopyala butonuna tıklandığında çalışır.
  final VoidCallback? onCopy;

  /// ReorderableListView için drag index.
  final int? dragIndex;

  const UnifiedExerciseCard({
    super.key,
    required this.exerciseName,
    required this.targetKey,
    required this.subtitle,
    this.imageUrl,
    this.index,
    this.exerciseId,
    this.showInfoButton = false,
    this.showCheckmark = false,
    this.showDragHandle = false,
    this.showCopyButton = false,
    this.onTap,
    this.onCopy,
    this.dragIndex,
  });

  // ── Yardımcı: Set/Tekrar/Ağırlık formatlı string oluşturur ──
  /// Veri kaynağından bağımsız, standart subtitle oluşturur.
  /// Örn: "3 set × 12 tekrar │ 20 kg"
  static String formatSubtitle({
    required int sets,
    required int reps,
    double? weight,
  }) {
    final base = '$sets set × $reps tekrar';
    if (weight != null && weight > 0) {
      final weightStr = weight % 1 == 0
          ? weight.toInt().toString()
          : weight.toStringAsFixed(1);
      return '$base │ $weightStr kg';
    }
    return base;
  }

  @override
  Widget build(BuildContext context) {
    // Türkçe kas grubu adı
    final localizedTarget = targetKey.isNotEmpty
        ? MuscleMapper.getLocalizedName(targetKey)
        : '';

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF1C1C1E),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFF2C2C2E)),
        ),
        child: Row(
          children: [
            // ── Drag Handle (opsiyonel, sol tarafta) ──
            if (showDragHandle && dragIndex != null)
              ReorderableDragStartListener(
                index: dragIndex!,
                child: const Padding(
                  padding: EdgeInsets.only(right: 10),
                  child: Icon(Icons.menu_rounded,
                      color: Colors.white24, size: 20),
                ),
              ),

            // ── Sıra Numarası (opsiyonel) ──
            if (index != null && !showDragHandle) ...[
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: const Color(0xFF2C2C2E),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Center(
                  child: Text(
                    '$index',
                    style: GoogleFonts.outfit(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
            ],

            // ── Egzersiz Görseli ──
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: const Color(0xFF2C2C2E),
                borderRadius: BorderRadius.circular(12),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: imageUrl != null && imageUrl!.isNotEmpty
                    ? CachedImage(
                        imageUrl: imageUrl!,
                        width: 48,
                        height: 48,
                        fit: BoxFit.cover,
                        errorWidget: Icon(Icons.fitness_center_rounded,
                            color: Colors.grey.shade500, size: 20),
                      )
                    : Icon(Icons.fitness_center_rounded,
                        color: Colors.grey.shade500, size: 20),
              ),
            ),
            const SizedBox(width: 14),

            // ── İsim + Kategori Badge + Subtitle ──
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Egzersiz adı — Title Case
                  Text(
                    exerciseName.toTitleCase,
                    style: GoogleFonts.outfit(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 5),

                  // Kategori badge + set/tekrar/ağırlık
                  Row(
                    children: [
                      // Kas grubu badge
                      if (localizedTarget.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.white12,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            localizedTarget,
                            style: GoogleFonts.inter(
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                              color: Colors.grey[400],
                            ),
                          ),
                        ),
                      if (localizedTarget.isNotEmpty)
                        const SizedBox(width: 8),

                      // Subtitle: set × tekrar │ ağırlık
                      Flexible(
                        child: Text(
                          subtitle,
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: Colors.white.withValues(alpha: 0.4),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // ── Sağ taraf aksiyonları ──

            // Info ikonu (Egzersiz Detay sayfasına navigasyon)
            if (showInfoButton && exerciseId != null) ...[
              const SizedBox(width: 6),
              GestureDetector(
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ExerciseDetailScreen(
                        exerciseId: exerciseId!,
                      ),
                    ),
                  );
                },
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.info_outline_rounded,
                    size: 18,
                    color: Colors.grey.shade400,
                  ),
                ),
              ),
            ],

            // Kopyala butonu (CreateWorkoutScreen)
            if (showCopyButton && onCopy != null) ...[
              const SizedBox(width: 4),
              GestureDetector(
                onTap: onCopy,
                child: const Padding(
                  padding: EdgeInsets.all(6),
                  child: Icon(Icons.copy_rounded,
                      size: 18, color: Colors.white24),
                ),
              ),
            ],

            // Tamamlanma tiki + Ok (WorkoutSummaryScreen)
            if (showCheckmark) ...[
              const SizedBox(width: 8),
              Container(
                width: 28,
                height: 28,
                decoration: const BoxDecoration(
                  color: Color(0xFFE53935),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check_rounded,
                    color: Colors.white, size: 16),
              ),
              const SizedBox(width: 8),
              Icon(Icons.chevron_right_rounded,
                  color: Colors.white.withValues(alpha: 0.2), size: 20),
            ],
          ],
        ),
      ),
    );
  }
}
