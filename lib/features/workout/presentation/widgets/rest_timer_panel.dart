// ─────────────────────────────────────────────────────
// Just One+ — Genişleyebilir Dinlenme Zamanlayıcısı Paneli
// Spotify mini-player mantığıyla çalışan reusable widget.
// Expanded: Ekranın alt yarısı + dim overlay + devasa sayaç.
// Minimized: İnce mini bar + sayaç + bitir butonu.
// Countdown desteği: Circular progress + geri sayım gösterimi.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_text_styles.dart';
import '../providers/rest_timer_provider.dart';

/// Aktif antrenman ekranlarının Scaffold Stack'ine overlay olarak eklenir.
/// [bottomPadding] → Footer yüksekliği kadar boşluk (mini bar footer'ın üstünde durur).
class RestTimerPanel extends ConsumerWidget {
  final double bottomPadding;

  const RestTimerPanel({
    super.key,
    this.bottomPadding = 0,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final timerState = ref.watch(restTimerProvider);

    // Sayaç çalışmıyorsa hiçbir şey gösterme
    if (!timerState.isRunning) return const SizedBox.shrink();

    return timerState.isExpanded
        ? _ExpandedPanel(timerState: timerState, ref: ref)
        : _MinimizedBar(
            timerState: timerState,
            ref: ref,
            bottomPadding: bottomPadding,
          );
  }
}

// ═══════════════════════════════════════════════════
// EXPANDED PANEL — Alt yarı, dim arka plan, devasa sayaç
// ═══════════════════════════════════════════════════

class _ExpandedPanel extends StatelessWidget {
  final RestTimerState timerState;
  final WidgetRef ref;

  const _ExpandedPanel({
    required this.timerState,
    required this.ref,
  });

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Stack(
      children: [
        // ── Dim Overlay ──
        Positioned.fill(
          child: GestureDetector(
            onTap: () => ref.read(restTimerProvider.notifier).minimize(),
            child: AnimatedOpacity(
              opacity: 1.0,
              duration: const Duration(milliseconds: 250),
              child: Container(
                color: Colors.black.withValues(alpha: 0.6),
              ),
            ),
          ),
        ),

        // ── Panel ──
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: GestureDetector(
            onVerticalDragEnd: (details) {
              // Aşağı sürüklendiğinde minimize et
              if (details.primaryVelocity != null &&
                  details.primaryVelocity! > 200) {
                HapticFeedback.lightImpact();
                ref.read(restTimerProvider.notifier).minimize();
              }
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOutCubic,
              height: screenHeight * 0.48,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFF1A2A2A), // Koyu teal
                    Color(0xFF0F1A1A), // Daha koyu teal
                    Color(0xFF0A0F0F), // Neredeyse siyah
                  ],
                ),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
                border: Border(
                  top: BorderSide(
                    color: const Color(0xFF26A69A).withValues(alpha: 0.3),
                    width: 1,
                  ),
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF26A69A).withValues(alpha: 0.15),
                    blurRadius: 40,
                    offset: const Offset(0, -8),
                  ),
                ],
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  children: [
                    // ── Drag Handle ──
                    Padding(
                      padding: const EdgeInsets.only(top: 12, bottom: 8),
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),

                    // ── "DİNLENME" etiketi ──
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.bedtime_rounded,
                            size: 16,
                            color: const Color(0xFF26A69A).withValues(alpha: 0.7),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'DİNLENME',
                            style: AppTextStyles.inter12w700.copyWith(
                              color: const Color(0xFF26A69A).withValues(alpha: 0.8),
                              letterSpacing: 3,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // ── Devasa Sayaç (Countdown ise circular progress ile) ──
                    Expanded(
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Countdown modunda circular progress indicator
                            if (timerState.isCountdown)
                              SizedBox(
                                width: 180,
                                height: 180,
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    // ── Arka plan halkası ──
                                    SizedBox(
                                      width: 180,
                                      height: 180,
                                      child: CircularProgressIndicator(
                                        value: 1.0,
                                        strokeWidth: 6,
                                        color: const Color(0xFF26A69A)
                                            .withValues(alpha: 0.08),
                                        strokeCap: StrokeCap.round,
                                      ),
                                    ),
                                    // ── İlerleme halkası ──
                                    SizedBox(
                                      width: 180,
                                      height: 180,
                                      child: TweenAnimationBuilder<double>(
                                        tween: Tween<double>(
                                          begin: 1.0 - timerState.progress,
                                          end: 1.0 - timerState.progress,
                                        ),
                                        duration:
                                            const Duration(milliseconds: 300),
                                        builder: (_, value, __) {
                                          return CircularProgressIndicator(
                                            value: value,
                                            strokeWidth: 6,
                                            color: const Color(0xFF26A69A),
                                            strokeCap: StrokeCap.round,
                                          );
                                        },
                                      ),
                                    ),
                                    // ── Sayaç metni ──
                                    Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 12),
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          timerState.formattedTime,
                                          maxLines: 1,
                                          style:
                                              AppTextStyles.outfit72w800.copyWith(
                                            color: Colors.white,
                                            letterSpacing: 6,
                                            height: 1.0,
                                            fontSize: 52,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            else ...[
                              // Count-up modunda pulse efekti (mevcut tasarım)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 32,
                                  vertical: 16,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(24),
                                  border: Border.all(
                                    color: const Color(0xFF26A69A)
                                        .withValues(alpha: 0.08),
                                    width: 1,
                                  ),
                                ),
                                child: Text(
                                  timerState.formattedTime,
                                  style: AppTextStyles.outfit72w800.copyWith(
                                    color: Colors.white,
                                    letterSpacing: 6,
                                    height: 1.0,
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 8),
                            Text(
                              timerState.isCountdown
                                  ? 'Kalan dinlenme süresi'
                                  : 'Dinlenme süresi',
                              style: AppTextStyles.inter14w400.copyWith(
                                color: Colors.white.withValues(alpha: 0.35),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // ── DİNLENMEYİ BİTİR Butonu ──
                    Padding(
                      padding: EdgeInsets.fromLTRB(24, 0, 24, bottomInset + 16),
                      child: SizedBox(
                        width: double.infinity,
                        height: 60,
                        child: ElevatedButton(
                          onPressed: () {
                            HapticFeedback.mediumImpact();
                            ref.read(restTimerProvider.notifier).stop();
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF26A69A),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                            shadowColor:
                                const Color(0xFF26A69A).withValues(alpha: 0.4),
                          ),
                          child: Text(
                            'DİNLENMEYİ BİTİR',
                            style: AppTextStyles.outfit18w700.copyWith(
                              letterSpacing: 1.5,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════
// MINIMIZED BAR — İnce, şık, alt bar
// ═══════════════════════════════════════════════════

class _MinimizedBar extends StatelessWidget {
  final RestTimerState timerState;
  final WidgetRef ref;
  final double bottomPadding;

  const _MinimizedBar({
    required this.timerState,
    required this.ref,
    required this.bottomPadding,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 0,
      right: 0,
      bottom: bottomPadding,
      child: GestureDetector(
        onTap: () {
          HapticFeedback.lightImpact();
          ref.read(restTimerProvider.notifier).expand();
        },
        onVerticalDragEnd: (details) {
          // Yukarı sürüklendiğinde expand et
          if (details.primaryVelocity != null &&
              details.primaryVelocity! < -200) {
            HapticFeedback.lightImpact();
            ref.read(restTimerProvider.notifier).expand();
          }
        },
        child: Container(
          height: 52,
          margin: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                Color(0xFF1A2E2E),
                Color(0xFF142222),
              ],
            ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: const Color(0xFF26A69A).withValues(alpha: 0.25),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF26A69A).withValues(alpha: 0.1),
                blurRadius: 16,
                offset: const Offset(0, -2),
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.4),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                // ── Timer İkonu + "Dinlenme" ──
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: const Color(0xFF26A69A).withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.bedtime_rounded,
                    color: Color(0xFF26A69A),
                    size: 16,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  timerState.isCountdown ? 'Dinlenme ↓' : 'Dinlenme',
                  style: AppTextStyles.inter13w600.copyWith(
                    color: Colors.white.withValues(alpha: 0.6),
                  ),
                ),
                const Spacer(),

                // ── Countdown mini progress bar ──
                if (timerState.isCountdown) ...[
                  SizedBox(
                    width: 28,
                    height: 28,
                    child: CircularProgressIndicator(
                      value: 1.0 - timerState.progress,
                      strokeWidth: 2.5,
                      color: const Color(0xFF26A69A),
                      backgroundColor:
                          const Color(0xFF26A69A).withValues(alpha: 0.12),
                      strokeCap: StrokeCap.round,
                    ),
                  ),
                  const SizedBox(width: 10),
                ],

                // ── Geçen / Kalan Süre ──
                Text(
                  timerState.formattedTime,
                  style: AppTextStyles.outfit18w700.copyWith(
                    color: const Color(0xFF26A69A),
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(width: 12),

                // ── Bitir Mini Butonu ──
                GestureDetector(
                  onTap: () {
                    HapticFeedback.mediumImpact();
                    ref.read(restTimerProvider.notifier).stop();
                  },
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.close_rounded,
                      color: Colors.white.withValues(alpha: 0.5),
                      size: 16,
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
