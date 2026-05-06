// ─────────────────────────────────────────────────────
// Just One+ — Timer Audio & Haptics Service
// Epic Transition: siren → gap → vocal coaching.
// audioplayers dual-player: bip + voice asla çakışmaz.
// ─────────────────────────────────────────────────────

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

/// Zamanlayıcı ses & haptik yöneticisi.
/// Singleton — uygulama boyunca tek instance.
class TimerAudioService {
  TimerAudioService._();
  static final TimerAudioService instance = TimerAudioService._();

  final AudioPlayer _beepPlayer = AudioPlayer();
  final AudioPlayer _voicePlayer = AudioPlayer();
  bool _isMuted = false;

  bool get isMuted => _isMuted;
  set isMuted(bool val) => _isMuted = val;

  // ── Bip Sesleri ─────────────────────────────────────

  /// Geri sayım bip sesi (3-2-1).
  Future<void> playCountdownBeep() async {
    await _playBeep('audio/beep_countdown.wav');
    HapticFeedback.lightImpact();
  }

  /// Bitiş sireni — uzun ve tok.
  Future<void> playFinishSiren() async {
    await _playBeep('audio/beep_finish_long.wav');
    HapticFeedback.heavyImpact();
  }

  /// Tur atlama haptik.
  void hapticSkip() {
    HapticFeedback.selectionClick();
  }

  /// Tur sayacı artış haptik.
  void hapticRoundTap() {
    HapticFeedback.mediumImpact();
  }

  // ── Vocal Coaching ──────────────────────────────────

  /// "Let's Go!" — work başlarken.
  Future<void> voiceStart() async {
    await _playVoice('audio/voice_start.wav');
  }

  /// "Rest and recover" — dinlenme başlarken.
  Future<void> voiceRest() async {
    await _playVoice('audio/voice_rest.wav');
  }

  /// "Workout finished. Well done!" — antrenman bitince.
  Future<void> voiceFinish() async {
    await _playVoice('audio/voice_finish.wav');
  }

  // ── Epic Transition Orchestration ───────────────────
  // T-0: siren → 600ms gap → vocal
  // Sesler üst üste binmez: siren beepPlayer'da,
  // vokal voicePlayer'da sıralı çalar.

  /// Set tamamlandı → work geçişi: siren + "Let's Go!"
  Future<void> epicTransitionToWork() async {
    await playFinishSiren();
    await Future.delayed(const Duration(milliseconds: 600));
    await voiceStart();
  }

  /// Set tamamlandı → rest geçişi: siren + "Rest and recover"
  Future<void> epicTransitionToRest() async {
    await playFinishSiren();
    await Future.delayed(const Duration(milliseconds: 600));
    await voiceRest();
  }

  /// Antrenman tamamen bitti: siren + "Workout finished!"
  Future<void> epicTransitionFinish() async {
    await playFinishSiren();
    await Future.delayed(const Duration(milliseconds: 600));
    await voiceFinish();
  }

  // ── Dahili ──────────────────────────────────────────

  Future<void> _playBeep(String assetPath) async {
    if (_isMuted) return;
    try {
      await _beepPlayer.stop();
      await _beepPlayer.play(AssetSource(assetPath));
    } catch (_) {}
  }

  Future<void> _playVoice(String assetPath) async {
    if (_isMuted) return;
    try {
      await _voicePlayer.stop();
      await _voicePlayer.play(AssetSource(assetPath));
    } catch (_) {}
  }

  void dispose() {
    _beepPlayer.dispose();
    _voicePlayer.dispose();
  }
}
