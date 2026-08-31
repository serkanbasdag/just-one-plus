// ─────────────────────────────────────────────────────
// Just One+ — Master Workout Detail Screen
// SliverAppBar ile kapak görseli, bilgi satırları,
// eğitmen bölümü, hedef bölge, antrenman serisi.
// Premium FitXOS Dark Theme.
// ─────────────────────────────────────────────────────


import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../../../app/router.dart';
import '../../../../features/auth/presentation/providers/auth_provider.dart';
import '../../../../features/home/presentation/providers/daily_metrics_provider.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/presentation/widgets/custom_confirm_dialog.dart';
import '../../data/repositories/workout_repository.dart';
import '../../data/models/workout_exercise_model.dart';
import '../../domain/models/workout_session_model.dart';
import '../../domain/models/workout_set_model.dart';

import '../widgets/anatomy_atlas_widget.dart';
import 'workout_series_screen.dart';
import '../../../../shared/widgets/just_plus_loader_widget.dart';
import '../../data/models/assigned_workout_model.dart';
import '../providers/assigned_workout_detail_provider.dart';
import '../providers/showcase_images_provider.dart';
import '../../../profile/presentation/providers/reports_provider.dart';
import '../providers/shared_workout_detail_provider.dart';
import 'package:intl/intl.dart';

class WorkoutDetailScreen extends ConsumerStatefulWidget {
  final Map<String, dynamic> workout;

  /// Opsiyonel — Bildirim deep link veya programlarım listesinden gelen
  /// assigned workout ID'si. Bu parametre doluysa ekran "atanmış" modda çalışır.
  final String? assignedWorkoutId;

  /// Opsiyonel — Deep link paylaşım ile gelen workout ID'si.
  /// Bu parametre doluysa ekran "paylaşım" modda çalışır ve
  /// Supabase'den workout + exercises verisini tek seferde çeker.
  final String? sharedWorkoutId;

  const WorkoutDetailScreen({
    super.key,
    required this.workout,
    this.assignedWorkoutId,
    this.sharedWorkoutId,
  });

  @override
  ConsumerState<WorkoutDetailScreen> createState() => _WorkoutDetailScreenState();
}

class _WorkoutDetailScreenState extends ConsumerState<WorkoutDetailScreen> {
  late bool _isFavorited;
  bool _sharedFavoriteSynced = false;
  final _moreButtonKey = GlobalKey();

  /// Lokal mutable workout verisi — edit sonrası güncellenebilir.
  /// widget.workout'un bir kopyasıdır; getter'lar bunu kullanır.
  late Map<String, dynamic> _workoutData;

  // ═══════════════════════════════════════════════════
  // ASSIGNED MODE — Akıllı Bileşen Ayrımı
  // ═══════════════════════════════════════════════════

  /// Ekran atanmış antrenman modunda mı?
  bool get _isAssignedMode => widget.assignedWorkoutId != null;

  /// Atanmış antrenman verisi (sadece assigned modda kullanılır).
  AsyncValue<AssignedWorkoutModel?> get _assignedWorkoutAsync =>
      _isAssignedMode
          ? ref.watch(assignedWorkoutDetailProvider(widget.assignedWorkoutId!))
          : const AsyncValue.data(null);

  // ═══════════════════════════════════════════════════
  // SHARED MODE — Deep Link Paylaşım Modu
  // ═══════════════════════════════════════════════════

  /// Ekran deep link paylaşım modunda mı?
  bool get _isSharedMode => widget.sharedWorkoutId != null;

  /// Paylaşılan antrenman verisi (sadece shared modda kullanılır).
  AsyncValue<SharedWorkoutData?> get _sharedWorkoutAsync =>
      _isSharedMode
          ? ref.watch(sharedWorkoutDetailProvider(widget.sharedWorkoutId!))
          : const AsyncValue.data(null);

  // ── Workout verilerini çıkart (Supabase snake_case + eski Türkçe key uyumu) ──
  // Assigned modda veriler provider'dan, shared modda sharedWorkoutDetail
  // provider'dan, normal modda widget.workout map'inden.
  String get _name {
    if (_isAssignedMode) {
      return _assignedWorkoutAsync.valueOrNull?.title ?? 'İsimsiz Antrenman';
    }
    if (_isSharedMode) {
      return _sharedWorkoutAsync.valueOrNull?.workout.title ?? 'İsimsiz Antrenman';
    }
    return _workoutData['title'] as String? ??
        _workoutData['name'] as String? ??
        'İsimsiz Antrenman';
  }

  int? get _sure {
    if (_isAssignedMode) {
      return _assignedWorkoutAsync.valueOrNull?.estimatedDuration;
    }
    if (_isSharedMode) {
      return _sharedWorkoutAsync.valueOrNull?.workout.durationMinutes;
    }
    return (_workoutData['duration_minutes'] as num?)?.toInt() ??
        _workoutData['sure'] as int?;
  }
  String? get _seviye {
    if (_isAssignedMode) {
      return _assignedWorkoutAsync.valueOrNull?.level;
    }
    if (_isSharedMode) {
      return _sharedWorkoutAsync.valueOrNull?.workout.level;
    }
    return _workoutData['level'] as String? ??
        _workoutData['seviye'] as String?;
  }
  String? get _hedef {
    if (_isAssignedMode) {
      // Hedef Kas Grubu öncelikli, yoksa Amaç'a düş
      return _assignedWorkoutAsync.valueOrNull?.targetMuscleGroup
          ?? _assignedWorkoutAsync.valueOrNull?.goal;
    }
    if (_isSharedMode) {
      return _sharedWorkoutAsync.valueOrNull?.workout.targetMuscleGroup
          ?? _sharedWorkoutAsync.valueOrNull?.workout.goal;
    }
    return _workoutData['target_muscle_group'] as String?
        ?? _workoutData['goal'] as String?
        ?? _workoutData['hedef'] as String?;
  }
  String? get _kategori {
    if (_isAssignedMode) {
      return _assignedWorkoutAsync.valueOrNull?.category;
    }
    if (_isSharedMode) {
      return _sharedWorkoutAsync.valueOrNull?.workout.category;
    }
    return _workoutData['category'] as String? ??
        _workoutData['kategori'] as String?;
  }
  String? get _thumbnailUrl {
    if (_isAssignedMode) {
      return _assignedWorkoutAsync.valueOrNull?.thumbnailUrl;
    }
    if (_isSharedMode) {
      return _sharedWorkoutAsync.valueOrNull?.workout.thumbnailUrl;
    }
    final directUrl = _workoutData['thumbnail_url'] as String? ??
        _workoutData['coverImage'] as String?;
    if (directUrl != null && directUrl.isNotEmpty) return directUrl;
    // Fallback: Supabase showcase varsayılan antrenman kartı görseli
    return ref.watch(showcaseImagesProvider).valueOrNull?.defaultWorkoutCardUrl;
  }
  String? get _description {
    if (_isAssignedMode) {
      return _assignedWorkoutAsync.valueOrNull?.description;
    }
    if (_isSharedMode) {
      return _sharedWorkoutAsync.valueOrNull?.workout.description;
    }
    return _workoutData['description'] as String?;
  }
  List<dynamic> get _exercises => _workoutData['exercises'] as List<dynamic>? ?? [];
  int get _exerciseCount {
    if (_isAssignedMode) {
      return _assignedWorkoutAsync.valueOrNull?.totalCount ?? 0;
    }
    if (_isSharedMode) {
      return _sharedWorkoutAsync.valueOrNull?.exercises
          .where((e) => e.isExercise).length ?? 0;
    }
    // Tekrarla formatı: {exercise: {...}, sets: [...]} — type field'ı yok
    if (_isRepeatMode) {
      return _exercises.where((e) => e['exercise'] is Map).length;
    }
    return _exercises.where((e) => e['type'] == 'exercise').length;
  }

  /// Assigned modda template workout ID'si, shared modda Supabase workout ID'si kullanılır.
  /// Bu sayede egzersiz provider ve bölge analizi doğru veriyi çeker.
  String? get _workoutId {
    if (_isAssignedMode) {
      return _assignedWorkoutAsync.valueOrNull?.templateWorkoutId;
    }
    if (_isSharedMode) {
      return _sharedWorkoutAsync.valueOrNull?.workout.id ?? widget.sharedWorkoutId;
    }
    // Tekrarla modunda sahte session ID'yi Supabase'e gönderme → null döndür
    // Böylece tüm Supabase provider'ları ve UI otomatik olarak local fallback'e düşer
    if (_isRepeatMode) return null;
    return _workoutData['id'] as String?;
  }

  /// Kullanıcının kendi oluşturduğu antrenman mı?
  bool get _isUserWorkout => _isSharedMode ? false : (_workoutData['isUserWorkout'] as bool? ?? false);

  /// Tekrarla akışından mı açıldı? (Geçmiş antrenman özetinden)
  bool get _isRepeatMode => _workoutData['isRepeatMode'] as bool? ?? false;

  /// Eğitmen bölümünü göstermeli miyiz?
  /// Üye (member) rolündeki kullanıcının kendi oluşturduğu antrenmanlarda
  /// eğitmen kartı gösterilmez. Atanmış veya eğitmen/admin
  /// tarafından oluşturulan antrenmanlarda gösterilir.
  /// Paylaşılan antrenmanlarda sadece creator rolü trainer ise gösterilir.
  bool get _shouldShowTrainerSection {
    // Atanmış (assigned) antrenmanlar her zaman eğitmen bilgisi gösterir
    if (_isAssignedMode) return true;
    // Paylaşılan (shared) antrenmanlar: sadece creator trainer ise göster
    if (_isSharedMode) {
      return _sharedWorkoutAsync.valueOrNull?.creatorRole == 'trainer';
    }
    // Kullanıcının kendi oluşturduğu antrenman değilse (template) göster
    if (!_isUserWorkout) return true;
    // Kullanıcının kendi antrenmanı → rolüne bak
    final userRole = ref.watch(authControllerProvider).role;
    // Sadece member rolündeyse gizle
    return userRole != 'member';
  }

  /// Assigned modda template verisinden, shared modda Supabase verisinden,
  /// normal modda orijinal widget.workout map'inden oluşturulan Map.
  /// WorkoutSeriesScreen'e geçirmek için kullanılır.
  Map<String, dynamic> get _effectiveWorkoutMap {
    if (_isAssignedMode) {
      final model = _assignedWorkoutAsync.valueOrNull;
      return model?.toWorkoutMap() ?? const {};
    }
    if (_isSharedMode) {
      return _sharedWorkoutAsync.valueOrNull?.workout.toMap() ?? const {};
    }
    return _workoutData;
  }

  /// Doğru provider'ı seçen yardımcı getter.
  /// Shared modda pre-fetched exercises, diğer modlarda Supabase provider.
  AsyncValue<List<WorkoutExerciseModel>> get _exercisesProvider {
    if (_workoutId == null) return const AsyncValue.data([]);
    if (_isSharedMode) {
      return _sharedWorkoutAsync.whenData(
        (data) => data?.exercises ?? <WorkoutExerciseModel>[],
      );
    }
    return _isUserWorkout
        ? ref.watch(userWorkoutExercisesProvider(_workoutId!))
        : ref.watch(workoutExercisesProvider(_workoutId!));
  }

  @override
  void initState() {
    super.initState();
    _workoutData = Map<String, dynamic>.from(widget.workout);
    // Favori state: provider'dan workout ID ile senkronize.
    // Provider henüz yüklenmediyse false başlat, build'de senkronize edilir.
    final wId = _isSharedMode
        ? widget.sharedWorkoutId
        : (_workoutData['id']?.toString());
    if (wId != null) {
      final favIds = ref.read(favoriteWorkoutIdsProvider).valueOrNull ?? {};
      _isFavorited = favIds.contains(wId);
    } else {
      _isFavorited = false;
    }
  }

  /// Deep link güvenli geri dönüş.
  /// Stack boşsa (deep link ile gelindiyse) çökmek yerine
  /// ana sayfaya güvenli şekilde yönlendirir.
  void _safeGoBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      // Stack boş — deep link ile gelindi, ana sayfaya yönlendir
      final role = ref.read(authControllerProvider).role;
      context.go(role == 'trainer'
          ? AppRoutes.trainerDashboard
          : AppRoutes.memberHome);
    }
  }

  void _toggleFavorite() {
    final wId = _workoutId;
    if (wId == null || wId.isEmpty) return;

    // Workout source belirleme: template mi yoksa user_workout mi?
    final source = _isSharedMode
        ? (_sharedWorkoutAsync.valueOrNull?.creatorRole == 'trainer'
            ? 'template'
            : 'user_workout')
        : (_isUserWorkout ? 'user_workout' : 'template');

    setState(() {
      _isFavorited = !_isFavorited;
    });

    // Supabase'e yaz (optimistic UI)
    ref.read(favoriteWorkoutIdsProvider.notifier).toggle(wId, source: source);

    // Legacy in-memory provider'ı da güncelle (geriye dönük uyumluluk)
    if (_isFavorited) {
      ref.read(favoriteWorkoutNamesProvider.notifier).update((s) => {...s, _name});
    } else {
      ref.read(favoriteWorkoutNamesProvider.notifier).update((s) => {...s}..remove(_name));
    }

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(children: [
          Icon(
            _isFavorited ? Icons.favorite_rounded : Icons.heart_broken_rounded,
            color: Colors.white, size: 18,
          ),
          const SizedBox(width: 10),
          Text(
            _isFavorited ? 'Favorilere eklendi' : 'Favorilerden çıkarıldı',
            style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500),
          ),
        ]),
        backgroundColor: AppColors.surfaceHighest,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // ── Shared modda yükleniyor/hata durumlarını yönet ──
    if (_isSharedMode) {
      final sharedData = _sharedWorkoutAsync;
      if (sharedData.isLoading) {
        return PopScope(
          canPop: context.canPop(),
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _safeGoBack();
          },
          child: Scaffold(
            backgroundColor: Colors.black,
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CircularProgressIndicator(
                    color: Color(0xFF00E5FF), strokeWidth: 2),
                  const SizedBox(height: 16),
                  Text('Antrenman yükleniyor...',
                    style: GoogleFonts.inter(
                      fontSize: 14, color: Colors.grey.shade500)),
                ],
              ),
            ),
          ),
        );
      }
      if (sharedData.hasError) {
        return PopScope(
          canPop: context.canPop(),
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _safeGoBack();
          },
          child: Scaffold(
            backgroundColor: Colors.black,
            appBar: AppBar(
              backgroundColor: Colors.transparent,
              leading: IconButton(
                onPressed: () => _safeGoBack(),
                icon: const Icon(Icons.arrow_back_ios_new_rounded,
                    color: Colors.white, size: 18),
              ),
            ),
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline_rounded,
                      color: Colors.red, size: 48),
                  const SizedBox(height: 16),
                  Text('Antrenman yüklenemedi',
                    style: GoogleFonts.outfit(fontSize: 18,
                      fontWeight: FontWeight.w600, color: Colors.white)),
                  const SizedBox(height: 24),
                  TextButton.icon(
                    onPressed: () => ref.invalidate(
                        sharedWorkoutDetailProvider(widget.sharedWorkoutId!)),
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: Text('Tekrar Dene',
                        style: GoogleFonts.outfit(fontWeight: FontWeight.w600)),
                    style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFF00E5FF)),
                  ),
                ],
              ),
            ),
          ),
        );
      }
      if (sharedData.valueOrNull == null) {
        return PopScope(
          canPop: context.canPop(),
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _safeGoBack();
          },
          child: Scaffold(
            backgroundColor: Colors.black,
            appBar: AppBar(
              backgroundColor: Colors.transparent,
              leading: IconButton(
                onPressed: () => _safeGoBack(),
                icon: const Icon(Icons.arrow_back_ios_new_rounded,
                    color: Colors.white, size: 18),
              ),
            ),
            body: Center(
              child: Text('Antrenman bulunamadı',
                style: GoogleFonts.outfit(fontSize: 18,
                  fontWeight: FontWeight.w600, color: Colors.white)),
            ),
          ),
        );
      }
      // ── Favori senkronizasyonu (shared veri yüklendikten sonra tek seferlik) ──
      if (!_sharedFavoriteSynced) {
        _sharedFavoriteSynced = true;
        final wId = _workoutId;
        if (wId != null) {
          final favIds = ref.read(favoriteWorkoutIdsProvider).valueOrNull ?? {};
          final shouldBeFavorited = favIds.contains(wId);
          if (shouldBeFavorited != _isFavorited) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) setState(() => _isFavorited = shouldBeFavorited);
            });
          }
        }
      }
    }

    // ── Tüm modlar: Provider yüklendiğinde favori state'ini senkronize et ──
    final favIdsAsync = ref.watch(favoriteWorkoutIdsProvider);
    if (favIdsAsync is AsyncData<Set<String>> && !_isSharedMode) {
      final wId = _workoutId;
      if (wId != null) {
        final shouldBeFavorited = favIdsAsync.value.contains(wId);
        if (shouldBeFavorited != _isFavorited) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) setState(() => _isFavorited = shouldBeFavorited);
          });
        }
      }
    }

    // ── Assigned modda yükleniyor/hata durumlarını yönet ──
    if (_isAssignedMode) {
      final asyncData = _assignedWorkoutAsync;
      if (asyncData.isLoading) {
        return PopScope(
          canPop: context.canPop(),
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _safeGoBack();
          },
          child: Scaffold(
            backgroundColor: Colors.black,
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CircularProgressIndicator(
                    color: Color(0xFF00E5FF), strokeWidth: 2),
                  const SizedBox(height: 16),
                  Text('Antrenman yükleniyor...',
                    style: GoogleFonts.inter(
                      fontSize: 14, color: Colors.grey.shade500)),
                ],
              ),
            ),
          ),
        );
      }
      if (asyncData.hasError) {
        return PopScope(
          canPop: context.canPop(),
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _safeGoBack();
          },
          child: Scaffold(
            backgroundColor: Colors.black,
            appBar: AppBar(
              backgroundColor: Colors.transparent,
              leading: IconButton(
                onPressed: () => _safeGoBack(),
                icon: const Icon(Icons.arrow_back_ios_new_rounded,
                    color: Colors.white, size: 18),
              ),
            ),
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline_rounded,
                      color: Colors.red, size: 48),
                  const SizedBox(height: 16),
                  Text('Antrenman yüklenemedi',
                    style: GoogleFonts.outfit(fontSize: 18,
                      fontWeight: FontWeight.w600, color: Colors.white)),
                  const SizedBox(height: 24),
                  TextButton.icon(
                    onPressed: () => ref
                        .read(assignedWorkoutDetailProvider(
                                widget.assignedWorkoutId!)
                            .notifier)
                        .fetchDetail(),
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: Text('Tekrar Dene',
                        style: GoogleFonts.outfit(fontWeight: FontWeight.w600)),
                    style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFF00E5FF)),
                  ),
                ],
              ),
            ),
          ),
        );
      }
      if (asyncData.valueOrNull == null) {
        return PopScope(
          canPop: context.canPop(),
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _safeGoBack();
          },
          child: Scaffold(
            backgroundColor: Colors.black,
            appBar: AppBar(
              backgroundColor: Colors.transparent,
              leading: IconButton(
                onPressed: () => _safeGoBack(),
                icon: const Icon(Icons.arrow_back_ios_new_rounded,
                    color: Colors.white, size: 18),
              ),
            ),
            body: Center(
              child: Text('Antrenman bulunamadı',
                style: GoogleFonts.outfit(fontSize: 18,
                  fontWeight: FontWeight.w600, color: Colors.white)),
            ),
          ),
        );
      }
    }

    return PopScope(
      canPop: context.canPop(),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _safeGoBack();
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            // ── İçerik ──
            CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                _buildSliverAppBar(),
                SliverToBoxAdapter(child: _buildBody()),
              ],
            ),
            // ── Footer CTA ──
            Positioned(
              left: 0, right: 0, bottom: 0,
              child: _buildFooterCTA(),
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // SLIVER APP BAR — Kapak görseli + aksiyon ikonları
  // ═══════════════════════════════════════════════════

  Widget _buildSliverAppBar() {
    return SliverAppBar(
      expandedHeight: 280,
      pinned: true,
      backgroundColor: Colors.black,
      leading: Padding(
        padding: const EdgeInsets.all(8),
        child: GestureDetector(
          onTap: () => _safeGoBack(),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.4),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18),
          ),
        ),
      ),
      actions: [
        // Favori
        GestureDetector(
          onTap: _toggleFavorite,
          child: Container(
            width: 40, height: 40,
            margin: const EdgeInsets.only(right: 4),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.4),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                transitionBuilder: (child, anim) => ScaleTransition(scale: anim, child: child),
                child: Icon(
                  _isFavorited ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                  key: ValueKey(_isFavorited),
                  color: _isFavorited ? Colors.red : Colors.white,
                  size: 20,
                ),
              ),
            ),
          ),
        ),
        // More Options (3 nokta)
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _showMoreOptionsSheet,
          child: Container(
            key: _moreButtonKey,
            width: 40, height: 40,
            margin: const EdgeInsets.only(right: 12),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.4),
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: Icon(Icons.more_vert_rounded, color: Colors.white, size: 20),
            ),
          ),
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        background: Stack(
          fit: StackFit.expand,
          children: [
            if (_thumbnailUrl != null && _thumbnailUrl!.isNotEmpty)
              CachedNetworkImage(
                memCacheWidth: 600, fadeInDuration: Duration.zero, fadeOutDuration: Duration.zero, placeholderFadeInDuration: Duration.zero,
                imageUrl: _thumbnailUrl!,
                fit: BoxFit.cover,
                placeholder: (_, __) => Container(color: AppColors.surfaceHigh),
                errorWidget: (_, __, ___) {
                  // Fallback: Showcase default workout card görseli
                  final fallbackUrl = ref.watch(showcaseImagesProvider).valueOrNull?.defaultWorkoutCardUrl;
                  if (fallbackUrl != null && fallbackUrl.isNotEmpty) {
                    return CachedNetworkImage(
                      imageUrl: fallbackUrl,
                      fit: BoxFit.cover,
                      errorWidget: (_, __, ___) => _buildHeaderFallbackPlaceholder(),
                    );
                  }
                  return _buildHeaderFallbackPlaceholder();
                },
              )
            else
              // URL tamamen null — showcase fallback veya placeholder göster
              Builder(builder: (_) {
                final fallbackUrl = ref.watch(showcaseImagesProvider).valueOrNull?.defaultWorkoutCardUrl;
                if (fallbackUrl != null && fallbackUrl.isNotEmpty) {
                  return CachedNetworkImage(
                    imageUrl: fallbackUrl,
                    fit: BoxFit.cover,
                    placeholder: (_, __) => Container(color: AppColors.surfaceHigh),
                    errorWidget: (_, __, ___) => _buildHeaderFallbackPlaceholder(),
                  );
                }
                return _buildHeaderFallbackPlaceholder();
              }),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.8),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.6],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // BODY — Tüm bilgi bölümleri
  // ═══════════════════════════════════════════════════

  Widget _buildBody() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 120),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Başlık ──
          Text(_name,
            style: GoogleFonts.outfit(fontSize: 26, fontWeight: FontWeight.w800,
                color: Colors.white, height: 1.2)),
          const SizedBox(height: 16),

          // ── Info Row ──
          _buildInfoRow(),
          const SizedBox(height: 20),

          // ── Assigned Mode: Tarih + Durum Badge ──
          if (_isAssignedMode) ...[
            _buildAssignedDateRow(),
            const SizedBox(height: 20),
          ],

          // ── Açıklama ──
          if (_description != null && _description!.trim().isNotEmpty) ...[
            Text(
              _description!,
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w400,
                color: Colors.grey.shade400,
                height: 1.6,
              ),
            ),
            const SizedBox(height: 28),
          ] else
            const SizedBox(height: 8),

          // ── Eğitmen ──
          // Üye (member) rolündeki kullanıcının kendi oluşturduğu
          // antrenmanlarda eğitmen bölümünü gösterme.
          if (_shouldShowTrainerSection) ...[
            _buildSectionTitle('EĞİTMEN'),
            const SizedBox(height: 12),
            _buildTrainerTile(),
            const SizedBox(height: 20),

            // ── Assigned Mode: Eğitmen Notu (eğitmen bölümünün hemen altında) ──
            if (_isAssignedMode) _buildTrainerNoteCard(),
            const SizedBox(height: 8),
          ],

          // ── Hedef ──
          if (_hedef != null) ...[
            _buildSectionTitle('HEDEF'),
            const SizedBox(height: 12),
            _buildInfoTile(Icons.flag_rounded, _hedef!),
            const SizedBox(height: 28),
          ],

          // ── Egzersiz Dizilimi (Her iki modda da orijinal tıklanabilir kart) ──
          _buildSectionTitle('EGZERSİZ DİZİLİMİ'),
          const SizedBox(height: 12),
          _buildDynamicExerciseList(),
          const SizedBox(height: 28),

          // ── Bölge Analizi (Her iki modda da gösterilir) ──
          _buildDynamicRegionAnalysis(),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // INFO ROW — Süre, Seviye, Kategori
  // ═══════════════════════════════════════════════════

  Widget _buildInfoRow() {
    return Wrap(
      spacing: 12, runSpacing: 8,
      children: [
        if (_sure != null) _buildInfoChip(Icons.access_time_rounded, '$_sure Dakika'),
        if (_seviye != null) _buildInfoChip(Icons.signal_cellular_alt_rounded, _seviye!),
        _buildInfoChip(Icons.fitness_center_rounded, _kategori ?? 'Kuvvet'),
        if (_exerciseCount > 0) _buildInfoChip(Icons.format_list_numbered_rounded, '$_exerciseCount Egzersiz'),
      ],
    );
  }

  Widget _buildInfoChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF2C2C2E),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: Colors.grey.shade400),
          const SizedBox(width: 6),
          Text(label,
            style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500,
                color: Colors.grey.shade300)),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // EĞİTMEN — Profil + isim + ok
  // ═══════════════════════════════════════════════════

  Widget _buildTrainerTile() {
    // Assigned modda model'den eğitmen bilgisini al
    String displayName;
    String displayRole;

    if (_isAssignedMode) {
      final model = _assignedWorkoutAsync.valueOrNull;
      displayName = model?.assignerName ?? 'Eğitmen';
      // Role değerini Türkçe'ye çevir
      final rawRole = model?.assignerRole;
      displayRole = _mapRoleToTurkish(rawRole) ?? 'Kişisel Antrenör';
    } else if (_isSharedMode) {
      displayName = _sharedWorkoutAsync.valueOrNull?.creatorName ?? 'Eğitmen';
      displayRole = 'Kişisel Antrenör';
    } else {
      displayName = _workoutData['assignerName'] as String? ?? 'Eğitmen';
      displayRole = _workoutData['assignerRole'] as String? ?? 'Kişisel Antrenör';
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1C1C1E),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF2C2C2E)),
      ),
      child: Row(
        children: [
          Container(
            width: 48, height: 48,
            decoration: const BoxDecoration(
              color: Color(0xFF2C2C2E),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.person_rounded, color: Colors.grey.shade400, size: 28),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(displayName,
                  style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.w700,
                      color: Colors.white)),
                const SizedBox(height: 2),
                Text(displayRole,
                  style: GoogleFonts.inter(fontSize: 12, color: Colors.grey.shade500)),
              ],
            ),
          ),
          Icon(Icons.arrow_forward_ios_rounded, color: Colors.grey.shade500, size: 16),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // ROL MAPPING — Supabase role → Türkçe etiket
  // ═══════════════════════════════════════════════════

  String? _mapRoleToTurkish(String? role) {
    if (role == null) return null;
    switch (role.toLowerCase()) {
      case 'trainer':
        return 'Kişisel Antrenör';
      case 'admin':
        return 'Yönetici';
      case 'member':
        return 'Üye';
      default:
        return role;
    }
  }

  // ═══════════════════════════════════════════════════
  // INFO TILE — Tekil bilgi satırı
  // ═══════════════════════════════════════════════════

  Widget _buildInfoTile(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1C1C1E),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF2C2C2E)),
      ),
      child: Row(
        children: [
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(
              color: const Color(0xFF2C2C2E),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: Colors.grey.shade400, size: 20),
          ),
          const SizedBox(width: 14),
          Text(text,
            style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w600,
                color: Colors.white)),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // EGZERSİZ DİZİLİMİ — Supabase'den Dinamik
  // ═══════════════════════════════════════════════════

  Widget _buildDynamicExerciseList() {
    // ── ASSIGNED MODE — assignedWorkoutDetailProvider'dan egzersiz sayısını oku ──
    if (_isAssignedMode) {
      final assignedAsync = _assignedWorkoutAsync;
      return assignedAsync.when(
        loading: () => Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xFF1C1C1E),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFF2C2C2E)),
          ),
          child: const JustPlusLoaderWidget(size: 80),
        ),
        error: (_, __) => _buildExerciseSeriesTile(0),
        data: (workoutModel) {
          final count = workoutModel?.exercises.length ?? 0;
          return _buildExerciseSeriesTile(count);
        },
      );
    }

    // ── NORMAL MODE — Template provider'dan oku ──
    if (_workoutId == null) return _buildFallbackSeriesTile();

    final exercisesAsync = _exercisesProvider;

    return exercisesAsync.when(
      loading: () => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFF1C1C1E),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFF2C2C2E)),
        ),
        child: const JustPlusLoaderWidget(size: 80),
      ),
      error: (_, __) => _buildFallbackSeriesTile(),
      data: (exercises) {
        // Her zaman özet kart göster — flat liste YOK (DRY)
        final exerciseOnly = exercises.where((e) => e.isExercise).length;
        return _buildExerciseSeriesTile(exerciseOnly);
      },
    );
  }

  /// Supabase verisi yoksa eski navigasyon satırına fallback
  Widget _buildFallbackSeriesTile() {
    return InkWell(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => WorkoutSeriesScreen(
              workout: _effectiveWorkoutMap,
              assignedWorkoutId: widget.assignedWorkoutId,
              isUserWorkout: _isUserWorkout,
              sharedExercises: _isSharedMode
                  ? _sharedWorkoutAsync.valueOrNull?.exercises
                  : null,
            ),
          ),
        );
      },
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF1C1C1E),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFF2C2C2E)),
        ),
        child: Row(
          children: [
            Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                color: const Color(0xFF2C2C2E),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.playlist_play_rounded, color: Colors.white, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Egzersiz Dizilimi',
                    style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.w700,
                        color: Colors.white)),
                  const SizedBox(height: 2),
                  Text(_exerciseCount > 0 ? '$_exerciseCount egzersiz' : 'Egzersiz eklenmedi',
                    style: GoogleFonts.inter(fontSize: 12, color: Colors.grey.shade500)),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios_rounded, color: Colors.grey.shade500, size: 16),
          ],
        ),
      ),
    );
  }

  /// Supabase egzersiz sayısıyla özet yönlendirme kartı
  Widget _buildExerciseSeriesTile(int count) {
    return InkWell(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => WorkoutSeriesScreen(
              workout: _effectiveWorkoutMap,
              assignedWorkoutId: widget.assignedWorkoutId,
              isUserWorkout: _isUserWorkout,
              sharedExercises: _isSharedMode
                  ? _sharedWorkoutAsync.valueOrNull?.exercises
                  : null,
            ),
          ),
        );
      },
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF1C1C1E),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFF2C2C2E)),
        ),
        child: Row(
          children: [
            Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                color: const Color(0xFF2C2C2E),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.playlist_play_rounded, color: Colors.white, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Egzersiz Dizilimi',
                    style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.w700,
                        color: Colors.white)),
                  const SizedBox(height: 2),
                  Text(count > 0 ? '$count egzersiz' : 'Egzersiz eklenmedi',
                    style: GoogleFonts.inter(fontSize: 12, color: Colors.grey.shade500)),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios_rounded, color: Colors.grey.shade500, size: 16),
          ],
        ),
      ),
    );
  }


  // ═══════════════════════════════════════════════════
  // BÖLGE ANALİZİ — Unified Data (Supabase → Local Fallback)
  // ═══════════════════════════════════════════════════

  Widget _buildDynamicRegionAnalysis() {
    // 1) Supabase ID varsa → Riverpod provider'dan dene
    if (_workoutId != null) {
      final exercisesAsync = _exercisesProvider;

      return exercisesAsync.when(
        loading: () => Container(
          height: 200,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xFF0C0C0C),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFF222222), width: 0.5),
          ),
          child: const Center(
            child: SizedBox(
              width: 24, height: 24,
              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white38),
            ),
          ),
        ),
        error: (_, __) => _buildAnatomyFromLocalOrEmpty(),
        data: (exercises) {
          final (:primaries, :secondaries) = _aggregateMuscles(exercises);

          // Supabase verisi boşsa → local fallback
          if (primaries.isEmpty && secondaries.isEmpty) {
            return _buildAnatomyFromLocalOrEmpty();
          }

          return _buildAnatomyContainer(primaries, secondaries);
        },
      );
    }

    // 2) Supabase ID yoksa → doğrudan local veriden dene
    return _buildAnatomyFromLocalOrEmpty();
  }

  /// Unified: local/mock egzersiz verisinden anatomi haritası oluştur.
  /// Veri yoksa empty state göster.
  Widget _buildAnatomyFromLocalOrEmpty() {
    final (:primaries, :secondaries) = _aggregateMusclesFromLocal();
    if (primaries.isEmpty && secondaries.isEmpty) {
      return _buildEmptyAnatomyState();
    }
    return _buildAnatomyContainer(primaries, secondaries);
  }

  /// Anatomi haritası container widget'ı (DRY)
  Widget _buildAnatomyContainer(List<String> primaries, List<String> secondaries) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF0C0C0C),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF222222), width: 0.5),
      ),
      child: AnatomyAtlasWidget(
        primaryMuscles: primaries,
        secondaryMuscles: secondaries,
      ),
    );
  }

  /// Supabase WorkoutExerciseModel listesinden kas analizi
  ({List<String> primaries, List<String> secondaries})
      _aggregateMuscles(List<WorkoutExerciseModel> exercises) {
    final primarySet = <String>{};
    final secondarySet = <String>{};

    for (final item in exercises) {
      if (!item.isExercise || item.exercise == null) continue;

      final ex = item.exercise!;

      if (ex.target.isNotEmpty) {
        primarySet.add(ex.target);
      }

      for (final s in ex.synergists) {
        if (!primarySet.contains(s)) {
          secondarySet.add(s);
        }
      }
    }

    secondarySet.removeWhere((s) => primarySet.contains(s));
    return (primaries: primarySet.toList(), secondaries: secondarySet.toList());
  }

  /// Local Map verisinden kas analizi.
  /// Egzersiz adından Supabase kataloğunu arar → target + synergists çıkarır.
  /// İki formatı destekler:
  /// 1. CMS/Planlı format: {type: 'exercise', exerciseName: ..., target: ...}
  /// 2. Tekrarla format: {exercise: {name: ..., target: ...}, sets: [...]}
  ({List<String> primaries, List<String> secondaries})
      _aggregateMusclesFromLocal() {
    final primarySet = <String>{};
    final secondarySet = <String>{};

    for (final item in _exercises) {
      String exerciseName = '';
      String targetFromMap = '';

      // ── Format 2: Tekrarla formatı (ExerciseWithSets.toJson) ──
      if (item['exercise'] is Map) {
        final exerciseMap = item['exercise'] as Map;
        exerciseName = exerciseMap['name'] as String? ?? '';
        targetFromMap = exerciseMap['target'] as String? ?? '';
      }
      // ── Format 1: CMS/Planlı format ──
      else if (item['type'] == 'exercise') {
        exerciseName = item['exerciseName'] as String? ?? '';
        targetFromMap = item['target'] as String? ?? '';
      } else {
        continue;
      }

      // Önce map'teki target'ı ekle
      if (targetFromMap.isNotEmpty) {
        primarySet.add(targetFromMap);
      }

      // Supabase kataloğundan eşleşen egzersizi bul → synergists al
      final catalog = ref.read(exerciseCatalogProvider).valueOrNull ?? [];
      final match = catalog
          .where((e) => e.name == exerciseName)
          .toList();

      if (match.isNotEmpty) {
        final ex = match.first;

        // target boşsa katalogdakini kullan
        if (targetFromMap.isEmpty && ex.target.isNotEmpty) {
          primarySet.add(ex.target);
        }

        for (final s in ex.synergists) {
          if (!primarySet.contains(s)) {
            secondarySet.add(s);
          }
        }
      }
    }

    secondarySet.removeWhere((s) => primarySet.contains(s));
    return (primaries: primarySet.toList(), secondaries: secondarySet.toList());
  }

  Widget _buildEmptyAnatomyState() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF0C0C0C),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF222222), width: 0.5),
      ),
      child: Center(
        child: Text(
          'Egzersiz eklendikçe\nbölge analizi görünecek',
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(
            fontSize: 13,
            color: Colors.grey.shade600,
            height: 1.5,
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // SECTION TITLE
  // ═══════════════════════════════════════════════════

  Widget _buildSectionTitle(String title) {
    return Text(title,
      style: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.w700,
          color: Colors.grey.shade400, letterSpacing: 1.2));
  }

  // ═══════════════════════════════════════════════════
  // HEADER FALLBACK PLACEHOLDER
  // Görsel yüklenemezse gradient + ikon gösterir
  // ═══════════════════════════════════════════════════

  Widget _buildHeaderFallbackPlaceholder() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF1A1A2E),
            Color(0xFF16213E),
            Color(0xFF0F3460),
          ],
        ),
      ),
      child: Center(
        child: Icon(
          Icons.fitness_center_rounded,
          color: Colors.white.withValues(alpha: 0.15),
          size: 80,
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // FOOTER CTA — ANTRENMANA BAŞLA butonu
  // ═══════════════════════════════════════════════════

  Widget _buildFooterCTA() {
    // Shared modda egzersiz listesi boşsa butonu disable et
    final bool isDisabled;
    if (_isSharedMode) {
      final exercises = _sharedWorkoutAsync.valueOrNull?.exercises;
      isDisabled = exercises == null ||
          exercises.isEmpty ||
          exercises.where((e) => e.isExercise).isEmpty;
    } else {
      isDisabled = false;
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      decoration: const BoxDecoration(
        color: Colors.black,
        border: Border(
          top: BorderSide(color: Color(0xFF2C2C2E), width: 0.5),
        ),
      ),
      child: SafeArea(
        top: false,
        child: GestureDetector(
          onTap: isDisabled ? null : _startSession,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            height: 56,
            width: double.infinity,
            decoration: BoxDecoration(
              color: isDisabled ? const Color(0xFF2C2C2E) : Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(
              child: Text(
                isDisabled ? 'EGZERSİZ YÜKLENEMEDİ' : 'ANTRENMANA BAŞLA',
                style: GoogleFonts.outfit(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: isDisabled ? Colors.grey.shade600 : Colors.black,
                  letterSpacing: 1.5,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // SESSION START — WorkoutSessionScreen'e yönlendir
  // Supabase veya Local fark etmez → tek master player.
  // ═══════════════════════════════════════════════════

  void _startSession() {
    debugPrint('[WorkoutDetail] _startSession çağrıldı. workoutId=$_workoutId, assignedMode=$_isAssignedMode');

    try {
      // ── ASSIGNED MODE — assigned_workout_exercises verisinden session oluştur ──
      if (_isAssignedMode) {
        final assignedAsync = _assignedWorkoutAsync;

        if (assignedAsync.isLoading) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Antrenman verileri yükleniyor...',
                  style: GoogleFonts.inter(fontWeight: FontWeight.w500)),
              backgroundColor: const Color(0xFF1C1C1E),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              duration: const Duration(seconds: 2),
            ),
          );
          return;
        }

        if (assignedAsync.hasError) {
          debugPrint('[WorkoutDetail] Assigned provider ERROR: ${assignedAsync.error}');
        }

        final assignedModel = assignedAsync.valueOrNull;
        debugPrint('[WorkoutDetail] assignedModel: ${assignedModel != null ? 'loaded' : 'NULL'}, '
            'exercises: ${assignedModel?.exercises.length ?? 0}');

        if (assignedModel != null && assignedModel.exercises.isNotEmpty) {
          // Debug: her egzersizin custom değerlerini logla
          for (final ex in assignedModel.exercises) {
            debugPrint('[WorkoutDetail] ► ${ex.exerciseName}: '
                'sets=${ex.customSets}, reps=${ex.customReps}, '
                'weight=${ex.customWeight}, rest=${ex.customRestTime}, '
                'exercise=${ex.exercise != null ? 'OK' : 'NULL'}');
          }

          final session = _buildSessionFromAssigned(assignedModel);
          debugPrint('[WorkoutDetail] Assigned session: ${session.exercises.length} egzersiz → navigasyon');
          if (context.mounted) {
            context.push(AppRoutes.workoutSession, extra: session);
          }
          return;
        }

        // ⚠️ Assigned veri yok veya exercises boş → DURMA, normal moda DÜŞME
        debugPrint('[WorkoutDetail] ⚠️ Assigned workout exercises boş — normal moda düşülmeyecek');
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Antrenman egzersizleri henüz yüklenemedi. Tekrar deneyin.',
                  style: GoogleFonts.inter(fontWeight: FontWeight.w500)),
              backgroundColor: const Color(0xFFE53935),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              duration: const Duration(seconds: 3),
            ),
          );
        }
        return; // ← KRİTİK: Normal moda fallthrough ENGELLENDİ
      }

      // ── SHARED MODE — Pre-fetched exercises kullan ──
      if (_isSharedMode && _workoutId != null) {
        final sharedData = _sharedWorkoutAsync.valueOrNull;
        if (sharedData != null && sharedData.exercises.isNotEmpty) {
          final hasExercises = sharedData.exercises.any((e) => e.isExercise && e.exercise != null);
          if (hasExercises) {
            final session = _buildSessionFromSupabase(sharedData.exercises);
            debugPrint('[WorkoutDetail] Shared session: ${session.exercises.length} egzersiz → navigasyon');
            if (context.mounted) {
              context.push(AppRoutes.workoutSession, extra: session);
            }
            return;
          }
        }
        // Shared modda egzersiz yoksa → seri ekranına yönlendir
        if (context.mounted) {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => WorkoutSeriesScreen(
                workout: _effectiveWorkoutMap,
                isUserWorkout: false,
              ),
            ),
          );
        }
        return;
      }

      // ── NORMAL MODE — Supabase provider'dan çek ──
      if (_workoutId != null) {
        final exercisesAsync = _isUserWorkout
            ? ref.read(userWorkoutExercisesProvider(_workoutId!))
            : ref.read(workoutExercisesProvider(_workoutId!));
        debugPrint('[WorkoutDetail] exercisesAsync state: '
            'isLoading=${exercisesAsync.isLoading}, '
            'hasValue=${exercisesAsync.hasValue}, '
            'hasError=${exercisesAsync.hasError}');

        // Hala yükleniyorsa → SnackBar ile bilgilendir ve tekrar dene
        if (exercisesAsync.isLoading) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Egzersiz verileri yükleniyor...',
                  style: GoogleFonts.inter(fontWeight: FontWeight.w500)),
              backgroundColor: const Color(0xFF1C1C1E),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              duration: const Duration(seconds: 2),
            ),
          );
          return;
        }

        // Hata durumu → log + fallback'e geç
        if (exercisesAsync.hasError) {
          debugPrint('[WorkoutDetail] Provider error: ${exercisesAsync.error}');
        }

        // Veri yüklendiyse ve doluysa → Supabase verisini session modeline çevir
        final supabaseExercises = exercisesAsync.valueOrNull;

        if (supabaseExercises != null && supabaseExercises.isNotEmpty) {
          final hasExercises = supabaseExercises.any((e) => e.isExercise && e.exercise != null);
          debugPrint('[WorkoutDetail] Supabase exercises: ${supabaseExercises.length} toplam, hasExercises=$hasExercises');

          if (hasExercises) {
            final session = _buildSessionFromSupabase(supabaseExercises);
            debugPrint('[WorkoutDetail] Session oluşturuldu: ${session.exercises.length} egzersiz → navigasyon');
            if (context.mounted) {
              context.push(AppRoutes.workoutSession, extra: session);
            }
            return;
          }
        }
      }

      // 2) Fallback — Local/mock veriden session oluştur
      final session = _buildWorkoutSession();
      debugPrint('[WorkoutDetail] Local session: ${session.exercises.length} egzersiz');

      if (session.exercises.isNotEmpty) {
        if (context.mounted) {
          context.push(AppRoutes.workoutSession, extra: session);
        }
        return;
      }

      // 3) Hiç veri yok → Egzersiz dizilimine yönlendir
      debugPrint('[WorkoutDetail] Hiç egzersiz bulunamadı → WorkoutSeriesScreen\'e yönlendiriliyor');
      if (context.mounted) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => WorkoutSeriesScreen(
              workout: _effectiveWorkoutMap,
              assignedWorkoutId: widget.assignedWorkoutId,
              isUserWorkout: _isUserWorkout,
            ),
          ),
        );
      }
    } catch (e, stack) {
      debugPrint('[WorkoutDetail] ⚠️ _startSession HATA: $e');
      debugPrint('[WorkoutDetail] Stack: $stack');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.white, size: 18),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Antrenman başlatılamadı. Lütfen tekrar deneyin.',
                    style: GoogleFonts.inter(fontWeight: FontWeight.w500, fontSize: 13),
                  ),
                ),
              ],
            ),
            backgroundColor: const Color(0xFFD32F2F),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  /// Supabase'den gelen WorkoutExerciseModel listesini
  /// WorkoutSessionModel'e dönüştürür.
  /// Rest item'ları (item_type='rest') önceki egzersizin restSeconds'ına
  /// eşleştirilir — ayrı satırda tutulan dinlenme süreleri böylece
  /// aktif antrenman oturumuna doğru şekilde aktarılır.
  WorkoutSessionModel _buildSessionFromSupabase(
      List<WorkoutExerciseModel> models) {
    final exerciseItems = <ExerciseWithSets>[];

    for (final model in models) {
      if (model.isExercise && model.exercise != null) {
        // Egzersiz satırı → session'a ekle
        exerciseItems.add(
          ExerciseWithSets(
            exercise: model.exercise!,
            sets: List.generate(
              model.sets,
              (i) => WorkoutSetModel(
                id: '${model.exercise!.id}-set-${i + 1}',
                setNumber: i + 1,
                reps: model.reps,
                weight: model.weight,
              ),
            ),
            restSeconds: model.restSeconds > 0 ? model.restSeconds : 90,
          ),
        );
      } else if (model.isRest && exerciseItems.isNotEmpty) {
        // Rest satırı → önceki egzersizin restSeconds'ını güncelle
        final lastExercise = exerciseItems.last;
        final restDuration = model.restSeconds > 0 ? model.restSeconds : 90;
        exerciseItems[exerciseItems.length - 1] = ExerciseWithSets(
          exercise: lastExercise.exercise,
          sets: lastExercise.sets,
          restSeconds: restDuration,
          supersetGroupId: lastExercise.supersetGroupId,
          trainerNote: lastExercise.trainerNote,
        );
      }
    }

    return WorkoutSessionModel(
      id: 'session-${DateTime.now().millisecondsSinceEpoch}',
      title: _name,
      subtitle: _description,
      estimatedMinutes: _sure ?? 30,
      difficulty: _seviye ?? 'Orta Seviye',
      exercises: exerciseItems,
    );
  }

  /// Assigned workout verisini WorkoutSessionModel'e dönüştürür.
  /// custom_sets, custom_reps, custom_weight, custom_rest_time kullanılır.
  /// Session'da isFromTrainer=true set edilir.
  WorkoutSessionModel _buildSessionFromAssigned(
      AssignedWorkoutModel assignedModel) {
    final exerciseItems = <ExerciseWithSets>[];

    for (final item in assignedModel.exercises) {
      if (item.exercise != null) {
        exerciseItems.add(
          ExerciseWithSets(
            exercise: item.exercise!,
            sets: List.generate(
              item.customSets,
              (i) => WorkoutSetModel(
                id: '${item.exercise!.id}-set-${i + 1}',
                setNumber: i + 1,
                reps: item.customReps,
                weight: item.customWeight,
              ),
            ),
            restSeconds: (item.customRestTime != null && item.customRestTime! > 0)
                ? item.customRestTime!
                : 90,
          ),
        );
      }
    }

    return WorkoutSessionModel(
      id: 'assigned-session-${DateTime.now().millisecondsSinceEpoch}',
      title: _name,
      subtitle: _description ?? assignedModel.notes,
      estimatedMinutes: _sure ?? assignedModel.estimatedDuration,
      difficulty: _seviye ?? 'Orta Seviye',
      exercises: exerciseItems,
      isFromTrainer: true,
      assignedDate: assignedModel.startDate,
    );
  }

  /// Map tabanlı workout verisini WorkoutSessionModel'e dönüştürür (local/mock).
  /// İki formatı destekler:
  /// 1. CMS/Planlı format: {type: 'exercise', exerciseName: ..., sets: int, reps: int}
  /// 2. Tekrarla format: ExerciseWithSets.toJson() → {exercise: {...}, sets: [...]}
  WorkoutSessionModel _buildWorkoutSession() {
    final exerciseItems = <ExerciseWithSets>[];

    for (final item in _exercises) {
      // ── Format 1: CMS/Planlı format (type: 'exercise') ──
      if (item['type'] == 'exercise') {
        final exerciseName = item['exerciseName'] as String? ?? '';

        // Supabase kataloğundan egzersizi bul
        final catalog = ref.read(exerciseCatalogProvider).valueOrNull ?? [];
        final matchingExercises = catalog
            .where((e) => e.name == exerciseName)
            .toList();

        if (matchingExercises.isNotEmpty) {
          final exercise = matchingExercises.first;
          final sets = item['sets'] as int? ?? 3;
          final reps = item['reps'] as int? ?? 10;

          exerciseItems.add(
            ExerciseWithSets(
              exercise: exercise,
              sets: List.generate(
                sets,
                (i) => WorkoutSetModel(
                  id: '${exercise.id}-set-${i + 1}',
                  setNumber: i + 1,
                  reps: reps,
                ),
              ),
              restSeconds: item['restSeconds'] as int? ?? 90,
            ),
          );
        }
      }
      // ── Format 2: ExerciseWithSets.toJson() formatı (Tekrarla akışı) ──
      else if (item['exercise'] is Map) {
        try {
          final ews = ExerciseWithSets.fromJson(
            Map<String, dynamic>.from(item as Map),
          );
          exerciseItems.add(ews);
        } catch (_) {
          // Parse edilemezse atla
        }
      }
    }

    return WorkoutSessionModel(
      id: 'session-${DateTime.now().millisecondsSinceEpoch}',
      title: _name,
      subtitle: _description,
      estimatedMinutes: _sure ?? 30,
      difficulty: _seviye ?? 'Orta Seviye',
      exercises: exerciseItems,
    );
  }

  // ═══════════════════════════════════════════════════
  // ASSIGNED MODE — Özel Widget'lar
  // ═══════════════════════════════════════════════════

  /// Assigned mode: Tarih satırı + Durum badge'i.
  Widget _buildAssignedDateRow() {
    final workout = _assignedWorkoutAsync.valueOrNull;
    if (workout == null) return const SizedBox.shrink();

    final (statusLabel, statusColor) = switch (workout.status) {
      'completed' => ('Tamamlandı', const Color(0xFF2ECC71)),
      'active' => ('Aktif', const Color(0xFF00E5FF)),
      _ => ('Bekliyor', const Color(0xFFF39C12)),
    };

    return Row(
      children: [
        // Tarih
        if (workout.startDate != null) ...[
          Icon(Icons.calendar_today_rounded,
              color: Colors.grey.shade500, size: 14),
          const SizedBox(width: 6),
          Text(
            DateFormat('d MMMM yyyy', 'tr_TR').format(workout.startDate!),
            style: GoogleFonts.inter(
              fontSize: 13,
              color: Colors.grey.shade500,
            ),
          ),
        ],
        const Spacer(),
        // Durum badge
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: statusColor.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
                color: statusColor.withValues(alpha: 0.3), width: 1),
          ),
          child: Text(
            statusLabel,
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: statusColor,
              letterSpacing: 0.3,
            ),
          ),
        ),
      ],
    );
  }

  /// Assigned mode: Eğitmen notu glassmorphism kartı.
  /// Eğitmen bölümünün hemen altında gösterilir.
  Widget _buildTrainerNoteCard() {
    final workout = _assignedWorkoutAsync.valueOrNull;
    if (workout == null ||
        workout.notes == null ||
        workout.notes!.isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.08),
            width: 1,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: const Color(0xFF00E5FF).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.sticky_note_2_outlined,
                color: Color(0xFF00E5FF),
                size: 16,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Eğitmen Notu',
                    style: GoogleFonts.outfit(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF00E5FF),
                      letterSpacing: 0.3,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    workout.notes!,
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: Colors.grey.shade400,
                      height: 1.5,
                    ),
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
  // MORE OPTIONS — Bottom Sheet + Aksiyonlar
  // ═══════════════════════════════════════════════════

  /// 3 nokta ikonuna tıklandığında açılan modern bottom sheet.
  /// Kullanıcının sahiplik durumuna göre butonları dinamik render eder.
  void _showMoreOptionsSheet() {
    final isOwner = _isUserWorkout;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: Color(0xFF1C1C1E),
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ── Drag Handle ──
              Container(
                width: 40, height: 4,
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                decoration: BoxDecoration(
                  color: Colors.grey.shade600,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),

              // 1. Antrenmanı Paylaş (HER ZAMAN görünür)
              ListTile(
                leading: Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.share_rounded, color: Colors.white, size: 18),
                ),
                title: Text('Antrenmanı Paylaş',
                  style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w500, color: Colors.white)),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _shareWorkout();
                },
              ),

              // 2. Düzenle (SADECE owner)
              if (isOwner)
                ListTile(
                  leading: Container(
                    width: 36, height: 36,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.edit_rounded, color: Colors.white, size: 18),
                  ),
                  title: Text('Düzenle',
                    style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w500, color: Colors.white)),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _editWorkout();
                  },
                ),

              // 3. Kopyala (HER ZAMAN görünür)
              ListTile(
                leading: Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.copy_rounded, color: Colors.white, size: 18),
                ),
                title: Text('Kopyala',
                  style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w500, color: Colors.white)),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _copyWorkout();
                },
              ),

              // 4. Sil (SADECE owner)
              if (isOwner)
                ListTile(
                  leading: Container(
                    width: 36, height: 36,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE74C3C).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.delete_outline_rounded, color: Color(0xFFE74C3C), size: 18),
                  ),
                  title: Text('Sil',
                    style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w500, color: const Color(0xFFE74C3C))),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _deleteWorkout();
                  },
                ),

              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  /// Paylaş — share_plus ile iPad-safe rect koordinatlarıyla paylaşım.
  void _shareWorkout() {
    final id = _workoutId;
    final url = id != null
        ? 'https://just-one-plus.web.app/workout/$id'
        : '$_name — Just One+ Antrenman';
    final RenderBox? box =
        _moreButtonKey.currentContext?.findRenderObject() as RenderBox?;
    final Rect? origin = box != null
        ? (box.localToGlobal(Offset.zero) & box.size)
        : null;
    Share.share(
      '$_name\n$url',
      sharePositionOrigin: origin,
    );

    // 🏅 Paylaşım rozeti kontrolü (fire-and-forget)
    try { Supabase.instance.client.rpc('award_share_badge').then((_) {}, onError: (_) {}); } catch (_) {}
  }

  /// Düzenle — CreateWorkoutScreen'e isEditMode: true ile navigate.
  /// Dönüşte güncellenmiş verileri alıp lokal state'i günceller.
  Future<void> _editWorkout() async {
    final existingMap = _buildExistingWorkoutMap(isCopy: false);
    final result = await context.push<Map<String, dynamic>>(AppRoutes.createWorkout, extra: {
      'isEditMode': true,
      'existingWorkout': existingMap,
    });

    // Edit ekranından güncellenmiş veri döndüyse → lokal state'i güncelle
    if (result != null && mounted) {
      setState(() {
        _workoutData['name'] = result['name'];
        _workoutData['title'] = result['name'];
        _workoutData['description'] = result['description'];
        _workoutData['level'] = result['seviye'];
        _workoutData['seviye'] = result['seviye'];
        _workoutData['goal'] = result['hedef'];
        _workoutData['hedef'] = result['hedef'];
        _workoutData['category'] = result['kategori'];
        _workoutData['kategori'] = result['kategori'];
        _workoutData['duration_minutes'] = result['sure'];
        _workoutData['sure'] = result['sure'];
        _workoutData['target_area'] = result['odakBolge'];
        _workoutData['odakBolge'] = result['odakBolge'];
        _workoutData['workout_type'] = result['workoutType'];
        _workoutData['workoutType'] = result['workoutType'];
      });

      // Egzersiz provider'ını da invalidate et
      final wId = _workoutId;
      if (wId != null) {
        ref.invalidate(userWorkoutExercisesProvider(wId));
      }
    }
  }

  /// Kopyala — CreateWorkoutScreen'e isEditMode: false ve id: null ile navigate.
  /// İsmin sonuna "_kopyası" tag'i eklenir.
  /// DB sütun limiti aşılmaması için isim 50 - "_kopyası".length = 42 karaktere kırpılır.
  void _copyWorkout() {
    final existingMap = _buildExistingWorkoutMap(isCopy: true);
    context.push(AppRoutes.createWorkout, extra: {
      'isEditMode': false,
      'existingWorkout': existingMap,
    });
  }

  /// Sil — Onay dialogu + Supabase hard-delete + state invalidation.
  void _deleteWorkout() {
    showCustomConfirmDialog(
      context: context,
      title: 'Antrenmanı Sil',
      subtitle: 'Bu antrenmanı kalıcı olarak silmek\nistediğinize emin misiniz?',
      primaryButtonText: 'SİL',
      onPrimaryPressed: () async {
        final workoutId = _workoutId;
        if (workoutId == null || workoutId.isEmpty) return;

        try {
          final repository = ref.read(workoutRepositoryProvider);
          final success = await repository.deleteUserWorkout(workoutId);

          if (!mounted) return;

          if (success) {
            // State invalidation — önceki ekrandaki listeyi yenile
            ref.invalidate(myWorkoutsProvider);
            // Rapor provider'larını da invalidate et
            ref.invalidate(activityReportProvider);
            ref.invalidate(muscleDistributionProvider);
            ref.invalidate(volumeTrendProvider);
            ref.invalidate(personalRecordsProvider);
            ref.invalidate(insightsProvider);
            ref.invalidate(weeklyMetricsProvider);

            _safeGoBack(); // Detay sayfasından çık

            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Row(children: [
                  const Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
                  const SizedBox(width: 10),
                  Text('Antrenman silindi',
                    style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500)),
                ]),
                backgroundColor: AppColors.surfaceHighest,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                duration: const Duration(seconds: 2),
              ),
            );
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Antrenman silinemedi. Lütfen tekrar deneyin.',
                    style: GoogleFonts.inter(fontWeight: FontWeight.w500)),
                backgroundColor: const Color(0xFFE74C3C),
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                duration: const Duration(seconds: 3),
              ),
            );
          }
        } catch (e) {
          debugPrint('[WorkoutDetail] Delete error: $e');
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Bir hata oluştu: $e',
                    style: GoogleFonts.inter(fontWeight: FontWeight.w500)),
                backgroundColor: const Color(0xFFE74C3C),
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                duration: const Duration(seconds: 3),
              ),
            );
          }
        }
      },
    );
  }

  /// Mevcut workout verilerini CreateWorkoutScreen'in beklediği Map formatına
  /// dönüştürür. Edit ve Copy modları için ortak yardımcı metod.
  ///
  /// [isCopy] true ise:
  /// - `id` null geçilir (yeni INSERT olacak)
  /// - ismin sonuna `_kopyası` eklenir (max 50 char truncate ile)
  Map<String, dynamic> _buildExistingWorkoutMap({required bool isCopy}) {
    // ── İsim ──
    String workoutName = _name;
    if (isCopy) {
      const suffix = '_kopyası';
      const maxLen = 50; // DB sütun limiti
      const maxBase = maxLen - suffix.length;
      if (workoutName.length > maxBase) {
        workoutName = workoutName.substring(0, maxBase);
      }
      workoutName = '$workoutName$suffix';
    }

    // ── Odak bölge — hem snake_case hem Türkçe key'den oku ──
    List<String> targetArea;
    final rawTarget = _workoutData['target_area'] ?? _workoutData['odakBolge'];
    if (rawTarget is List) {
      targetArea = List<String>.from(rawTarget);
    } else {
      targetArea = <String>[];
    }

    // ── Workout type ──
    final wt = _workoutData['workout_type'] ?? _workoutData['workoutType'];
    final workoutType = (wt is num) ? wt.toInt() : 0;

    // ── Egzersiz listesini forma uygun Map'e dönüştür ──
    final exerciseMapList = _mapExercisesForForm();

    return {
      if (!isCopy) 'id': _workoutId,
      'name': workoutName,
      'description': _description ?? '',
      'workoutType': workoutType,
      'seviye': _seviye ?? 'Başlangıç',
      'odakBolge': targetArea,
      'hedef': _hedef ?? 'Kilo Vermek',
      'kategori': _kategori ?? 'Kuvvet',
      'sure': _sure ?? 10,
      'exercises': exerciseMapList,
    };
  }

  /// Supabase'den çekilmiş egzersiz listesini CreateWorkoutScreen'in
  /// initState'inde parse edebileceği Map formatına dönüştürür.
  List<Map<String, dynamic>> _mapExercisesForForm() {
    // Supabase provider'dan mevcut egzersizleri oku
    final exercisesAsync = _exercisesProvider;
    final exercises = exercisesAsync.valueOrNull ?? <WorkoutExerciseModel>[];

    return exercises.map((item) {
      if (item.isExercise && item.exercise != null) {
        return <String, dynamic>{
          'type': 'exercise',
          'exerciseId': item.exercise!.id,
          'exerciseName': item.exercise!.name,
          'target': item.exercise!.target,
          'equipment': item.exercise!.equipment,
          'thumbnail_url': item.exercise!.thumbnailUrl,
          'sets': item.sets,
          'primaryValue': item.reps,
          'weight': item.weight ?? 0.0,
          'restSeconds': item.restSeconds,
          'entryType': 0, // varsayılan: Set/Tekrar
        };
      } else if (item.isRest) {
        return <String, dynamic>{
          'type': 'rest',
          'duration': item.restSeconds,
        };
      }
      return <String, dynamic>{};
    }).where((m) => m.isNotEmpty).toList();
  }
}
