// ─────────────────────────────────────────────────────
// Just One+ — Global Native GIF Loader Widget
// Premium glassmorphism yükleme animasyonu —
// Siyah arka plan üzerinde merkezde native GIF animasyonu.
// BackdropFilter KALDIRILDI — raster thread çakışmasını
// ve GIF kasıntısını önlemek için.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';

/// Premium native GIF loader widget'ı.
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
    this.size = 200,
  });

  @override
  Widget build(BuildContext context) {
    // Sade ve performanslı: Siyah zemin + merkez GIF.
    // BackdropFilter ve ImageFilter.blur KALDIRILDI.
    // Neden: BackdropFilter raster thread'de GPU shader kullanır.
    //        GIF decode da raster thread'de çalışır.
    //        İkisi çakışınca GIF kare kare takılıyor (jank).
    return Container(
      color: Colors.black,
      child: Center(
        child: Image.asset(
          'assets/animations/just_plus_loader.gif',
          width: size,
          height: size,
          fit: BoxFit.contain,
          gaplessPlayback: true,
        ),
      ),
    );
  }
}
