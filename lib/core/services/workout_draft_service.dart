// ─────────────────────────────────────────────────────
// Just One+ — Workout Draft Service
// Antrenman Auto-Save & Recovery altyapısı.
// SharedPreferences üzerinde JSON olarak çalışır.
// Ağırlık antrenmanları (planned/free) + Just Timer
// (AMRAP/EMOM/TABATA/FOR TIME) oturumlarını kapsar.
//
// Güvenlik:
//  - Corrupted JSON → sessizce sil, null dön.
//  - 24 saat yaş limiti → eski draftlar otomatik temizlenir.
//  - Maksimum draft boyutu → 500KB (aşılırsa kaydetme)
// ─────────────────────────────────────────────────────

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Draft tipi — hangi ekrana yönlendirileceğini belirler.
enum DraftType {
  /// Planlı ağırlık antrenmanı (workout_session_screen)
  planned,

  /// Serbest ağırlık antrenmanı (active_workout_screen)
  free,

  /// Just Timer oturumu (active_timer_screen)
  timer,
}

/// SharedPreferences'dan okunan draft verisi.
///
/// [type] alanına göre recovery akışı belirlenir:
///  - [DraftType.planned] → WorkoutSessionScreen'e rehydrate
///  - [DraftType.free] → ActiveWorkoutScreen'e rehydrate
///  - [DraftType.timer] → ActiveTimerScreen'e rehydrate
class DraftData {
  /// Draft format versiyonu (ileriye dönük uyumluluk).
  final int version;

  /// Draft tipi.
  final DraftType type;

  /// Kaydedilme zamanı (ISO 8601).
  final DateTime savedAt;

  /// Geçen süre (saniye cinsinden).
  final int elapsedSeconds;

  /// Antrenman/oturum adı (Recovery dialog'da gösterilir).
  final String displayName;

  /// Ham JSON verisi — ekrana özel alanları içerir.
  final Map<String, dynamic> data;

  const DraftData({
    required this.version,
    required this.type,
    required this.savedAt,
    required this.elapsedSeconds,
    required this.displayName,
    required this.data,
  });

  /// Draft 24 saatten eski mi?
  bool get isExpired =>
      DateTime.now().difference(savedAt) > const Duration(hours: 24);

  /// Formatlı süre metni (ör: "23 dk").
  String get formattedDuration {
    final minutes = elapsedSeconds ~/ 60;
    if (minutes < 1) return '<1 dk';
    if (minutes >= 60) {
      final h = minutes ~/ 60;
      final m = minutes % 60;
      return m > 0 ? '$h sa $m dk' : '$h sa';
    }
    return '$minutes dk';
  }

  /// JSON'dan factory constructor.
  factory DraftData.fromJson(Map<String, dynamic> json) {
    return DraftData(
      version: json['version'] as int? ?? 1,
      type: DraftType.values[json['type'] as int? ?? 0],
      savedAt: DateTime.parse(json['savedAt'] as String),
      elapsedSeconds: json['elapsedSeconds'] as int? ?? 0,
      displayName: json['displayName'] as String? ?? 'Antrenman',
      data: json['data'] as Map<String, dynamic>? ?? {},
    );
  }

  /// JSON'a dönüştür.
  Map<String, dynamic> toJson() => {
        'version': version,
        'type': type.index,
        'savedAt': savedAt.toIso8601String(),
        'elapsedSeconds': elapsedSeconds,
        'displayName': displayName,
        'data': data,
      };
}

/// Antrenman Auto-Save & Recovery servisi.
///
/// **Kullanım Kuralları:**
/// - `saveDraft()` → her set tamamlanma + 30sn timer ile çağrılır
/// - `loadDraft()` → MemberHomeScreen açılışında çağrılır
/// - `clearDraft()` → normal çıkış, kaydetme veya "Taslağı Sil" ile çağrılır
///
/// **Güvenlik Garantileri:**
/// - Corrupted JSON → draft sessizce silinir, null döner
/// - 24 saat yaş limiti → `isExpired` ile kontrol, otomatik temizlik
/// - 500KB boyut limiti → aşılırsa kaydetmez (state çok büyümüşse)
class WorkoutDraftService {
  static const _draftKey = 'workout_draft_v1';
  static const _maxDraftBytes = 500 * 1024; // 500 KB
  static const _currentVersion = 1;

  // ═══════════════════════════════════════════════════
  // KAYDETME (Auto-Save)
  // ═══════════════════════════════════════════════════

  /// Ağırlık antrenmanı draftını kaydeder (planned / free).
  ///
  /// [workoutJson] → WorkoutSessionModel.toJson() verisi (planned için).
  /// [exerciseData] → `Map<exerciseId, ExerciseEntryResult>` verileri.
  /// [completedExerciseIds] → Tamamlanan egzersiz ID'leri.
  /// [skippedExerciseIds] → Atlanan egzersiz ID'leri.
  /// [exercises] → Serbest antrenman egzersiz listesi (free için).
  Future<bool> saveWorkoutDraft({
    required DraftType type,
    required String workoutName,
    required int elapsedSeconds,
    Map<String, dynamic>? workoutJson,
    Map<String, Map<String, dynamic>>? exerciseData,
    Set<String>? completedExerciseIds,
    Set<String>? skippedExerciseIds,
    List<Map<String, dynamic>>? exercises,
    String? workoutNote,
    DateTime? startTime,
    int totalPausedMs = 0,
    bool isPaused = false,
  }) async {
    final draft = DraftData(
      version: _currentVersion,
      type: type,
      savedAt: DateTime.now(),
      elapsedSeconds: elapsedSeconds,
      displayName: workoutName,
      data: {
        if (workoutJson != null) 'workoutJson': workoutJson,
        if (exerciseData != null) 'exerciseData': exerciseData,
        if (completedExerciseIds != null)
          'completedExerciseIds': completedExerciseIds.toList(),
        if (skippedExerciseIds != null)
          'skippedExerciseIds': skippedExerciseIds.toList(),
        if (exercises != null) 'exercises': exercises,
        if (workoutNote != null) 'workoutNote': workoutNote,
        if (startTime != null) 'startTime': startTime.toIso8601String(),
        'totalPausedMs': totalPausedMs,
        'isPaused': isPaused,
      },
    );

    return _saveDraft(draft);
  }

  /// Just Timer oturumunu kaydeder (AMRAP / EMOM / TABATA / FOR TIME).
  ///
  /// [timerMode] → 'amrap', 'forTime', 'emom', 'tabata'.
  /// [configJson] → TimerConfig serialized verisi.
  /// [roundCounter] → Mevcut tur sayacı (AMRAP/FOR TIME).
  /// [currentStepIndex] → Timer engine'deki mevcut step.
  /// [roundLogs] → Kaydedilmiş tur logları.
  Future<bool> saveTimerDraft({
    required String timerMode,
    required String displayName,
    required int elapsedSeconds,
    required Map<String, dynamic> configJson,
    int roundCounter = 0,
    int currentStepIndex = 0,
    List<Map<String, dynamic>>? roundLogs,
  }) async {
    final draft = DraftData(
      version: _currentVersion,
      type: DraftType.timer,
      savedAt: DateTime.now(),
      elapsedSeconds: elapsedSeconds,
      displayName: displayName,
      data: {
        'timerMode': timerMode,
        'config': configJson,
        'roundCounter': roundCounter,
        'currentStepIndex': currentStepIndex,
        if (roundLogs != null) 'roundLogs': roundLogs,
      },
    );

    return _saveDraft(draft);
  }

  // ═══════════════════════════════════════════════════
  // OKUMA (Recovery)
  // ═══════════════════════════════════════════════════

  /// Kaydedilmiş draft'ı okur.
  ///
  /// **Güvenlik:**
  /// - JSON parse hatası → draft silinir, `null` döner
  /// - Versiyon uyumsuzluğu → draft silinir, `null` döner
  Future<DraftData?> loadDraft() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonStr = prefs.getString(_draftKey);
      if (jsonStr == null || jsonStr.isEmpty) return null;

      final json = jsonDecode(jsonStr) as Map<String, dynamic>;
      final draft = DraftData.fromJson(json);

      // Versiyon kontrolü
      if (draft.version != _currentVersion) {
        debugPrint('⚠️ [DraftService] Version mismatch '
            '(got ${draft.version}, expected $_currentVersion). '
            'Clearing stale draft.');
        await clearDraft();
        return null;
      }

      return draft;
    } catch (e) {
      // ── Corrupted data → sessizce sil ──
      debugPrint('⚠️ [DraftService] Corrupted draft detected, clearing: $e');
      await clearDraft();
      return null;
    }
  }

  /// Draft var mı kontrol eder (lightweight — parse etmez).
  Future<bool> hasDraft() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.containsKey(_draftKey);
    } catch (_) {
      return false;
    }
  }

  // ═══════════════════════════════════════════════════
  // TEMİZLEME
  // ═══════════════════════════════════════════════════

  /// Draft'ı siler.
  ///
  /// Çağrılma noktaları:
  /// - Antrenman normal bitirildiğinde (Kaydet & Kapat)
  /// - "Kaydetmeden Çık" seçildiğinde
  /// - Recovery dialog'da "Taslağı Sil" dendiğinde
  /// - Recovery dialog'da "Devam Et" seçilip ekrana yönlendirildiğinde
  /// - 24 saat yaş limiti aşıldığında
  Future<void> clearDraft() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_draftKey);
      debugPrint('🗑️ [DraftService] Draft cleared.');
    } catch (e) {
      debugPrint('⚠️ [DraftService] Clear error: $e');
    }
  }

  // ═══════════════════════════════════════════════════
  // PRIVATE — Ortak Kayıt Mantığı
  // ═══════════════════════════════════════════════════

  /// Draft'ı JSON olarak SharedPreferences'a kaydeder.
  Future<bool> _saveDraft(DraftData draft) async {
    try {
      final jsonStr = jsonEncode(draft.toJson());

      // Boyut kontrolü (500KB limit)
      if (jsonStr.length > _maxDraftBytes) {
        debugPrint('⚠️ [DraftService] Draft too large '
            '(${jsonStr.length} bytes > $_maxDraftBytes). Skipping save.');
        return false;
      }

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_draftKey, jsonStr);
      debugPrint('💾 [DraftService] Draft saved '
          '(${draft.type.name}, ${draft.displayName}, '
          '${draft.elapsedSeconds}s, ${jsonStr.length} bytes).');
      return true;
    } catch (e, st) {
      debugPrint('⚠️ [DraftService] Save error: $e\n$st');
      return false;
    }
  }
}
