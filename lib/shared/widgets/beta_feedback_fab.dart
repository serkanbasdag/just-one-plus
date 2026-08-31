// ─────────────────────────────────────────────────────
// Just One+ — Beta Feedback FAB (Global)
// Sadece is_beta_tester == true kullanıcılara gösterilir.
// Klavye açıkken otomatik gizlenir.
//
// Kullanım: MemberHomeScreen body'sinde Stack overlay.
// ─────────────────────────────────────────────────────

import 'package:feedback/feedback.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/profile/data/beta_feedback_repository.dart';
import '../../features/profile/data/profile_stats_repository.dart';

/// Beta tester'lar için global feedback butonu.
///
/// - `isBetaTester == false` → hiç render edilmez (SizedBox.shrink).
/// - Klavye açıkken → FAB gizlenir (form/input çakışmasını önler).
/// - Tıklanınca → BetterFeedback screenshot + mesaj akışını başlatır.
/// - Double-submit koruması: Gönderim sırasında buton disabled olur
///   ve loading animasyonu gösterilir.
class BetaFeedbackFab extends ConsumerStatefulWidget {
  const BetaFeedbackFab({super.key});

  @override
  ConsumerState<BetaFeedbackFab> createState() => _BetaFeedbackFabState();
}

class _BetaFeedbackFabState extends ConsumerState<BetaFeedbackFab> {
  bool _isSubmitting = false;

  @override
  Widget build(BuildContext context) {
    // ── Beta tester kontrolü ──
    final profileAsync = ref.watch(currentProfileProvider);
    final isBetaTester = profileAsync.valueOrNull?.isBetaTester ?? false;

    if (!isBetaTester) return const SizedBox.shrink();

    // ── Klavye açık mı kontrolü ──
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final isKeyboardOpen = bottomInset > 50;

    if (isKeyboardOpen) return const SizedBox.shrink();

    // ── SafeArea + BottomBar hesaplaması ──
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return Positioned(
      right: 16,
      bottom: bottomPadding + 90, // SafeArea + Bottom bar üstünde
      child: _BetaFabButton(
        isSubmitting: _isSubmitting,
        onPressed: _isSubmitting ? null : () => _showFeedback(context, ref),
      ),
    );
  }

  void _showFeedback(BuildContext context, WidgetRef ref) {
    if (_isSubmitting) return;

    BetterFeedback.of(context).show((feedback) async {
      if (!mounted) return;
      setState(() => _isSubmitting = true);

      try {
        // 1. Screenshot'u Storage'a yükle
        final repo = ref.read(betaFeedbackRepositoryProvider);
        final screenshotPath = await repo.uploadScreenshot(feedback.screenshot);

        // 2. Feedback'i veritabanına kaydet
        final success = await repo.submitFeedback(
          message: feedback.text,
          screenshotPath: screenshotPath,
        );

        // 3. Kullanıcıya bilgi ver
        if (context.mounted) {
          ScaffoldMessenger.of(context).clearSnackBars();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  Icon(
                    success ? Icons.check_circle_rounded : Icons.error_rounded,
                    color: Colors.white70,
                    size: 18,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    success
                        ? 'Geri bildirim gönderildi. Teşekkürler! 🙏'
                        : 'Geri bildirim gönderilemedi. Tekrar deneyin.',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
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

/// Animasyonlu böcek ikonu FAB — loading state destekli.
class _BetaFabButton extends StatefulWidget {
  final VoidCallback? onPressed;
  final bool isSubmitting;

  const _BetaFabButton({
    required this.onPressed,
    this.isSubmitting = false,
  });

  @override
  State<_BetaFabButton> createState() => _BetaFabButtonState();
}

class _BetaFabButtonState extends State<_BetaFabButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _scaleAnim = CurvedAnimation(
      parent: _controller,
      curve: Curves.elasticOut,
    );
    // Giriş animasyonu
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scaleAnim,
      child: Material(
        elevation: 6,
        borderRadius: BorderRadius.circular(16),
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.onPressed,
          borderRadius: BorderRadius.circular(16),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: widget.isSubmitting
                    ? [
                        const Color(0xFF757575),
                        const Color(0xFF424242),
                      ]
                    : [
                        const Color(0xFFD32F2F),
                        const Color(0xFF8B0000),
                      ],
              ),
              boxShadow: [
                BoxShadow(
                  color: widget.isSubmitting
                      ? const Color(0xFF757575).withValues(alpha: 0.3)
                      : const Color(0xFFD32F2F).withValues(alpha: 0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: widget.isSubmitting
                ? const Center(
                    child: SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        valueColor:
                            AlwaysStoppedAnimation<Color>(Colors.white70),
                      ),
                    ),
                  )
                : const Icon(
                    Icons.bug_report_rounded,
                    color: Colors.white,
                    size: 26,
                  ),
          ),
        ),
      ),
    );
  }
}
