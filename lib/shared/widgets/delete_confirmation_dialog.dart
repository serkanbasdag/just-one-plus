// ─────────────────────────────────────────────────────
// Just One+ — Ortak Silme Onay Dialogu
// CupertinoAlertDialog tabanlı, tüm silme işlemlerinde
// tutarlı UX sağlar. Reusable.
// ─────────────────────────────────────────────────────

import 'package:flutter/cupertino.dart';
import 'package:google_fonts/google_fonts.dart';

/// Silme onay dialogu gösterir.
///
/// [displayName] — silinecek kaydın gösterim ismi.
/// Kullanıcı "Sil" derse `true`, "İptal" derse `false` döner.
Future<bool> showDeleteConfirmationDialog(
  BuildContext context, {
  required String displayName,
}) async {
  return await showCupertinoDialog<bool>(
        context: context,
        builder: (ctx) => CupertinoAlertDialog(
          title: Text(
            'Kaydı Sil',
            style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
          ),
          content: Text(
            '"$displayName" antrenman kaydı silinecek.\nBu işlem geri alınamaz.',
            style: GoogleFonts.inter(fontSize: 14),
          ),
          actions: [
            CupertinoDialogAction(
              isDefaultAction: true,
              child: Text('İptal',
                  style: GoogleFonts.inter(fontWeight: FontWeight.w500)),
              onPressed: () => Navigator.of(ctx).pop(false),
            ),
            CupertinoDialogAction(
              isDestructiveAction: true,
              child: Text('Sil',
                  style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
              onPressed: () => Navigator.of(ctx).pop(true),
            ),
          ],
        ),
      ) ??
      false;
}
