// ─────────────────────────────────────────────────────
// Just One+ — Neon Progress Bar Widget
// Kayıt akışının üstünde ince, parlayan (glow) efektli
// progress bar. Her adımda animasyonlu ilerleme.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';

/// Kayıt akışı için premium neon-glow progress bar.
///
/// Özellikler:
/// - İnce çizgi (3px yükseklik)
/// - Beyaz → Neon parıltı (glow) efekti
/// - `Curves.easeInOutExpo` animasyonlu ilerleme
/// - Tam genişlik, ekranın en üstünde konumlandırılır
class NeonProgressBar extends StatelessWidget {
  /// İlerleme oranı (0.0 — 1.0)
  final double progress;

  /// Animasyon süresi
  final Duration duration;

  const NeonProgressBar({
    super.key,
    required this.progress,
    this.duration = const Duration(milliseconds: 500),
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 3,
      width: double.infinity,
      child: Stack(
        children: [
          // ── Arka plan çizgisi (koyu) ──
          Container(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // ── Aktif ilerleme çizgisi (neon glow) ──
          AnimatedFractionallySizedBox(
            duration: duration,
            curve: Curves.easeInOutExpo,
            widthFactor: progress.clamp(0.0, 1.0),
            alignment: Alignment.centerLeft,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(2),
                color: Colors.white,
                boxShadow: [
                  // İç glow
                  BoxShadow(
                    color: Colors.white.withValues(alpha: 0.6),
                    blurRadius: 6,
                    spreadRadius: 0,
                  ),
                  // Dış glow
                  BoxShadow(
                    color: Colors.white.withValues(alpha: 0.3),
                    blurRadius: 12,
                    spreadRadius: 1,
                  ),
                  // Uzak glow
                  BoxShadow(
                    color: Colors.white.withValues(alpha: 0.1),
                    blurRadius: 20,
                    spreadRadius: 2,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// FractionallySizedBox'un animasyonlu versiyonu.
///
/// [widthFactor] değiştiğinde animasyonlu geçiş yapar.
class AnimatedFractionallySizedBox extends ImplicitlyAnimatedWidget {
  final double widthFactor;
  final AlignmentGeometry alignment;
  final Widget child;

  const AnimatedFractionallySizedBox({
    super.key,
    required super.duration,
    super.curve = Curves.easeInOutExpo,
    required this.widthFactor,
    required this.alignment,
    required this.child,
  });

  @override
  AnimatedWidgetBaseState<AnimatedFractionallySizedBox> createState() =>
      _AnimatedFractionallySizedBoxState();
}

class _AnimatedFractionallySizedBoxState
    extends AnimatedWidgetBaseState<AnimatedFractionallySizedBox> {
  Tween<double>? _widthFactor;

  @override
  void forEachTween(TweenVisitor<dynamic> visitor) {
    _widthFactor = visitor(
      _widthFactor,
      widget.widthFactor,
      (dynamic value) => Tween<double>(begin: value as double),
    ) as Tween<double>?;
  }

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      widthFactor: _widthFactor?.evaluate(animation) ?? widget.widthFactor,
      alignment: widget.alignment,
      child: widget.child,
    );
  }
}
