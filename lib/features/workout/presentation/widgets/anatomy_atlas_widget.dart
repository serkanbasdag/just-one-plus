// ─────────────────────────────────────────────────────
// Just One+ — Elite Anatomi Atlas Widget
// Faz 9.41: flutter_body_atlas vektörel entegrasyonu
//
// SVG tabanlı, medikal atlas kalitesinde, vektörel
// kas anatomisi. Birincil kaslar kırmızı, ikincil
// kaslar mavi ile kas hatlarını takip ederek boyanır.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter_body_atlas/flutter_body_atlas.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../domain/models/muscle_mapper.dart';

/// CMS key → flutter_body_atlas MuscleInfo haritası.
/// AnatomyAtlasWidget ve ExerciseLibraryScreen tarafından ortak kullanılır.
abstract final class AtlasCmsMapping {
  static final Map<String, List<MuscleInfo>> cmsToAtlas = {
    'chest': MuscleCatalog.chest,
    'pectorals': MuscleCatalog.chest, // alias → chest ile aynı
    'upper_chest': MuscleCatalog.chest,
    'lower_chest': MuscleCatalog.chest,
    'shoulders': [
      ...MuscleCatalog.shoulders.where((m) =>
          m.muscle == Muscle.anteriorDeltoidLeft ||
          m.muscle == Muscle.anteriorDeltoidRight ||
          m.muscle == Muscle.lateralDeltoidLeft ||
          m.muscle == Muscle.lateralDeltoidRight ||
          m.muscle == Muscle.posteriorDeltoidLeft ||
          m.muscle == Muscle.posteriorDeltoidRight),
    ],
    'delts': [ // alias → shoulders ile aynı
      ...MuscleCatalog.shoulders.where((m) =>
          m.muscle == Muscle.anteriorDeltoidLeft ||
          m.muscle == Muscle.anteriorDeltoidRight ||
          m.muscle == Muscle.lateralDeltoidLeft ||
          m.muscle == Muscle.lateralDeltoidRight ||
          m.muscle == Muscle.posteriorDeltoidLeft ||
          m.muscle == Muscle.posteriorDeltoidRight),
    ],
    'front_delts': MuscleCatalog.shoulders
        .where((m) =>
            m.muscle == Muscle.anteriorDeltoidLeft ||
            m.muscle == Muscle.anteriorDeltoidRight)
        .toList(),
    'side_delts': MuscleCatalog.shoulders
        .where((m) =>
            m.muscle == Muscle.lateralDeltoidLeft ||
            m.muscle == Muscle.lateralDeltoidRight)
        .toList(),
    'rear_delts': MuscleCatalog.shoulders
        .where((m) =>
            m.muscle == Muscle.posteriorDeltoidLeft ||
            m.muscle == Muscle.posteriorDeltoidRight)
        .toList(),
    'biceps': MuscleCatalog.arms
        .where((m) =>
            m.muscle == Muscle.bicepsBrachiiCaputBreveLeft ||
            m.muscle == Muscle.bicepsBrachiiCaputBreveRight ||
            m.muscle == Muscle.bicepsBrachiiCaputLongumLeft ||
            m.muscle == Muscle.bicepsBrachiiCaputLongumRight)
        .toList(),
    'triceps': MuscleCatalog.arms
        .where((m) =>
            m.muscle == Muscle.tricepsBrachiiCaputLateraleLeft ||
            m.muscle == Muscle.tricepsBrachiiCaputLateraleRight ||
            m.muscle == Muscle.tricepsBrachiiCaputLongumLeft ||
            m.muscle == Muscle.tricepsBrachiiCaputLongumRight ||
            m.muscle == Muscle.tricepsBrachiiCaputMedialeLeft ||
            m.muscle == Muscle.tricepsBrachiiCaputMedialeRight)
        .toList(),
    'forearms': MuscleCatalog.arms
        .where((m) =>
            m.muscle == Muscle.brachioradialisLeft ||
            m.muscle == Muscle.brachioradialisRight ||
            m.muscle == Muscle.extensorDigitorumLeft ||
            m.muscle == Muscle.extensorDigitorumRight ||
            m.muscle == Muscle.flexorCarpiUlnarisLeft ||
            m.muscle == Muscle.flexorCarpiUlnarisRight)
        .toList(),
    'brachialis': MuscleCatalog.arms
        .where((m) =>
            m.muscle == Muscle.pronatorTeresLeft ||
            m.muscle == Muscle.pronatorTeresRight)
        .toList(),
    'back': [
      ...MuscleCatalog.back,
      ...MuscleCatalog.shoulders.where((m) =>
          m.muscle == Muscle.trapeziusMiddleLeft ||
          m.muscle == Muscle.trapeziusMiddleRight),
    ],
    'lats': MuscleCatalog.back
        .where((m) =>
            m.muscle == Muscle.latissimusDorsiLeft ||
            m.muscle == Muscle.latissimusDorsiRight)
        .toList(),
    'upper_back': MuscleCatalog.shoulders
        .where((m) =>
            m.muscle == Muscle.trapeziusUpperLeft ||
            m.muscle == Muscle.trapeziusUpperRight ||
            m.muscle == Muscle.trapeziusMiddleLeft ||
            m.muscle == Muscle.trapeziusMiddleRight)
        .toList(),
    'lower_back': MuscleCatalog.shoulders
        .where((m) =>
            m.muscle == Muscle.trapeziusLowerLeft ||
            m.muscle == Muscle.trapeziusLowerRight)
        .toList(),
    'traps': MuscleCatalog.shoulders
        .where((m) =>
            m.muscle == Muscle.trapeziusUpperLeft ||
            m.muscle == Muscle.trapeziusUpperRight ||
            m.muscle == Muscle.trapeziusMiddleLeft ||
            m.muscle == Muscle.trapeziusMiddleRight ||
            m.muscle == Muscle.trapeziusLowerLeft ||
            m.muscle == Muscle.trapeziusLowerRight)
        .toList(),
    'rhomboids': MuscleCatalog.back
        .where((m) =>
            m.muscle == Muscle.infraspinatusLeft ||
            m.muscle == Muscle.infraspinatusRight)
        .toList(),
    'rotator_cuff': MuscleCatalog.back
        .where((m) =>
            m.muscle == Muscle.infraspinatusLeft ||
            m.muscle == Muscle.infraspinatusRight)
        .toList(),
    'quadriceps': MuscleCatalog.legs
        .where((m) =>
            m.muscle == Muscle.rectusFemorisLeft ||
            m.muscle == Muscle.rectusFemorisRight ||
            m.muscle == Muscle.vastusLateralisLeft ||
            m.muscle == Muscle.vastusLateralisRight ||
            m.muscle == Muscle.vastusMedialisLeft ||
            m.muscle == Muscle.vastusMedialisRight)
        .toList(),
    'quads': MuscleCatalog.legs // alias → quadriceps ile aynı
        .where((m) =>
            m.muscle == Muscle.rectusFemorisLeft ||
            m.muscle == Muscle.rectusFemorisRight ||
            m.muscle == Muscle.vastusLateralisLeft ||
            m.muscle == Muscle.vastusLateralisRight ||
            m.muscle == Muscle.vastusMedialisLeft ||
            m.muscle == Muscle.vastusMedialisRight)
        .toList(),
    'hamstrings': MuscleCatalog.hamstrings,
    'glutes': MuscleCatalog.glutes,
    'calves': MuscleCatalog.legs
        .where((m) =>
            m.muscle == Muscle.gastrocnemiusLeft ||
            m.muscle == Muscle.gastrocnemiusRight)
        .toList(),
    'adductors': [
      ...MuscleCatalog.adductors,
    ],
    'abductors': MuscleCatalog.legs
        .where((m) =>
            m.muscle == Muscle.sartorisLeft ||
            m.muscle == Muscle.sartorisRight)
        .toList(),
    'hip_flexors': MuscleCatalog.legs
        .where((m) =>
            m.muscle == Muscle.sartorisLeft ||
            m.muscle == Muscle.sartorisRight)
        .toList(),
    'core': MuscleCatalog.core,
    'abs': MuscleCatalog.core
        .where((m) => m.muscle.id.startsWith('rectus_abdominis'))
        .toList(),
    'obliques': MuscleCatalog.core
        .where((m) => m.muscle.id.startsWith('external_oblique'))
        .toList(),
    'neck': MuscleCatalog.neck,
    'serratus_anterior': MuscleCatalog.core
        .where((m) => m.muscle.id.startsWith('serratus'))
        .toList(),
  };

  /// CMS key listesinden renk haritası oluşturur.
  static Map<MuscleInfo, Color?> buildColorMapping(
    List<String> muscles, [
    Color? color,
  ]) {
    final map = <MuscleInfo, Color?>{};
    final c = color ?? MuscleMapper.primaryColor;
    for (final key in muscles) {
      // resolveKey ile repo alias'larını da destekle
      final resolved = MuscleMapper.resolveKey(key);
      final infos = cmsToAtlas[resolved];
      if (infos != null) {
        for (final info in infos) {
          map[info] = c;
        }
      }
    }
    return map;
  }
}

class AnatomyAtlasWidget extends StatefulWidget {
  /// Birincil hedef kaslar (target listesi olarak sarmalanmış).
  final List<String> primaryMuscles;

  /// İkincil (synergist) kaslar.
  final List<String> secondaryMuscles;

  const AnatomyAtlasWidget({
    super.key,
    required this.primaryMuscles,
    required this.secondaryMuscles,
  });

  @override
  State<AnatomyAtlasWidget> createState() => _AnatomyAtlasWidgetState();
}

class _AnatomyAtlasWidgetState extends State<AnatomyAtlasWidget> {
  bool _showFront = true;

  /// CMS kas listesinden flutter_body_atlas colorMapping oluşturur.
  Map<MuscleInfo, Color?> _buildColorMapping() {
    final map = <MuscleInfo, Color?>{};

    for (final key in widget.primaryMuscles) {
      final resolved = MuscleMapper.resolveKey(key);
      final infos = AtlasCmsMapping.cmsToAtlas[resolved];
      if (infos != null) {
        for (final info in infos) {
          map[info] = MuscleMapper.primaryColor;
        }
      }
    }
    for (final key in widget.secondaryMuscles) {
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
  @override
  Widget build(BuildContext context) {
    final colorMapping = _buildColorMapping();

    final (normalizedPrimaries, normalizedSecondaries) =
        MuscleMapper.mapNormalized(
      primaries: widget.primaryMuscles,
      secondaries: widget.secondaryMuscles,
    );

    // Toplam kas sayısı — çok fazlaysa alt listeyi kompakt/scrollable yap
    final totalMuscles = normalizedPrimaries.length + normalizedSecondaries.length;
    final bool isCompact = totalMuscles > 4;

    final muscleListWidget = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        _panel('ÇALIŞAN KASLAR (BİRİNCİL)', MuscleMapper.primaryColor,
            normalizedPrimaries),
        if (normalizedSecondaries.isNotEmpty) ...[
          const SizedBox(height: 24),
          _panel('ÇALIŞAN KASLAR (İKİNCİL)', MuscleMapper.secondaryColor,
              normalizedSecondaries),
        ],
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _header(),
        const SizedBox(height: 20),
        _diagram(colorMapping),
        const SizedBox(height: 16),
        _legend(),
        const SizedBox(height: 28),
        // Kas sayısı fazlaysa sabit yükseklikte kaydırılabilir alan
        if (isCompact)
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 280),
            child: ShaderMask(
              shaderCallback: (bounds) => const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.white, Colors.white, Colors.transparent],
                stops: [0.0, 0.85, 1.0],
              ).createShader(bounds),
              blendMode: BlendMode.dstIn,
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.only(bottom: 24),
                child: muscleListWidget,
              ),
            ),
          )
        else
          muscleListWidget,
      ],
    );
  }

  // ── BAŞLIK ──
  Widget _header() => Row(children: [
        Container(
          width: 3,
          height: 18,
          decoration: BoxDecoration(
            color: MuscleMapper.primaryColor,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          'Bölge Analizi',
          style: GoogleFonts.outfit(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: Colors.white,
            letterSpacing: 0.3,
          ),
        ),
      ]);

  // ── VEKTÖREL ANATOMİ DİAGRAMI ──
  Widget _diagram(Map<MuscleInfo, Color?> colorMapping) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF1A1A1A), width: 1),
        color: const Color(0xFF0A0A0A),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          children: [
            // ── SVG Vektörel Atlas ──
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 400),
              child: SizedBox(
                key: ValueKey(_showFront),
                width: double.infinity,
                height: 420,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 24,
                    horizontal: 16,
                  ),
                  child: BodyAtlasView<MuscleInfo>(
                    view: _showFront
                        ? AtlasAsset.musclesFront
                        : AtlasAsset.musclesBack,
                    resolver: const MuscleResolver(),
                    colorMapping: colorMapping,
                  ),
                ),
              ),
            ),

            // ── Toggle Butonu ──
            Positioned(
              top: 14,
              right: 14,
              child: GestureDetector(
                onTap: () => setState(() => _showFront = !_showFront),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.1),
                      width: 0.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.3),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.rotate_right_rounded,
                        color: Colors.white.withValues(alpha: 0.7),
                        size: 15,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _showFront ? 'Arka Görünüm' : 'Ön Görünüm',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: Colors.white.withValues(alpha: 0.7),
                          letterSpacing: 0.3,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // ── Sol üst etiket ──
            Positioned(
              top: 14,
              left: 14,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _showFront ? 'ÖN' : 'ARKA',
                  style: GoogleFonts.outfit(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Colors.white.withValues(alpha: 0.5),
                    letterSpacing: 1.5,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── LEJANT ──
  Widget _legend() => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _dot(MuscleMapper.primaryColor, 'Birincil'),
          const SizedBox(width: 24),
          _dot(MuscleMapper.secondaryColor, 'İkincil'),
          const SizedBox(width: 24),
          _dot(const Color(0xFF555555), 'Pasif'),
        ],
      );

  Widget _dot(Color c, String l) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: c,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: c.withValues(alpha: 0.4),
                  blurRadius: 6,
                  spreadRadius: 1,
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Text(
            l,
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: Colors.grey[500],
              letterSpacing: 0.2,
            ),
          ),
        ],
      );

  // ── KAS PANELİ ──
  Widget _panel(String title, Color dot, List<MuscleMapResult> muscles) {
    if (muscles.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: dot,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: dot.withValues(alpha: 0.4),
                  blurRadius: 8,
                  spreadRadius: 1,
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text(
            title,
            style: GoogleFonts.outfit(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Colors.white.withValues(alpha: 0.9),
              letterSpacing: 1.0,
            ),
          ),
        ]),
        const SizedBox(height: 14),
        ...muscles.map(_row),
      ],
    );
  }

  Widget _row(MuscleMapResult m) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: m.color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(m.icon, color: m.color, size: 18),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        m.turkishName,
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '%${m.engagementPercent}',
                      style: GoogleFonts.outfit(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: m.color,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                _bar(m.engagementPercent / 100.0, m.color),
              ],
            ),
          ),
        ]),
      );

  Widget _bar(double v, Color c) => Container(
        height: 4,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(2),
        ),
        child: LayoutBuilder(
          builder: (_, box) => Stack(children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 800),
              curve: Curves.easeOutCubic,
              width: box.maxWidth * v.clamp(0.0, 1.0),
              height: 4,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(2),
                gradient: LinearGradient(
                  colors: [c.withValues(alpha: 0.6), c],
                ),
                boxShadow: [
                  BoxShadow(
                    color: c.withValues(alpha: 0.3),
                    blurRadius: 6,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
            ),
          ]),
        ),
      );
}
