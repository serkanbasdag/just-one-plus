// ─────────────────────────────────────────────────────
// Just One+ — Premium Antrenman Ekranı
// Faz 9.31: Premium UI Standartlarına Yükseltme.
// 4'lü Aksiyon Grid, Serbest Antrenman Banner, Top 10 Carousel.
// Egzersiz Kütüphanesi + 3-2-1 Geri Sayım Animasyonu.
// Showcase görselleri Supabase app_settings'den dinamik yüklenir.
// ─────────────────────────────────────────────────────

import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_text_styles.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/workout_repository.dart';
import '../../data/models/workout_model.dart';
import '../providers/showcase_images_provider.dart';

/// Premium Antrenman Ana Ekranı.
class WorkoutScreen extends ConsumerStatefulWidget {
  const WorkoutScreen({super.key});

  @override
  ConsumerState<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends ConsumerState<WorkoutScreen> {
  // ── 4'lü Aksiyon Grid Verisi ──
  // Görsel URL'leri artık ShowcaseImages provider'dan gelir.
  static const List<Map<String, dynamic>> _actionGridItems = [
    {
      'title': 'KENDİ\nRUTİNİM',
      'icon': Icons.add_circle_outline_rounded,
      'fallback': 'assets/images/bg1.jpg',
    },
    {
      'title': 'BANA ÖZEL\nATANANLAR',
      'icon': Icons.school_rounded,
      'fallback': 'assets/images/bg2.jpg',
    },
    {
      'title': 'FAVORİLERİM',
      'icon': Icons.favorite_border_rounded,
      'fallback': 'assets/images/bg3.jpg',
    },
    {
      'title': 'AKTİVİTE\nGÜNLÜĞÜM',
      'icon': Icons.history_rounded,
      'fallback': 'assets/images/bg1.jpg',
    },
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(),
                  const SizedBox(height: 24),
                  _buildStartNowBanner(),
                  const SizedBox(height: 24),
                  _buildActionGrid(),
                  const SizedBox(height: 24),
                  _buildJustTimerCard(),
                ],
              ),
            ),
            const SizedBox(height: 28),
            _buildTop10Section(),
            const SizedBox(height: 28),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
              child: _buildExerciseLibraryCard(),
            ),
            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // GERİ SAYIM ANİMASYONU — 3.. 2.. 1.. GO!
  // ═══════════════════════════════════════════════════

  void _startCountdownAndNavigate() {
    showGeneralDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.95),
      transitionDuration: const Duration(milliseconds: 200),
      pageBuilder: (ctx, anim1, anim2) {
        return const _CountdownOverlay();
      },
    ).then((_) {
      if (mounted) {
        context.push(AppRoutes.activeWorkout);
      }
    });
  }

  // ═══════════════════════════════════════════════════
  // HEADER — "Antrenman" büyük başlık
  // ═══════════════════════════════════════════════════

  Widget _buildHeader() {
    return Text(
      'Antrenman',
      style: AppTextStyles.outfit32w700.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.5),
    );
  }



  // ═══════════════════════════════════════════════════
  // 4'LÜ AKSİYON GRİD — 2x2 premium kartlar
  // ═══════════════════════════════════════════════════

  Widget _buildActionGrid() {
    final screenWidth = MediaQuery.of(context).size.width;
    final cardWidth = (screenWidth - 40 - 12) / 2;

    // Showcase görsellerini Supabase'den al (cache'li)
    final showcaseAsync = ref.watch(showcaseImagesProvider);
    final showcase = showcaseAsync.valueOrNull;

    // Index → Supabase URL eşlemesi
    final List<String?> networkUrls = [
      showcase?.myRoutineUrl,
      showcase?.personalizedUrl,
      showcase?.favoritesUrl,
      showcase?.activityLogUrl,
    ];

    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: _actionGridItems.asMap().entries.map((entry) {
        final index = entry.key;
        final item = entry.value;
        return SizedBox(
          width: cardWidth,
          height: 130,
          child: GestureDetector(
            onTap: () {
              if (index == 0) {
                // KENDİ RUTİNİM → My Workouts sayfasına git
                context.push(AppRoutes.myWorkouts);
              } else if (index == 1) {
                // BANA ÖZEL ATANANLAR → Assigned Workouts sayfasına git
                context.push(AppRoutes.assignedWorkouts);
              } else if (index == 2) {
                // FAVORİLERİM → Favorilerim sayfasına git
                context.push(AppRoutes.favorites);
              } else if (index == 3) {
                // AKTİVİTE GÜNLÜĞÜM → Activity Log sayfasına git
                context.push(AppRoutes.activityLog);
              }
            },
            child: _buildActionCard(
              title: item['title'] as String,
              fallbackAsset: item['fallback'] as String,
              networkUrl: networkUrls[index],
            ),
          ),
        );
      }).toList(),
    );
  }

  /// Premium aksiyon kartı — CachedNetworkImage + gradient overlay.
  ///
  /// [networkUrl] varsa Supabase'den yükler, yoksa [fallbackAsset] kullanır.
  /// Gradient karartma katmanı her zaman uygulanır (metin okunabilirliği).
  Widget _buildActionCard({
    required String title,
    required String fallbackAsset,
    String? networkUrl,
  }) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // ── Görsel Katmanı ──
          if (networkUrl != null && networkUrl.isNotEmpty)
            CachedNetworkImage(
              memCacheWidth: 600,
              imageUrl: networkUrl,
              fit: BoxFit.cover,
              fadeInDuration: Duration.zero,
              fadeOutDuration: Duration.zero,
              placeholderFadeInDuration: Duration.zero,
              useOldImageOnUrlChange: true,
              placeholder: (_, __) => Image.asset(
                fallbackAsset,
                fit: BoxFit.cover,
              ),
              errorWidget: (_, __, ___) => Image.asset(
                fallbackAsset,
                fit: BoxFit.cover,
              ),
            )
          else
            Image.asset(
              fallbackAsset,
              fit: BoxFit.cover,
            ),

          // ── Darken Overlay ──
          Container(
            color: Colors.black.withValues(alpha: 0.3),
          ),

          // ── Gradient Overlay (metin okunabilirliği) ──
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  Colors.black.withValues(alpha: 0.4),
                  Colors.black.withValues(alpha: 0.85),
                ],
                stops: const [0.2, 0.5, 1.0],
              ),
            ),
          ),

          // ── Metin ──
          Padding(
            padding: const EdgeInsets.all(14),
            child: Align(
              alignment: Alignment.bottomLeft,
              child: Text(
                title,
                style: AppTextStyles.outfit13w600.copyWith(letterSpacing: 0.5, height: 1.3),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // SERBEST ANTRENMAN BANNER — Full-width premium CTA
  // ═══════════════════════════════════════════════════

  Widget _buildStartNowBanner() {
    // Showcase görselini Supabase'den al
    final showcaseAsync = ref.watch(showcaseImagesProvider);
    final freeWorkoutUrl = showcaseAsync.valueOrNull?.freeWorkoutUrl;

    return GestureDetector(
      onTap: _startCountdownAndNavigate,
      child: Container(
        width: double.infinity,
        height: 180,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.white.withValues(alpha: 0.03),
              blurRadius: 24,
              spreadRadius: 0,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // ── Görsel Katmanı ──
              if (freeWorkoutUrl != null && freeWorkoutUrl.isNotEmpty)
                CachedNetworkImage(
                  memCacheWidth: 600,
                  imageUrl: freeWorkoutUrl,
                  fit: BoxFit.cover,
                  fadeInDuration: Duration.zero,
                  fadeOutDuration: Duration.zero,
                  placeholderFadeInDuration: Duration.zero,
                  useOldImageOnUrlChange: true,
                  placeholder: (_, __) => Container(
                    color: const Color(0xFF1E1E1E),
                  ),
                  errorWidget: (_, __, ___) => Container(
                    color: const Color(0xFF1E1E1E),
                  ),
                )
              else
                Container(
                  color: const Color(0xFF1E1E1E),
                ),

              // ── Darken Overlay ──
              Container(color: Colors.black26),

              // ── Gradient Overlay (metin okunabilirliği) ──
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.5),
                      Colors.black.withValues(alpha: 0.9),
                    ],
                    stops: const [0.2, 0.55, 1.0],
                  ),
                ),
              ),

              // ── İçerik ──
              Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SERBEST ANTRENMAN',
                      style: AppTextStyles.outfit26w800.copyWith(letterSpacing: 1.5),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Şablonsuz, kendi ritminde çalış',
                      style: AppTextStyles.inter13w400.copyWith(color: Colors.white.withValues(alpha: 0.6)),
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

  /// JUST TIMER — Serbest Antrenman ile aynı tasarım dilinde full-width kart.
  Widget _buildJustTimerCard() {
    return GestureDetector(
      onTap: () => context.push(AppRoutes.justTimer),
      child: Container(
        width: double.infinity,
        height: 180,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF1A1A2E),
              Color(0xFF16213E),
              Color(0xFF0F3460),
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0F3460).withValues(alpha: 0.15),
              blurRadius: 24,
              spreadRadius: 0,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Stack(
          children: [
            // Arka plan timer ikon dekorasyon
            Positioned(
              right: 20,
              top: 20,
              child: Icon(
                Icons.timer_rounded,
                size: 100,
                color: Colors.white.withValues(alpha: 0.06),
              ),
            ),
            // Alt gradient overlay
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.3),
                    Colors.black.withValues(alpha: 0.7),
                  ],
                  stops: const [0.2, 0.55, 1.0],
                ),
              ),
            ),
            // İçerik
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.timer_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'YENİ',
                          style: AppTextStyles.outfit10w700.copyWith(color: Colors.white.withValues(alpha: 0.7), letterSpacing: 1.5),
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    'JUST TIMER',
                    style: AppTextStyles.outfit26w800.copyWith(letterSpacing: 1.5),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Kronometre ve aralıklı çalışma',
                    style: AppTextStyles.inter13w400.copyWith(color: Colors.white.withValues(alpha: 0.6)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // TOP 10 ANTRENMAN — Yatay Carousel + filigran rakam
  // ═══════════════════════════════════════════════════

  Widget _buildTop10Section() {
    final top10Async = ref.watch(top10WorkoutsProvider);

    return top10Async.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
      data: (workouts) {
        if (workouts.isEmpty) return const SizedBox.shrink();

        return Container(
          width: double.infinity,
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(20, 32, 0, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'TOP 10 ANTRENMAN',
                style: AppTextStyles.outfit20w800.copyWith(color: Colors.grey[900], letterSpacing: 1.5),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 220,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.only(right: 20),
                  itemCount: workouts.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 14),
                  itemBuilder: (context, index) {
                    final workout = workouts[index];
                    return _buildTop10CardFromModel(
                        rank: index + 1, workout: workout);
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// Supabase WorkoutModel'den Top10 kartı oluşturur.
  Widget _buildTop10CardFromModel({
    required int rank,
    required WorkoutModel workout,
  }) {
    return GestureDetector(
      onTap: () {
        context.push(AppRoutes.workoutDetail, extra: workout.toMap());
      },
      child: Container(
        width: 170,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          image: (workout.thumbnailUrl != null && workout.thumbnailUrl!.isNotEmpty)
              ? DecorationImage(
                  image: ResizeImage(NetworkImage(workout.thumbnailUrl!), width: 340),
                  fit: BoxFit.cover,
                  colorFilter: ColorFilter.mode(
                    Colors.black.withValues(alpha: 0.25),
                    BlendMode.darken,
                  ),
                )
              : null,
          color: (workout.thumbnailUrl == null || workout.thumbnailUrl!.isEmpty)
              ? const Color(0xFF1E1E1E)
              : null,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.15),
              blurRadius: 16,
              spreadRadius: 0,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.transparent,
                Colors.black.withValues(alpha: 0.4),
                Colors.black.withValues(alpha: 0.88),
              ],
              stops: const [0.25, 0.55, 1.0],
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                top: 8,
                right: 10,
                child: Text(
                  '$rank',
                  style: AppTextStyles.outfit72w800.copyWith(fontWeight: FontWeight.w900, color: Colors.white.withValues(alpha: 0.06), height: 1.0),
                ),
              ),
              Positioned(
                left: 14,
                right: 14,
                bottom: 14,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      workout.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.outfit14w700.copyWith(height: 1.3),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${workout.durationMinutes} dk',
                      style: AppTextStyles.inter11w400.copyWith(color: AppColors.primary.withValues(alpha: 0.7)),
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

  // _buildTop10Card kaldırıldı — artık _buildTop10CardFromModel kullanılıyor

  // ═══════════════════════════════════════════════════
  // EGZERSİZ KÜTÜPHANESİ — Full-width premium kart
  // ═══════════════════════════════════════════════════

  Widget _buildExerciseLibraryCard() {
    // Showcase görselini Supabase'den al
    final showcaseAsync = ref.watch(showcaseImagesProvider);
    final exerciseLibraryUrl = showcaseAsync.valueOrNull?.exerciseLibraryUrl;

    return GestureDetector(
      onTap: () => context.push(AppRoutes.exerciseLibrary),
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.white.withValues(alpha: 0.03),
                blurRadius: 24,
                spreadRadius: 0,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Stack(
              fit: StackFit.expand,
              children: [
                // ── Görsel Katmanı ──
                if (exerciseLibraryUrl != null && exerciseLibraryUrl.isNotEmpty)
                  CachedNetworkImage(
                    memCacheWidth: 600,
                    imageUrl: exerciseLibraryUrl,
                    fit: BoxFit.cover,
                    fadeInDuration: Duration.zero,
                    fadeOutDuration: Duration.zero,
                    placeholderFadeInDuration: Duration.zero,
                    useOldImageOnUrlChange: true,
                    placeholder: (_, __) => Container(
                      color: const Color(0xFF1E1E1E),
                    ),
                    errorWidget: (_, __, ___) => Container(
                      color: const Color(0xFF1E1E1E),
                    ),
                  )
                else
                  Container(
                    color: const Color(0xFF1E1E1E),
                  ),

                // ── Darken Overlay ──
                Container(color: Colors.black38),

                // ── Gradient Overlay (metin okunabilirliği) ──
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.5),
                        Colors.black.withValues(alpha: 0.9),
                      ],
                      stops: const [0.2, 0.55, 1.0],
                    ),
                  ),
                ),

                // ── İçerik ──
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.menu_book_rounded,
                            color: AppColors.primary.withValues(alpha: 0.7),
                            size: 22,
                          ),
                          const SizedBox(width: 10),
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                'EGZERSİZ KÜTÜPHANESİ',
                                style: AppTextStyles.outfit22w800.copyWith(letterSpacing: 1.2),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Tüm hareketleri keşfet',
                        style: AppTextStyles.inter13w400.copyWith(color: Colors.white.withValues(alpha: 0.6)),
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
}

// ═══════════════════════════════════════════════════
// GERİ SAYIM OVERLAY — 3.. 2.. 1.. Pulsing animasyon
// ═══════════════════════════════════════════════════

class _CountdownOverlay extends StatefulWidget {
  const _CountdownOverlay();

  @override
  State<_CountdownOverlay> createState() => _CountdownOverlayState();
}

class _CountdownOverlayState extends State<_CountdownOverlay>
    with SingleTickerProviderStateMixin {
  int _currentNumber = 3;
  late AnimationController _pulseController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _opacityAnimation;

  @override
  void initState() {
    super.initState();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _scaleAnimation = Tween<double>(begin: 0.5, end: 1.8).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeOut),
    );

    _opacityAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeIn),
    );

    _startCountdown();
  }

  void _startCountdown() {
    _pulseController.forward();

    Timer.periodic(const Duration(milliseconds: 1000), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      if (_currentNumber > 1) {
        setState(() {
          _currentNumber--;
        });
        _pulseController.reset();
        _pulseController.forward();
      } else {
        timer.cancel();
        Future.delayed(const Duration(milliseconds: 600), () {
          if (mounted) {
            Navigator.of(context).pop();
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: AnimatedBuilder(
          animation: _pulseController,
          builder: (context, child) {
            return Opacity(
              opacity: _opacityAnimation.value,
              child: Transform.scale(
                scale: _scaleAnimation.value,
                child: Text(
                  '$_currentNumber',
                  style: AppTextStyles.outfit72w800.copyWith(fontSize: 120, fontWeight: FontWeight.w900, letterSpacing: -2),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
