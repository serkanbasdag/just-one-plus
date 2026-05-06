// ─────────────────────────────────────────────────────
// Just One+ — Timer Audio & Haptics Service
// Senkronize ses efektleri + vocal coaching + haptik.
// audioplayers dual-player: bip + voice aynı anda.
// ─────────────────────────────────────────────────────

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

/// Zamanlayıcı ses & haptik yöneticisi.
/// Singleton — uygulama boyunca tek instance.
class TimerAudioService {
  TimerAudioService._();
  static final TimerAudioService instance = TimerAudioService._();

  // İki ayrı player: bip sesleri ve voice asla çakışmasın
  final AudioPlayer _beepPlayer = AudioPlayer();
  final AudioPlayer _voicePlayer = AudioPlayer();
  bool _isMuted = false;

  /// Sesi kapat/aç.
  bool get isMuted => _isMuted;
  set isMuted(bool val) => _isMuted = val;

  // ── Bip Sesleri ─────────────────────────────────────

  /// Geri sayım bip sesi (3-2-1).
  Future<void> playCountdownBeep() async {
    await _playBeep('audio/beep_countdown.wav');
    HapticFeedback.lightImpact();
  }

  /// Başlama/GO sinyali (tiz düdük).
  Future<void> playStartSignal() async {
    await _playBeep('audio/beep_start.wav');
    HapticFeedback.heavyImpact();
  }

  /// Dinlenme geçişi (yumuşak ton).
  Future<void> playRestBeep() async {
    await _playBeep('audio/beep_rest.wav');
    HapticFeedback.mediumImpact();
  }

  /// Bitiş sinyali — uzun ve tok bip.
  Future<void> playFinishBeep() async {
    await _playBeep('audio/beep_finish_long.wav');
    HapticFeedback.heavyImpact();
  }

  /// Tur atlama haptik.
  void hapticSkip() {
    HapticFeedback.selectionClick();
  }

  /// Tur sayacı artış haptik — daha belirgin.
  void hapticRoundTap() {
    HapticFeedback.mediumImpact();
  }

  // ── Vocal Coaching ──────────────────────────────────

  /// "Let's Go!" — antrenman başlarken.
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

  /// Kaynakları serbest bırak.
  void dispose() {
    _beepPlayer.dispose();
    _voicePlayer.dispose();
  }
}
