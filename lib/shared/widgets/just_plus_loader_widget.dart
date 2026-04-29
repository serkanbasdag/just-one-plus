// ─────────────────────────────────────────────────────
// Just One+ — Global Lottie Loader Widget
// Premium glassmorphism yükleme animasyonu —
// Arka planı flulaştıran, karartan ve merkezde
// Lottie animasyonu oynatan tam ekran overlay.
// ─────────────────────────────────────────────────────

import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

/// Premium Lottie loader widget'ı — Glassmorphism efektli.
///
/// Tüm async yükleme durumlarında (`AsyncValue.when(loading: ...)`)
/// `CircularProgressIndicator` yerine kullanılır.
///
/// ```dart
/// loading: () => const JustPlusLoaderWidget(),
/// loading: () => const JustPlusLoaderWidget(size: 100),
/// ```
class JustPlusLoaderWidget extends StatelessWidget {
  /// Lottie animasyon boyutu (genişlik & yükseklik).
  final double size;

  const JustPlusLoaderWidget({
    super.key,
    this.size = 150,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // ── Katman 1: Apple-tarzı derin bulanıklık (Backdrop Blur) ──
        Positioned.fill(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10.0, sigmaY: 10.0),
            child: const SizedBox.expand(),
          ),
        ),

        // ── Katman 2: Şık karartı overlay ──
        Positioned.fill(
          child: Container(
            color: Colors.black.withOpacity(0.6),
          ),
        ),

        // ── Katman 3: Merkezde Lottie animasyonu (explicit boyut) ──
        Center(
          child: SizedBox(
            width: size,
            height: size,
            child: Lottie.asset(
              'assets/animations/just_plus_loader.json',
              fit: BoxFit.contain,
              repeat: true,
              animate: true,
            ),
          ),
        ),
      ],
    );
  }
}
