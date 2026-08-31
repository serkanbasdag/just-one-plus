// ─────────────────────────────────────────────────────
// Just One+ — Auth Controller (Riverpod)
// Gerçek Supabase Auth — signUp, OTP verify, signIn, logout.
// Mock login tamamen kaldırıldı.
// ─────────────────────────────────────────────────────

import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/datasources/auth_remote_datasource.dart';
import '../../data/repositories/profile_repository.dart';
import '../../../../core/services/push_notification_service.dart';

// ── Ghost Session Fix: Invalidate edilecek provider'lar ──
import '../../../profile/data/profile_stats_repository.dart';
import '../../../profile/presentation/providers/goals_provider.dart';
import '../../../home/presentation/providers/daily_metrics_provider.dart';
import '../../../home/presentation/providers/streak_provider.dart';
import '../../../home/data/ranking_service.dart';
import '../../../workout/presentation/providers/activity_log_provider.dart';
import '../../../timer/data/repositories/timer_history_repository.dart';
import 'registration_provider.dart';

// ── State Leakage Fix: Ek provider invalidation import'ları ──
import '../../../profile/presentation/providers/reports_provider.dart';
import '../../../workout/data/repositories/workout_repository.dart';
import '../../../../core/providers/unit_preference_provider.dart';

// ── League State Sync Fix: Lig provider invalidation import'u ──
import '../../../league/data/repositories/league_repository.dart';

// ── Auth Durumları ──

/// Kullanıcı oturum ve kayıt durumu.
enum AuthStatus {
  /// Başlangıç durumu — henüz kontrol edilmedi
  initial,

  /// Oturum kontrolü/giriş devam ediyor
  loading,

  /// Kullanıcı oturum açmış
  authenticated,

  /// Kullanıcı oturum açmamış
  unauthenticated,

  /// OTP kodu gönderildi — doğrulama bekleniyor
  otpSent,

  /// OTP doğrulandı — onboarding akışına devam edilecek
  otpVerified,

  /// Bir hata oluştu
  error,
}

/// Auth state — durum + kullanıcı bilgileri + hata.
class AuthState {
  final AuthStatus status;
  final String? errorMessage;
  final String? role;
  final String? email;
  final String? userId;
  final bool onboardingCompleted;

  const AuthState({
    this.status = AuthStatus.initial,
    this.errorMessage,
    this.role,
    this.email,
    this.userId,
    this.onboardingCompleted = false,
  });

  AuthState copyWith({
    AuthStatus? status,
    String? errorMessage,
    String? role,
    String? email,
    String? userId,
    bool? onboardingCompleted,
  }) {
    return AuthState(
      status: status ?? this.status,
      errorMessage: errorMessage,
      role: role ?? this.role,
      email: email ?? this.email,
      userId: userId ?? this.userId,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
    );
  }
}

// ── Auth Controller ──

/// Supabase Auth işlemlerini yöneten StateNotifier.
/// signUp → OTP → verifyOTP → signIn akışını yönetir.
class AuthController extends StateNotifier<AuthState> {
  final AuthRemoteDataSource _dataSource;
  final ProfileRepository _profileRepo;
  final Ref _ref;

  AuthController(this._dataSource, this._profileRepo, this._ref)
      : super(const AuthState(status: AuthStatus.unauthenticated)) {
    // Mevcut session varsa otomatik restore et
    _restoreSession();
  }

  /// Uygulama açılışında mevcut oturumu kontrol eder.
  /// Profil pasifse (is_active == false) → zorla çıkış yapılır.
  Future<void> _restoreSession() async {
    try {
      final user = _dataSource.currentUser;
      if (user != null) {
        // Profil bilgilerini çek
        final profile = await _profileRepo.getProfile(user.id);
        final role = profile?['role'] as String? ?? 'member';
        final onboardingDone =
            profile?['onboarding_completed'] as bool? ?? false;

        // ── SESSION GUARD: is_active kontrolü ──
        final isActive = profile?['is_active'] as bool? ?? true;
        if (!isActive) {
          await _forceLogoutInactive(
            'Hesabınız pasife alındığı için oturumunuz sonlandırıldı.',
          );
          return;
        }

        state = AuthState(
          status: AuthStatus.authenticated,
          userId: user.id,
          email: user.email,
          role: role,
          onboardingCompleted: onboardingDone,
        );
        debugPrint('🔄 Session restored: ${user.email} (role: $role)');

        // ── Push Notification: Session restore sonrası token kaydet ──
        _initPushAfterAuth();
      }
    } catch (e) {
      debugPrint('⚠️ Session restore hatası: $e');
    }
  }

  /// Başarılı auth sonrası push notification servisini başlatır
  /// ve device_tokens tablosundaki user_id'yi günceller.
  /// Fire-and-forget: Auth akışını bloklamaz, hata fırlatmaz.
  /// signIn, signUp (auto-confirm), _restoreSession ve updatePassword
  /// sonrasında çağrılır.
  void _initPushAfterAuth() {
    // Web'de push notification yok
    if (kIsWeb) return;

    // UI thread'i bloklamadan güvenli arka plan eşzamanlaması
    unawaited(() async {
      try {
        debugPrint('🔔 [Auth] Login/restore sonrası bildirim servisi senkronizasyonu başlatılıyor...');
        await PushNotificationService().initialize();
        // Cache'i sıfırlayıp güncel user_id ile UPSERT zorla
        // (initialize tek başına yetmez — token değişmediği için duplicate-check early return yapar)
        await PushNotificationService().registerDeviceToken();
        debugPrint('🔔 [Auth] Bildirim servisi ve cihaz token kaydı başarıyla senkronize edildi.');
      } catch (_) {
        debugPrint('⚠️ [Auth] Bildirim servisi başlatma uyarısı (oturum akışı etkilenmez).');
      }
    }());
  }

  // ── Kayıt (Sign Up) ──

  /// Email ve şifre ile yeni hesap oluşturur.
  /// Önce RPC ile email'in kayıtlı olup olmadığını kontrol eder.
  /// Kayıtlıysa → hata state'i set eder.
  ///
  /// Supabase Email Confirmation KAPALI → signUp doğrudan session döner
  /// → state = authenticated (OTP adımı atlanır).
  /// Supabase Email Confirmation AÇIK → session null döner
  /// → state = otpSent (OTP doğrulama beklenir).
  Future<void> signUp({
    required String email,
    required String password,
  }) async {
    state = state.copyWith(status: AuthStatus.loading);

    try {
      // ── Adım 1: Email durumu kontrolü (RPC) ──
      final emailStatus = await _dataSource.checkEmailVerifiedStatus(email);

      if (emailStatus == 'verified') {
        // ── Kullanıcı zaten kayıtlı ve doğrulanmış → giriş yapmalı ──
        state = AuthState(
          status: AuthStatus.error,
          errorMessage: 'EMAIL_ALREADY_REGISTERED',
          email: email,
        );
        return;
      }

      if (emailStatus == 'unverified') {
        // ── Hayalet Kullanıcı: Kayıtlı ama doğrulanmamış ──
        // Hata gösterme — OTP'yi tekrar gönder ve doğrulama ekranına yönlendir.
        debugPrint('👻 Hayalet kullanıcı tespit edildi: $email → OTP tekrar gönderiliyor');
        try {
          await _dataSource.resendOTP(email: email);
        } catch (e) {
          debugPrint('⚠️ Hayalet kullanıcı OTP resend hatası: $e');
          // Rate limit veya başka bir hata varsa kullanıcıya bildir
          if (e is AuthException) {
            final msg = e.message.toLowerCase();
            if (msg.contains('rate limit') ||
                msg.contains('over_email_send_rate_limit') ||
                e.statusCode == '429') {
              state = AuthState(
                status: AuthStatus.error,
                errorMessage: 'Çok fazla deneme. Lütfen biraz bekle.',
                email: email,
              );
              return;
            }
          }
          // Diğer hatalarda yine OTP ekranına yönlendir
          // (kullanıcı ekrandan tekrar deneyebilir)
        }
        state = AuthState(
          status: AuthStatus.otpSent,
          email: email,
        );
        debugPrint('📧 Hayalet kullanıcıya OTP tekrar gönderildi: $email');
        return;
      }

      // ── Adım 2: Yeni kayıt (emailStatus == 'not_found') ──
      final response = await _dataSource.signUpWithEmail(
        email: email,
        password: password,
      );

      // ── Adım 3: OTP durumunu kontrol et ──
      // Email Confirmation KAPALI → session dolu, kullanıcı auto-confirmed.
      // Email Confirmation AÇIK → session null, OTP bekleniyor.
      final user = response.user;
      final session = response.session;

      if (session != null && user != null) {
        // ── Önceki oturumun cached verilerini temizle ──
        _invalidateAllUserProviders();

        // ── OTP KAPALI: Kullanıcı otomatik doğrulandı ──
        // Profil bilgilerini çek (varsa)
        String role = 'member';
        bool onboardingDone = false;

        try {
          final profile = await _profileRepo.getProfile(user.id);
          if (profile != null) {
            role = profile['role'] as String? ?? 'member';
            onboardingDone = profile['onboarding_completed'] as bool? ?? false;
          }
        } catch (_) {}

        state = AuthState(
          status: AuthStatus.authenticated,
          userId: user.id,
          email: user.email,
          role: role,
          onboardingCompleted: onboardingDone,
        );
        debugPrint('✅ SignUp + auto-confirm: $email (OTP kapalı)');

        // ── Push Notification: Auto-confirm signUp sonrası token kaydet ──
        _initPushAfterAuth();
      } else {
        // ── OTP AÇIK: Doğrulama kodu bekleniyor ──
        state = AuthState(
          status: AuthStatus.otpSent,
          email: email,
        );
        debugPrint('📧 OTP gönderildi: $email');
      }
    } catch (e) {
      final message = _parseAuthError(e);
      state = AuthState(
        status: AuthStatus.error,
        errorMessage: message,
        email: email,
      );
    }
  }

  // ── OTP Doğrulama ──

  /// 6 haneli OTP kodunu doğrular.
  /// Başarılı → kullanıcı oturumu açılır, state → otpVerified.
  Future<void> verifyOTP({
    required String email,
    required String token,
  }) async {
    state = state.copyWith(status: AuthStatus.loading);

    try {
      final response = await _dataSource.verifyOTP(
        email: email,
        token: token,
      );

      final user = response.user;
      if (user != null) {
        state = AuthState(
          status: AuthStatus.otpVerified,
          userId: user.id,
          email: user.email,
          role: 'member',
          onboardingCompleted: false,
        );
      } else {
        state = AuthState(
          status: AuthStatus.error,
          errorMessage: 'Doğrulama başarısız oldu.',
          email: email,
        );
      }
    } catch (e) {
      final message = _parseAuthError(e);
      state = AuthState(
        status: AuthStatus.error,
        errorMessage: message,
        email: email,
      );
    }
  }

  // ── OTP Yeniden Gönderme ──

  /// OTP kodunu yeniden gönderir.
  Future<void> resendOTP({required String email}) async {
    try {
      await _dataSource.resendOTP(email: email);
      state = state.copyWith(
        status: AuthStatus.otpSent,
      );
    } catch (e) {
      debugPrint('❌ Resend OTP hatası: $e');
    }
  }

  // ── Giriş (Sign In) ──

  /// Email ve şifre ile giriş yapar.
  /// Profil durumunu kontrol eder (onboarding tamamlanmış mı?).
  /// Başarılıysa true, hatalıysa false döner — exception FIRLATMAZ.
  ///
  /// ÖNEMLİ MIMARÎ KURALLAR:
  /// 1. AuthStatus.loading state'i YAYINLAMAZ (OnboardingScreen korur).
  /// 2. signInWithPassword ve profil çekme İKİ AYRI try-catch'te.
  ///    Supabase auth başarılı olup profil patlarsa → kullanıcı YİNE giriş yapar.
  ///    Önceki hata: tek try-catch profil hatasını "Hatalı şifre" olarak gösteriyordu.
  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    // ── LOADING STATE YAYINLANMAZ — bottom sheet kendi yönetir ──

    // ── Önceki oturumun cached verilerini temizle ──
    _invalidateAllUserProviders();

    // ══════════════════════════════════════════════════════
    // FAZE 1: Supabase Auth — signInWithPassword
    // Bu blok SADECE auth hatalarını yakalar.
    // ══════════════════════════════════════════════════════
    final AuthResponse response;
    try {
      response = await _dataSource.signInWithPassword(
        email: email,
        password: password,
      );
      if (kDebugMode) debugPrint('✅ [FAZE 1] signInWithPassword başarılı: $email');
    } on AuthException catch (e) {
      // ── GÜVENLİK: Auth hatası sanitize edilerek gösteriliyor ──
      debugPrint('❌ [FAZE 1] AuthException: ${e.message} (code: ${e.statusCode})');
      state = AuthState(
        status: AuthStatus.error,
        errorMessage: _parseAuthError(e),
      );
      return false;
    } catch (e) {
      // ── GÜVENLİK: Beklenmeyen hata — genel mesaj göster ──
      debugPrint('❌ [FAZE 1] ${e.runtimeType}: $e');
      state = AuthState(
        status: AuthStatus.error,
        errorMessage: _parseAuthError(e),
      );
      return false;
    }

    // ══════════════════════════════════════════════════════
    // FAZE 2: Post-Login — Profil çek + State güncelle
    // Auth başarılı. Bu blok patlarsa bile kullanıcı GİRİŞ YAPMIŞ sayılır.
    // ══════════════════════════════════════════════════════
    final user = response.user;
    if (user == null) {
      debugPrint('⚠️ [FAZE 2] user null — beklenmeyen durum');
      state = const AuthState(
        status: AuthStatus.error,
        errorMessage: 'Giriş başarısız oldu. Lütfen tekrar dene.',
      );
      return false;
    }

    // Profil bilgilerini çek — hata olursa varsayılanları kullan
    String role = 'member';
    bool onboardingDone = false;

    try {
      final profile = await _profileRepo.getProfile(user.id);
      role = profile?['role'] as String? ?? 'member';
      onboardingDone = profile?['onboarding_completed'] as bool? ?? false;

      // ── SESSION GUARD: Login sırasında is_active kontrolü ──
      final isActive = profile?['is_active'] as bool? ?? true;
      if (!isActive) {
        // Supabase auth oturumunu kapat
        try {
          await _dataSource.signOut();
        } catch (_) {}
        _invalidateAllUserProviders();
        state = const AuthState(
          status: AuthStatus.error,
          errorMessage: 'ACCOUNT_DEACTIVATED',
        );
        debugPrint('🚫 [SESSION GUARD] Pasif hesap giriş engellendi: $email');
        return false;
      }

      debugPrint('✅ [FAZE 2] Profil çekildi: role=$role, onboarding=$onboardingDone');
    } catch (e) {
      // ── Profil çekme patladı ama AUTH BAŞARILI ──
      // Kullanıcıyı GİRİŞ YAPMIŞ say, varsayılan role/onboarding kullan.
      // Bu satır ASLA "Hatalı şifre" mesajı göstermez.
      debugPrint('⚠️ [FAZE 2] Profil çekme hatası (auth hâlâ başarılı): $e');
    }

    state = AuthState(
      status: AuthStatus.authenticated,
      userId: user.id,
      email: user.email,
      role: role,
      onboardingCompleted: onboardingDone,
    );
    debugPrint('🔑 signIn tamamlandı: $email (role: $role, onboarding: $onboardingDone)');

    // ── Push Notification: Login sonrası FCM token al ve kaydet ──
    _initPushAfterAuth();

    return true;
  }

  // ── Onboarding Tamamlandı ──

  /// Onboarding tamamlandıktan sonra state'i günceller.
  void markOnboardingCompleted() {
    // Onboarding'de oluşturulan profili DB'den yeniden fetch et
    // "Kullanıcı" fallback metninin ekranda görünmesini önler.
    _ref.invalidate(currentProfileProvider);

    state = state.copyWith(
      status: AuthStatus.authenticated,
      onboardingCompleted: true,
    );
  }

  // ── Şifre Sıfırlama (3 Adım) ──

   /// Adım 1: Recovery OTP e-postası gönderir.
  /// Başarı → null, Hata → kullanıcı dostu mesaj döner.
  Future<String?> sendRecoveryOTP({required String email}) async {
    try {
      await _dataSource.resetPasswordForEmail(email);
      if (kDebugMode) debugPrint('📧 Recovery OTP gönderildi: $email');
      return null; // başarılı
    } catch (e) {
      debugPrint('❌ Recovery OTP hatası: $e');
      // GÜVENLİK: Raw hata mesajı döndürme
      return _parseAuthError(e);
    }
  }

  /// Adım 2: Recovery OTP'yi doğrular.
  /// Başarı → null (session açılır), Hata → raw error mesajı.
  Future<String?> verifyRecoveryOTP({
    required String email,
    required String token,
  }) async {
    try {
      await _dataSource.verifyRecoveryOTP(email: email, token: token);
      debugPrint('✅ Recovery OTP doğrulandı: $email');
      return null;
    } catch (e) {
      debugPrint('❌ Recovery OTP doğrulama hatası: $e');
      return e is AuthException ? e.message : e.toString();
    }
  }

  /// Adım 3: Yeni şifreyi kaydeder ve kullanıcıyı giriş yapmış sayar.
  /// Başarı → null, Hata → raw error mesajı.
  Future<String?> updatePassword({required String newPassword}) async {
    try {
      final response = await _dataSource.updatePassword(newPassword);
      final user = response.user;
      if (user != null) {
        // Profil çek — hata olursa varsayılanlar
        String role = 'member';
        bool onboardingDone = false;
        try {
          final profile = await _profileRepo.getProfile(user.id);
          role = profile?['role'] as String? ?? 'member';
          onboardingDone =
              profile?['onboarding_completed'] as bool? ?? false;
        } catch (_) {}

        state = AuthState(
          status: AuthStatus.authenticated,
          userId: user.id,
          email: user.email,
          role: role,
          onboardingCompleted: onboardingDone,
        );
        debugPrint('🔑 Şifre güncellendi + otomatik giriş: ${user.email}');

        // ── Push Notification: Şifre sıfırlama sonrası token kaydet ──
        _initPushAfterAuth();
      }
      return null;
    } catch (e) {
      debugPrint('❌ Şifre güncelleme hatası: $e');
      return e is AuthException ? e.message : e.toString();
    }
  }

  // ── Çıkış ──

  /// Oturumu kapatır ve TÜM kullanıcı-spesifik provider'ı sıfırlar.
  ///
  /// Ghost Session Fix: Çıkış yapıldığında bellekteki eski kullanıcı
  /// verilerini temizler. Yeni hesapla giriş yapıldığında
  /// provider'lar sıfırdan yeniden fetch eder.
  Future<void> logout() async {
    // ── FCM token'ı Supabase'den temizle (çıkış yapan kullanıcıya bildirim gitmesin) ──
    try {
      await PushNotificationService().clearToken();
    } catch (e) {
      debugPrint('⚠️ FCM token temizleme hatası (logout devam ediyor): $e');
    }

    try {
      await _dataSource.signOut();
    } catch (e) {
      debugPrint('⚠️ Logout hatası: $e');
    }

    // ── Tüm kullanıcı-spesifik provider'ı sıfırla ──
    _invalidateAllUserProviders();

    state = const AuthState(status: AuthStatus.unauthenticated);
    debugPrint('🔓 Logout tamamlandı — tüm provider\'lar invalidate edildi.');
  }

  // ── Hesap Silme ──

  /// Kullanıcı hesabını kalıcı olarak siler.
  ///
  /// Akış:
  /// 1. FCM token temizle (bildirim gitmesin)
  /// 2. Supabase RPC `delete_own_account` çağır (DB + Auth kaydını siler)
  /// 3. Yerel oturumu kapat + tüm provider'ları sıfırla
  ///
  /// Başarı → null, Hata → kullanıcı dostu mesaj döner.
  Future<String?> deleteAccount() async {
    // ── Device token kaydını tamamen sil ──
    try {
      await PushNotificationService().deleteDeviceToken();
    } catch (e) {
      debugPrint('⚠️ Device token silme hatası (deleteAccount devam ediyor): $e');
    }

    // ── Supabase RPC: Hesabı sil ──
    try {
      await Supabase.instance.client.rpc('delete_own_account');
      debugPrint('✅ Hesap silme RPC başarılı.');
    } catch (e) {
      debugPrint('❌ Hesap silme RPC hatası: $e');
      return 'Hesap silinirken bir hata oluştu. Lütfen tekrar deneyin.';
    }

    // ── Yerel oturumu kapat ──
    try {
      await _dataSource.signOut();
    } catch (e) {
      debugPrint('⚠️ SignOut hatası (hesap zaten silindi): $e');
    }

    // ── Provider'ları sıfırla ──
    _invalidateAllUserProviders();

    state = const AuthState(status: AuthStatus.unauthenticated);
    debugPrint('🗑️ Hesap silindi — oturum kapatıldı, provider\'lar invalidate edildi.');
    return null; // başarı
  }


  /// ── SESSION GUARD: Pasif hesabı zorla çıkış yapıp error state atar ──
  /// Splash ve _restoreSession'dan çağrılır.
  Future<void> _forceLogoutInactive(String message) async {
    try {
      await _dataSource.signOut();
    } catch (_) {}
    _invalidateAllUserProviders();
    state = const AuthState(
      status: AuthStatus.error,
      errorMessage: 'ACCOUNT_DEACTIVATED',
    );
    debugPrint('🚫 [SESSION GUARD] $message');
  }

  /// Public — Splash ekranından çağrılabilir.
  /// Profil pasifse zorla çıkış yapar.
  Future<void> checkAndForceLogoutIfInactive() async {
    final user = _dataSource.currentUser;
    if (user == null) return;
    try {
      final profile = await _profileRepo.getProfile(user.id);
      final isActive = profile?['is_active'] as bool? ?? true;
      if (!isActive) {
        await _forceLogoutInactive(
          'Hesabınız pasife alındığı için oturumunuz sonlandırıldı.',
        );
      }
    } catch (e) {
      debugPrint('⚠️ [SESSION GUARD] Profil kontrol hatası: $e');
    }
  }

  /// Bellekteki eski kullanıcı verilerini temizler.
  /// Çıkış (logout) ve hesap değişikliğinde çağrılır.
  ///
  /// NOT: Invalidate işlemleri Future.microtask içinde yapılır.
  /// Logout → authStateChange → crashlyticsUserBinding → currentProfile
  /// zincirinde circular dependency oluşmasını önler.
  void _invalidateAllUserProviders() {
    Future.microtask(() {
      // Auth & Registration
      _ref.invalidate(registrationControllerProvider);

      // Profile & Stats
      _ref.invalidate(currentProfileProvider);
      _ref.invalidate(profileStatsProvider);
      _ref.invalidate(userWeightProvider);

      // Home & Metrics
      _ref.invalidate(weeklyMetricsProvider);
      _ref.invalidate(selectedDayMetricsProvider);
      _ref.invalidate(weeklyMetricsMapProvider);
      _ref.invalidate(selectedDateProvider);
      _ref.invalidate(streakProvider);
      _ref.invalidate(homeMonthlyRankProvider);

      // Goals
      _ref.invalidate(goalsProvider);

      // Activity Log
      _ref.invalidate(activityLogNotifierProvider);
      _ref.invalidate(activityLogFilterProvider);

      // Timer
      _ref.invalidate(timerSessionsProvider);
      _ref.invalidate(timerOverallStatsProvider);

      // ── State Leakage Fix: Ölçüm, rapor ve antrenman provider'ları ──
      // Measurements & Reports
      _ref.invalidate(measurementHistoryProvider);
      _ref.invalidate(latestMeasurementProvider);
      _ref.invalidate(weightTrendProvider);
      _ref.invalidate(targetWeightProvider);
      _ref.invalidate(insightsProvider);
      _ref.invalidate(reportPeriodProvider);

      // Workouts & Favorites
      _ref.invalidate(myWorkoutsProvider);
      _ref.invalidate(favoriteWorkoutIdsProvider);
      _ref.invalidate(favoriteWorkoutDetailsProvider);
      _ref.invalidate(favoriteExerciseIdsProvider);
      _ref.invalidate(favoriteWorkoutNamesProvider);
      _ref.invalidate(assignedWorkoutsProvider);

      // Unit Preferences
      _ref.invalidate(unitPreferenceProvider);

      // League & Gamification — Lig state senkronizasyonu
      _ref.invalidate(leagueStatusProvider);
      _ref.invalidate(leagueLeaderboardProvider);
      _ref.invalidate(weeklyScoreProvider);

      debugPrint('🧹 Tüm user-specific provider\'lar invalidate edildi.');
    });
  }

  // ── Hata Parsing ──

  /// Supabase auth hatalarını kullanıcı dostu mesajlara çevirir.
  ///
  /// AuthException'ı öncelikli olarak yakalar (statusCode + message).
  /// Generic Exception fallback'i de destekler.
  String _parseAuthError(dynamic error) {
    // ── AuthException: Supabase'in gerçek hata nesnesi ──
    if (error is AuthException) {
      final msg = error.message.toLowerCase();
      final code = error.statusCode;
      debugPrint('🔍 AuthException [code=$code]: ${error.message}');

      // E-posta onaylanmamış — doğru şifre ama confirm yok
      if (msg.contains('email not confirmed') ||
          msg.contains('email_not_confirmed')) {
        return 'E-postan henüz doğrulanmadı. Lütfen gelen kutunu kontrol et.';
      }
      // Yanlış şifre veya kullanıcı yok
      if (msg.contains('invalid login credentials') ||
          msg.contains('invalid_credentials') ||
          code == '400') {
        return 'Hatalı e-posta veya şifre.';
      }
      // Rate limit
      if (msg.contains('email rate limit') ||
          msg.contains('over_email_send_rate_limit') ||
          code == '429') {
        return 'Çok fazla deneme. Lütfen biraz bekle.';
      }
      // Kullanıcı zaten kayıtlı
      if (msg.contains('user already registered') ||
          msg.contains('already_registered')) {
        return 'Bu e-posta zaten kayıtlı.';
      }
      // OTP / Token
      if (msg.contains('otp') || msg.contains('token')) {
        return 'Geçersiz doğrulama kodu.';
      }
      // GÜVENLİK: Raw Supabase mesajı gösterilmez — genel mesaj döner
      return 'Bir hata oluştu. Lütfen tekrar dene.';
    }

    // ── Generic Exception fallback ──
    final message = error.toString().toLowerCase();
    if (message.contains('network') || message.contains('socket')) {
      return 'İnternet bağlantısı yok.';
    }
    debugPrint('⚠️ Bilinmeyen hata türü: ${error.runtimeType} — $error');
    return 'Bir hata oluştu. Lütfen tekrar dene.';
  }
}

// ── Provider Tanımları ──

/// AuthRemoteDataSource provider.
final authDataSourceProvider = Provider<AuthRemoteDataSource>((ref) {
  final client = Supabase.instance.client;
  return AuthRemoteDataSource(client);
});

/// Global auth controller provider.
/// ── ref.read: DataSource ve ProfileRepo singleton'dır ──
/// ref.watch kullanılırsa, bağımlılık zinciri invalidate olduğunda
/// AuthController BAŞTAN yaratılır → _restoreSession() → state fire
/// → GoRouter redirect → tüm sayfalar yeniden oluşur → CRASH.
final authControllerProvider =
    StateNotifierProvider<AuthController, AuthState>((ref) {
  final dataSource = ref.read(authDataSourceProvider);
  final profileRepo = ref.read(profileRepositoryProvider);
  return AuthController(dataSource, profileRepo, ref);
});
