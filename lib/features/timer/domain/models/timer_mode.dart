// ─────────────────────────────────────────────────────
// Just One+ — Timer Mode Enum & Extensions
// Her zamanlayıcı modu için accent renk, ikon ve etiket.
// ─────────────────────────────────────────────────────

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Zamanlayıcı modları.
enum TimerMode { amrap, forTime, emom, tabata }

/// TimerMode'a ait görsel özellikler.
extension TimerModeExtension on TimerMode {
  /// Mod accent rengi.
  Color get accentColor {
    switch (this) {
      case TimerMode.amrap:
        return const Color(0xFFFF6B35); // Turuncu
      case TimerMode.forTime:
        return const Color(0xFF2196F3); // Mavi
      case TimerMode.emom:
        return const Color(0xFF9C27B0); // Mor
      case TimerMode.tabata:
        return const Color(0xFF4CAF50); // Yeşil
    }
  }

  /// Mod ikonu (CupertinoIcons — outlined/lineal).
  IconData get icon {
    switch (this) {
      case TimerMode.amrap:
        return CupertinoIcons.loop_thick;      // Sonsuz döngü
      case TimerMode.forTime:
        return CupertinoIcons.timer;           // Outlined kronometre
      case TimerMode.emom:
        return CupertinoIcons.metronome;       // Ritmik saat
      case TimerMode.tabata:
        return CupertinoIcons.bolt;            // Outlined şimşek
    }
  }

  /// Ekranda gösterilecek kısa başlık.
  String get label {
    switch (this) {
      case TimerMode.amrap:
        return 'AMRAP';
      case TimerMode.forTime:
        return 'FOR TIME';
      case TimerMode.emom:
        return 'EMOM';
      case TimerMode.tabata:
        return 'TABATA';
    }
  }

  /// Modun alt açıklaması (Türkçe).
  String get subtitle {
    switch (this) {
      case TimerMode.amrap:
        return 'Sürede Maksimum Tur';
      case TimerMode.forTime:
        return 'Hedefe Karşı Yarış';
      case TimerMode.emom:
        return 'Her Dakika, Her Dakika';
      case TimerMode.tabata:
        return 'Aralıklı Antrenman';
    }
  }
}
