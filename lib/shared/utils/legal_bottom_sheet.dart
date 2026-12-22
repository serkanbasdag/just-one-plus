// ─────────────────────────────────────────────────────
// Just One+ — Legal Bottom Sheet (Markdown)
//
// Supabase'den çekilen Markdown formatındaki hukuki
// metinleri alttan açılan modal içinde render eder.
// Dark mode uyumlu MarkdownStyleSheet kullanır.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../app/theme/app_text_styles.dart';
import '../data/legal_repository.dart';

/// Hukuki metni Markdown olarak gösteren bottom sheet.
///
/// [documentType] — Supabase `document_type` sütun değeri
/// (örn: `LegalDocType.termsOfService`).
///
/// Riverpod [ref] ile `legalDocumentProvider` cache'inden okur.
/// Hata durumunda "Tekrar Dene" butonu ile `ref.invalidate` çağrılır.
void showLegalBottomSheet({
  required BuildContext context,
  required WidgetRef ref,
  required String documentType,
}) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => _LegalBottomSheetContent(
      documentType: documentType,
    ),
  );
}

/// Bottom sheet içeriği — kendi Consumer widget'ı.
///
/// `ConsumerWidget` olarak `ref` erişimi var.
/// Parent'ın `ref`'ini parametre geçirmeye gerek kalmaz.
class _LegalBottomSheetContent extends ConsumerWidget {
  final String documentType;

  const _LegalBottomSheetContent({required this.documentType});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncDoc = ref.watch(legalDocumentProvider(documentType));

    return Container(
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
                Expanded(
                  child: asyncDoc.when(
                    data: (doc) => Text(
                      doc.title,
                      style: AppTextStyles.outfit18w700.copyWith(
                        color: Colors.white,
                      ),
                    ),
                    loading: () => Text(
                      'Yükleniyor...',
                      style: AppTextStyles.outfit18w700.copyWith(
                        color: Colors.white.withValues(alpha: 0.5),
                      ),
                    ),
                    error: (_, __) => Text(
                      'Hata',
                      style: AppTextStyles.outfit18w700.copyWith(
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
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

          // ── İçerik ──
          Expanded(
            child: asyncDoc.when(
              data: (doc) => _buildMarkdownContent(context, doc.content),
              loading: () => const Center(
                child: CircularProgressIndicator(
                  color: Color(0xFF00E5BF),
                  strokeWidth: 2,
                ),
              ),
              error: (error, _) => _buildErrorState(context, ref, error),
            ),
          ),
        ],
      ),
    );
  }

  /// Markdown içeriği render eder — Dark mode uyumlu.
  Widget _buildMarkdownContent(BuildContext context, String content) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
      child: MarkdownBody(
        data: content,
        selectable: true,
        styleSheet: _buildDarkMarkdownStyle(context),
      ),
    );
  }

  /// Dark mode uyumlu Markdown stil sayfası.
  ///
  /// `context.theme` üzerinden renkleri çeker,
  /// siyah arka planda görünmez olmayı engeller.
  MarkdownStyleSheet _buildDarkMarkdownStyle(BuildContext context) {
    return MarkdownStyleSheet(
      // ── Başlıklar ──
      h1: GoogleFonts.outfit(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: Colors.white,
        height: 1.4,
      ),
      h2: GoogleFonts.outfit(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: Colors.white.withValues(alpha: 0.95),
        height: 1.5,
      ),
      h3: GoogleFonts.inter(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: Colors.white.withValues(alpha: 0.9),
        height: 1.5,
      ),

      // ── Paragraf ──
      p: GoogleFonts.inter(
        fontSize: 13.5,
        fontWeight: FontWeight.w400,
        color: Colors.white.withValues(alpha: 0.75),
        height: 1.7,
      ),

      // ── Kalın ──
      strong: GoogleFonts.inter(
        fontSize: 13.5,
        fontWeight: FontWeight.w600,
        color: Colors.white.withValues(alpha: 0.9),
      ),

      // ── İtalik ──
      em: GoogleFonts.inter(
        fontSize: 13.5,
        fontWeight: FontWeight.w400,
        fontStyle: FontStyle.italic,
        color: Colors.white.withValues(alpha: 0.6),
      ),

      // ── Liste öğeleri ──
      listBullet: GoogleFonts.inter(
        fontSize: 13.5,
        color: const Color(0xFF00E5BF),
      ),

      // ── Yatay çizgi ──
      horizontalRuleDecoration: BoxDecoration(
        border: Border(
          top: BorderSide(
            color: Colors.grey[700]!,
            width: 0.5,
          ),
        ),
      ),

      // ── Boşluklar ──
      h1Padding: const EdgeInsets.only(bottom: 12),
      h2Padding: const EdgeInsets.only(top: 20, bottom: 8),
      pPadding: const EdgeInsets.only(bottom: 8),
      listIndent: 20,
      blockSpacing: 12,
    );
  }

  /// Hata durumu — "Tekrar Dene" ile `ref.invalidate`.
  Widget _buildErrorState(
      BuildContext context, WidgetRef ref, Object error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.red.withValues(alpha: 0.08),
              ),
              child: Icon(
                Icons.wifi_off_rounded,
                color: Colors.red[400],
                size: 26,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Sözleşme yüklenemedi',
              style: GoogleFonts.outfit(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.white.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Bağlantınızı kontrol edip tekrar deneyin.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 13,
                color: Colors.white.withValues(alpha: 0.4),
                height: 1.4,
              ),
            ),
            const SizedBox(height: 20),
            TextButton.icon(
              onPressed: () {
                // Cache'i temizle ve yeniden çek
                ref.invalidate(legalDocumentProvider(documentType));
              },
              icon: const Icon(
                Icons.refresh_rounded,
                color: Color(0xFF00E5BF),
                size: 18,
              ),
              label: Text(
                'Tekrar Dene',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF00E5BF),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
