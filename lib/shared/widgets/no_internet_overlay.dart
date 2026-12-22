// ─────────────────────────────────────────────────────
// Just One+ — No Internet Overlay (Hard Block)
// İnternet bağlantısı koptuğunda uygulamanın tamamını
// bloke eden tam ekran Glassmorphism overlay.
//
// Konumlandırma: MaterialApp.builder → Stack'in en üstü.
// Bu sayede her sayfada otomatik çalışır.
//
// Premium UX Akışı:
//  1. Bağlantı kopar → Overlay fade-in ile görünür
//     (BackdropFilter + koyu katman — buzlu cam efekti)
//  2. Kullanıcı arka planı bulanık görerek app'in
//     hala arkada durduğunu hisseder
//  3. "Yeniden Dene" butonu → Scale animasyonu +
//     Loading state + Haptic feedback
//  4. Bağlantı gelir → Overlay fade-out ile kaybolur
// ─────────────────────────────────────────────────────

import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/services/connectivity_provider.dart';

/// Tam ekran "İnternet Bağlantısı Yok" overlay'ı.
///
/// [connectivityStatusProvider] dinleyerek bağlantı durumuna
/// göre otomatik görünür/gizlenir. Tıklamaları tamamen engeller.
///
/// `app.dart`'taki `MaterialApp.builder` içinde kullanılır:
/// ```dart
/// builder: (context, child) {
///   return Stack(children: [
///     child ?? const SizedBox.shrink(),
///     const NoInternetOverlay(),
///   ]);
/// }
/// ```
class NoInternetOverlay extends ConsumerWidget {
  const NoInternetOverlay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final connectivityState = ref.watch(connectivityStatusProvider);

    // Bağlantı durumunu çöz:
    // - loading → overlay gösterme (ilk açılış)
    // - error → offline kabul et (güvenli taraf)
    // - data: true → online, data: false → offline
    final bool showOverlay = connectivityState.when(
      data: (isOnline) => !isOnline,
      loading: () => false,
      error: (_, __) => true,
    );

    // AnimatedSwitcher ile yumuşak fade in/out
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: showOverlay
          ? const _NoInternetContent(key: ValueKey('no-internet'))
          : const SizedBox.shrink(key: ValueKey('connected')),
    );
  }
}

// ─────────────────────────────────────────────────────
// OVERLAY İÇERİĞİ — Glassmorphism + Premium Buton
// ─────────────────────────────────────────────────────

/// Overlay'ın görsel içeriği — ayrı widget olarak çıkarıldı
/// AnimatedSwitcher'ın key bazlı animasyonu düzgün çalışsın diye.
class _NoInternetContent extends StatelessWidget {
  const _NoInternetContent({super.key});

  @override
  Widget build(BuildContext context) {
    return AbsorbPointer(
      absorbing: true,
      child: Material(
        type: MaterialType.transparency,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // ── Katman 1: Glassmorphism — Buzlu cam efekti ──
            BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
              child: Container(
                color: Colors.black.withValues(alpha: 0.75),
              ),
            ),

            // ── Katman 2: İçerik ──
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // ── WiFi Off İkonu — Sade, havada duran ──
                    const Icon(
                      Icons.wifi_off_rounded,
                      size: 64,
                      color: Color(0xB3FFFFFF), // white70
                    ),

                    const SizedBox(height: 32),

                    // ── Başlık ──
                    Text(
                      'İnternet Bağlantısı Yok',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.outfit(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        letterSpacing: -0.3,
                      ),
                    ),

                    const SizedBox(height: 12),

                    // ── Açıklama ──
                    Text(
                      'Devam etmek için internet bağlantınızı\nkontrol edin.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        fontSize: 15,
                        fontWeight: FontWeight.w400,
                        color: const Color(0xB3FFFFFF), // white70
                        height: 1.5,
                      ),
                    ),

                    const SizedBox(height: 48),

                    // ── Premium Yeniden Dene Butonu ──
                    const _PremiumRetryButton(),

                    const SizedBox(height: 24),

                    // ── Alt bilgi notu ──
                    Text(
                      'Bağlantı sağlandığında otomatik devam edilir.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        color: const Color(0x66FFFFFF), // white40
                      ),
                    ),
                  ],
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
// PREMIUM RETRY BUTTON — Scale + Loading + Haptic
// ─────────────────────────────────────────────────────

/// Premium "Yeniden Dene" butonu.
///
/// Özellikler:
/// - Beyaz arka plan, siyah metin (yüksek kontrast)
/// - Press → Scale 0.95 animasyonu (tactile feedback)
/// - Loading state: "Bağlanılıyor..." + spinner
/// - Hata dönüşü: Haptic heavyImpact + idle'a geri dönüş
class _PremiumRetryButton extends ConsumerStatefulWidget {
  const _PremiumRetryButton();

  @override
  ConsumerState<_PremiumRetryButton> createState() =>
      _PremiumRetryButtonState();
}

class _PremiumRetryButtonState extends ConsumerState<_PremiumRetryButton>
    with SingleTickerProviderStateMixin {
  bool _isLoading = false;

  // ── Scale animasyonu ──
  late final AnimationController _scaleController;
  late final Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _scaleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
      lowerBound: 0.0,
      upperBound: 1.0,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.95).animate(
      CurvedAnimation(parent: _scaleController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _scaleController.dispose();
    super.dispose();
  }

  /// Butona basıldığında → scale down
  void _onTapDown(TapDownDetails _) {
    if (!_isLoading) _scaleController.forward();
  }

  /// Parmak kalktığında → scale up (tıklama iptal)
  void _onTapUp(TapUpDetails _) {
    if (!_isLoading) _scaleController.reverse();
  }

  /// Parmak sürüklenerek çıktığında → scale up
  void _onTapCancel() {
    if (!_isLoading) _scaleController.reverse();
  }

  /// Retry tetikleme — loading state + haptic feedback
  Future<void> _onRetry() async {
    if (_isLoading) return;

    setState(() => _isLoading = true);
    _scaleController.reverse();

    // Hafif tıklama hissi
    HapticFeedback.lightImpact();

    // Bağlantıyı kontrol et
    await ref.read(connectivityStatusProvider.notifier).retryConnection();

    // Küçük gecikme — UX: kullanıcı "kontrol ediliyor" hissini yaşasın
    await Future.delayed(const Duration(milliseconds: 300));

    // Hala offline mıyız?
    if (!mounted) return;
    final stillOffline = ref.read(connectivityStatusProvider).whenOrNull(
          data: (online) => !online,
        ) ??
        true;

    if (stillOffline) {
      // ── Hata dönüşü: Güçlü titreşim ──
      HapticFeedback.heavyImpact();
    }

    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: _onTapCancel,
      onTap: _onRetry,
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
          width: 220,
          height: 52,
          decoration: BoxDecoration(
            color: _isLoading
                ? const Color(0xFFE0E0E0) // Hafif grimsiye geçiş
                : Colors.white,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: Colors.white.withValues(alpha: 0.08),
                blurRadius: 20,
                spreadRadius: 0,
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // ── Loading Spinner ──
              if (_isLoading) ...[
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.black54,
                  ),
                ),
                const SizedBox(width: 10),
              ],

              // ── Buton Metni ──
              Text(
                _isLoading ? 'Bağlanılıyor...' : 'Yeniden Dene',
                style: GoogleFonts.outfit(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.black,
                  letterSpacing: 0.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
