// ─────────────────────────────────────────────────────
// Just One+ — Cached Network Image Wrapper
// Tüm projede Image.network yerine kullanılır.
// Shimmer placeholder + hata durumu + ön bellek.
// ─────────────────────────────────────────────────────

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Projede tüm ağ görsellerini önbellekli gösteren widget.
///
/// [placeholder] varsayılan olarak koyu mod uyumlu `CupertinoActivityIndicator`
/// gösterir. [errorWidget] ise fitness ikonu gösterir.
class CachedImage extends StatelessWidget {
  final String imageUrl;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Widget? placeholder;
  final Widget? errorWidget;
  final BorderRadius? borderRadius;

  const CachedImage({
    super.key,
    required this.imageUrl,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.placeholder,
    this.errorWidget,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    // Bellek cache boyutunu widget boyutuna göre sınırla (OOM Fix)
    // 2x çarpan: Retina ekranlar için yeterli kalite.
    // Varsayılan: 300px — boyut belirtilmemişse güvenli üst sınır.
    // Guard: double.infinity geçildiğinde .toInt() crash olur — 600 üst sınır.
    final rawW = width ?? 300;
    final rawH = height ?? 300;
    final int cacheW = (rawW.isFinite ? rawW * 2 : 600).toInt();
    final int cacheH = (rawH.isFinite ? rawH * 2 : 600).toInt();

    final image = CachedNetworkImage(
      imageUrl: imageUrl,
      width: width,
      height: height,
      fit: fit,
      memCacheWidth: cacheW,
      memCacheHeight: cacheH,
      filterQuality: FilterQuality.medium,
      // ── Kırpışma önleme (Premium UX) ──
      fadeInDuration: Duration.zero,           // Anında göster, fade yok
      fadeOutDuration: Duration.zero,           // Eski resmi anında kaldır
      placeholderFadeInDuration: Duration.zero, // Placeholder fade yok
      useOldImageOnUrlChange: true,             // URL değişirse eski resmi tut
      placeholder: (_, __) =>
          placeholder ??
          Container(
            width: width,
            height: height,
            color: Colors.white.withValues(alpha: 0.03),
            child: const Center(
              child: CupertinoActivityIndicator(
                radius: 8,
                color: Colors.white24,
              ),
            ),
          ),
      errorWidget: (_, __, ___) =>
          errorWidget ??
          Container(
            width: width,
            height: height,
            color: Colors.white.withValues(alpha: 0.03),
            child: Icon(
              Icons.fitness_center_rounded,
              color: Colors.white.withValues(alpha: 0.15),
              size: (width ?? 40) * 0.4,
            ),
          ),
    );

    if (borderRadius != null) {
      return ClipRRect(
        borderRadius: borderRadius!,
        child: image,
      );
    }

    return image;
  }
}
