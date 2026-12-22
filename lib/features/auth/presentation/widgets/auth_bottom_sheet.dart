// ─────────────────────────────────────────────────────
// Just One+ — Auth Bottom Sheet
// Premium B&W auth çekmece — Login + 3 adımlı Recovery.
//
// MİMARİ:
// ┌─ _KeyboardSafeWrapper ← viewInsets BURADA, form izole
// │  └─ _AuthFormContent (ConsumerStatefulWidget)
// │     └─ PageView (NeverScrollableScrollPhysics)
// │        ├─ Page 0: Login
// │        ├─ Page 1: Recovery — E-posta
// │        ├─ Page 2: Recovery — 8 haneli OTP
// │        └─ Page 3: Recovery — Yeni Şifre
// └─
// ─────────────────────────────────────────────────────

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/router.dart';
import '../../../../app/theme/app_colors.dart';
import '../providers/auth_provider.dart';

void showAuthBottomSheet(BuildContext context) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _KeyboardSafeWrapper(child: _AuthFormContent()),
  );
}

// ═══════════════════════════════════════════════
// WRAPPER — viewInsets izolasyonu
// ═══════════════════════════════════════════════

class _KeyboardSafeWrapper extends StatelessWidget {
  final Widget child;
  const _KeyboardSafeWrapper({required this.child});

  @override
  Widget build(BuildContext context) {
    return AnimatedPadding(
      duration: const Duration(milliseconds: 100),
      curve: Curves.easeOut,
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: child,
      ),
    );
  }
}

// ═══════════════════════════════════════════════
// FORM CONTENT — tüm state burada, rebuild-safe
// ═══════════════════════════════════════════════

class _AuthFormContent extends ConsumerStatefulWidget {
  const _AuthFormContent();
  @override
  ConsumerState<_AuthFormContent> createState() => _AuthFormContentState();
}

class _AuthFormContentState extends ConsumerState<_AuthFormContent> {
  // ── PageView ──
  late final PageController _pageController;

  // ── Login (Page 0) ──
  final _loginKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  late final FocusNode _emailFN;
  late final FocusNode _passFN;
  bool _passVisible = false;

  // ── Recovery Step 1: Email (Page 1) ──
  final _recEmailKey = GlobalKey<FormState>();
  final _recEmailCtrl = TextEditingController();
  late final FocusNode _recEmailFN;

  // ── Recovery Step 2: OTP (Page 2) ──
  final _recOtpKey = GlobalKey<FormState>();
  final _recOtpCtrl = TextEditingController();
  late final FocusNode _recOtpFN;

  // ── Recovery Step 3: New Password (Page 3) ──
  final _recPassKey = GlobalKey<FormState>();
  final _recPassCtrl = TextEditingController();
  final _recPassConfirmCtrl = TextEditingController();
  late final FocusNode _recPassFN;
  late final FocusNode _recPassConfirmFN;
  bool _newPassVisible = false;

  // ── Shared ──
  bool _isLoading = false;
  String? _errorMessage;
  String? _successMessage;
  String _recoveryEmail = '';

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _emailFN = FocusNode();
    _passFN = FocusNode();
    _recEmailFN = FocusNode();
    _recOtpFN = FocusNode();
    _recPassFN = FocusNode();
    _recPassConfirmFN = FocusNode();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _recEmailCtrl.dispose();
    _recOtpCtrl.dispose();
    _recPassCtrl.dispose();
    _recPassConfirmCtrl.dispose();
    _emailFN.dispose();
    _passFN.dispose();
    _recEmailFN.dispose();
    _recOtpFN.dispose();
    _recPassFN.dispose();
    _recPassConfirmFN.dispose();
    super.dispose();
  }

  void _goTo(int page) {
    setState(() {
      _errorMessage = null;
      _successMessage = null;
    });
    _pageController.animateToPage(
      page,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      // Sabit yükseklik — PageView için gerekli
      height: 460,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Drag handle ──
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(top: 12, bottom: 20),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          // ── Pages ──
          Expanded(
            child: PageView(
              controller: _pageController,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _buildLoginPage(),
                _buildRecoveryEmailPage(),
                _buildRecoveryOtpPage(),
                _buildRecoveryNewPassPage(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════
  // PAGE 0: Login
  // ═══════════════════════════════════════════════

  Widget _buildLoginPage() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Form(
        key: _loginKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('HOŞ GELDİN',
                style: GoogleFonts.outfit(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    letterSpacing: 1.5)),
            const SizedBox(height: 6),
            Text('Devam etmek için giriş yap.',
                style: GoogleFonts.inter(
                    fontSize: 15,
                    color: Colors.white.withValues(alpha: 0.6))),
            const SizedBox(height: 28),
            _field(
              ctrl: _emailCtrl,
              fn: _emailFN,
              hint: 'E-posta adresin',
              icon: Icons.mail_outline_rounded,
              keyboard: TextInputType.emailAddress,
              action: TextInputAction.next,
              onSubmit: (_) =>
                  FocusScope.of(context).requestFocus(_passFN),
              validator: _emailValidator,
            ),
            const SizedBox(height: 14),
            _field(
              ctrl: _passCtrl,
              fn: _passFN,
              hint: 'Şifren',
              icon: Icons.lock_outline_rounded,
              obscure: !_passVisible,
              action: TextInputAction.done,
              onSubmit: (_) => _handleLogin(),
              suffix: _visibilityToggle(_passVisible, () {
                setState(() => _passVisible = !_passVisible);
              }),
              validator: _passValidator,
            ),
            // Şifremi Unuttum link
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () {
                  _recEmailCtrl.text = _emailCtrl.text.trim();
                  _goTo(1);
                },
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.only(top: 6),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text('Şifremi Unuttum',
                    style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: Colors.white.withValues(alpha: 0.5))),
              ),
            ),
            _inlineMsg(),
            const SizedBox(height: 16),
            _primaryButton('Giriş Yap', _isLoading ? null : _handleLogin),
            const SizedBox(height: 16),
            _registerLink(),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════
  // PAGE 1: Recovery — E-posta
  // ═══════════════════════════════════════════════

  Widget _buildRecoveryEmailPage() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Form(
        key: _recEmailKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _backButton(() => _goTo(0)),
            const SizedBox(height: 16),
            Text('ŞİFRENİ SIFIRLA',
                style: GoogleFonts.outfit(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    letterSpacing: 1.2)),
            const SizedBox(height: 6),
            Text('E-postana 8 haneli doğrulama kodu göndereceğiz.',
                style: GoogleFonts.inter(
                    fontSize: 14,
                    color: Colors.white.withValues(alpha: 0.6))),
            const SizedBox(height: 24),
            _field(
              ctrl: _recEmailCtrl,
              fn: _recEmailFN,
              hint: 'E-posta adresin',
              icon: Icons.mail_outline_rounded,
              keyboard: TextInputType.emailAddress,
              action: TextInputAction.done,
              onSubmit: (_) => _handleSendRecoveryOTP(),
              validator: _emailValidator,
            ),
            _inlineMsg(),
            const SizedBox(height: 20),
            _primaryButton(
                'Kod Gönder', _isLoading ? null : _handleSendRecoveryOTP),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════
  // PAGE 2: Recovery — OTP
  // ═══════════════════════════════════════════════

  Widget _buildRecoveryOtpPage() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Form(
        key: _recOtpKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _backButton(() => _goTo(1)),
            const SizedBox(height: 16),
            Text('DOĞRULAMA KODU',
                style: GoogleFonts.outfit(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    letterSpacing: 1.2)),
            const SizedBox(height: 6),
            Text('$_recoveryEmail adresine gönderilen 8 haneli kodu gir.',
                style: GoogleFonts.inter(
                    fontSize: 14,
                    color: Colors.white.withValues(alpha: 0.6))),
            const SizedBox(height: 24),
            _field(
              ctrl: _recOtpCtrl,
              fn: _recOtpFN,
              hint: '8 haneli kod',
              icon: Icons.pin_rounded,
              keyboard: TextInputType.number,
              action: TextInputAction.done,
              onSubmit: (_) => _handleVerifyRecoveryOTP(),
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(8),
              ],
              validator: (v) {
                if (v == null || v.isEmpty) return 'Kod gerekli';
                if (v.length < 6) return 'Kod çok kısa';
                return null;
              },
            ),
            _inlineMsg(),
            const SizedBox(height: 20),
            _primaryButton(
                'Doğrula', _isLoading ? null : _handleVerifyRecoveryOTP),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════
  // PAGE 3: Recovery — Yeni Şifre
  // ═══════════════════════════════════════════════

  Widget _buildRecoveryNewPassPage() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Form(
        key: _recPassKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _backButton(() => _goTo(2)),
            const SizedBox(height: 16),
            Text('YENİ ŞİFRE',
                style: GoogleFonts.outfit(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    letterSpacing: 1.2)),
            const SizedBox(height: 6),
            Text('Yeni şifreni belirle.',
                style: GoogleFonts.inter(
                    fontSize: 14,
                    color: Colors.white.withValues(alpha: 0.6))),
            const SizedBox(height: 24),
            _field(
              ctrl: _recPassCtrl,
              fn: _recPassFN,
              hint: 'Yeni şifre',
              icon: Icons.lock_outline_rounded,
              obscure: !_newPassVisible,
              action: TextInputAction.next,
              onSubmit: (_) =>
                  FocusScope.of(context).requestFocus(_recPassConfirmFN),
              suffix: _visibilityToggle(_newPassVisible, () {
                setState(() => _newPassVisible = !_newPassVisible);
              }),
              validator: _passValidator,
            ),
            const SizedBox(height: 14),
            _field(
              ctrl: _recPassConfirmCtrl,
              fn: _recPassConfirmFN,
              hint: 'Şifreyi onayla',
              icon: Icons.lock_outline_rounded,
              obscure: !_newPassVisible,
              action: TextInputAction.done,
              onSubmit: (_) => _handleUpdatePassword(),
              validator: (v) {
                if (v == null || v.isEmpty) return 'Onay gerekli';
                if (v != _recPassCtrl.text) return 'Şifreler eşleşmiyor';
                return null;
              },
            ),
            _inlineMsg(),
            const SizedBox(height: 20),
            _primaryButton(
                'Şifreyi Güncelle', _isLoading ? null : _handleUpdatePassword),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════
  // SHARED WIDGETS
  // ═══════════════════════════════════════════════

  Widget _backButton(VoidCallback onTap) {
    return Align(
      alignment: Alignment.centerLeft,
      child: IconButton(
        onPressed: onTap,
        icon: const Icon(Icons.arrow_back_rounded,
            color: Colors.white, size: 22),
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(),
      ),
    );
  }

  Widget _primaryButton(String label, VoidCallback? onPressed) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: Colors.black,
          disabledBackgroundColor: Colors.white.withValues(alpha: 0.3),
          elevation: 0,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        child: _isLoading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                    color: Colors.black, strokeWidth: 2.5))
            : Text(label,
                style: GoogleFonts.outfit(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: Colors.black,
                    letterSpacing: 0.3)),
      ),
    );
  }

  Widget _registerLink() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text('Hesabın yok mu? ',
            style: GoogleFonts.inter(
                fontSize: 14, color: Colors.white.withValues(alpha: 0.5))),
        GestureDetector(
          onTap: () {
            Navigator.of(context).pop();
            context.go(AppRoutes.registrationFlow);
          },
          child: Text('Kayıt Ol',
              style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  decoration: TextDecoration.underline,
                  decorationColor: Colors.white.withValues(alpha: 0.5))),
        ),
      ],
    );
  }

  Widget _inlineMsg() {
    final hasE = _errorMessage != null;
    final hasS = _successMessage != null;
    if (!hasE && !hasS) return const SizedBox.shrink();
    final isErr = hasE;
    final msg = isErr ? _errorMessage! : _successMessage!;
    final c = isErr ? AppColors.error : const Color(0xFF2ECC71);
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: c.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: c.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            Icon(isErr ? Icons.error_outline_rounded : Icons.check_circle_outline_rounded,
                color: c, size: 18),
            const SizedBox(width: 8),
            Expanded(
                child: Text(msg,
                    style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: c,
                        height: 1.4))),
          ],
        ),
      ),
    );
  }

  Widget _visibilityToggle(bool visible, VoidCallback onTap) {
    return IconButton(
      icon: Icon(
        visible ? Icons.visibility_off_rounded : Icons.visibility_rounded,
        color: Colors.white.withValues(alpha: 0.4),
        size: 20,
      ),
      onPressed: onTap,
    );
  }

  Widget _field({
    required TextEditingController ctrl,
    required FocusNode fn,
    required String hint,
    required IconData icon,
    bool obscure = false,
    TextInputType keyboard = TextInputType.text,
    TextInputAction action = TextInputAction.done,
    void Function(String)? onSubmit,
    Widget? suffix,
    String? Function(String?)? validator,
    List<TextInputFormatter>? inputFormatters,
  }) {
    return TextFormField(
      controller: ctrl,
      focusNode: fn,
      obscureText: obscure,
      keyboardType: keyboard,
      textInputAction: action,
      onFieldSubmitted: onSubmit,
      validator: validator,
      inputFormatters: inputFormatters,
      style: GoogleFonts.inter(fontSize: 15, color: Colors.white),
      cursorColor: AppColors.primary,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle:
            GoogleFonts.inter(fontSize: 15, color: Colors.white.withValues(alpha: 0.35)),
        prefixIcon:
            Icon(icon, color: Colors.white.withValues(alpha: 0.4), size: 20),
        suffixIcon: suffix,
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.07),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide:
                const BorderSide(color: AppColors.primary, width: 1.5)),
        errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide:
                const BorderSide(color: AppColors.error, width: 1)),
        focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide:
                const BorderSide(color: AppColors.error, width: 1.5)),
      ),
    );
  }

  // ═══════════════════════════════════════════════
  // VALIDATORS
  // ═══════════════════════════════════════════════

  String? _emailValidator(String? v) {
    if (v == null || v.isEmpty) return 'E-posta gerekli';
    if (!v.contains('@')) return 'Geçerli bir e-posta gir';
    return null;
  }

  String? _passValidator(String? v) {
    if (v == null || v.isEmpty) return 'Şifre gerekli';
    if (v.length < 6) return 'En az 6 karakter olmalı';
    return null;
  }

  // ═══════════════════════════════════════════════
  // ACTIONS
  // ═══════════════════════════════════════════════

  Future<void> _handleLogin() async {
    if (!_loginKey.currentState!.validate()) return;
    setState(() { _errorMessage = null; _successMessage = null; _isLoading = true; });
    FocusScope.of(context).unfocus();

    final success = await ref.read(authControllerProvider.notifier).signIn(
          email: _emailCtrl.text.trim(),
          password: _passCtrl.text,
        );
    if (!mounted) return;
    if (success) {
      Navigator.of(context).pop();
    } else {
      final s = ref.read(authControllerProvider);

      // ── SESSION GUARD: Pasif hesap ──
      if (s.errorMessage == 'ACCOUNT_DEACTIVATED') {
        setState(() => _isLoading = false);
        Navigator.of(context).pop(); // bottom sheet'i kapat
        _showDeactivatedDialog();
        return;
      }

      setState(() { _isLoading = false; _errorMessage = s.errorMessage ?? 'Bilinmeyen hata'; });
    }
  }

  Future<void> _handleSendRecoveryOTP() async {
    if (!_recEmailKey.currentState!.validate()) return;
    setState(() { _errorMessage = null; _successMessage = null; _isLoading = true; });
    FocusScope.of(context).unfocus();

    _recoveryEmail = _recEmailCtrl.text.trim();
    final error = await ref.read(authControllerProvider.notifier)
        .sendRecoveryOTP(email: _recoveryEmail);
    if (!mounted) return;
    setState(() => _isLoading = false);

    if (error == null) {
      _goTo(2);
    } else {
      setState(() => _errorMessage = error);
    }
  }

  Future<void> _handleVerifyRecoveryOTP() async {
    if (!_recOtpKey.currentState!.validate()) return;
    setState(() { _errorMessage = null; _successMessage = null; _isLoading = true; });
    FocusScope.of(context).unfocus();

    final error = await ref.read(authControllerProvider.notifier)
        .verifyRecoveryOTP(email: _recoveryEmail, token: _recOtpCtrl.text.trim());
    if (!mounted) return;
    setState(() => _isLoading = false);

    if (error == null) {
      _goTo(3);
    } else {
      setState(() => _errorMessage = error);
    }
  }

  Future<void> _handleUpdatePassword() async {
    if (!_recPassKey.currentState!.validate()) return;
    setState(() { _errorMessage = null; _successMessage = null; _isLoading = true; });
    FocusScope.of(context).unfocus();

    final error = await ref.read(authControllerProvider.notifier)
        .updatePassword(newPassword: _recPassCtrl.text);
    if (!mounted) return;

    if (error == null) {
      // Şifre güncellendi + otomatik giriş → sheet kapat
      Navigator.of(context).pop();
    } else {
      setState(() { _isLoading = false; _errorMessage = error; });
    }
  }

  // ═══════════════════════════════════════════════
  // HESAP PASİFE ALINDI DİYALOĞU — Premium
  // ═══════════════════════════════════════════════

  void _showDeactivatedDialog() {
    final ctx = context;
    // Dialog'u bottom sheet kapandıktan sonra göster
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      showCupertinoDialog(
        context: ctx,
        barrierDismissible: false,
        builder: (dialogCtx) => CupertinoAlertDialog(
          title: Text(
            'Üyelik Durumu',
            style: GoogleFonts.outfit(
              fontWeight: FontWeight.w700,
              fontSize: 17,
            ),
          ),
          content: Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              'Aktif bir üyeliğiniz bulunmamaktadır.\n\n'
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
              onPressed: () => Navigator.of(dialogCtx).pop(),
            ),
          ],
        ),
      );
    });
  }
}
