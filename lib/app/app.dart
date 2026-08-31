import 'package:feedback/feedback.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/services/crashlytics_user_binding.dart';
import '../core/services/push_notification_service.dart';
import '../features/notifications/presentation/providers/notification_provider.dart';
import 'theme/app_theme.dart';
import 'router.dart';

/// Uygulamanın kök widget'ı.
/// Tema, yönlendirme ve global yapılandırma burada tanımlanır.
class JustOnePlusApp extends ConsumerWidget {
  const JustOnePlusApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // ── ref.read: GoRouter instance ASLA değişmez ──
    // ref.watch kullanılırsa, provider zinciri invalidate olduğunda
    // TÜM MaterialApp (ve tüm route stack) baştan oluşturulur.
    // GoRouter kendi refresh'ini refreshListenable ile yönetir.
    final router = ref.read(appRouterProvider);

    // ── Crashlytics User Binding ──
    // Auth state değişimlerinde Crashlytics'e user ID set eder.
    // ref.watch: Provider ilk build'de aktif olur ve dinlemeye başlar.
    ref.watch(crashlyticsUserBindingProvider);

    // ── BetterFeedback Wrapper ──
    // Uygulama genelinde ekran görüntüsü çekip feedback gönderme.
    // Dark mode uyumlu tema ile konfigüre edildi.
    return BetterFeedback(
      theme: FeedbackThemeData(
        background: const Color(0xFF1A1A1A),
        feedbackSheetColor: const Color(0xFF252525),
        drawColors: [
          Colors.redAccent,
          Colors.greenAccent,
          Colors.blueAccent,
          Colors.yellowAccent,
          Colors.white,
        ],
        bottomSheetDescriptionStyle: const TextStyle(
          color: Colors.white70,
          fontSize: 14,
        ),
        bottomSheetTextInputStyle: const TextStyle(
          color: Colors.white,
          fontSize: 14,
        ),
        sheetIsDraggable: true,
        colorScheme: const ColorScheme.dark(
          primary: Colors.redAccent,
          secondary: Colors.redAccent,
        ),
      ),
      localeOverride: const Locale('tr'),
      child: MaterialApp.router(
        // Uygulama başlığı
        title: 'Just One+',

        // Debug banner'ını gizle
        debugShowCheckedModeBanner: false,

        // Türkçe lokalizasyon desteği
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [
          Locale('tr', 'TR'),
          Locale('en', 'US'),
        ],
        locale: const Locale('tr', 'TR'),

        // Premium karanlık tema — Tek ve varsayılan
        theme: AppTheme.darkTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: ThemeMode.dark,

        // GoRouter entegrasyonu (Riverpod üzerinden)
        routerConfig: router,

        // ── Global Overlay: Lifecycle Observer ──
        // Tüm ekranların üzerinde görünür (Navigator'dan bağımsız).
        builder: (context, child) {
          return Stack(
            children: [
              child ?? const SizedBox.shrink(),
              // Lifecycle Observer — uygulama foreground'a geldiğinde
              // badge senkronizasyonu yapar.
              const _AppLifecycleObserver(),
            ],
          );
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────────────
// APP LIFECYCLE OBSERVER — Badge Senkronizasyonu
// Uygulama arka plandan öne geldiğinde (resumed)
// okunmamış bildirim sayısına göre native badge'i günceller.
// ─────────────────────────────────────────────────────

class _AppLifecycleObserver extends ConsumerStatefulWidget {
  const _AppLifecycleObserver();

  @override
  ConsumerState<_AppLifecycleObserver> createState() =>
      _AppLifecycleObserverState();
}

class _AppLifecycleObserverState extends ConsumerState<_AppLifecycleObserver>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _registerNotificationTapCallback();
  }

  /// FCM bildirim tıklama callback'ini Riverpod ile bağlar.
  /// Background → foreground durumunda markAsRead tetiklenir.
  void _registerNotificationTapCallback() {
    PushNotificationService.registerTapCallback((notificationId) {
      debugPrint('🔔 [App] Bildirim tıklandı — markAsRead: $notificationId');
      ref.read(notificationsProvider.notifier).markAsRead(notificationId);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _onAppResumed();
    }
  }

  /// Uygulama arka plandan öne geldiğinde:
  /// 1. Bildirim listesini yeniler (yeni bildirim gelmiş olabilir)
  /// 2. unreadCount 0 ise native badge'i temizler
  void _onAppResumed() {
    // Bildirim listesini yenile — arka plandayken yeni bildirim gelmiş olabilir
    ref.read(notificationsProvider.notifier).fetchAll();

    // Mevcut unreadCount'a göre badge senkronize et
    final unreadCount = ref.read(unreadNotificationCountProvider);
    if (unreadCount == 0) {
      PushNotificationService().clearBadge();
    } else {
      PushNotificationService().updateBadge(unreadCount);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Görünmez widget — sadece lifecycle dinler
    return const SizedBox.shrink();
  }
}
