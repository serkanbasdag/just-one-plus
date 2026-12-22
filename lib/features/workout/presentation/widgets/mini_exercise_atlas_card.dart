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

import '../../../../core/extensions/string_extensions.dart';
import '../../../../core/presentation/widgets/cached_image.dart';
import '../../domain/models/exercise_model.dart';
import '../../domain/models/muscle_mapper.dart';
import 'anatomy_atlas_widget.dart';

/// Kompakt anatomi kartı — Alternatif Egzersizler horizontal listesi için.
///
/// [width] ve [height] ile boyut kontrolü sağlanır.
/// Atlas ön görünümü gösterir, birincil kaslar kırmızı,
/// ikincil kaslar mavi ile boyanır.
class MiniExerciseAtlasCard extends StatefulWidget {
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

  @override
  State<MiniExerciseAtlasCard> createState() => _MiniExerciseAtlasCardState();
}

class _MiniExerciseAtlasCardState extends State<MiniExerciseAtlasCard> {
  late final Map<MuscleInfo, Color?> _colorMapping;


  @override
  void initState() {
    super.initState();
    _colorMapping = _buildColorMapping();
  }

  Map<MuscleInfo, Color?> _buildColorMapping() {
    final map = <MuscleInfo, Color?>{};
    // Birincil: target
    final resolvedTarget = MuscleMapper.resolveKey(widget.exercise.target);
    final targetInfos = AtlasCmsMapping.cmsToAtlas[resolvedTarget];
    if (targetInfos != null) {
      for (final info in targetInfos) {
        map[info] = MuscleMapper.primaryColor;
      }
    }
    // İkincil: synergists
    for (final key in widget.exercise.synergists) {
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
    return GestureDetector(
      onTap: widget.onTap,
      child: Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: const Color(0xFF111111),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.06),
            width: 0.5,
          ),
        ),
        child: Column(
          children: [
            // ── Egzersiz Görseli (%65) — Thumbnail / Atlas fallback ──
            Expanded(
              flex: 65,
              child: ClipRRect(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(16)),
                child: widget.exercise.safeImageUrl != null
                    ? CachedImage(
                        imageUrl: widget.exercise.safeImageUrl!,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        placeholder: Container(
                          color: const Color(0xFF0A0A0A),
                          child: const Center(
                            child: SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white24,
                              ),
                            ),
                          ),
                        ),
                        errorWidget: _buildAtlasFallback(),
                      )
                    : _buildAtlasFallback(),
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
                      widget.exercise.name.toTitleCase,
                      style: GoogleFonts.outfit(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${MuscleMapper.getLocalizedName(widget.exercise.target).toUpperCase()} • ${widget.exercise.equipment.toUpperCase()}',
                      style: GoogleFonts.inter(
                        fontSize: 9,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey[400],
                        letterSpacing: 1.2,
                        height: 1.1,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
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

  /// Thumbnail/GIF yoksa veya yüklenemezse anatomi atlas görselini gösterir.
  Widget _buildAtlasFallback() {
    return Container(
      width: double.infinity,
      color: const Color(0xFF0A0A0A),
      padding: const EdgeInsets.all(6),
      child: RepaintBoundary(
        child: IgnorePointer(
          child: BodyAtlasView<MuscleInfo>(
            view: AtlasAsset.musclesFront,
            resolver: const MuscleResolver(),
            colorMapping: _colorMapping,
          ),
        ),
      ),
    );
  }
}
