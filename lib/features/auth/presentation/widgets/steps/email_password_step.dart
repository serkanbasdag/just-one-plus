// ─────────────────────────────────────────────────────
// Just One+ — Adım 1: Email & Şifre (v7 — Production)
//
// MİMARİ:
// ✓ ConsumerStatefulWidget — Riverpod legal text cache
// ✓ AutomaticKeepAliveClientMixin — PageView state koruması
// ✓ Scroll kendi içinde (SingleChildScrollView burada)
// ✓ FocusNode yok — Flutter kendi yönetiyor
// ✓ Native keyboard izolasyonu (autocorrect/autofill kapalı)
// ✓ Veri parent'a SADECE getData() ile gider (buton tıklanınca)
// ✓ Parent'a sadece bool (valid/invalid) bildirilir
// ─────────────────────────────────────────────────────

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../../app/theme/app_colors.dart';
import '../../../../../shared/data/legal_repository.dart';
import '../../../../../shared/utils/legal_bottom_sheet.dart';

const _errorColor = Color(0xFFEF5350);
final _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

class EmailPasswordStep extends ConsumerStatefulWidget {
  final String? initialEmail;
  final ValueChanged<bool> onValidChanged;

  const EmailPasswordStep({
    super.key,
    this.initialEmail,
    required this.onValidChanged,
  });

  @override
  ConsumerState<EmailPasswordStep> createState() => EmailPasswordStepState();
}

class EmailPasswordStepState extends ConsumerState<EmailPasswordStep>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  late final TextEditingController _emailCtrl;
  late final TextEditingController _passCtrl;
  late final TextEditingController _confirmCtrl;

  bool _passVisible = false;
  bool _confirmVisible = false;
  bool _kvkkOk = false;
  bool _commsOk = false;
  bool _emailTouched = false;
  bool _confirmTouched = false;
  bool _lastValid = false;

  // ── Legal text link tap recognizers ──
  late final TapGestureRecognizer _sozlesmeTap;
  late final TapGestureRecognizer _aydinlatmaTap;
  late final TapGestureRecognizer _rizaTap;

  @override
  void initState() {
    super.initState();
    _emailCtrl = TextEditingController(text: widget.initialEmail ?? '');
    _passCtrl = TextEditingController();
    _confirmCtrl = TextEditingController();

    _sozlesmeTap = TapGestureRecognizer()
      ..onTap = () => _openLegalText(LegalDocType.termsOfService);
    _aydinlatmaTap = TapGestureRecognizer()
      ..onTap = () => _openLegalText(LegalDocType.privacyPolicy);
    _rizaTap = TapGestureRecognizer()
      ..onTap = () => _openLegalText(LegalDocType.explicitConsent);
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    _sozlesmeTap.dispose();
    _aydinlatmaTap.dispose();
    _rizaTap.dispose();
    super.dispose();
  }

  /// Yasal metni bottom sheet olarak açar.
  void _openLegalText(String documentType) {
    showLegalBottomSheet(
      context: context,
      ref: ref,
      documentType: documentType,
    );
  }

  /// Parent bunu çağırır — buton tıklandığında.
  ({String email, String password}) getData() {
    return (email: _emailCtrl.text.trim(), password: _passCtrl.text);
  }

  // ═══════════════════════════════════════════════════
  // Validasyon — saf, yan etki yok
  // ═══════════════════════════════════════════════════

  bool _isValid() {
    return _emailRegex.hasMatch(_emailCtrl.text.trim()) &&
        _passCtrl.text.length >= 6 &&
        _passCtrl.text == _confirmCtrl.text &&
        _confirmCtrl.text.isNotEmpty &&
        _kvkkOk &&
        _commsOk;
  }

  void _checkValidity() {
    final v = _isValid();
    if (v != _lastValid) {
      _lastValid = v;
      widget.onValidChanged(v);
    }
  }

  String? get _emailErr {
    if (!_emailTouched) return null;
    final e = _emailCtrl.text.trim();
    if (e.isEmpty) return 'E-posta adresi gerekli';
    if (!_emailRegex.hasMatch(e)) return 'Geçerli bir e-posta gir';
    return null;
  }

  String? get _confirmErr {
    if (!_confirmTouched) return null;
    if (_confirmCtrl.text.isEmpty) return null;
    if (_passCtrl.text != _confirmCtrl.text) return 'Şifreler eşleşmiyor';
    return null;
  }

  // ═══════════════════════════════════════════════════
  // Build — scroll kendi içinde
  // ═══════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return SingleChildScrollView(
      // ── Keyboard scroll ──
      // resizeToAvoidBottomInset: true olduğu için Scaffold body
      // küçülür, SingleChildScrollView otomatik scroll yapar.
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 40),

          Text(
            'Hesabını Oluştur',
            style: GoogleFonts.outfit(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Kişisel antrenman yolculuğun burada başlıyor.',
            style: GoogleFonts.inter(
              fontSize: 15,
              color: Colors.white.withValues(alpha: 0.6),
              height: 1.5,
            ),
          ),
          const SizedBox(height: 36),

          // ── Email ──
          _buildField(
            ctrl: _emailCtrl,
            hint: 'E-posta adresin',
            icon: Icons.mail_outline_rounded,
            keyboard: TextInputType.emailAddress,
            action: TextInputAction.next,
            error: _emailErr,
            onChanged: (_) => _checkValidity(),
            onFieldSubmitted: (_) {
              if (!_emailTouched) {
                _emailTouched = true;
                setState(() {});
              }
            },
          ),
          const SizedBox(height: 16),

          // ── Şifre ──
          _buildField(
            ctrl: _passCtrl,
            hint: 'Şifre (min. 6 karakter)',
            icon: Icons.lock_outline_rounded,
            obscure: !_passVisible,
            action: TextInputAction.next,
            onChanged: (_) => _checkValidity(),
            suffix: _eyeBtn(
              visible: _passVisible,
              onTap: () => setState(() => _passVisible = !_passVisible),
            ),
          ),
          const SizedBox(height: 16),

          // ── Şifre Tekrar ──
          _buildField(
            ctrl: _confirmCtrl,
            hint: 'Şifre tekrar',
            icon: Icons.lock_outline_rounded,
            obscure: !_confirmVisible,
            action: TextInputAction.done,
            error: _confirmErr,
            onChanged: (_) => _checkValidity(),
            onFieldSubmitted: (_) {
              if (!_confirmTouched) {
                _confirmTouched = true;
                setState(() {});
              }
            },
            suffix: _eyeBtn(
              visible: _confirmVisible,
              onTap: () => setState(() => _confirmVisible = !_confirmVisible),
            ),
          ),

          const SizedBox(height: 28),

          // ── KVKK Checkbox ──
          _buildCheck(
            value: _kvkkOk,
            onTap: () {
              setState(() => _kvkkOk = !_kvkkOk);
              _checkValidity();
            },
            child: _kvkkLabel(),
          ),

          const SizedBox(height: 14),

          // ── İletişim İzni Checkbox ──
          _buildCheck(
            value: _commsOk,
            onTap: () {
              setState(() => _commsOk = !_commsOk);
              _checkValidity();
            },
            child: _commsLabel(),
          ),

          // Klavye açıldığında altta yeterli boşluk
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // Alt Widget'lar
  // ═══════════════════════════════════════════════════

  Widget _eyeBtn({required bool visible, required VoidCallback onTap}) {
    return IconButton(
      icon: Icon(
        visible ? Icons.visibility_off_rounded : Icons.visibility_rounded,
        color: Colors.white.withValues(alpha: 0.4),
        size: 20,
      ),
      onPressed: onTap,
    );
  }

  Widget _buildCheck({
    required bool value,
    required VoidCallback onTap,
    required Widget child,
  }) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeInOut,
            width: 22,
            height: 22,
            margin: const EdgeInsets.only(top: 1, right: 12),
            decoration: BoxDecoration(
              color: value
                  ? AppColors.primary
                  : Colors.white.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: value
                    ? AppColors.primary
                    : Colors.white.withValues(alpha: 0.2),
                width: 1.5,
              ),
            ),
            child: value
                ? const Icon(Icons.check_rounded, color: Colors.white, size: 16)
                : null,
          ),
          Expanded(child: child),
        ],
      ),
    );
  }

  Widget _kvkkLabel() {
    final linkStyle = TextStyle(
      color: Colors.white,
      fontWeight: FontWeight.w600,
      decoration: TextDecoration.underline,
      decorationColor: Colors.white.withValues(alpha: 0.4),
    );

    return RichText(
      text: TextSpan(
        style: GoogleFonts.inter(
          fontSize: 13,
          color: Colors.white.withValues(alpha: 0.6),
          height: 1.4,
        ),
        children: [
          TextSpan(
            text: 'Kullanıcı Sözleşmesi',
            style: linkStyle,
            recognizer: _sozlesmeTap,
          ),
          const TextSpan(text: '\'ni ve '),
          TextSpan(
            text: 'KVKK Aydınlatma Metni',
            style: linkStyle,
            recognizer: _aydinlatmaTap,
          ),
          const TextSpan(
              text: '\'ni okudum, anladım ve kabul ediyorum.'),
        ],
      ),
    );
  }

  Widget _commsLabel() {
    return RichText(
      text: TextSpan(
        style: GoogleFonts.inter(
          fontSize: 13,
          color: Colors.white.withValues(alpha: 0.6),
          height: 1.4,
        ),
        children: [
          TextSpan(
            text: 'Açık Rıza Metni',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              decoration: TextDecoration.underline,
              decorationColor: Colors.white.withValues(alpha: 0.4),
            ),
            recognizer: _rizaTap,
          ),
          const TextSpan(
            text:
                ' kapsamında kişisel ve sağlık verilerimin işlenmesine ve yurt dışına aktarılmasına izin veriyorum.',
          ),
        ],
      ),
    );
  }

  Widget _buildField({
    required TextEditingController ctrl,
    required String hint,
    required IconData icon,
    bool obscure = false,
    TextInputType keyboard = TextInputType.text,
    TextInputAction action = TextInputAction.next,
    Widget? suffix,
    String? error,
    ValueChanged<String>? onChanged,
    ValueChanged<String>? onFieldSubmitted,
  }) {
    final hasErr = error != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          controller: ctrl,
          obscureText: obscure,
          keyboardType: keyboard,
          textInputAction: action,
          onChanged: onChanged,
          onFieldSubmitted: onFieldSubmitted,
          // ── Native keyboard izolasyonu ──
          autocorrect: false,
          enableSuggestions: false,
          enableIMEPersonalizedLearning: false,
          // ── FocusNode YOK — Flutter kendi yönetiyor ──
          style: GoogleFonts.inter(fontSize: 15, color: Colors.white),
          cursorColor: AppColors.primary,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: GoogleFonts.inter(
              fontSize: 15,
              color: Colors.white.withValues(alpha: 0.35),
            ),
            prefixIcon: Icon(icon,
                color: Colors.white.withValues(alpha: 0.4), size: 20),
            suffixIcon: suffix,
            filled: true,
            fillColor: Colors.white.withValues(alpha: 0.07),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: hasErr
                  ? BorderSide(
                      color: _errorColor.withValues(alpha: 0.8), width: 1)
                  : BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: hasErr
                  ? BorderSide(
                      color: _errorColor.withValues(alpha: 0.8), width: 1.5)
                  : const BorderSide(color: AppColors.primary, width: 1.5),
            ),
          ),
        ),
        if (hasErr) ...[
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(left: 16),
            child: Text(
              error,
              style: GoogleFonts.inter(
                fontSize: 12,
                color: _errorColor.withValues(alpha: 0.85),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
