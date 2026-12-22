// ─────────────────────────────────────────────────────
// Just One+ — Registration Flow Screen (v7 — Final)
//
// MİMARİ:
// ✓ Saf StatefulWidget — Riverpod bağı yok
// ✓ MediaQuery ASLA State.build context'i ile okunmaz
// ✓ Buton tamamen izole widget (_KeyboardAttachedButton)
// ✓ PageView children = late final (build'de yeniden oluşmaz)
// ✓ GestureDetector ile güvenli unfocus (crash engelleyici)
// ✓ Premium Loading Screen — kayıt sonunda animasyonlu
// ✓ Tüm "Devam Et" butonlarında kesin unfocus
// ─────────────────────────────────────────────────────

import 'dart:async';
import 'dart:math';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/router.dart';
import '../../../../app/theme/app_colors.dart';
import '../providers/auth_provider.dart';
import '../providers/registration_provider.dart';
import '../../data/models/registration_data.dart';
import '../widgets/neon_progress_bar.dart';
import '../widgets/otp_verification_page.dart';
import '../widgets/steps/email_password_step.dart';
import '../widgets/steps/name_birthday_step.dart';
import '../widgets/steps/body_metrics_step.dart';
import '../widgets/steps/fitness_level_step.dart';
import '../widgets/steps/goal_step.dart';
import '../widgets/steps/availability_step.dart';
import '../widgets/steps/equipment_step.dart';
import '../../../../shared/widgets/auth_feedback_button.dart';

/// 7 adımlık premium kayıt akışı — SAF StatefulWidget.
class RegistrationFlowScreen extends StatefulWidget {
  const RegistrationFlowScreen({super.key});

  @override
  State<RegistrationFlowScreen> createState() =>
      _RegistrationFlowScreenState();
}

class _RegistrationFlowScreenState extends State<RegistrationFlowScreen> {
  late final PageController _pageController;
  late final GlobalKey<EmailPasswordStepState> _emailStepKey;
  late final ValueNotifier<bool> _isStepValid;
  late final ValueNotifier<bool> _isLoading;
  late final List<Widget> _pages;

  int _currentPage = 0;
  /// Authenticated kullanıcılar için minimum sayfa (OTP/email atlama).
  /// 0 = tüm sayfalar erişilebilir, 2 = sadece profil sayfaları.
  int _minPage = 0;
  bool _initialized = false;
  bool _showLoadingScreen = false;
  Future<void>? _saveFuture;

  ProviderContainer get _container => ProviderScope.containerOf(context);

  @override
  void initState() {
    super.initState();

    _emailStepKey = GlobalKey<EmailPasswordStepState>();
    _isStepValid = ValueNotifier(false);
    _isLoading = ValueNotifier(false);
    _pageController = PageController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (_initialized) return;
    _initialized = true;

    final authState = _container.read(authControllerProvider);
    final hasAuth = authState.status == AuthStatus.authenticated ||
        authState.status == AuthStatus.otpVerified ||
        authState.userId != null;

    if (hasAuth && !authState.onboardingCompleted) {
      _currentPage = 2;
      _minPage = 2; // OTP/email sayfalarına geri dönülmesini engelle
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _pageController.jumpToPage(2);
      });
    }

    final regData = _container.read(registrationControllerProvider).data;
    _pages = _buildPages(regData);
  }

  @override
  void dispose() {
    _pageController.dispose();
    _isStepValid.dispose();
    _isLoading.dispose();
    super.dispose();
  }

  List<Widget> _buildPages(RegistrationData regData) {
    return [
      // ── Sayfa 0: Email & Şifre ──
      EmailPasswordStep(
        key: _emailStepKey,
        initialEmail: regData.email,
        onValidChanged: (valid) => _isStepValid.value = valid,
      ),

      // ── Sayfa 1: OTP Doğrulama ──
      _OtpPageWrapper(
        onStepValid: _isStepValid,
        onNextPage: _goToNextPage,
      ),

      // ── Sayfa 2: İsim & Doğum Tarihi ──
      SingleChildScrollView(
        child: NameBirthdayStep(
          initialFirstName: regData.firstName,
          initialLastName: regData.lastName,
          initialDate: regData.dateOfBirth,
          onChanged: (data) {
            _container
                .read(registrationControllerProvider.notifier)
                .updateNameBirthday(
                  firstName: data.firstName,
                  lastName: data.lastName,
                  dateOfBirth: data.dob,
                );
          },
          onValidChanged: (valid) => _isStepValid.value = valid,
        ),
      ),

      // ── Sayfa 3: Cinsiyet, Boy & Kilo ──
      SingleChildScrollView(
        child: BodyMetricsStep(
          initialGender: regData.gender,
          initialHeight: regData.heightCm,
          initialWeight: regData.weightKg,
          initialWeightUnit: regData.weightUnit,
          initialDistanceUnit: regData.distanceUnit,
          onChanged: (data) {
            _container
                .read(registrationControllerProvider.notifier)
                .updateBodyMetrics(
                  gender: data.gender,
                  heightCm: data.height,
                  weightKg: data.weight,
                  weightUnit: data.weightUnit,
                  distanceUnit: data.distanceUnit,
                );
          },
          onValidChanged: (valid) => _isStepValid.value = valid,
        ),
      ),

      // ── Sayfa 4: Fitness Seviyesi ──
      SingleChildScrollView(
        child: FitnessLevelStep(
          initialLevel: regData.fitnessLevel,
          onChanged: (level) {
            _container
                .read(registrationControllerProvider.notifier)
                .updateFitnessLevel(level);
          },
          onValidChanged: (valid) => _isStepValid.value = valid,
        ),
      ),

      // ── Sayfa 5: Ana Hedef (Çoklu Seçim) ──
      SingleChildScrollView(
        child: GoalStep(
          initialGoals: regData.primaryGoal,
          onChanged: (goals) {
            _container
                .read(registrationControllerProvider.notifier)
                .updateGoal(goals);
          },
          onValidChanged: (valid) => _isStepValid.value = valid,
        ),
      ),

      // ── Sayfa 6: Müsaitlik ──
      SingleChildScrollView(
        child: AvailabilityStep(
          initialDays: regData.daysPerWeek,
          onChanged: (days) {
            _container
                .read(registrationControllerProvider.notifier)
                .updateAvailability(days);
          },
          onValidChanged: (valid) => _isStepValid.value = valid,
        ),
      ),

      // ── Sayfa 7: Ekipman ──
      SingleChildScrollView(
        child: EquipmentStep(
          initialEquipment: regData.equipment,
          onChanged: (equipment) {
            _container
                .read(registrationControllerProvider.notifier)
                .updateEquipment(equipment);
          },
          onValidChanged: (valid) => _isStepValid.value = valid,
        ),
      ),
    ];
  }

  // ═══════════════════════════════════════════════════
  // Navigasyon
  // ═══════════════════════════════════════════════════

  double get _progress {
    // _minPage > 0 ise OTP/email sayfaları atlanmış demek.
    // Progress bar'ı sadece profil sayfalarına göre hesapla.
    final totalSteps = _pages.length - _minPage; // ör: 8-2=6 adım
    final currentStep = _currentPage - _minPage; // ör: 2-2=0 (ilk adım)
    if (totalSteps <= 0) return 1.0;
    return (currentStep + 1) / totalSteps;
  }

  /// Klavyeyi güvenle kapat — TÜM butonlar bunu çağırır.
  void _dismissKeyboard() {
    FocusManager.instance.primaryFocus?.unfocus();
  }

  void _goToNextPage() {
    _dismissKeyboard();
    HapticFeedback.lightImpact();
    _pageController.nextPage(
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeInOutExpo,
    );
  }

  void _goToPreviousPage() {
    _dismissKeyboard();
    HapticFeedback.lightImpact();

    // ── Authenticated kullanıcı: _minPage'in altına inemez ──
    if (_currentPage <= _minPage) {
      if (_minPage == 0) {
        // GoRouter ile onboarding (welcome) ekranına güvenli geçiş.
        // Navigator.of(context).pop() kullanmıyoruz çünkü GoRouter
        // state ile çakışarak gri ekran hatasına neden oluyordu.
        context.go(AppRoutes.onboarding);
      } else {
        // Authenticated → logout onay dialog'u göster
        _showLogoutConfirmation();
      }
      return;
    }

    _pageController.previousPage(
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeInOutExpo,
    );
  }

  /// Profil tamamlama ekranından çıkmak isteyen kullanıcıya
  /// oturumu kapatma onayı sorar.
  void _showLogoutConfirmation() {
    showCupertinoDialog<bool>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Çıkış Yap'),
        content: const Text(
          'Oturumunuz kapatılacak ve giriş ekranına yönlendirileceksiniz. Devam etmek istiyor musunuz?',
        ),
        actions: [
          CupertinoDialogAction(
            isDefaultAction: true,
            child: const Text('İptal'),
            onPressed: () => Navigator.of(ctx).pop(),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            child: const Text('Çıkış Yap'),
            onPressed: () async {
              // 1. Dialog'u kapat
              if (context.canPop()) context.pop();
              // 2. Oturumu kapat ve tamamlanmasını bekle
              await _container
                  .read(authControllerProvider.notifier)
                  .logout();
              // 3. Login ekranına yönlendir
              if (mounted) {
                context.go(AppRoutes.login);
              }
            },
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // İş Mantığı
  // ═══════════════════════════════════════════════════

  Future<void> _handleSignUp() async {
    _dismissKeyboard();
    final stepState = _emailStepKey.currentState;
    if (stepState == null) return;
    final data = stepState.getData();
    if (data.email.isEmpty || data.password.isEmpty) return;

    _isLoading.value = true;

    try {
      await _container.read(authControllerProvider.notifier).signUp(
            email: data.email,
            password: data.password,
          );

      final authState = _container.read(authControllerProvider);
      if (authState.status == AuthStatus.otpSent) {
        // ── OTP AÇIK: Doğrulama ekranına yönlendir ──
        _container
            .read(registrationControllerProvider.notifier)
            .updateEmailPassword(data.email, data.password);
        _goToNextPage();
      } else if (authState.status == AuthStatus.authenticated) {
        // ── OTP KAPALI: Kullanıcı otomatik doğrulandı ──
        // Email/password'u kaydet ve OTP adımını atlayarak
        // doğrudan profil tamamlama adımına (sayfa 2) geç.
        _container
            .read(registrationControllerProvider.notifier)
            .updateEmailPassword(data.email, data.password);
        _dismissKeyboard();
        HapticFeedback.lightImpact();
        setState(() => _minPage = 2); // Geri tuşu OTP'ye düşmesin
        _pageController.jumpToPage(2); // OTP'yi atla → İsim/Doğum Tarihi
      } else if (authState.status == AuthStatus.error) {
        // ── Duplicate email kontrolü ──
        if (authState.errorMessage == 'EMAIL_ALREADY_REGISTERED') {
          _showEmailExistsDialog(data.email);
        } else {
          _showError(authState.errorMessage ?? 'Kayıt başarısız oldu.');
        }
      }
    } catch (e) {
      _showError('Kayıt sırasında bir hata oluştu.');
    } finally {
      if (mounted) _isLoading.value = false;
    }
  }

  Future<void> _handleComplete() async {
    _dismissKeyboard();

    // ── DB kayıt Future'ını başlat ──
    final saveFuture = _container
        .read(registrationControllerProvider.notifier)
        .saveAllData();

    // ── Premium Loading Screen'e geç — Future'ı parametre olarak geçir ──
    setState(() {
      _saveFuture = saveFuture;
      _showLoadingScreen = true;
    });
  }

  void _onLoadingComplete() {
    if (mounted) {
      HapticFeedback.heavyImpact();
      context.go(AppRoutes.memberHome);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: GoogleFonts.inter(fontSize: 14)),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  /// Premium CupertinoAlertDialog — email zaten kayıtlıysa.
  /// Athletic Luxury temasına uygun, Sign-In'e yönlendirme seçeneği.
  void _showEmailExistsDialog(String email) {
    if (!mounted) return;
    showCupertinoDialog<void>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text(
          'E-posta Zaten Kayıtlı',
          style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
        ),
        content: Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            '$email adresi ile daha önce kayıt oluşturulmuş.\nLütfen giriş yapmayı dene.',
            style: GoogleFonts.inter(fontSize: 14, height: 1.4),
          ),
        ),
        actions: [
          CupertinoDialogAction(
            child: Text('İptal', style: GoogleFonts.inter()),
            onPressed: () => Navigator.pop(ctx),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            child: Text(
              'Giriş Yap',
              style: GoogleFonts.inter(fontWeight: FontWeight.w600),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              context.go(AppRoutes.login);
            },
          ),
        ],
      ),
    );
  }

  /// Geri dönüldüğünde provider'daki mevcut veriye göre
  /// adımın valid olup olmadığını kontrol eder.
  bool _isStepValidForPage(int page, RegistrationData data) {
    switch (page) {
      case 0:
        return false; // Email step kendi yönetir
      case 2:
        return (data.firstName?.isNotEmpty ?? false) &&
            (data.lastName?.isNotEmpty ?? false);
      case 3:
        return data.gender != null;
      case 4:
        return data.fitnessLevel != null;
      case 5:
        return data.primaryGoal?.isNotEmpty ?? false;
      case 6:
        return data.daysPerWeek != null;
      case 7:
        return data.equipment?.isNotEmpty ?? false;
      default:
        return false;
    }
  }

  VoidCallback? _getOnContinue(bool isValid, bool isLoading) {
    if (!isValid || isLoading) return null;
    switch (_currentPage) {
      case 0:
        return _handleSignUp;
      case 1:
        return null;
      case 7:
        return _handleComplete;
      default:
        return () {
          _dismissKeyboard();
          _goToNextPage();
        };
    }
  }

  // ═══════════════════════════════════════════════════
  // Build
  // ═══════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    // ── Loading Screen aktifse — tüm UI'yi değiştir ──
    if (_showLoadingScreen && _saveFuture != null) {
      return _PremiumLoadingScreen(
        saveFuture: _saveFuture!,
        onComplete: _onLoadingComplete,
        onError: () {
          if (mounted) {
            setState(() => _showLoadingScreen = false);
            _showError('Veriler kaydedilemedi. Lütfen tekrar dene.');
          }
        },
      );
    }

    // ── Sistem geri tuşunu kontrol et ──
    // Authenticated kullanıcı profil tamamlama sayfasındaysa
    // sistem geri tuşu ile OTP/email sayfalarına dönmeyi engelle.
    return PopScope(
      canPop: _currentPage > _minPage || _minPage == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _currentPage > _minPage) {
          _goToPreviousPage();
        }
      },
      child: Scaffold(
      backgroundColor: AppColors.background,
      resizeToAvoidBottomInset: true,
      floatingActionButton: const AuthFeedbackFab(),
      body: SafeArea(
        child: GestureDetector(
          onTap: _dismissKeyboard,
          behavior: HitTestBehavior.translucent,
          child: Column(
            children: [
              // ── Üst Bar ──
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 4, 16, 0),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                      onPressed: _goToPreviousPage,
                    ),
                    Expanded(
                      child: NeonProgressBar(progress: _progress),
                    ),
                    const SizedBox(width: 40),
                  ],
                ),
              ),

              // ── PageView ──
              Expanded(
                child: PageView(
                  controller: _pageController,
                  physics: const NeverScrollableScrollPhysics(),
                  onPageChanged: (index) {
                    _dismissKeyboard();
                    setState(() => _currentPage = index);
                    // Geri dönüldüğünde: provider'daki veri varsa valid tut
                    if (index != 1) {
                      final regData = _container
                          .read(registrationControllerProvider)
                          .data;
                      _isStepValid.value =
                          _isStepValidForPage(index, regData);
                    }
                  },
                  children: _pages,
                ),
              ),
            ],
          ),
        ),
      ),

      bottomNavigationBar: _currentPage == 1
          ? null
          : _KeyboardAttachedButton(
              isStepValid: _isStepValid,
              isLoading: _isLoading,
              currentPage: _currentPage,
              onPressed: _getOnContinue,
            ),
    ), // PopScope
    );
  }
}

// ═══════════════════════════════════════════════════
// Premium Loading Screen
// Athletic Luxury teması — kayıt tamamlanırken
// ═══════════════════════════════════════════════════

class _PremiumLoadingScreen extends StatefulWidget {
  final Future<void> saveFuture;
  final VoidCallback onComplete;
  final VoidCallback onError;

  const _PremiumLoadingScreen({
    required this.saveFuture,
    required this.onComplete,
    required this.onError,
  });

  @override
  State<_PremiumLoadingScreen> createState() => _PremiumLoadingScreenState();
}

class _PremiumLoadingScreenState extends State<_PremiumLoadingScreen>
    with TickerProviderStateMixin {
  late final AnimationController _progressController;
  late final AnimationController _pulseController;
  late final AnimationController _fadeController;
  late final Animation<double> _progressAnimation;
  late final Animation<double> _pulseAnimation;
  late final Animation<double> _fadeAnimation;

  // ── Dual-gate senkronizasyon ──
  bool _animationDone = false;
  bool _dbDone = false;
  bool _hasError = false;

  int _currentCopyIndex = 0;
  final List<String> _loadingCopies = [
    'Antrenman planın kişiselleştiriliyor...',
    'Hedeflerine uygun program hazırlanıyor...',
    'Performans metriklerin yapılandırılıyor...',
    'Neredeyse hazır...',
  ];

  Timer? _copyTimer;

  /// İki kapı da açıldığında (animasyon + DB) navigate et.
  void _checkBothComplete() {
    if (_animationDone && _dbDone && !_hasError && mounted) {
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted) widget.onComplete();
      });
    }
  }

  @override
  void initState() {
    super.initState();

    // ── Ana ilerleme animasyonu (0→100%) ──
    _progressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3500),
    );
    _progressAnimation = CurvedAnimation(
      parent: _progressController,
      curve: Curves.easeInOutCubic,
    );

    // ── Pulse (nefes) animasyonu — dairesel glow ──
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _pulseAnimation = Tween<double>(begin: 0.6, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    _pulseController.repeat(reverse: true);

    // ── Fade-in animasyonu ──
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOut,
    );
    _fadeController.forward();

    // ── İlerlemeyi başlat ──
    _progressController.forward();
    _progressController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _animationDone = true;
        _checkBothComplete();
      }
    });

    // ── DB kayıt Future'ını dinle ──
    widget.saveFuture.then((_) {
      _dbDone = true;
      _checkBothComplete();
    }).catchError((e) {
      debugPrint('❌ DB kayıt hatası: $e');
      _hasError = true;
      if (mounted) widget.onError();
    });

    // ── Copy rotasyonu ──
    _copyTimer = Timer.periodic(const Duration(milliseconds: 900), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        _currentCopyIndex =
            (_currentCopyIndex + 1) % _loadingCopies.length;
      });
    });
  }

  @override
  void dispose() {
    _progressController.dispose();
    _pulseController.dispose();
    _fadeController.dispose();
    _copyTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // ── Just One+ Tagline ──
              Text(
                'JUST ONE+',
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Colors.white.withValues(alpha: 0.4),
                  letterSpacing: 4,
                ),
              ),
              const SizedBox(height: 48),

              // ── Dairesel İlerleme Göstergesi ──
              AnimatedBuilder(
                animation: Listenable.merge([
                  _progressAnimation,
                  _pulseAnimation,
                ]),
                builder: (context, child) {
                  final progress = _progressAnimation.value;
                  final pulse = _pulseAnimation.value;
                  final percent = (progress * 100).toInt();

                  return SizedBox(
                    width: 180,
                    height: 180,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // ── Dış glow ──
                        Container(
                          width: 180,
                          height: 180,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.white
                                    .withValues(alpha: 0.05 * pulse),
                                blurRadius: 40,
                                spreadRadius: 5,
                              ),
                            ],
                          ),
                        ),

                        // ── CustomPaint ilerleme halkası ──
                        CustomPaint(
                          size: const Size(160, 160),
                          painter: _CircularProgressPainter(
                            progress: progress,
                            pulseValue: pulse,
                          ),
                        ),

                        // ── Yüzde metni ──
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '$percent',
                              style: GoogleFonts.outfit(
                                fontSize: 48,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                                height: 1,
                              ),
                            ),
                            Text(
                              '%',
                              style: GoogleFonts.outfit(
                                fontSize: 18,
                                fontWeight: FontWeight.w500,
                                color:
                                    Colors.white.withValues(alpha: 0.5),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),

              const SizedBox(height: 56),

              // ── Ana başlık ──
              Text(
                'Sıfırdan Zirveye',
                style: GoogleFonts.outfit(
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 16),

              // ── Dönen copy'ler ──
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 400),
                child: Text(
                  _loadingCopies[_currentCopyIndex],
                  key: ValueKey<int>(_currentCopyIndex),
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    color: Colors.white.withValues(alpha: 0.5),
                    height: 1.5,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Dairesel ilerleme çizen CustomPainter.
/// Athletic Luxury teması: beyaz halka + ince glow.
class _CircularProgressPainter extends CustomPainter {
  final double progress;
  final double pulseValue;

  _CircularProgressPainter({
    required this.progress,
    required this.pulseValue,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    const strokeWidth = 3.0;
    const startAngle = -pi / 2; // 12 o'clock pozisyonu
    final sweepAngle = 2 * pi * progress;

    // ── Arka plan halkası (koyu) ──
    final bgPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, bgPaint);

    // ── Aktif ilerleme halkası ──
    final progressPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle,
      false,
      progressPaint,
    );

    // ── Uç noktada glow efekti ──
    if (progress > 0.01) {
      final endAngle = startAngle + sweepAngle;
      final glowX = center.dx + radius * cos(endAngle);
      final glowY = center.dy + radius * sin(endAngle);

      final glowPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.4 * pulseValue)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);

      canvas.drawCircle(Offset(glowX, glowY), 4, glowPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _CircularProgressPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.pulseValue != pulseValue;
  }
}

// ═══════════════════════════════════════════════════
// İzole Buton Widget
// ═══════════════════════════════════════════════════

class _KeyboardAttachedButton extends StatelessWidget {
  final ValueNotifier<bool> isStepValid;
  final ValueNotifier<bool> isLoading;
  final int currentPage;
  final VoidCallback? Function(bool isValid, bool isLoading) onPressed;

  const _KeyboardAttachedButton({
    required this.isStepValid,
    required this.isLoading,
    required this.currentPage,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final kb = MediaQuery.viewInsetsOf(context).bottom;

    return ValueListenableBuilder<bool>(
      valueListenable: isStepValid,
      builder: (_, isValid, __) {
        return ValueListenableBuilder<bool>(
          valueListenable: isLoading,
          builder: (_, loading, __) {
            return AnimatedPadding(
              duration: const Duration(milliseconds: 200),
              padding: EdgeInsets.fromLTRB(
                24, 12, 24,
                kb > 0 ? kb + 8 : 16,
              ),
              child: SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: onPressed(isValid, loading),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.black,
                    disabledBackgroundColor:
                        Colors.white.withValues(alpha: 0.15),
                    disabledForegroundColor:
                        Colors.white.withValues(alpha: 0.3),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: loading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            color: Colors.black,
                            strokeWidth: 2.5,
                          ),
                        )
                      : Text(
                          currentPage == 7 ? 'Başlayalım!' : 'Devam Et',
                          style: GoogleFonts.outfit(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: isValid
                                ? Colors.black
                                : Colors.white.withValues(alpha: 0.3),
                            letterSpacing: 0.3,
                          ),
                        ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

// ═══════════════════════════════════════════════════
// OTP Sayfa Wrapper — Consumer izolasyonu
// ═══════════════════════════════════════════════════

class _OtpPageWrapper extends ConsumerWidget {
  final ValueNotifier<bool> onStepValid;
  final VoidCallback onNextPage;

  const _OtpPageWrapper({
    required this.onStepValid,
    required this.onNextPage,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final email = ref.watch(
      registrationControllerProvider.select((s) => s.data.email),
    );
    return OtpVerificationPage(
      email: email ?? '',
      onVerified: () {
        // ── Klavyeyi kapat sonra sayfa değiştir ──
        FocusManager.instance.primaryFocus?.unfocus();
        onStepValid.value = true;
        onNextPage();
      },
    );
  }
}
