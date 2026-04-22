// ─────────────────────────────────────────────────────
// Just One+ — Premium Radial Menu
// SVG logo FAB + spring-animated arc menü.
// Renk paleti: Pure Black, Pure White, Silver (#C0C0C0).
// ─────────────────────────────────────────────────────

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';

/// Radial menü item verisi.
class _RadialMenuItem {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  const _RadialMenuItem({
    required this.icon,
    required this.label,
    this.onTap,
  });
}

/// Premium Radial Menu — SVG logolu FAB.
/// Tıklandığında 3 buton yarım ay (arc) şeklinde spring animasyonuyla açılır.
/// Logo → X ikonu yumuşak geçiş (AnimatedSwitcher).
class PremiumRadialMenu extends StatefulWidget {
  const PremiumRadialMenu({super.key});

  @override
  State<PremiumRadialMenu> createState() => _PremiumRadialMenuState();
}

class _PremiumRadialMenuState extends State<PremiumRadialMenu>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _expandAnimation;
  late Animation<double> _fadeAnimation;

  bool _isOpen = false;
  OverlayEntry? _overlayEntry;

  /// Menü öğeleri — 3 adet.
  late final List<_RadialMenuItem> _items = [
    const _RadialMenuItem(icon: Icons.qr_code_scanner_rounded, label: 'QR Giriş'),
    _RadialMenuItem(
      icon: Icons.straighten_rounded,
      label: 'Ölçüm Ekle',
      onTap: () => context.push('/measurements/add'),
    ),
    _RadialMenuItem(
      icon: Icons.water_drop_rounded,
      label: 'Su Ekle',
      onTap: () => context.push('/water'),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );

    // Spring physics hissi için eğri — scale/position için (overshoot OK)
    _expandAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.elasticOut,
      reverseCurve: Curves.easeInBack,
    );

    // Opacity için güvenli eğri — asla 0..1 aralığını aşmaz
    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
      reverseCurve: Curves.easeIn,
    );
  }

  @override
  void dispose() {
    _removeOverlay();
    _controller.dispose();
    super.dispose();
  }

  void _toggle() {
    if (_isOpen) {
      _close();
    } else {
      _open();
    }
  }

  void _open() {
    setState(() => _isOpen = true);
    _showOverlay();
    _controller.forward();
  }

  void _close() {
    setState(() => _isOpen = false);
    _controller.reverse().then((_) {
      _removeOverlay();
    });
  }

  void _showOverlay() {
    _removeOverlay();
    _overlayEntry = OverlayEntry(
      builder: (context) => _buildOverlay(),
    );
    Overlay.of(context).insert(_overlayEntry!);
  }

  void _removeOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 62,
      height: 62,
      child: FloatingActionButton(
        onPressed: _toggle,
        elevation: 0,
        highlightElevation: 0,
        backgroundColor: AppColors.background,
        shape: CircleBorder(
          side: BorderSide(
            color: AppColors.primary.withOpacity(0.4),
            width: 1,
          ),
        ),
        // ── Logo ↔ X geçişi (AnimatedSwitcher) ──
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          switchInCurve: Curves.easeInOut,
          switchOutCurve: Curves.easeInOut,
          transitionBuilder: (child, animation) {
            return FadeTransition(
              opacity: animation,
              child: ScaleTransition(scale: animation, child: child),
            );
          },
          child: _isOpen
              ? const Icon(
                  Icons.close_rounded,
                  key: ValueKey('close'),
                  color: Colors.white,
                  size: 26,
                )
              : Transform.scale(
                  key: const ValueKey('logo'),
                  scale: 1.8,
                  child: SvgPicture.asset(
                    'assets/images/logo.svg',
                    colorFilter: const ColorFilter.mode(
                      Colors.white,
                      BlendMode.srcIn,
                    ),
                    height: 24,
                  ),
                ),
        ),
      ),
    );
  }

  /// Overlay: karartma + arc butonları.
  Widget _buildOverlay() {
    return AnimatedBuilder(
      animation: _expandAnimation,
      builder: (context, _) {
        return Stack(
          children: [
            // ── Karartma katmanı ──
            Positioned.fill(
              child: GestureDetector(
                onTap: _close,
                child: Container(
                  color: Colors.black.withOpacity(0.7 * _fadeAnimation.value),
                ),
              ),
            ),

            // ── Radial butonlar ──
            ..._buildRadialButtons(),
          ],
        );
      },
    );
  }

  /// Yarım ay (arc) şeklinde butonları konumlandır.
  List<Widget> _buildRadialButtons() {
    final screenSize = MediaQuery.of(context).size;
    // FAB'ın merkez konumu (centerDocked)
    final centerX = screenSize.width / 2;
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    // BottomAppBar yüksekliğini hesaba kat
    final centerY = screenSize.height - 56 - bottomPadding - 14;
    const radius = 110.0;

    // Yarım ay açıları: sol üst → orta üst → sağ üst
    // -150° → -90° → -30° (derece olarak)
    final angles = [
      -150.0 * (math.pi / 180), // sol üst
      -90.0 * (math.pi / 180),  // tam üst
      -30.0 * (math.pi / 180),  // sağ üst
    ];

    return List.generate(_items.length, (index) {
      final angle = angles[index];
      final progress = _expandAnimation.value;

      final x = centerX + radius * math.cos(angle) * progress - 28;
      final y = centerY + radius * math.sin(angle) * progress - 28;

      final fadeProgress = _fadeAnimation.value;

      return Positioned(
        left: x,
        top: y,
        child: Transform.scale(
          scale: progress.clamp(0.0, 1.5),
          child: Opacity(
            opacity: fadeProgress.clamp(0.0, 1.0),
            child: _buildRadialButton(_items[index]),
          ),
        ),
      );
    });
  }

  /// Tek bir radial buton widget'ı.
  Widget _buildRadialButton(_RadialMenuItem item) {
    return GestureDetector(
      onTap: () {
        _close();
        item.onTap?.call();
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppColors.surface, // #0C0C0C
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.primary.withOpacity(0.25),
                width: 1,
              ),
            ),
            child: Icon(
              item.icon,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            item.label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}
