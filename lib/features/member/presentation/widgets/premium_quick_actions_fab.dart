// ─────────────────────────────────────────────────────
// Just One+ — Premium Quick Actions FAB
// Merkez FAB + Modal Bottom Sheet (2×2 Grid).
// Renk paleti: Pure Black, Pure White, Silver (#C0C0C0).
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';

/// Hızlı işlem menü item verisi.
class _QuickActionItem {
  final IconData icon;
  final String label;
  final String? route;
  final bool enabled;

  const _QuickActionItem({
    required this.icon,
    required this.label,
    this.route,
    this.enabled = true,
  });
}

/// Premium Quick Actions FAB — Merkez FAB butonuna tıklandığında
/// modern bir Modal Bottom Sheet açar. İçinde 2×2 Grid ile
/// hızlı işlem butonları yer alır.
class PremiumQuickActionsFab extends StatelessWidget {
  const PremiumQuickActionsFab({super.key});

  static const List<_QuickActionItem> _items = [
    _QuickActionItem(
      icon: Icons.qr_code_scanner_rounded,
      label: 'QR Giriş',
      enabled: false,
    ),
    _QuickActionItem(
      icon: Icons.straighten_rounded,
      label: 'Ölçüm Ekle',
      route: '/measurements/add',
    ),
    _QuickActionItem(
      icon: Icons.water_drop_rounded,
      label: 'Su Ekle',
      route: '/water',
    ),
    _QuickActionItem(
      icon: Icons.timer_rounded,
      label: 'Just Timer',
      route: '/just-timer',
    ),
  ];

  void _showQuickActions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      barrierColor: Colors.black54,
      backgroundColor: Colors.transparent,
      isScrollControlled: false,
      builder: (_) => const _QuickActionsSheet(items: _items),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;
    // Çentikli cihazlarda FAB'ı küçült
    final fabSize = bottomInset > 20 ? 64.0 : 72.0;

    return SizedBox(
      width: fabSize,
      height: fabSize,
      child: FittedBox(
        child: FloatingActionButton(
          onPressed: () => _showQuickActions(context),
          elevation: 4,
          highlightElevation: 6,
          backgroundColor: Colors.black,
          shape: const CircleBorder(
            side: BorderSide(color: Color(0xFF333333), width: 0.5),
          ),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Image.asset(
              'assets/images/logo.png',
              filterQuality: FilterQuality.high,
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════
// BOTTOM SHEET İÇERİĞİ — 2×2 Grid
// ═══════════════════════════════════════════════════

class _QuickActionsSheet extends StatelessWidget {
  final List<_QuickActionItem> items;
  const _QuickActionsSheet({required this.items});

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surfaceHighest,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(24, 12, 24, 24 + bottomPadding),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Drag Handle ──
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),

          // ── Başlık ──
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Hızlı İşlemler',
              style: AppTextStyles.outfit18w600,
            ),
          ),
          const SizedBox(height: 20),

          // ── 2×2 Grid ──
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.3,
            children: items
                .map((item) => _QuickActionGridItem(item: item))
                .toList(),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════
// TEK BİR GRID HÜCRE WIDGET'I
// ═══════════════════════════════════════════════════

class _QuickActionGridItem extends StatelessWidget {
  final _QuickActionItem item;
  const _QuickActionGridItem({required this.item});

  @override
  Widget build(BuildContext context) {
    final isDisabled = !item.enabled;

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: isDisabled
            ? null
            : () {
                Navigator.pop(context); // Bottom Sheet'i kapat
                if (item.route != null) {
                  context.push(item.route!);
                }
              },
        borderRadius: BorderRadius.circular(16),
        splashColor: AppColors.primary.withValues(alpha: 0.08),
        highlightColor: AppColors.primary.withValues(alpha: 0.04),
        child: Opacity(
          opacity: isDisabled ? 0.45 : 1.0,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.12),
                width: 0.5,
              ),
            ),
            child: Stack(
              children: [
                // ── Ana içerik: İkon + Label ──
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: AppColors.surfaceHighest,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.primary.withValues(alpha: 0.15),
                            width: 1,
                          ),
                        ),
                        child: Icon(
                          item.icon,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        item.label,
                        style: AppTextStyles.inter12w500.copyWith(
                          color: Colors.white.withValues(alpha: 0.85),
                          letterSpacing: 0.2,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),

                // ── "Yakında" rozeti ──
                if (isDisabled)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFD32F2F),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        'Yakında',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 8,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
