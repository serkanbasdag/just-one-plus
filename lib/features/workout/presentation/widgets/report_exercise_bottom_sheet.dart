// ─────────────────────────────────────────────────────
// Just One+ — Egzersiz Hata Bildirim Bottom Sheet
// Dark themed modal — form validasyonu + karakter sayacı.
// Supabase insert + 23505 spam koruması entegrasyonu.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../data/services/exercise_report_service.dart';

/// Egzersiz hata bildirimi için koyu temalı Modal Bottom Sheet.
///
/// [exerciseId] — Bildirilecek egzersizin UUID'si.
/// [exerciseName] — Placeholder metinde gösterilecek egzersiz adı.
class ReportExerciseBottomSheet extends ConsumerStatefulWidget {
  final String exerciseId;
  final String exerciseName;

  const ReportExerciseBottomSheet({
    super.key,
    required this.exerciseId,
    required this.exerciseName,
  });

  /// Bottom sheet'i açmak için statik helper.
  static void show(
    BuildContext context, {
    required String exerciseId,
    required String exerciseName,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => ReportExerciseBottomSheet(
        exerciseId: exerciseId,
        exerciseName: exerciseName,
      ),
    );
  }

  @override
  ConsumerState<ReportExerciseBottomSheet> createState() =>
      _ReportExerciseBottomSheetState();
}

class _ReportExerciseBottomSheetState
    extends ConsumerState<ReportExerciseBottomSheet> {
  final _controller = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isSubmitting = false;

  static const int _minChars = 10;
  static const int _maxChars = 1000;

  int get _charCount => _controller.text.length;
  bool get _isValid => _charCount >= _minChars && _charCount <= _maxChars;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // ═══════════════════════════════════════════════════
  // SUBMIT — Supabase Insert
  // ═══════════════════════════════════════════════════

  Future<void> _submit() async {
    if (!_isValid || _isSubmitting) return;

    setState(() => _isSubmitting = true);

    final service = ref.read(exerciseReportServiceProvider);
    final result = await service.submitReport(
      exerciseId: widget.exerciseId,
      message: _controller.text.trim(),
    );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    // Modal'ı kapat
    Navigator.of(context).pop();

    // SnackBar göster
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              result.success
                  ? Icons.check_circle_rounded
                  : result.message.contains('Demo modunda')
                      ? Icons.warning_amber_rounded
                      : Icons.info_outline_rounded,
              color: Colors.white,
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                result.message,
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: result.success
            ? const Color(0xFF1B5E20) // Koyu yeşil
            : result.message.contains('Demo modunda')
                ? const Color(0xFFF57F17) // Amber uyarı — demo mode
                : Colors.grey[850],
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // BUILD
  // ═══════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    // Klavye açıldığında bottom sheet'in yükselmesi için
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      padding: EdgeInsets.fromLTRB(24, 12, 24, 24 + bottomInset),
      decoration: const BoxDecoration(
        color: Color(0xFF1C1C1E),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Tutamak çizgisi ──
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade700,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),

            // ── Başlık + Kapat ──
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Bildir',
                  style: GoogleFonts.outfit(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade800,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.close_rounded,
                      color: Colors.white70,
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // ── TextFormField ──
            AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    TextFormField(
                      controller: _controller,
                      maxLines: 5,
                      minLines: 3,
                      maxLength: _maxChars,
                      // maxLength counter'ı gizle — kendi sayacımızı kullanıyoruz
                      buildCounter: (_, {required currentLength, required isFocused, maxLength}) => null,
                      style: GoogleFonts.inter(
                        fontSize: 15,
                        color: Colors.white,
                        height: 1.5,
                      ),
                      decoration: InputDecoration(
                        hintText:
                            '${widget.exerciseName} için ne yanlış veya eksik?',
                        hintStyle: GoogleFonts.inter(
                          fontSize: 14,
                          color: Colors.grey.shade600,
                          height: 1.5,
                        ),
                        filled: true,
                        fillColor: const Color(0xFF2C2C2E),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(
                            color: Colors.white24,
                            width: 1,
                          ),
                        ),
                        contentPadding: const EdgeInsets.all(16),
                      ),
                      cursorColor: Colors.white,
                    ),
                    const SizedBox(height: 8),

                    // ── Karakter Sayacı ──
                    Text(
                      '$_charCount/$_maxChars',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: _charCount < _minChars
                            ? Colors.orange.shade400
                            : _charCount > _maxChars
                                ? Colors.red.shade400
                                : Colors.grey.shade500,
                      ),
                    ),
                    if (_charCount > 0 && _charCount < _minChars)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          'En az $_minChars karakter gerekli',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            color: Colors.orange.shade400,
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
            const SizedBox(height: 20),

            // ── Gönder Butonu ──
            AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                final enabled = _isValid && !_isSubmitting;
                return SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: enabled ? _submit : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                          enabled ? Colors.white : Colors.grey.shade800,
                      foregroundColor:
                          enabled ? Colors.black : Colors.grey.shade600,
                      disabledBackgroundColor: Colors.grey.shade800,
                      disabledForegroundColor: Colors.grey.shade600,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 0,
                    ),
                    child: _isSubmitting
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            'Gönder',
                            style: GoogleFonts.inter(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// [AnimatedBuilder] — `_controller` dinleyerek rebuild tetikler.
/// Flutter'ın `ListenableBuilder` widget'ının kısa alias'ı.
class AnimatedBuilder extends StatelessWidget {
  final Listenable animation;
  final Widget Function(BuildContext context, Widget? child) builder;
  final Widget? child;

  const AnimatedBuilder({
    super.key,
    required this.animation,
    required this.builder,
    this.child,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: animation,
      builder: builder,
      child: child,
    );
  }
}
