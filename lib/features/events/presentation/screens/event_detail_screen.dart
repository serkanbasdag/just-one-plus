// ─────────────────────────────────────────────────────
// Just One+ — Event Detail Screen
// Topluluk etkinliği detay sayfası.
// Optimistic UI Update: Katıl/Vazgeç işleminde
// currentAttendees lokal state'te anında güncellenir.
// ─────────────────────────────────────────────────────

import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:add_2_calendar/add_2_calendar.dart';
import '../../../../app/router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/network/supabase_client_provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../providers/event_providers.dart';
import '../../domain/models/event_model.dart';

/// Etkinlik Detay Sayfası — Optimistic UI Update destekli.
/// EventModel lokal state'te tutulur; Katıl/Vazgeç işleminde
/// currentAttendees anında güncellenir (sayfadan çıkmadan).
///
/// İki açılış modu:
/// 1. Uygulama içinden: `event` parametresi ile (state.extra)
/// 2. Deep link / bildirim: `eventId` parametresi ile (Supabase'den çeker)
class EventDetailScreen extends ConsumerStatefulWidget {
  final EventModel? event;
  final String? eventId;

  const EventDetailScreen({super.key, this.event, this.eventId})
      : assert(event != null || eventId != null,
            'event veya eventId parametrelerinden biri verilmelidir.');

  @override
  ConsumerState<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends ConsumerState<EventDetailScreen>
    with WidgetsBindingObserver {
  /// Lokal etkinlik state'i — optimistic update için.
  EventModel? _event;

  /// Katılım durumu — ilk yüklemede provider'dan alınır.
  bool _isParticipating = false;

  /// İşlem devam ediyor mu?
  bool _isLoading = true;

  /// Aksiyon butonu işlem sırasında
  bool _isActionLoading = false;

  /// Deep link ile açıldığında veri yükleme hatası
  bool _hasLoadError = false;

  /// Supabase Realtime kanal referansı — dispose'da temizlenir.
  RealtimeChannel? _participantChannel;

  /// Share butonu için GlobalKey — iPad-safe popover anchor.
  final GlobalKey _shareButtonKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.event != null) {
      // Mod 1: Uygulama içinden — event zaten mevcut
      _event = widget.event;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _checkParticipation();
        _subscribeToParticipantChanges();
        // Background fetch: Cache'li snapshot gösterilirken güncel veriyi çek
        _refreshEventData();
      });
    } else {
      // Mod 2: Deep link / bildirim — eventId ile Supabase'den çek
      // Realtime subscription, _loadEventById içinde event yüklendikten sonra başlatılır.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _loadEventById(widget.eventId!);
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _unsubscribeFromParticipantChanges();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _event != null) {
      // Uygulama ön plana döndüğünde güncel veriyi çek.
      // WebSocket kopmuş veya veri bayatlamış olabilir.
      _refreshEventData();
    }
  }

  // ═══════════════════════════════════════════════════
  // VERİ TAZELEME & REALTIME
  // ═══════════════════════════════════════════════════

  /// Etkinlik verisini Supabase'den tazeler ve lokal state'i günceller.
  /// Pull-to-refresh, Realtime callback ve app lifecycle'da kullanılır.
  Future<void> _refreshEventData() async {
    if (_event == null) return;
    try {
      final repo = ref.read(eventRepositoryProvider);
      final freshEvent = await repo.getEventById(_event!.id);
      if (!mounted || freshEvent == null) return;

      final user = ref.read(currentUserProvider);
      bool? freshParticipation;
      if (user != null) {
        freshParticipation =
            await repo.isUserParticipating(freshEvent.id, user.id);
      }

      if (!mounted) return;
      setState(() {
        _event = freshEvent;
        if (freshParticipation != null) {
          _isParticipating = freshParticipation;
        }
      });

      // Ana sayfa listesini de senkronize et
      ref.invalidate(upcomingEventsProvider);
      ref.invalidate(eventParticipationProvider(freshEvent.id));
    } catch (e) {
      debugPrint('[Events] Refresh error: $e');
    }
  }

  /// event_participants tablosu için Supabase Realtime kanalı kurar.
  /// İlgili event_id'deki INSERT ve DELETE olaylarını dinler.
  void _subscribeToParticipantChanges() {
    if (_event == null) return;
    _unsubscribeFromParticipantChanges();

    final client = ref.read(supabaseClientProvider);
    _participantChannel = client
        .channel('event_participants:${_event!.id}')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'event_participants',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'event_id',
            value: _event!.id,
          ),
          callback: (payload) {
            // Kendi aksiyonumuzdan gelen event'i atla —
            // optimistic update zaten yapıldı.
            if (!mounted || _isActionLoading) return;
            _refreshEventData();
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.delete,
          schema: 'public',
          table: 'event_participants',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'event_id',
            value: _event!.id,
          ),
          callback: (payload) {
            if (!mounted || _isActionLoading) return;
            _refreshEventData();
          },
        )
        .subscribe();
  }

  /// Realtime kanalını temizler.
  void _unsubscribeFromParticipantChanges() {
    if (_participantChannel != null) {
      ref.read(supabaseClientProvider).removeChannel(_participantChannel!);
      _participantChannel = null;
    }
  }

  /// Deep link senaryosu: Etkinliği ID ile Supabase'den yükler.
  Future<void> _loadEventById(String eventId) async {
    try {
      final repo = ref.read(eventRepositoryProvider);
      final event = await repo.getEventById(eventId);

      if (!mounted) return;

      if (event == null) {
        setState(() {
          _hasLoadError = true;
          _isLoading = false;
        });
        return;
      }

      setState(() => _event = event);
      _subscribeToParticipantChanges();
      await _checkParticipation();
    } catch (e) {
      debugPrint('[Events] Deep link load error: $e');
      if (mounted) {
        setState(() {
          _hasLoadError = true;
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _checkParticipation() async {
    if (_event == null) return;
    final user = ref.read(currentUserProvider);
    if (user == null) {
      if (mounted) setState(() => _isLoading = false);
      return;
    }
    final repo = ref.read(eventRepositoryProvider);
    final isParticipating = await repo.isUserParticipating(_event!.id, user.id);
    if (mounted) {
      setState(() {
        _isParticipating = isParticipating;
        _isLoading = false;
      });
    }
  }

  /// Etkinliğe katıl — Optimistic UI Update
  Future<void> _joinEvent() async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;

    setState(() {
      _isActionLoading = true;
      // Optimistic: anında güncelle
      _isParticipating = true;
      _event = _event!.copyWith(
        currentAttendees: _event!.currentAttendees + 1,
      );
    });

    try {
      final repo = ref.read(eventRepositoryProvider);
      await repo.joinEvent(_event!.id, user.id);
      // Ana sayfa listesini de güncelle
      ref.invalidate(upcomingEventsProvider);
      ref.invalidate(eventParticipationProvider(_event!.id));
    } catch (e) {
      // Rollback — hata durumunda eski state'e dön
      if (mounted) {
        setState(() {
          _isParticipating = false;
          _event = _event!.copyWith(
            currentAttendees: _event!.currentAttendees - 1,
          );
        });
        _showErrorSnackBar('Katılım sırasında bir hata oluştu');
      }
    } finally {
      if (mounted) setState(() => _isActionLoading = false);
    }
  }

  /// Etkinlikten vazgeç — Optimistic UI Update
  Future<void> _leaveEvent() async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;

    setState(() {
      _isActionLoading = true;
      // Optimistic: anında güncelle
      _isParticipating = false;
      _event = _event!.copyWith(
        currentAttendees: (_event!.currentAttendees - 1).clamp(0, _event!.maxCapacity ?? double.maxFinite.toInt()),
      );
    });

    try {
      final repo = ref.read(eventRepositoryProvider);
      await repo.leaveEvent(_event!.id, user.id);
      // Ana sayfa listesini de güncelle
      ref.invalidate(upcomingEventsProvider);
      ref.invalidate(eventParticipationProvider(_event!.id));
    } catch (e) {
      // Rollback — hata durumunda eski state'e dön
      if (mounted) {
        setState(() {
          _isParticipating = true;
          _event = _event!.copyWith(
            currentAttendees: _event!.currentAttendees + 1,
          );
        });
        _showErrorSnackBar('İşlem sırasında bir hata oluştu');
      }
    } finally {
      if (mounted) setState(() => _isActionLoading = false);
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: AppTextStyles.inter13w600),
        backgroundColor: Colors.red[800],
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        duration: const Duration(seconds: 3),
        elevation: 0,
      ),
    );
  }
  /// Cihazın yerel takvim uygulamasına etkinlik ekle
  void _addToCalendar() {
    if (_event == null) return;

    final event = Event(
      title: _event!.title,
      description: _event!.description,
      location: _event!.location,
      startDate: _event!.eventDate,
      endDate: _event!.eventDate.add(Duration(minutes: _event!.durationMinutes)),
    );

    Add2Calendar.addEvent2Cal(event);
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

  /// Harita / navigasyon URL'sini aç
  Future<void> _openLocationUrl() async {
    if (_event?.locationUrl == null || _event!.locationUrl!.isEmpty) return;

    final uri = Uri.parse(_event!.locationUrl!);
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      debugPrint('[Events] URL launch error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    // ── Deep link loading / error state'leri ──
    if (_event == null) {
      return PopScope(
        canPop: context.canPop(),
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _safeGoBack();
        },
        child: Scaffold(
          backgroundColor: AppColors.background,
          body: Center(
            child: _hasLoadError
                ? Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.event_busy_rounded,
                        size: 56,
                        color: Colors.white.withValues(alpha: 0.2),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Etkinlik bulunamadı',
                        style: AppTextStyles.outfit18w600.copyWith(
                          color: Colors.white.withValues(alpha: 0.5),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Bu etkinlik kaldırılmış veya mevcut değil.',
                        style: AppTextStyles.inter13w400.copyWith(
                          color: Colors.white.withValues(alpha: 0.3),
                        ),
                      ),
                      const SizedBox(height: 24),
                      TextButton(
                        onPressed: () => _safeGoBack(),
                        child: Text(
                          'Geri Dön',
                          style: AppTextStyles.inter14w600.copyWith(
                            color: const Color(0xFF00E5BF),
                          ),
                        ),
                      ),
                    ],
                  )
                : const CircularProgressIndicator(
                    color: Color(0xFF00E5BF),
                    strokeWidth: 2.5,
                  ),
          ),
        ),
      );
    }

    return PopScope(
      canPop: context.canPop(),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _safeGoBack();
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: Stack(
          children: [
            // ── Scrollable Content ──
            RefreshIndicator(
              onRefresh: _refreshEventData,
              color: const Color(0xFF00E5BF),
              backgroundColor: AppColors.surfaceHighest,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                slivers: [
                  // ── Hero Görsel ──
                  _buildHeroSliver(),

                  // ── İçerik ──
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 24, 20, 120),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildDateTimeCard(),
                          const SizedBox(height: 16),
                          _buildLocationCard(),
                          const SizedBox(height: 16),
                          _buildCapacityIndicator(),
                          const SizedBox(height: 24),
                          _buildDescription(),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ── Sticky Bottom Action Button ──
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: _buildActionButton(),
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // HERO SLİVER — Görsel + Gradient + Başlık
  // ═══════════════════════════════════════════════════

  Widget _buildHeroSliver() {
    return SliverAppBar(
      expandedHeight: 300,
      pinned: true,
      backgroundColor: AppColors.background,
      leading: _buildBackButton(),
      actions: [
        if (!_event!.isPast) _buildShareButton(),
      ],
      flexibleSpace: FlexibleSpaceBar(
        background: Stack(
          fit: StackFit.expand,
          children: [
            // ── Görsel ──
            _buildHeroImage(),

            // ── Gradient Overlay ──
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.10),
                    Colors.black.withValues(alpha: 0.60),
                    Colors.black.withValues(alpha: 0.98),
                  ],
                  stops: const [0.1, 0.35, 0.6, 1.0],
                ),
              ),
            ),

            // ── Başlık ──
            Positioned(
              bottom: 20,
              left: 20,
              right: 20,
              child: Text(
                _event!.title,
                style: AppTextStyles.outfit24w700.copyWith(
                  color: Colors.white,
                  height: 1.2,
                ),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBackButton() {
    return Padding(
      padding: const EdgeInsets.all(8),
      child: ClipOval(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.4),
              shape: BoxShape.circle,
            ),
            child: IconButton(
              onPressed: () => _safeGoBack(),
              icon: const Icon(
                Icons.arrow_back_ios_new_rounded,
                color: Colors.white,
                size: 18,
              ),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(
                minWidth: 40,
                minHeight: 40,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildShareButton() {
    return Padding(
      padding: const EdgeInsets.all(8),
      child: ClipOval(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            key: _shareButtonKey,
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.4),
              shape: BoxShape.circle,
            ),
            child: IconButton(
              onPressed: _shareEvent,
              icon: const Icon(
                Icons.ios_share_rounded,
                color: Colors.white,
                size: 18,
              ),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(
                minWidth: 40,
                minHeight: 40,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeroImage() {
    if (_event!.imageUrl != null && _event!.imageUrl!.isNotEmpty) {
      // Cihazın fiziksel piksel genişliğine göre cache boyutunu hesapla.
      // Bu sayede yüksek yoğunluklu (Retina) ekranlarda bulanıklık önlenir.
      final mq = MediaQuery.of(context);
      final physicalWidth = (mq.size.width * mq.devicePixelRatio).toInt();
      // Minimum 1080px, maksimum orijinal çözünürlüğü korumak için üst sınır yok.
      final cacheWidth = physicalWidth.clamp(1080, 2048);

      return CachedNetworkImage(
        memCacheWidth: cacheWidth,
        fadeInDuration: Duration.zero,
        fadeOutDuration: Duration.zero,
        placeholderFadeInDuration: Duration.zero,
        imageUrl: _event!.imageUrl!,
        fit: BoxFit.cover,
        alignment: Alignment.center,
        filterQuality: FilterQuality.medium,
        placeholder: (_, __) => Container(
          color: AppColors.surface,
        ),
        errorWidget: (_, __, ___) => _buildHeroFallback(),
      );
    }
    return _buildHeroFallback();
  }

  Widget _buildHeroFallback() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1A1A2E), Color(0xFF16213E), Color(0xFF0F3460)],
        ),
      ),
      child: Center(
        child: Icon(
          Icons.event_rounded,
          size: 64,
          color: Colors.white.withValues(alpha: 0.06),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // TARİH / SAAT KARTI
  // ═══════════════════════════════════════════════════

  Widget _buildDateTimeCard() {
    final dt = _event!.eventDate.toLocal();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.04),
          width: 0.5,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFF00E5BF).withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.calendar_today_rounded,
              color: Color(0xFF00E5BF),
              size: 20,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _formatFullDate(dt),
                  style: AppTextStyles.outfit16w600.copyWith(
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _formatDayAndTime(dt),
                  style: AppTextStyles.inter13w400.copyWith(
                    color: Colors.white.withValues(alpha: 0.5),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          // ── Takvime Ekle Butonu ──
          GestureDetector(
            onTap: _addToCalendar,
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: const Color(0xFF00E5BF).withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: const Color(0xFF00E5BF).withValues(alpha: 0.20),
                  width: 0.5,
                ),
              ),
              child: const Icon(
                Icons.calendar_month_rounded,
                color: Color(0xFF00E5BF),
                size: 20,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // LOKASYON KARTI — Tıklanabilir harita bağlantısı
  // ═══════════════════════════════════════════════════

  Widget _buildLocationCard() {
    final hasUrl = _event!.locationUrl != null && _event!.locationUrl!.isNotEmpty;

    return GestureDetector(
      onTap: hasUrl ? _openLocationUrl : null,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: hasUrl
                ? const Color(0xFF00E5BF).withValues(alpha: 0.12)
                : Colors.white.withValues(alpha: 0.04),
            width: 0.5,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: const Color(0xFF00E5BF).withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.location_on_outlined,
                color: Color(0xFF00E5BF),
                size: 20,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _event!.location,
                    style: AppTextStyles.outfit16w600.copyWith(
                      color: Colors.white,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (hasUrl) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Haritada göster →',
                      style: AppTextStyles.inter12w500.copyWith(
                        color: const Color(0xFF00E5BF),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (hasUrl)
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: const Color(0xFF00E5BF).withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.navigation_outlined,
                  color: Color(0xFF00E5BF),
                  size: 18,
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // KAPASİTE GÖSTERGESİ — Progress bar + sayısal
  // ═══════════════════════════════════════════════════

  Widget _buildCapacityIndicator() {
    final isUnlimited = _event!.isUnlimited;
    final ratio = _event!.capacityRatio;
    final isFull = _event!.isFull;

    // Doluluk rengini belirle
    Color progressColor;
    if (isUnlimited) {
      progressColor = const Color(0xFF00E5BF);
    } else if (isFull) {
      progressColor = AppColors.error;
    } else if (ratio > 0.8) {
      progressColor = AppColors.warning;
    } else {
      progressColor = const Color(0xFF00E5BF);
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.04),
          width: 0.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.people_outline_rounded,
                    color: Colors.white.withValues(alpha: 0.5),
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Katılımcılar',
                    style: AppTextStyles.inter14w500.copyWith(
                      color: Colors.white.withValues(alpha: 0.7),
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: progressColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  isUnlimited
                      ? '${_event!.currentAttendees} Katılımcı'
                      : '${_event!.currentAttendees} / ${_event!.maxCapacity}',
                  style: AppTextStyles.inter13w700.copyWith(
                    color: progressColor,
                  ),
                ),
              ),
            ],
          ),

          // ── Progress Bar (sadece sınırlı kapasitede göster) ──
          if (!isUnlimited) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 6,
                backgroundColor: Colors.white.withValues(alpha: 0.06),
                valueColor: AlwaysStoppedAnimation<Color>(progressColor),
              ),
            ),
          ],

          if (isFull) ...[
            const SizedBox(height: 8),
            Text(
              'Bu etkinliğin kontenjanı dolmuştur.',
              style: AppTextStyles.inter12w400.copyWith(
                color: AppColors.error.withValues(alpha: 0.8),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // AÇIKLAMA METNİ
  // ═══════════════════════════════════════════════════

  Widget _buildDescription() {
    if (_event!.description.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'HAKKINDA',
          style: AppTextStyles.inter11w600.copyWith(
            color: Colors.white.withValues(alpha: 0.4),
            letterSpacing: 2.5,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          _event!.description,
          style: AppTextStyles.inter15w400.copyWith(
            color: Colors.white.withValues(alpha: 0.75),
            height: 1.65,
          ),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════
  // AKSİYON BUTONU — Sticky Bottom (3 Durum)
  // ═══════════════════════════════════════════════════

  Widget _buildActionButton() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 34),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black.withValues(alpha: 0.0),
            Colors.black.withValues(alpha: 0.85),
            Colors.black,
          ],
          stops: const [0.0, 0.35, 1.0],
        ),
      ),
      child: _isLoading
          ? _buildLoadingButton()
          : _event!.isPast
              ? _buildExpiredButton()
              : _isParticipating
                  ? _buildLeaveButton()
                  : _event!.isFull
                      ? _buildFullCapacityButton()
                      : _buildJoinButton(),
    );
  }

  Widget _buildLoadingButton() {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        onPressed: null,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.surface,
          disabledBackgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          elevation: 0,
        ),
        child: const SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            color: Color(0xFF00E5BF),
          ),
        ),
      ),
    );
  }

  /// Durum 3: Kayıt Uygun — Yeşil accent "Katıl" butonu
  Widget _buildJoinButton() {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        onPressed: _isActionLoading ? null : _joinEvent,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF00E5BF),
          foregroundColor: Colors.black,
          disabledBackgroundColor:
              const Color(0xFF00E5BF).withValues(alpha: 0.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          elevation: 0,
        ),
        child: _isActionLoading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: Colors.black,
                ),
              )
            : Text(
                'Katıl',
                style: AppTextStyles.outfit16w700.copyWith(
                  color: Colors.black,
                  letterSpacing: 0.5,
                ),
              ),
      ),
    );
  }

  /// Durum 1: Zaten Katılmış — "Etkinlikten Vazgeç" butonu
  Widget _buildLeaveButton() {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: OutlinedButton(
        onPressed: _isActionLoading ? null : _leaveEvent,
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.error,
          side: BorderSide(
            color: AppColors.error.withValues(alpha: 0.5),
            width: 1.5,
          ),
          backgroundColor: AppColors.error.withValues(alpha: 0.08),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          elevation: 0,
        ),
        child: _isActionLoading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: AppColors.error,
                ),
              )
            : Text(
                'Etkinlikten Vazgeç',
                style: AppTextStyles.outfit16w700.copyWith(
                  color: AppColors.error,
                  letterSpacing: 0.5,
                ),
              ),
      ),
    );
  }

  /// Durum 2: Kapasite Dolu — Disabled gri buton
  Widget _buildFullCapacityButton() {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        onPressed: null,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.surface,
          disabledBackgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(
              color: Colors.white.withValues(alpha: 0.06),
              width: 0.5,
            ),
          ),
          elevation: 0,
        ),
        child: Text(
          'Kapasite Dolu',
          style: AppTextStyles.outfit16w700.copyWith(
            color: Colors.white.withValues(alpha: 0.25),
            letterSpacing: 0.5,
          ),
        ),
      ),
    );
  }

  /// Durum 4: Etkinlik Sona Erdi — Disabled gri buton (salt okunur)
  Widget _buildExpiredButton() {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        onPressed: null,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.surface,
          disabledBackgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(
              color: Colors.white.withValues(alpha: 0.06),
              width: 0.5,
            ),
          ),
          elevation: 0,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.history_rounded,
              color: Colors.white.withValues(alpha: 0.2),
              size: 18,
            ),
            const SizedBox(width: 8),
            Text(
              'Etkinlik Sona Erdi',
              style: AppTextStyles.outfit16w700.copyWith(
                color: Colors.white.withValues(alpha: 0.25),
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // YARDIMCI METOTLAR
  // ═══════════════════════════════════════════════════

  /// Tam tarih formatı: "15 Ağustos 2026"
  String _formatFullDate(DateTime dt) {
    const months = [
      '', 'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran',
      'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık',
    ];
    return '${dt.day} ${months[dt.month]} ${dt.year}';
  }

  /// Gün adı + Saat: "Cuma, 19:00"
  String _formatDayAndTime(DateTime dt) {
    const days = [
      'Pazartesi', 'Salı', 'Çarşamba', 'Perşembe',
      'Cuma', 'Cumartesi', 'Pazar',
    ];
    final time =
        '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    return '${days[dt.weekday - 1]}, $time';
  }

  // ═══════════════════════════════════════════════════
  // PAYLAŞIM (SHARE)
  // ═══════════════════════════════════════════════════

  /// Etkinliği native Share dialogı ile paylaşır.
  /// 3 farklı şablondan rastgele biri seçilir.
  /// Lokasyon bilgisi yoksa şablondan akıllıca çıkarılır.
  void _shareEvent() {
    if (_event == null) return;

    final link = 'https://just-one-plus.web.app/events/${_event!.id}';
    final dt = _event!.eventDate.toLocal();
    final dateStr = _formatFullDate(dt);
    final name = _event!.title;
    final location = _event!.location;
    final hasLocation = location.isNotEmpty;

    final templates = [
      // Şablon 1: Tarih + opsiyonel lokasyon
      hasLocation
          ? 'Harika bir etkinlik bizi bekliyor! ✨ $name etkinliğine sen de katıl. 📅 $dateStr 📍 $location. Detaylar için tıkla: $link'
          : 'Harika bir etkinlik bizi bekliyor! ✨ $name etkinliğine sen de katıl. 📅 $dateStr. Detaylar için tıkla: $link',
      // Şablon 2: Sadece isim + link
      'Birlikte yeni bir deneyime var mısın? 🚀 Just+ topluluğunda gerçekleşecek $name etkinliğini kaçırma. İncelemek için tıkla: $link',
      // Şablon 3: Tarih + link
      'Just+ uygulamasında ilgini çekebilecek bir etkinlik buldum: $name 🎯 📅 $dateStr tarihinde görüşmek üzere! Detaylar: $link',
    ];

    final text = templates[Random().nextInt(templates.length)];

    // iPad-safe popover anchor
    final RenderBox? box =
        _shareButtonKey.currentContext?.findRenderObject() as RenderBox?;
    final Rect? origin =
        box != null ? (box.localToGlobal(Offset.zero) & box.size) : null;

    Share.share(text, sharePositionOrigin: origin);

    // 🏅 Paylaşım rozeti kontrolü (fire-and-forget)
    try { Supabase.instance.client.rpc('award_share_badge').then((_) {}, onError: (_) {}); } catch (_) {}
  }
}
