// ─────────────────────────────────────────────────────
// Just One+ — Global Native GIF Loader Widget
// Premium glassmorphism yükleme animasyonu —
// Arka planı flulaştıran, karartan ve merkezde
// native GIF animasyonu oynatan tam ekran overlay.
// ─────────────────────────────────────────────────────

import 'dart:ui';

import 'package:flutter/material.dart';
/// Premium native GIF loader widget'ı — Glassmorphism efektli.
///
/// Tüm async yükleme durumlarında (`AsyncValue.when(loading: ...)`)
/// `CircularProgressIndicator` yerine kullanılır.
///
/// ```dart
/// loading: () => const JustPlusLoaderWidget(),
/// loading: () => const JustPlusLoaderWidget(size: 100),
/// ```
class JustPlusLoaderWidget extends StatelessWidget {
  /// GIF animasyon boyutu (genişlik & yükseklik).
  final double size;

  const JustPlusLoaderWidget({
    super.key,
    this.size = 350,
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

        // ── Katman 3: Merkezde native GIF animasyonu (3x büyük) ──
        Center(
          child: SizedBox(
            width: size,
            height: size,
            child: Image.asset(
              'assets/animations/just_plus_loader.gif',
              width: size,
              height: size,
              fit: BoxFit.contain,
              gaplessPlayback: true,
            ),
          ),
        ),
      ],
    );
  }
}
