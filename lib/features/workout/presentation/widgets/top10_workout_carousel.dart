// ─────────────────────────────────────────────────────
// Just One+ — Top 10 Workout Carousel
// Faz 15.1: Supabase'den çekilen Top 10 antrenmanları
// yatay kaydırılabilir premium kartlarla sunar.
// ─────────────────────────────────────────────────────

import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../../app/router.dart';
import '../../data/repositories/workout_repository.dart';
import '../../data/models/workout_model.dart';

/// Top 10 Antrenman — Yatay Vitrin Carousel.
/// Riverpod FutureProvider ile Supabase'den veri çeker.
class Top10WorkoutCarousel extends ConsumerWidget {
  const Top10WorkoutCarousel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final top10Async = ref.watch(top10WorkoutsProvider);

    return top10Async.when(
      loading: () => _buildShimmerPlaceholder(),
      error: (_, __) => const SizedBox.shrink(),
      data: (workouts) {
        if (workouts.isEmpty) return const SizedBox.shrink();
        return _buildSection(context, workouts);
      },
    );
  }

  Widget _buildSection(BuildContext context, List<WorkoutModel> workouts) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Başlık ──
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Row(
            children: [
              Container(
                width: 3,
                height: 16,
                decoration: BoxDecoration(
                  color: const Color(0xFF00E5BF),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'TOP 10 ANTRENMAN',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Colors.white.withValues(alpha: 0.7),
                  letterSpacing: 2.5,
                ),
              ),
            ],
          ),
        ),

        // ── Yatay Kart Listesi ──
        SizedBox(
          height: 200,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: workouts.length,
            separatorBuilder: (_, __) => const SizedBox(width: 14),
            itemBuilder: (context, index) {
              return _Top10Card(
                workout: workouts[index],
                rank: index + 1,
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildShimmerPlaceholder() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Container(
            width: 180,
            height: 14,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
        SizedBox(
          height: 200,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 3,
            separatorBuilder: (_, __) => const SizedBox(width: 14),
            itemBuilder: (_, __) => Container(
              width: 280,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ─── Tek Kart Widget'ı ──────────────────────────────────────────────────

class _Top10Card extends StatelessWidget {
  final WorkoutModel workout;
  final int rank;

  const _Top10Card({required this.workout, required this.rank});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        context.push(
          AppRoutes.workoutDetail,
          extra: workout.toMap(),
        );
      },
      child: Container(
        width: 280,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.3),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // ── Arka Plan Görseli ──
              _buildBackground(),

              // ── Gradient Overlay ──
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.15),
                      Colors.black.withValues(alpha: 0.65),
                      Colors.black.withValues(alpha: 0.92),
                    ],
                    stops: const [0.1, 0.35, 0.6, 1.0],
                  ),
                ),
              ),

              // ── Sıra Numarası Filigranı (Sağ Üst) ──
              Positioned(
                top: 12,
                right: 16,
                child: Text(
                  '$rank',
                  style: GoogleFonts.outfit(
                    fontSize: 64,
                    fontWeight: FontWeight.w900,
                    color: Colors.white.withValues(alpha: 0.08),
                    height: 1.0,
                  ),
                ),
              ),

              // ── Kategori Badge (Sol Üst) ──
              Positioned(
                top: 12,
                left: 12,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.4),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.08),
                          width: 0.5,
                        ),
                      ),
                      child: Text(
                        workout.category.toUpperCase(),
                        style: GoogleFonts.inter(
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF00E5BF),
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // ── Alt Bilgi (Başlık + Meta) ──
              Positioned(
                bottom: 16,
                left: 14,
                right: 14,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      workout.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(
                          Icons.timer_outlined,
                          size: 12,
                          color: Colors.white.withValues(alpha: 0.5),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${workout.durationMinutes} dk',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w400,
                            color: Colors.white.withValues(alpha: 0.5),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Container(
                          width: 3,
                          height: 3,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.3),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          workout.level,
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w400,
                            color: Colors.white.withValues(alpha: 0.5),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBackground() {
    if (workout.thumbnailUrl != null && workout.thumbnailUrl!.isNotEmpty) {
      return CachedNetworkImage(
        memCacheWidth: 600, fadeInDuration: Duration.zero, fadeOutDuration: Duration.zero, placeholderFadeInDuration: Duration.zero,
        imageUrl: workout.thumbnailUrl!,
        fit: BoxFit.cover,
        placeholder: (_, __) => Container(
          color: const Color(0xFF1A1A2E),
          child: Center(
            child: Icon(
              Icons.fitness_center_rounded,
              size: 32,
              color: Colors.white.withValues(alpha: 0.08),
            ),
          ),
        ),
        errorWidget: (_, __, ___) => _buildFallbackBg(),
      );
    }
    return _buildFallbackBg();
  }

  Widget _buildFallbackBg() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1A1A2E), Color(0xFF16213E)],
        ),
      ),
      child: Center(
        child: Icon(
          Icons.fitness_center_rounded,
          size: 40,
          color: Colors.white.withValues(alpha: 0.06),
        ),
      ),
    );
  }
}
