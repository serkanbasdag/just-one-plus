// ─────────────────────────────────────────────────────
// Just One+ — Yasal Metin BottomSheet (Global Utility)
// DRY prensibiyle tek kaynak — Ayarlar ve Ölçüm
// sayfalarında ortak kullanım.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Yasal metin içeriğini alttan açılan bir modal içinde gösterir.
///
/// [context] — BuildContext
/// [title] — Modal başlığı (ör: "Aydınlatma Metni")
/// [futureText] — İçerik metni dönen Future
void showLegalBottomSheet({
  required BuildContext context,
  required String title,
  required Future<String> futureText,
}) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: BoxDecoration(
        color: Colors.grey[900],
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(24),
        ),
      ),
      child: Column(
        children: [
          // ── Handle Bar ──
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[700],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          // ── Header ──
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title,
                  style: GoogleFonts.outfit(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  icon: Icon(
                    Icons.close_rounded,
                    color: Colors.grey[500],
                    size: 24,
                  ),
                ),
              ],
            ),
          ),
          Divider(color: Colors.grey[800], height: 1),
          // ── Content ──
          Expanded(
            child: FutureBuilder<String>(
              future: futureText,
              builder: (context, snapshot) {
                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(
                      color: Color(0xFF4CAF50),
                      strokeWidth: 2.5,
                    ),
                  );
                }
                return SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    snapshot.data ?? 'Metin yüklenemedi.',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                      color: Colors.grey[400],
                      height: 1.7,
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    ),
  );
}
