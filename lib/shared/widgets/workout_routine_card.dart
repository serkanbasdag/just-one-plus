// ─────────────────────────────────────────────────────
// Just One+ — WorkoutRoutineCard (Global Reusable Widget)
// Kendi Rutinim ve Aktivite Günlüğü ekranlarında
// kullanılan premium antrenman kartı bileşeni.
// DRY prensibiyle tek kaynak, çift kullanım.
// ─────────────────────────────────────────────────────

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../app/theme/app_colors.dart';

/// Antrenman kartı — arka plan görseli, gradient overlay,
/// başlık, bilgi chip'leri ve opsiyonel favori/subtitle desteği.
class WorkoutRoutineCard extends StatelessWidget {
  final String title;
  final String? imageUrl;
  final int? durationMinutes;
  final String? difficulty;
  final int? exerciseCount;
  final String typeLabel;
  final IconData typeIcon;
  final bool isFavorited;
  final VoidCallback? onTap;
  final VoidCallback? onFavoriteTap;
  final bool showFavoriteButton;
  final String? subtitle; // Tarih / kaynak bilgisi (Activity Log)
  final bool isNew; // "YENİ" badge göster (Atanmış antrenmanlar)
  final String? assignerInfo; // Atayan kişi bilgisi (ör: "👤 Eğitmen Serkan")

  const WorkoutRoutineCard({
    super.key,
    required this.title,
    this.imageUrl,
    this.durationMinutes,
    this.difficulty,
    this.exerciseCount,
    this.typeLabel = 'LİSTE',
    this.typeIcon = Icons.format_list_bulleted,
    this.isFavorited = false,
    this.onTap,
    this.onFavoriteTap,
    this.showFavoriteButton = true,
    this.subtitle,
    this.isNew = false,
    this.assignerInfo,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: GestureDetector(
        onTap: onTap,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            height: 200,
            width: double.infinity,
            child: Stack(
              fit: StackFit.expand,
              children: [
                // ── 1. Katman: Arka Plan Görseli ──
                if (imageUrl != null && imageUrl!.isNotEmpty)
                  CachedNetworkImage(
                    imageUrl: imageUrl!,
                    fit: BoxFit.cover,
                    memCacheWidth: 600,
                    fadeInDuration: Duration.zero,
                    fadeOutDuration: Duration.zero,
                    placeholderFadeInDuration: Duration.zero,
                    placeholder: (_, __) => Container(color: AppColors.surfaceHigh),
                    errorWidget: (_, __, ___) => Container(
                      color: AppColors.surfaceHigh,
                      child: const Center(
                        child: Icon(Icons.fitness_center_rounded,
                            color: Colors.white24, size: 48),
                      ),
                    ),
                  )
                else
                  Container(
                    color: AppColors.surfaceHigh,
                    child: const Center(
                      child: Icon(Icons.fitness_center_rounded,
                          color: Colors.white24, size: 48),
                    ),
                  ),

                // ── 2. Katman: Gradient Karartma ──
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.92),
                        Colors.black.withValues(alpha: 0.4),
                        Colors.transparent,
                      ],
                      stops: const [0.0, 0.55, 1.0],
                    ),
                  ),
                ),

                // ── 3. Katman: Favori Kalp İkonu ──
                if (showFavoriteButton)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: GestureDetector(
                      onTap: onFavoriteTap,
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.35),
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 250),
                            transitionBuilder: (child, anim) =>
                                ScaleTransition(scale: anim, child: child),
                            child: Icon(
                              isFavorited
                                  ? Icons.favorite_rounded
                                  : Icons.favorite_border_rounded,
                              key: ValueKey(isFavorited),
                              color:
                                  isFavorited ? Colors.red : Colors.white,
                              size: 20,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                // ── 3.5. Katman: "YENİ" Badge ──
                if (isNew)
                  Positioned(
                    top: 10,
                    left: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF00E5FF), Color(0xFF00B8D4)],
                        ),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF00E5FF).withValues(alpha: 0.45),
                            blurRadius: 10,
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                      child: const Text(
                        'YENİ',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: Colors.black,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                  ),

                // ── 4. Katman: Veri Yerleşimi ──
                Positioned(
                  bottom: 16,
                  left: 16,
                  right: 16,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Başlık
                      Text(
                        title,
                        style: GoogleFonts.outfit(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          height: 1.2,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      // Opsiyonel Subtitle (tarih bilgisi)
                      if (subtitle != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          subtitle!,
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w400,
                            color: Colors.white.withValues(alpha: 0.55),
                            letterSpacing: 0.2,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                      const SizedBox(height: 10),
                      // Dinamik bilgi satırı
                      Wrap(
                        spacing: 16,
                        runSpacing: 6,
                        children: [
                          // Tip
                          _buildInfoChip(typeIcon, typeLabel),
                          // Süre
                          if (durationMinutes != null)
                            _buildInfoChip(Icons.access_time_rounded,
                                '$durationMinutes Dakika'),
                          // Seviye
                          if (difficulty != null)
                            _buildInfoChip(
                                Icons.signal_cellular_alt_rounded,
                                difficulty!),
                          // Egzersiz Sayısı
                          if (exerciseCount != null && exerciseCount! > 0)
                            _buildInfoChip(Icons.fitness_center_rounded,
                                '$exerciseCount Egzersiz'),
                          // Atayan Kişi Bilgisi
                          if (assignerInfo != null)
                            _buildInfoChip(Icons.person_rounded,
                                assignerInfo!),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Bilgi chip'i — ikon + metin satırı
  Widget _buildInfoChip(IconData icon, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: Colors.white.withValues(alpha: 0.7)),
        const SizedBox(width: 4),
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: Colors.white.withValues(alpha: 0.75),
            letterSpacing: 0.3,
          ),
        ),
      ],
    );
  }
}
