// ─────────────────────────────────────────────────────
// Just One+ — OTP Verification Page (v2 — Focus Fix)
//
// MİMARİ:
// ✓ Tek TextField + hidden input — klavye ASLA düşmez
// ✓ FocusNode TEK — kutucuklar arası geçişte focus kaybı yok
// ✓ Backspace → RawKeyboardListener ile yakalanır
// ✓ Paste desteği — 8 haneyi otomatik dağıtır
// ─────────────────────────────────────────────────────

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/theme/app_colors.dart';
import '../providers/auth_provider.dart';

/// OTP hane sayısı — Supabase 8 haneli kod gönderir.
const int _otpLength = 8;

/// 8 haneli OTP doğrulama sayfası.
/// TEK gizli TextField + görsel kutucuklar — klavye asla düşmez.
class OtpVerificationPage extends ConsumerStatefulWidget {
  final String email;
  final VoidCallback onVerified;

  const OtpVerificationPage({
    super.key,
    required this.email,
    required this.onVerified,
  });

  @override
  ConsumerState<OtpVerificationPage> createState() =>
      _OtpVerificationPageState();
}

class _OtpVerificationPageState extends ConsumerState<OtpVerificationPage> {
  // ── TEK controller + TEK focusNode ──
  // 8 ayrı FocusNode yerine tek bir hidden TextField kullanıyoruz.
  // Bu sayede kutucuklar arası geçişte focus kaybı IMKANSIZ.
  late final TextEditingController _otpController;
  late final FocusNode _otpFocusNode;

  Timer? _resendTimer;
  int _resendCountdown = 60;
  bool _canResend = false;
  bool _isVerifying = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _otpController = TextEditingController();
    _otpFocusNode = FocusNode();
    _startResendTimer();

    // İlk frame'de klavyeyi aç
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _otpFocusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _otpController.dispose();
    _otpFocusNode.dispose();
    _resendTimer?.cancel();
    super.dispose();
  }

  void _startResendTimer() {
    _resendCountdown = 60;
    _canResend = false;
    _resendTimer?.cancel();
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        _resendCountdown--;
        if (_resendCountdown <= 0) {
          _canResend = true;
          timer.cancel();
        }
      });
    });
  }

  /// Tek TextField'in onChanged'i — her karakter girişinde çağrılır.
  void _onOtpChanged(String value) {
    // Sadece rakamları al
    final digits = value.replaceAll(RegExp(r'[^0-9]'), '');

    // 8 karakteri aşmasını engelle
    if (digits.length > _otpLength) {
      _otpController.text = digits.substring(0, _otpLength);
      _otpController.selection = TextSelection.fromPosition(
        const TextPosition(offset: _otpLength),
      );
      return;
    }

    if (digits != value) {
      _otpController.text = digits;
      _otpController.selection = TextSelection.fromPosition(
        TextPosition(offset: digits.length),
      );
    }

    // Haptic feedback
    if (digits.isNotEmpty) {
      HapticFeedback.selectionClick();
    }

    setState(() {}); // Kutucukları güncelle

    // 8 hane tamamlandı → otomatik doğrula
    if (digits.length == _otpLength) {
      _otpFocusNode.unfocus();
      _verifyOTP();
    }
  }

  /// OTP kodu doğrula.
  Future<void> _verifyOTP() async {
    final code = _otpController.text.trim();
    if (code.length != _otpLength) return;

    setState(() {
      _isVerifying = true;
      _errorMessage = null;
    });

    try {
      await ref.read(authControllerProvider.notifier).verifyOTP(
            email: widget.email,
            token: code,
          );

      final authState = ref.read(authControllerProvider);
      if (authState.status == AuthStatus.otpVerified) {
        if (mounted) {
          HapticFeedback.heavyImpact();
          widget.onVerified();
        }
      } else if (authState.status == AuthStatus.error) {
        setState(() {
          _errorMessage = authState.errorMessage ?? 'Geçersiz kod.';
          _isVerifying = false;
        });
        HapticFeedback.heavyImpact();
        _clearAll();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Doğrulama başarısız oldu.';
          _isVerifying = false;
        });
        _clearAll();
      }
    }
  }

  /// Temizle ve tekrar odakla.
  void _clearAll() {
    _otpController.clear();
    _otpFocusNode.requestFocus();
  }

  /// OTP yeniden gönder.
  Future<void> _resendOTP() async {
    if (!_canResend) return;
    await ref
        .read(authControllerProvider.notifier)
        .resendOTP(email: widget.email);
    _startResendTimer();
    HapticFeedback.lightImpact();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    const horizontalPadding = 24.0;
    const totalSpacing = 6.0 * (_otpLength - 1);
    final availableWidth =
        screenWidth - (horizontalPadding * 2) - totalSpacing;
    final boxWidth = (availableWidth / _otpLength).clamp(34.0, 44.0);
    final currentText = _otpController.text;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: horizontalPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 40),

          // ── Başlık ──
          Text(
            'Doğrulama Kodu',
            style: GoogleFonts.outfit(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 12),

          // ── Açıklama ──
          RichText(
            text: TextSpan(
              style: GoogleFonts.inter(
                fontSize: 15,
                color: Colors.white.withValues(alpha: 0.6),
                height: 1.5,
              ),
              children: [
                const TextSpan(text: '8 haneli doğrulama kodunu '),
                TextSpan(
                  text: widget.email,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const TextSpan(text: ' adresine gönderdik.'),
              ],
            ),
          ),
          const SizedBox(height: 36),

          // ── OTP Kutucukları (Görsel) + Gizli TextField ──
          GestureDetector(
            onTap: () => _otpFocusNode.requestFocus(),
            child: Stack(
              children: [
                // ── Görsel Kutucuklar ──
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(_otpLength, (index) {
                    final isFilled = index < currentText.length;
                    final isCurrent = index == currentText.length;
                    final digit = isFilled ? currentText[index] : '';

                    return Padding(
                      padding: EdgeInsets.only(
                        right: index < _otpLength - 1 ? 6 : 0,
                      ),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        curve: Curves.easeOut,
                        width: boxWidth,
                        height: 52,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.07),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isCurrent && _otpFocusNode.hasFocus
                                ? AppColors.primary
                                : isFilled
                                    ? Colors.white.withValues(alpha: 0.3)
                                    : Colors.transparent,
                            width: isCurrent ? 1.5 : 1,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            digit,
                            style: GoogleFonts.outfit(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),

                // ── Gizli TextField — tüm klavye input'unu yakalar ──
                Positioned.fill(
                  child: Opacity(
                    opacity: 0,
                    child: TextField(
                      controller: _otpController,
                      focusNode: _otpFocusNode,
                      keyboardType: TextInputType.number,
                      maxLength: _otpLength,
                      onChanged: _onOtpChanged,
                      autocorrect: false,
                      enableSuggestions: false,
                      enableIMEPersonalizedLearning: false,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(_otpLength),
                      ],
                      decoration: const InputDecoration(
                        counterText: '',
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ── Hata Mesajı ──
          if (_errorMessage != null) ...[
            const SizedBox(height: 16),
            Text(
              _errorMessage!,
              style: GoogleFonts.inter(
                fontSize: 13,
                color: AppColors.error,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],

          const SizedBox(height: 32),

          // ── Yeniden Gönder ──
          Center(
            child: _canResend
                ? TextButton(
                    onPressed: _resendOTP,
                    child: Text(
                      'Kodu Yeniden Gönder',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  )
                : Text(
                    'Yeniden gönder (${_resendCountdown}s)',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      color: Colors.white.withValues(alpha: 0.4),
                    ),
                  ),
          ),

          // ── Loading Indicator ──
          if (_isVerifying) ...[
            const SizedBox(height: 24),
            const Center(
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              ),
            ),
          ],

          const SizedBox(height: 40),
        ],
      ),
    );
  }
}
