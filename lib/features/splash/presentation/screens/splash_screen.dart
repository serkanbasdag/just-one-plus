// ─────────────────────────────────────────────────────
// Just One+ — Splash / Initializer Screen
// Uygulama açılışında Premium Glassmorphism GIF
// animasyonu gösterir, ardından doğru ekrana yönlendirir.
// Gerçek Supabase session ve profil kontrolü yapar.
//
// Başlatma Sırası:
// 1. Premium GIF animasyonu (1.8s)
// 2. system_settings → Bakım modu kontrolü
// 3. system_settings → Sürüm kontrolü (Hard/Soft update)
// 4. Supabase session + profil kontrolü
// 5. Yönlendirme + Soft update bildirimi (varsa)
//
// Onboarding Guard:
// - Profil yok → Registration Flow (Adım 2: İsim)
// - Profil var, onboarding_completed = false → Registration Flow
// - Profil var, onboarding_completed = true → Member Home / Trainer
//
// Version Guard:
// - maintenance_mode = true → Kapatılamaz bakım diyaloğu
// - currentVersion < minVersion → Kapatılamaz zorunlu güncelleme
// - currentVersion < currentAppVersion → Kapatılabilir soft update
//
// Network Error Guard:
// - Ağ/timeout hatası → Premium Retry dialog (Onboarding'e YÖNLENDIRME!)
// ─────────────────────────────────────────────────────

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../app/router.dart';
import '../../../../core/data/system_settings_repository.dart';
import '../../../../core/presentation/widgets/update_dialog.dart';
import '../../../../core/services/push_notification_service.dart';
import '../../../../core/services/version_check_service.dart';
import '../../../../shared/data/legal_repository.dart';
import '../../../../shared/widgets/just_plus_loader_widget.dart';
import '../../../auth/data/repositories/profile_repository.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../notifications/presentation/providers/notification_provider.dart';

/// Uygulama başlangıç ekranı — Premium loader + Auth kontrolü.
///
/// Her açılışta (cold/warm start) çalışır:
/// 1. 1.8 saniye boyunca premium GIF animasyonunu gösterir.
/// 2. Supabase session'ı kontrol eder.
/// 3. Profil durumuna göre doğru ekrana yönlendirir.
/// 4. Ağ hatası durumunda güvenli Retry dialog gösterir.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with WidgetsBindingObserver {
  bool _navigated = false;

  /// Soft update tespit edildiğinde store URL'si burada tutulur.
  /// Navigasyon sonrası post-frame callback ile diyalog gösterilir.
  String? _softUpdateStoreUrl;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _safeInitialize();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// App resume olduğunda is_active kontrolü yapar.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(authControllerProvider.notifier).checkAndForceLogoutIfInactive();
    }
  }

  Future<void> _safeInitialize() async {
    // Widget ağacının mount olmasını bekle
    await Future.delayed(Duration.zero);

    if (!mounted || _navigated) return;

    try {
      // ── Legal metinleri arka planda ön-yükle ──
      // Animasyon süresinde paralel çalışır, hata olursa sessizce geçer.
      ref.read(preloadLegalDocsProvider);

      // ── Premium animasyon süresi ──
      await Future.delayed(const Duration(milliseconds: 1800));

      if (!mounted || _navigated) return;

      // ══════════════════════════════════════════════════
      // SYSTEM SETTINGS — Bakım Modu & Sürüm Kontrolü
      // Supabase'den system_settings çekilir.
      // Hata durumunda sessizce geçilir (fail-safe).
      // ══════════════════════════════════════════════════
      final settingsRepo = ref.read(systemSettingsRepositoryProvider);
      final settings = await settingsRepo.fetchSettings();

      if (!mounted || _navigated) return;

      final versionResult = await VersionCheckService.check(settings);

      if (!mounted || _navigated) return;

      // ── Bakım Modu Guard (en yüksek öncelik) ──
      // Kapatılamaz diyalog — "Tekrar Dene" ile tüm akış sıfırdan başlar.
      if (versionResult.status == UpdateStatus.maintenance) {
        UpdateDialog.showMaintenance(
          context,
          onRetry: () {
            _navigated = false;
            _softUpdateStoreUrl = null;
            _safeInitialize();
          },
        );
        return; // Akış bloke — navigasyona geçilmez.
      }

      // ── Zorunlu Güncelleme Guard ──
      // Kapatılamaz diyalog — kullanıcı Store'a yönlendirilir.
      if (versionResult.status == UpdateStatus.forceUpdate) {
        UpdateDialog.showForceUpdate(
          context,
          storeUrl: versionResult.storeUrl!,
        );
        return; // Akış bloke — navigasyona geçilmez.
      }

      // ── Soft Update — Flag set et, navigasyon sonrası gösterilecek ──
      if (versionResult.status == UpdateStatus.softUpdate) {
        _softUpdateStoreUrl = versionResult.storeUrl;
      }

      // ── Supabase Session Kontrolü ──
      final session = Supabase.instance.client.auth.currentSession;
      final user = Supabase.instance.client.auth.currentUser;

      if (session != null && user != null) {
        // Oturum var — profil durumunu kontrol et
        final profileRepo = ref.read(profileRepositoryProvider);

        // getProfile() artık network hatasında rethrow eder (null döndürmez).
        // Bu sayede "profil yok" ile "ağ hatası" birbirinden ayrılır.
        final profile = await profileRepo.getProfile(user.id);

        if (!mounted || _navigated) return;

        if (profile == null) {
          // ── Profil yok (trigger kaldırıldı) ──
          debugPrint('⚠️ Profil bulunamadı → Registration Flow\'a yönlendir');
          _navigateTo(AppRoutes.registrationFlow);
          return;
        }

        // ── SESSION GUARD: is_active kontrolü ──
        final isActive = profile['is_active'] as bool? ?? true;
        if (!isActive) {
          debugPrint('🚫 [SESSION GUARD] Pasif hesap tespit edildi → signOut');
          await ref
              .read(authControllerProvider.notifier)
              .checkAndForceLogoutIfInactive();
          if (!mounted || _navigated) return;
          _navigateTo(AppRoutes.onboarding);
          // Dialog'u navigasyondan sonra göster
          Future.delayed(const Duration(milliseconds: 400), () {
            if (mounted) _showDeactivatedDialog();
          });
          return;
        }

        final onboardingDone =
            profile['onboarding_completed'] as bool? ?? false;
        final role = profile['role'] as String? ?? 'member';

        if (!onboardingDone) {
          // ── Profil var ama onboarding tamamlanmamış ──
          // → Registration Flow'a yönlendir
          debugPrint('⚠️ Onboarding tamamlanmamış → Registration Flow');
          _navigateTo(AppRoutes.registrationFlow);
        } else {
          // ── Onboarding tamamlanmış → Auth state senkronize et ──
          // SADECE onboarding tamamlandığında markOnboardingCompleted çağır!
          ref.read(authControllerProvider.notifier).markOnboardingCompleted();

          if (role == 'trainer') {
            _navigateTo(AppRoutes.trainerDashboard);
          } else {
            _navigateTo(AppRoutes.memberHome);
          }
        }
      } else {
        // Oturum yok → onboarding (giriş/kayıt) ekranına git
        if (mounted && !_navigated) {
          _navigateTo(AppRoutes.onboarding);
        }
      }
    } catch (e) {
      debugPrint('[Splash] Error: $e');
      if (mounted && !_navigated) {
        // ── AĞ HATASI GUARD ──
        // Network/timeout hatası → kullanıcıyı onboarding'e ATMA!
        // Premium Retry dialog göster.
        _showNetworkErrorDialog();
      }
    }
  }

  void _navigateTo(String route) {
    if (_navigated || !mounted) return;
    _navigated = true;

    // ── FCM Cold Start: Pending Notification Route & ID ──
    // Uygulama bildirime tıklanarak açıldıysa (terminated state),
    // ana sayfa yerine doğrudan bildirimden gelen route'a yönlendir.
    // Sadece home ekranlarına giderken devreye girer (auth guard tamamlanmış).
    if (route == AppRoutes.memberHome || route == AppRoutes.trainerDashboard) {
      // ── Auto-Mark As Read: Pending notification ID tüket ──
      // Route olup olmamasından BAĞIMSIZ çalışır.
      // action_route içermeyen düz bildirimler de okundu işaretlenir.
      _consumePendingNotificationId();

      final pendingRoute = PushNotificationService.consumePendingRoute();
      if (pendingRoute != null) {
        debugPrint('🧭 [Splash] FCM pending route tespit edildi: $pendingRoute');
        // Home sayfasına yönlendirme ise go() yeterli
        if (pendingRoute == AppRoutes.memberHome ||
            pendingRoute == AppRoutes.trainerDashboard) {
          context.go(pendingRoute);
        } else {
          // Diğer sayfalar: Önce home'a git, sonra push et
          // Navigation stack'te home base olsun → geri butonu çalışsın
          context.go(route); // route = memberHome veya trainerDashboard
          WidgetsBinding.instance.addPostFrameCallback((_) {
            final ctx = rootNavigatorKey.currentContext;
            if (ctx != null) {
              GoRouter.of(ctx).push(pendingRoute);
            }
          });
        }
        _showSoftUpdateIfNeeded();
        return;
      }
    }

    context.go(route);
    _showSoftUpdateIfNeeded();
  }

  /// Soft update tespit edildiyse, navigasyon tamamlandıktan sonra
  /// bir defalık kapatılabilir güncelleme bildirimi gösterir.
  /// Mevcut _showDeactivatedDialog pattern'i ile aynı yaklaşım.
  void _showSoftUpdateIfNeeded() {
    final storeUrl = _softUpdateStoreUrl;
    if (storeUrl == null) return;

    // Flag'i tüket — oturum boyunca bir kez gösterilir.
    _softUpdateStoreUrl = null;

    // Hedef ekranın build/render'ını bekle, sonra diyalogu göster.
    _showSoftUpdateDelayed(storeUrl);
  }

  Future<void> _showSoftUpdateDelayed(String storeUrl) async {
    await Future.delayed(const Duration(milliseconds: 500));

    if (!mounted) return;

    // rootNavigatorKey.currentContext üzerinden göster —
    // Splash context artık geçersiz olabilir, navigator key bağımsız çalışır.
    final ctx = rootNavigatorKey.currentContext;
    if (ctx != null) {
      UpdateDialog.showSoftUpdate(ctx, storeUrl: storeUrl);
    }
  }

  /// Cold start'ta bekletilmiş notification ID'yi tüketir ve okundu işaretler.
  /// Pending route olup olmamasından bağımsız çalışır —
  /// action_route içermeyen düz bildirimler de okundu işaretlenir.
  void _consumePendingNotificationId() {
    final pendingId = PushNotificationService.consumePendingNotificationId();
    if (pendingId != null) {
      debugPrint('🔔 [Splash] Pending notification ID tüketildi: $pendingId');
      // Post-frame: Provider initialize olduktan sonra çağır.
      // markAsRead lokal listede bulamazsa sadece DB'ye yazar (race condition güvenli).
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          ref.read(notificationsProvider.notifier).markAsRead(pendingId);
        }
      });
    }
  }

  // ═══════════════════════════════════════════════════
  // AĞ HATASI DİYALOĞU — Premium CupertinoAlertDialog
  // ═══════════════════════════════════════════════════

  void _showNetworkErrorDialog() {
    showCupertinoDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text(
          'Bağlantı Hatası',
          style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
        ),
        content: Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            'Sunucuya ulaşılamadı.\nLütfen internet bağlantınızı kontrol edip tekrar deneyin.',
            style: GoogleFonts.inter(fontSize: 14, height: 1.4),
          ),
        ),
        actions: [
          CupertinoDialogAction(
            isDefaultAction: true,
            child: Text(
              'Tekrar Dene',
              style: GoogleFonts.inter(fontWeight: FontWeight.w600),
            ),
            onPressed: () {
              Navigator.of(ctx).pop();
              // State'i sıfırla ve tekrar dene
              _navigated = false;
              _safeInitialize();
            },
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // HESAP PASİFE ALINDI DİYALOĞU — Premium
  // ═══════════════════════════════════════════════════

  void _showDeactivatedDialog() {
    showCupertinoDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text(
          'Oturum Sonlandırıldı',
          style: GoogleFonts.outfit(
            fontWeight: FontWeight.w700,
            fontSize: 17,
          ),
        ),
        content: Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Text(
            'Hesabınız pasife alındığı için oturumunuz sonlandırıldı.\n\n'
            'Lütfen yönetici ile iletişime geçin.',
            style: GoogleFonts.inter(fontSize: 14, height: 1.5),
          ),
        ),
        actions: [
          CupertinoDialogAction(
            isDefaultAction: true,
            child: Text(
              'Tamam',
              style: GoogleFonts.inter(fontWeight: FontWeight.w600),
            ),
            onPressed: () => Navigator.of(ctx).pop(),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.black,
      body: JustPlusLoaderWidget(),
    );
  }
}
