// ─────────────────────────────────────────────────────
// Just One+ — Global Lottie Loader Widget
// Premium yükleme animasyonu — transparan arka plan,
// döngü modunda çalışan Lottie JSON animasyonu.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

/// Premium Lottie loader widget'ı.
///
/// Tüm async yükleme durumlarında (`AsyncValue.when(loading: ...)`)
/// `CircularProgressIndicator` yerine kullanılır.
///
/// ```dart
/// loading: () => const JustPlusLoaderWidget(),
/// loading: () => const JustPlusLoaderWidget(size: 80),
/// ```
class JustPlusLoaderWidget extends StatelessWidget {
  /// Animasyon boyutu (genişlik & yükseklik).
  final double size;

  const JustPlusLoaderWidget({
    super.key,
    this.size = 120,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox(
        width: size,
        height: size,
        child: Lottie.asset(
          'assets/animations/just_plus_loader.json',
          fit: BoxFit.contain,
          repeat: true, // Sonsuz döngü
          animate: true,
          // Arka plan zaten transparan — Lottie JSON'dan geliyor
        ),
      ),
    );
  }
}
