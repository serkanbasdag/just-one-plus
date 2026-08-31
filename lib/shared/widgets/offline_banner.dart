// ─────────────────────────────────────────────────────
// Just One+ — Offline Banner
// Çevrimdışı durumda rapor ekranının üstünde görünür.
// "Çevrimdışı • Eski veriler gösteriliyor" mesajı.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/services/connectivity_provider.dart';

/// Rapor ekranının üstünde görünen çevrimdışı uyarı barı.
class OfflineBanner extends ConsumerWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isOnline = ref.watch(isOnlineProvider);

    return isOnline.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => _buildBanner(),
      data: (online) => online ? const SizedBox.shrink() : _buildBanner(),
    );
  }

  Widget _buildBanner() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOutCubic,
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      margin: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFFFF9500).withValues(alpha: 0.12),
            const Color(0xFFFF9500).withValues(alpha: 0.04),
          ],
        ),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: const Color(0xFFFF9500).withValues(alpha: 0.2),
          width: 0.5,
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.cloud_off_rounded,
            size: 14,
            color: const Color(0xFFFF9500).withValues(alpha: 0.8),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Çevrimdışı • Eski veriler gösteriliyor',
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: const Color(0xFFFF9500).withValues(alpha: 0.9),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
