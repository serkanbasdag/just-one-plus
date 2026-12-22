// ─────────────────────────────────────────────────────
// Just One+ — Update & Maintenance Dialogs
// Sürüm kontrolü ve bakım modu diyalogları.
//
// Üç senaryo:
//   1. Zorunlu Güncelleme (Hard Update)
//      → Kapatılamaz, geri tuşu bloke, Store'a yönlendir.
//   2. İsteğe Bağlı Güncelleme (Soft Update)
//      → Kapatılabilir, "Güncelle" + "Daha Sonra" butonları.
//   3. Bakım Modu
//      → Kapatılamaz, geri tuşu bloke, "Tekrar Dene" butonu.
//
// Tüm diyaloglar premium CupertinoAlertDialog tarzında
// mevcut splash diyaloglarıyla (Network Error, Deactivated)
// görsel tutarlılık sağlar.
// ─────────────────────────────────────────────────────

import 'package:flutter/cupertino.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

/// Sürüm kontrolü ve bakım modu diyaloglarını gösterir.
abstract final class UpdateDialog {
  // ═══════════════════════════════════════════════════
  // 1. ZORUNLU GÜNCELLEME (HARD UPDATE)
  // Kapatılamaz — kullanıcı mutlaka Store'dan güncelleme yapmalı.
  // ═══════════════════════════════════════════════════

  /// Cihazdaki sürüm < minimum sürüm olduğunda gösterilir.
  ///
  /// - `barrierDismissible: false` → Dış alana tıklayarak kapatılamaz.
  /// - `PopScope(canPop: false)` → Android geri tuşuyla geçilemez.
  /// - Tek buton: "Güncelle" → Store linkine yönlendirir.
  static Future<void> showForceUpdate(
    BuildContext context, {
    required String storeUrl,
  }) {
    return showCupertinoDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => PopScope(
        canPop: false,
        child: CupertinoAlertDialog(
          title: Text(
            'Güncelleme Gerekli',
            style: GoogleFonts.outfit(
              fontWeight: FontWeight.w700,
              fontSize: 17,
            ),
          ),
          content: Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              'Kullandığınız sürüm artık desteklenmiyor.\n\n'
              'Uygulamayı kullanmaya devam etmek için '
              'lütfen en güncel sürüme güncelleyin.',
              style: GoogleFonts.inter(fontSize: 14, height: 1.5),
            ),
          ),
          actions: [
            CupertinoDialogAction(
              isDefaultAction: true,
              child: Text(
                'Güncelle',
                style: GoogleFonts.inter(fontWeight: FontWeight.w600),
              ),
              onPressed: () => _launchStore(storeUrl),
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // 2. İSTEĞE BAĞLI GÜNCELLEME (SOFT UPDATE)
  // Kapatılabilir — kullanıcı "Daha Sonra" diyerek geçebilir.
  // ═══════════════════════════════════════════════════

  /// Cihazdaki sürüm >= min ama < current olduğunda gösterilir.
  ///
  /// - `barrierDismissible: true` → Dış alana tıklayarak kapatılabilir.
  /// - İki buton: "Daha Sonra" (kapat) + "Güncelle" (Store'a git).
  /// - Oturum boyunca bir kez gösterilir (çağıran taraf kontrol eder).
  static Future<void> showSoftUpdate(
    BuildContext context, {
    required String storeUrl,
  }) {
    return showCupertinoDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text(
          'Yeni Güncelleme Mevcut',
          style: GoogleFonts.outfit(
            fontWeight: FontWeight.w700,
            fontSize: 17,
          ),
        ),
        content: Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Text(
            'Yeni bir sürüm yayınlandı.\n'
            'En iyi deneyim için güncellemenizi öneririz.',
            style: GoogleFonts.inter(fontSize: 14, height: 1.5),
          ),
        ),
        actions: [
          CupertinoDialogAction(
            child: Text(
              'Daha Sonra',
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w400,
                color: CupertinoColors.systemGrey,
              ),
            ),
            onPressed: () => Navigator.of(ctx).pop(),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            child: Text(
              'Güncelle',
              style: GoogleFonts.inter(fontWeight: FontWeight.w600),
            ),
            onPressed: () {
              Navigator.of(ctx).pop();
              _launchStore(storeUrl);
            },
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // 3. BAKIM MODU (MAINTENANCE)
  // Kapatılamaz — "Tekrar Dene" ile yeniden kontrol.
  // ═══════════════════════════════════════════════════

  /// `maintenance_mode = true` olduğunda gösterilir.
  ///
  /// - `barrierDismissible: false` → Kapatılamaz.
  /// - `PopScope(canPop: false)` → Geri tuşu bloke.
  /// - Tek buton: "Tekrar Dene" → Callback ile yeniden kontrol.
  static Future<void> showMaintenance(
    BuildContext context, {
    required VoidCallback onRetry,
  }) {
    return showCupertinoDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => PopScope(
        canPop: false,
        child: CupertinoAlertDialog(
          title: Text(
            'Bakım Çalışması',
            style: GoogleFonts.outfit(
              fontWeight: FontWeight.w700,
              fontSize: 17,
            ),
          ),
          content: Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              'Şu anda bakım çalışması yapılmaktadır.\n\n'
              'Kısa süre içinde tekrar hizmetinizde olacağız.\n'
              'Anlayışınız için teşekkür ederiz.',
              style: GoogleFonts.inter(fontSize: 14, height: 1.5),
            ),
          ),
          actions: [
            CupertinoDialogAction(
              isDefaultAction: true,
              child: Text(
                'Tekrar Dene',
                style: GoogleFonts.inter(fontWeight: FontWeight.w600),
              ),
              onPressed: () {
                Navigator.of(ctx).pop();
                onRetry();
              },
            ),
          ],
        ),
      ),
    );
  }

  // ── Store Link Launcher ──

  /// Verilen store URL'sini dış tarayıcıda açar.
  /// Hata durumunda sessizce geçer (kullanıcıyı çökertmez).
  static Future<void> _launchStore(String urlString) async {
    try {
      final uri = Uri.parse(urlString);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      debugPrint('⚠️ [UpdateDialog] Store URL açılamadı: $e');
    }
  }
}
