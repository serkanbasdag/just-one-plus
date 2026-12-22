// ─────────────────────────────────────────────────────
// Just One+ — Auth Feedback FAB
// Login/Register/Onboarding ekranlarında Scaffold.floatingActionButton
// olarak kullanılır.
//
// - Yetki kontrolü YOKTUR (anonymous feedback).
// - Klavye açıkken otomatik gizlenir.
// - BetterFeedback screenshot + mesaj akışını tetikler.
// - Double-submit koruması: Gönderim sırasında buton disabled olur
//   ve loading animasyonu gösterilir.
//
// Kullanım:
//   floatingActionButton: const AuthFeedbackFab(),
// ─────────────────────────────────────────────────────

import 'package:feedback/feedback.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/profile/data/beta_feedback_repository.dart';

/// Auth ekranları için anonim hata bildir FAB'ı.
///
/// - `is_beta_tester` kontrolü **yoktur** — herkes kullanabilir.
/// - Klavye açıkken `SizedBox.shrink` döner (CTA butonlarını ezmez).
/// - Scaffold'un `floatingActionButton` property'sine verilir.
/// - Double-submit koruması: Gönderim sırasında buton disabled olur
///   ve loading animasyonu gösterilir.
class AuthFeedbackFab extends ConsumerStatefulWidget {
  const AuthFeedbackFab({super.key});

  @override
  ConsumerState<AuthFeedbackFab> createState() => _AuthFeedbackFabState();
}

class _AuthFeedbackFabState extends ConsumerState<AuthFeedbackFab> {
  bool _isSubmitting = false;

  @override
  Widget build(BuildContext context) {
    // ── Klavye açıkken gizle ──
    final isKeyboardOpen = MediaQuery.of(context).viewInsets.bottom > 0;
    if (isKeyboardOpen) return const SizedBox.shrink();

    return SizedBox(
      width: 48,
      height: 48,
      child: FloatingActionButton(
        heroTag: 'auth_feedback_fab',
        onPressed: _isSubmitting ? null : () => _showFeedback(context, ref),
        elevation: _isSubmitting ? 2 : 4,
        backgroundColor:
            _isSubmitting ? const Color(0xFF757575) : const Color(0xFFD32F2F),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        child: _isSubmitting
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white70),
                ),
              )
            : const Icon(
                Icons.bug_report_rounded,
                color: Colors.white,
                size: 24,
              ),
      ),
    );
  }

  void _showFeedback(BuildContext context, WidgetRef ref) {
    if (_isSubmitting) return;

    BetterFeedback.of(context).show((feedback) async {
      if (!mounted) return;
      setState(() => _isSubmitting = true);

      try {
        final repo = ref.read(betaFeedbackRepositoryProvider);

        // 1. Screenshot yükle (anonymous klasörüne)
        String? screenshotPath;
        try {
          screenshotPath = await repo.uploadScreenshot(feedback.screenshot);
        } catch (_) {}

        // 2. Feedback'i veritabanına kaydet (user_id = NULL)
        final success = await repo.submitFeedback(
          message: feedback.text,
          screenshotPath: screenshotPath,
        );

        // 3. Sonucu bildir
        if (context.mounted) {
          ScaffoldMessenger.of(context).clearSnackBars();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  Icon(
                    success
                        ? Icons.check_circle_rounded
                        : Icons.error_rounded,
                    color: Colors.white70,
                    size: 18,
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      success
                          ? 'Geri bildirim gönderildi. Teşekkürler! 🙏'
                          : 'Geri bildirim gönderilemedi. Tekrar deneyin.',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              backgroundColor: success ? Colors.green[800] : Colors.red[800],
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              duration: const Duration(seconds: 3),
              elevation: 0,
            ),
          );
        }
      } finally {
        if (mounted) {
          setState(() => _isSubmitting = false);
        }
      }
    });
  }
}
