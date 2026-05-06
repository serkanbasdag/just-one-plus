// ─────────────────────────────────────────────────────
// Just One+ — Timer Audio & Haptics Service
// Senkronize ses efektleri + haptik geri bildirim.
// audioplayers + HapticFeedback.
// ─────────────────────────────────────────────────────

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

/// Zamanlayıcı ses & haptik yöneticisi.
/// Singleton — uygulama boyunca tek instance.
class TimerAudioService {
  TimerAudioService._();
  static final TimerAudioService instance = TimerAudioService._();

  final AudioPlayer _player = AudioPlayer();
  bool _isMuted = false;

  /// Sesi kapat/aç.
  bool get isMuted => _isMuted;
  set isMuted(bool val) => _isMuted = val;

  /// Geri sayım bip sesi (3-2-1).
  Future<void> playCountdownBeep() async {
    await _play('assets/audio/beep_countdown.wav');
    HapticFeedback.lightImpact();
  }

  /// Başlama/GO sinyali (tiz düdük).
  Future<void> playStartSignal() async {
    await _play('assets/audio/beep_start.wav');
    HapticFeedback.heavyImpact();
  }

  /// Dinlenme geçişi (yumuşak ton).
  Future<void> playRestSignal() async {
    await _play('assets/audio/beep_rest.wav');
    HapticFeedback.mediumImpact();
  }

  /// Bitiş sinyali.
  Future<void> playFinishSignal() async {
    await _play('assets/audio/beep_finish.wav');
    HapticFeedback.heavyImpact();
  }

  /// Tur atlama haptik.
  void hapticSkip() {
    HapticFeedback.selectionClick();
  }

  Future<void> _play(String assetPath) async {
    if (_isMuted) return;
    try {
      await _player.stop();
      await _player.play(AssetSource(assetPath.replaceFirst('assets/', '')));
    } catch (_) {
      // Ses çalamazsa sessizce devam et
    }
  }

  /// Kaynakları serbest bırak.
  void dispose() {
    _player.dispose();
  }
}
