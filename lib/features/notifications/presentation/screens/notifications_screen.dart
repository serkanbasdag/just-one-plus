// ─────────────────────────────────────────────────────
// Just One+ — Premium Notifications Screen
// Athletic Luxury — Bildirim Merkezi ana ekranı.
// Tarih gruplaması, pull-to-refresh, swipe actions.
// Lazy loading + infinite scroll pagination.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../data/models/notification_model.dart';
import '../providers/notification_provider.dart';
import '../widgets/notification_tile.dart';
import '../widgets/notification_empty_state.dart';

/// Premium Bildirim Merkezi ekranı.
/// Tarih gruplaması (Bugün, Dün, Daha Eski) ile listelenmiş bildirimler.
/// Lazy loading + infinite scroll pagination.
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  late final ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  /// Scroll listener — listenin altına yaklaşıldığında sonraki sayfayı yükler.
  /// Tetikleme eşiği: maxScrollExtent - 200px.
  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      ref.read(notificationsProvider.notifier).fetchMore();
    }
  }

  /// Pull-to-refresh handler — listeyi sıfırlayıp ilk sayfayı tekrar yükler.
  Future<void> _onRefresh() async {
    await ref.read(notificationsProvider.notifier).fetchAll();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(notificationsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildAppBar(state),
      body: Column(
        children: [
          // ── Yeni bildirim banner'ı (realtime offset kayması önlemi) ──
          if (state.hasNewNotification) _buildNewNotificationBanner(),

          // ── Ana içerik ──
          Expanded(child: _buildBody(state)),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // APP BAR
  // ═══════════════════════════════════════════════════

  PreferredSizeWidget _buildAppBar(NotificationsState state) {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      leading: IconButton(
        onPressed: () {
          if (Navigator.canPop(context)) {
            context.pop();
          } else {
            // Deep-link ile açıldıysa stack boş — ana sayfaya yönlendir
            context.go('/member-home');
          }
        },
        icon: Icon(
          Navigator.canPop(context)
              ? Icons.arrow_back_ios_new_rounded
              : Icons.close,
          color: AppColors.onBackground,
          size: 20,
        ),
      ),
      title: Text(
        'Bildirimler',
        style: GoogleFonts.outfit(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: AppColors.onBackground,
        ),
      ),
      centerTitle: true,
      actions: [
        // ── Tümünü Oku butonu ──
        if (state.unreadCount > 0)
          TextButton(
            onPressed: () {
              ref.read(notificationsProvider.notifier).markAllAsRead();
            },
            child: Text(
              'Tümünü Oku',
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF00E5BF),
              ),
            ),
          ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════
  // YENİ BİLDİRİM BANNER'I
  // ═══════════════════════════════════════════════════

  /// Realtime ile yeni bildirim geldiğinde gösterilen banner.
  /// Tıklandığında listeyi sıfırlayarak en güncel verileri çeker.
  /// Bu yaklaşım, pagination offset kaymasını önler.
  Widget _buildNewNotificationBanner() {
    return GestureDetector(
      onTap: () {
        ref.read(notificationsProvider.notifier).loadNewNotifications();
      },
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 4, 16, 4),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFF00E5BF).withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: const Color(0xFF00E5BF).withValues(alpha: 0.20),
            width: 0.5,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.arrow_upward_rounded,
              color: Color(0xFF00E5BF),
              size: 16,
            ),
            const SizedBox(width: 8),
            Text(
              'Yeni bildirimleriniz var, yüklemek için dokunun',
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF00E5BF),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // BODY
  // ═══════════════════════════════════════════════════

  Widget _buildBody(NotificationsState state) {
    // ── Loading durumu ──
    if (state.isLoading && state.notifications.isEmpty) {
      return _buildShimmerLoading();
    }

    // ── Hata durumu ──
    if (state.error != null && state.notifications.isEmpty) {
      return _buildErrorState(state.error!);
    }

    // ── Boş durumu ──
    if (state.notifications.isEmpty) {
      return const NotificationEmptyState();
    }

    // ── Bildirim listesi ──
    return _buildNotificationList(state);
  }

  // ═══════════════════════════════════════════════════
  // BİLDİRİM LİSTESİ — Tarih Gruplamalı + Lazy Loading
  // ═══════════════════════════════════════════════════

  Widget _buildNotificationList(NotificationsState state) {
    // Bildirimleri tarih gruplarına ayır
    final groups = _groupByDate(state.notifications);
    final showLoadingIndicator = state.isLoadingMore;

    return RefreshIndicator(
      onRefresh: _onRefresh,
      color: const Color(0xFF00E5BF),
      backgroundColor: AppColors.surfaceHighest,
      displacement: 40,
      child: SlidableAutoCloseBehavior(
        child: ListView.builder(
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          padding: const EdgeInsets.only(top: 8, bottom: 100),
          itemCount: groups.length + (showLoadingIndicator ? 1 : 0),
          itemBuilder: (context, index) {
            // ── Loading indicator (listenin son elemanı) ──
            if (index == groups.length) {
              return _buildLoadingIndicator();
            }
            final group = groups[index];
            return _buildDateGroup(group);
          },
        ),
      ),
    );
  }

  /// Tarih grubunu (header + bildirimler) oluşturur.
  Widget _buildDateGroup(_DateGroup group) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Tarih başlığı ──
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Text(
            group.label,
            style: AppTextStyles.overline.copyWith(
              color: Colors.white.withValues(alpha: 0.35),
              letterSpacing: 2.0,
            ),
          ),
        ),

        // ── Bildirim kartları ──
        ...group.notifications.map((notification) {
          return NotificationTile(
            notification: notification,
            onTap: () => _handleNotificationTap(notification),
            onMarkAsRead: () {
              ref
                  .read(notificationsProvider.notifier)
                  .toggleRead(notification.id);
            },
            onDelete: () async {
              final success = await ref
                  .read(notificationsProvider.notifier)
                  .delete(notification.id);
              if (!mounted) return;
              if (!success) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Bildirim silinemedi, lütfen tekrar deneyin',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: Colors.white,
                      ),
                    ),
                    backgroundColor: AppColors.error.withValues(alpha: 0.9),
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                    duration: const Duration(seconds: 3),
                  ),
                );
              }
            },
          );
        }),
      ],
    );
  }

  /// Bildirime tıklama — okundu işaretle + deep link navigasyon.
  void _handleNotificationTap(AppNotification notification) {
    // Okunmamışsa okundu işaretle
    if (!notification.isRead) {
      ref.read(notificationsProvider.notifier).markAsRead(notification.id);
    }

    // Deep link varsa yönlendir
    if (notification.actionRoute != null &&
        notification.actionRoute!.isNotEmpty) {
      // ── Route Normalizer ──
      // Backend farklı formatlarda route gönderebilir.
      // /workout/{id} → /assigned-workout-detail/{id} dönüşümü.
      String route = notification.actionRoute!;
      final workoutMatch = RegExp(r'^/workouts?/(.+)$').firstMatch(route);
      if (workoutMatch != null) {
        route = '/assigned-workout-detail/${workoutMatch.group(1)}';
        debugPrint('🧭 [Notification] Route normalize: '
            '${notification.actionRoute} → $route');
      }

      // ── Hareketsiz Üye Bildirimi (inactivity_alert) ──
      // Backend "Seni Özledik" bildirimleri için ID'siz /workouts gönderir.
      // Bu motivasyonel bir bildirimdir, belirli bir sayfaya yönlendirme
      // gerekmez. Bildirim zaten yukarıda okundu olarak işaretlendi.
      if (route == '/workouts') {
        debugPrint('ℹ️ [Notification] Hareketsiz üye bildirimi — '
            'yönlendirme atlandı, sadece okundu işaretlendi.');
        return;
      }

      // ── Doğum Günü Bildirimi (birthday) ──
      // Backend "İyi ki Doğdun" bildirimleri için /home gönderir.
      // GoRouter'da /home rotası tanımlı değildir (ana sayfa /member-home).
      // Motivasyonel bir bildirimdir, yönlendirme gerekmez.
      // Bildirim zaten yukarıda okundu olarak işaretlendi.
      if (route == '/home') {
        debugPrint('ℹ️ [Notification] Doğum günü bildirimi — '
            'yönlendirme atlandı, sadece okundu işaretlendi.');
        return;
      }

      // ── İptal Edilen Etkinlik Kontrolü ──
      // Backend iptal bildirimleri için ID'siz /events gönderir.
      // Sayfaya yönlendirmek yerine bilgilendirici snackbar göster.
      if (route == '/events') {
        if (mounted) {
          ScaffoldMessenger.of(context).clearSnackBars();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Row(
                children: [
                  Icon(Icons.event_busy_rounded, color: Colors.white, size: 18),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Bu etkinlik iptal edilmiştir.',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              backgroundColor: Colors.grey[850],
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
        return;
      }

      context.push(route);
    }
  }

  // ═══════════════════════════════════════════════════
  // TARİH GRUPLAMA LOGİĞİ
  // ═══════════════════════════════════════════════════

  /// Bildirimleri "Bugün", "Dün", "Daha Eski" gruplarına ayırır.
  List<_DateGroup> _groupByDate(List<AppNotification> notifications) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));

    final todayList = <AppNotification>[];
    final yesterdayList = <AppNotification>[];
    final olderList = <AppNotification>[];

    for (final n in notifications) {
      final nDate = DateTime(n.createdAt.year, n.createdAt.month, n.createdAt.day);
      if (nDate == today) {
        todayList.add(n);
      } else if (nDate == yesterday) {
        yesterdayList.add(n);
      } else {
        olderList.add(n);
      }
    }

    final groups = <_DateGroup>[];
    if (todayList.isNotEmpty) {
      groups.add(_DateGroup(label: 'BUGÜN', notifications: todayList));
    }
    if (yesterdayList.isNotEmpty) {
      groups.add(_DateGroup(label: 'DÜN', notifications: yesterdayList));
    }
    if (olderList.isNotEmpty) {
      groups.add(_DateGroup(label: 'DAHA ESKİ', notifications: olderList));
    }

    return groups;
  }

  // ═══════════════════════════════════════════════════
  // LOADING INDICATOR — Lazy Loading Spinner
  // ═══════════════════════════════════════════════════

  /// Sonraki sayfa yüklenirken listenin altında gösterilen spinner.
  Widget _buildLoadingIndicator() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 24),
      child: Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            color: Color(0xFF00E5BF),
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // SHIMMER LOADING
  // ═══════════════════════════════════════════════════

  Widget _buildShimmerLoading() {
    return ListView.builder(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      itemCount: 6,
      itemBuilder: (context, index) {
        return Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              // Dot placeholder
              Container(
                width: 4,
                height: 40,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(2),
                  color: Colors.white.withValues(alpha: 0.06),
                ),
              ),
              const SizedBox(width: 12),
              // İkon placeholder
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.06),
                ),
              ),
              const SizedBox(width: 14),
              // İçerik placeholder
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      height: 14,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(4),
                        color: Colors.white.withValues(alpha: 0.08),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: 180,
                      height: 12,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(4),
                        color: Colors.white.withValues(alpha: 0.05),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: 100,
                      height: 10,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(4),
                        color: Colors.white.withValues(alpha: 0.04),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ═══════════════════════════════════════════════════
  // HATA DURUMU
  // ═══════════════════════════════════════════════════

  Widget _buildErrorState(String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.error.withValues(alpha: 0.08),
                border: Border.all(
                  color: AppColors.error.withValues(alpha: 0.15),
                  width: 1,
                ),
              ),
              child: const Icon(
                Icons.error_outline_rounded,
                color: AppColors.error,
                size: 28,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              error,
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: Colors.white.withValues(alpha: 0.5),
              ),
            ),
            const SizedBox(height: 16),
            TextButton.icon(
              onPressed: _onRefresh,
              icon: const Icon(
                Icons.refresh_rounded,
                color: Color(0xFF00E5BF),
                size: 18,
              ),
              label: Text(
                'Tekrar Dene',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF00E5BF),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────
// Yardımcı: Tarih grup modeli
// ─────────────────────────────────────────────────────

class _DateGroup {
  final String label;
  final List<AppNotification> notifications;

  const _DateGroup({
    required this.label,
    required this.notifications,
  });
}
