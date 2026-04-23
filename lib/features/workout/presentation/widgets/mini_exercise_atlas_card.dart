// ─────────────────────────────────────────────────────
// Just One+ — Mini Egzersiz Atlas Kartı
// Faz 9.50: Yatay kaydırmalı alternatif egzersiz listesi
// için kompakt, yeniden kullanılabilir kart bileşeni.
//
// flutter_body_atlas ile dinamik kas boyama, minimalist
// tipografi ve premium dark mode estetik.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter_body_atlas/flutter_body_atlas.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../domain/models/exercise_model.dart';
import '../../domain/models/muscle_mapper.dart';
import 'anatomy_atlas_widget.dart';

/// Kompakt anatomi kartı — Alternatif Egzersizler horizontal listesi için.
///
/// [width] ve [height] ile boyut kontrolü sağlanır.
/// Atlas ön görünümü gösterir, birincil kaslar kırmızı,
/// ikincil kaslar mavi ile boyanır.
class MiniExerciseAtlasCard extends StatelessWidget {
  final ExerciseModel exercise;
  final double width;
  final double height;
  final VoidCallback? onTap;

  const MiniExerciseAtlasCard({
    super.key,
    required this.exercise,
    this.width = 140,
    this.height = 185,
    this.onTap,
  });

  Map<MuscleInfo, Color?> _buildColorMapping() {
    final map = <MuscleInfo, Color?>{};
    // Birincil: target
    final resolvedTarget = MuscleMapper.resolveKey(exercise.target);
    final targetInfos = AtlasCmsMapping.cmsToAtlas[resolvedTarget];
    if (targetInfos != null) {
      for (final info in targetInfos) {
        map[info] = MuscleMapper.primaryColor;
      }
    }
    // İkincil: synergists
    for (final key in exercise.synergists) {
      final resolved = MuscleMapper.resolveKey(key);
      final infos = AtlasCmsMapping.cmsToAtlas[resolved];
      if (infos != null) {
        for (final info in infos) {
          map.putIfAbsent(info, () => MuscleMapper.secondaryColor);
        }
      }
    }
    return map;
  }

  @override
  Widget build(BuildContext context) {
    final colorMapping = _buildColorMapping();

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: const Color(0xFF111111),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Colors.white.withOpacity(0.06),
            width: 0.5,
          ),
        ),
        child: Column(
          children: [
            // ── Atlas Görseli (%65) ──
            Expanded(
              flex: 65,
              child: ClipRRect(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(16)),
                child: Container(
                  width: double.infinity,
                  color: const Color(0xFF0A0A0A),
                  padding: const EdgeInsets.all(6),
                  child: RepaintBoundary(
                    child: IgnorePointer(
                      child: BodyAtlasView<MuscleInfo>(
                        view: AtlasAsset.musclesFront,
                        resolver: const MuscleResolver(),
                        colorMapping: colorMapping,
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // ── Metin Alanı (%35) ──
            Expanded(
              flex: 35,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      exercise.name,
                      style: GoogleFonts.outfit(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Container(
                          width: 5,
                          height: 5,
                          decoration: const BoxDecoration(
                            color: Color(0xFFE53935),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            MuscleMapper.getLocalizedName(exercise.target),
                            style: GoogleFonts.inter(
                              fontSize: 10,
                              color: Colors.grey[500],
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
            ),
          ],
        ),
      ),
    );
  }
}
