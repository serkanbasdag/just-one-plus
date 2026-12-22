// ─────────────────────────────────────────────────────
// Just One+ — Dinlenme Zamanlayıcısı Global State
// Riverpod StateNotifier — Kronometre (yukarı sayım)
// + Countdown (geri sayım) desteği.
// Antrenman sayacından tamamen bağımsız çalışır.
// ─────────────────────────────────────────────────────

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../timer/presentation/services/timer_audio_service.dart';

// ═══════════════════════════════════════════════════
// STATE MODEL
// ═══════════════════════════════════════════════════

class RestTimerState {
  /// Sayaç çalışıyor mu.
  final bool isRunning;

  /// Geçen süre (saniye cinsinden, yukarı sayım).
  final int elapsedSeconds;

  /// Panel genişletilmiş mi (expanded) yoksa mini bar mı (minimized).
  final bool isExpanded;

  /// Countdown modu: toplam dinlenme süresi (saniye).
  /// 0 ise count-up (kronometre) modunda çalışır.
  final int totalSeconds;

  const RestTimerState({
    this.isRunning = false,
    this.elapsedSeconds = 0,
    this.isExpanded = false,
    this.totalSeconds = 0,
  });

  /// Countdown modunda mı (belirli bir süre var)?
  bool get isCountdown => totalSeconds > 0;

  /// Countdown modunda kalan süre (saniye).
  int get remainingSeconds =>
      isCountdown ? (totalSeconds - elapsedSeconds).clamp(0, totalSeconds) : 0;

  /// Countdown ilerleme oranı (0.0 → 1.0).
  double get progress =>
      isCountdown && totalSeconds > 0
          ? (elapsedSeconds / totalSeconds).clamp(0.0, 1.0)
          : 0.0;

  RestTimerState copyWith({
    bool? isRunning,
    int? elapsedSeconds,
    bool? isExpanded,
    int? totalSeconds,
  }) {
    return RestTimerState(
      isRunning: isRunning ?? this.isRunning,
      elapsedSeconds: elapsedSeconds ?? this.elapsedSeconds,
      isExpanded: isExpanded ?? this.isExpanded,
      totalSeconds: totalSeconds ?? this.totalSeconds,
    );
  }

  /// Gösterilecek süreyi biçimlendirilmiş string olarak döndürür (MM:SS).
  /// Countdown modunda kalan süreyi, count-up modunda geçen süreyi gösterir.
  String get formattedTime {
    final displaySeconds = isCountdown ? remainingSeconds : elapsedSeconds;
    final minutes = (displaySeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (displaySeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }
}

// ═══════════════════════════════════════════════════
// NOTIFIER
// ═══════════════════════════════════════════════════

class RestTimerNotifier extends StateNotifier<RestTimerState> {
  RestTimerNotifier() : super(const RestTimerState());

  Timer? _timer;
  DateTime? _startedAt;

  /// Sayacı başlat.
  /// [expanded] true → panel genişletilmiş açılır (manuel tetikleme).
  /// [expanded] false → panel mini bar olarak açılır (otomatik tetikleme).
  /// [durationSeconds] > 0 → countdown (geri sayım) modu.
  /// [durationSeconds] == 0 → count-up (kronometre) modu.
  void start({bool expanded = true, int durationSeconds = 0}) {
    // Zaten çalışıyorsa önce durdur, sıfırla ve tekrar başlat
    _timer?.cancel();
    _startedAt = DateTime.now();
    state = RestTimerState(
      isRunning: true,
      elapsedSeconds: 0,
      isExpanded: expanded,
      totalSeconds: durationSeconds,
    );
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (state.isRunning && _startedAt != null) {
        final elapsed = DateTime.now().difference(_startedAt!).inSeconds;
        final clampedElapsed = elapsed.clamp(0, 99999);

        // Countdown modunda süre dolduğunda otomatik durdur
        if (state.isCountdown && clampedElapsed >= state.totalSeconds) {
          _onCountdownComplete();
          return;
        }

        state = state.copyWith(elapsedSeconds: clampedElapsed);
      }
    });
  }

  /// Countdown sıfıra ulaştığında çağrılır.
  /// Haptic + ses efekti + timer durdurma.
  void _onCountdownComplete() {
    // Son state güncellemesi — kalan süre 0
    state = state.copyWith(elapsedSeconds: state.totalSeconds);

    // Haptic titreşim
    HapticFeedback.heavyImpact();

    // Ses efekti (bip)
    try {
      TimerAudioService.instance.playCountdownBeep();
    } catch (_) {
      // Ses servisi kullanılamıyorsa sessiz devam et
    }

    // Timer'ı durdur ve paneli kapat
    stop();
  }

  /// Uygulama arka plandan döndüğünde timer'ı senkronize et.
  void syncAfterResume() {
    if (!state.isRunning || _startedAt == null) return;
    final elapsed = DateTime.now().difference(_startedAt!).inSeconds;

    // Countdown modunda süre dolmuşsa otomatik durdur
    if (state.isCountdown && elapsed >= state.totalSeconds) {
      _onCountdownComplete();
      return;
    }

    state = state.copyWith(elapsedSeconds: elapsed.clamp(0, 99999));
  }

  /// Sayacı durdur, sıfırla ve paneli kapat.
  void stop() {
    _timer?.cancel();
    _timer = null;
    _startedAt = null;
    state = const RestTimerState();
  }

  /// Paneli genişlet (expanded).
  void expand() {
    state = state.copyWith(isExpanded: true);
  }

  /// Paneli küçült (minimized / mini bar).
  void minimize() {
    state = state.copyWith(isExpanded: false);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _timer = null;
    _startedAt = null;
    super.dispose();
  }
}

// ═══════════════════════════════════════════════════
// PROVIDER
// ═══════════════════════════════════════════════════

/// Global dinlenme zamanlayıcısı provider'ı.
/// autoDispose KULLANILMAZ — antrenman süresince yaşaması gerekir.
final restTimerProvider =
    StateNotifierProvider<RestTimerNotifier, RestTimerState>(
  (ref) => RestTimerNotifier(),
);
