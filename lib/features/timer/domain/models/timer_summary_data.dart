// ─────────────────────────────────────────────────────
// Just One+ — Timer Summary Data (Sealed Class)
// Timer Summary ekranına aktarılan veri paketi.
// Sealed class ile 4 timer türünün ortak + özel alanları
// güvenle taşınır. Pattern matching ile UI farklılaşır.
// ─────────────────────────────────────────────────────

import 'timer_mode.dart';
import 'timer_config.dart';
import 'round_log.dart';
import '../../data/models/timer_session_model.dart';
import '../../presentation/providers/timer_engine_provider.dart';
import '../../../../features/workout/data/repositories/workout_session_repository.dart';

// ═══════════════════════════════════════════════════
// SEALED BASE CLASS
// ═══════════════════════════════════════════════════

/// Timer Summary ekranının veri kaynağı.
///
/// Her timer türü kendi alt sınıfında özel metrikleri taşır.
/// [isFromHistory] ile "read-only geçmiş" modu ayrışır.
sealed class TimerSummaryData {
  // ── Ortak Alanlar ──
  final TimerMode mode;
  final Duration totalElapsed;
  final TimerConfig config;
  final List<RoundLog> roundLogs;
  final bool isFromHistory;

  // ── History Modunda Kaydedilmiş Değerler ──
  final String? sessionId;
  final RpeLevel? savedRpe;
  final int? savedCalories;
  final int? savedHeartRate;
  final String? savedName;
  final String? savedNote;
  final DateTime? completedAt;

  const TimerSummaryData({
    required this.mode,
    required this.totalElapsed,
    required this.config,
    required this.roundLogs,
    this.isFromHistory = false,
    this.sessionId,
    this.savedRpe,
    this.savedCalories,
    this.savedHeartRate,
    this.savedName,
    this.savedNote,
    this.completedAt,
  });

  // ── Ortak Computed Properties ──

  /// Formatlı toplam süre (HH:MM:SS veya MM:SS).
  String get formattedDuration {
    final m = totalElapsed.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = totalElapsed.inSeconds.remainder(60).toString().padLeft(2, '0');
    if (totalElapsed.inHours > 0) {
      return '${totalElapsed.inHours.toString().padLeft(2, '0')}:$m:$s';
    }
    return '$m:$s';
  }

  /// Toplam süre dakika cinsinden (kalori hesabı için).
  int get durationMinutes => totalElapsed.inMinutes;

  /// Paylaşım metni — her alt sınıf hero metric'e göre override eder.
  String get shareText;

  // ── Factory Constructors ──

  /// [TimerEngineState]'den oluşturur (antrenman bitişi).
  factory TimerSummaryData.fromEngineState(TimerEngineState state) {
    final config = state.config;
    final mode = config.mode;
    final elapsed = state.totalElapsed;
    final logs = state.roundLogs;

    return switch (mode) {
      TimerMode.amrap => AmrapSummaryData(
          mode: mode,
          totalElapsed: elapsed,
          config: config,
          roundLogs: logs,
          roundCount: state.roundCounter,
          averageRoundSeconds: state.averageRoundSeconds,
          fastestRound: _minSplit(logs),
          slowestRound: _maxSplit(logs),
        ),
      TimerMode.forTime => ForTimeSummaryData(
          mode: mode,
          totalElapsed: elapsed,
          config: config,
          roundLogs: logs,
          roundCount: state.roundCounter,
          averageRoundSeconds: state.averageRoundSeconds,
          timeCap: _extractTimeCap(config),
        ),
      TimerMode.emom => EmomSummaryData(
          mode: mode,
          totalElapsed: elapsed,
          config: config,
          roundLogs: logs,
          completedRounds: logs.where((l) => !l.wasSkipped).length,
          totalPlannedRounds: _totalPlannedRounds(config),
          skippedRounds: logs.where((l) => l.wasSkipped).length,
          isDeathBy: config.isDeathBy,
        ),
      TimerMode.tabata => TabataSummaryData(
          mode: mode,
          totalElapsed: elapsed,
          config: config,
          roundLogs: logs,
          totalWorkTime: _calcTotalWork(config),
          totalRestTime: _calcTotalRest(config),
          totalSets: config.blocks.length,
          roundsPerSet: config.blocks.isNotEmpty
              ? config.blocks.first.rounds
              : 0,
        ),
    };
  }

  /// [TimerSession]'dan oluşturur (geçmiş kayıt — read-only).
  factory TimerSummaryData.fromHistory(TimerSession session) {
    final mode = session.timerMode ?? TimerMode.amrap;
    final elapsed = session.totalDuration;
    final logs = session.roundLogs;
    final config = _rebuildConfig(mode, session.config);

    final base = (
      mode: mode,
      totalElapsed: elapsed,
      config: config,
      roundLogs: logs,
      isFromHistory: true,
      sessionId: session.id,
      savedRpe: RpeLevel.fromKey(session.rpeLevel),
      savedCalories: session.estimatedCalories,
      savedHeartRate: session.heartRateAvg,
      savedName: session.workoutName,
      savedNote: session.workoutNote,
      completedAt: session.createdAt,
    );

    return switch (mode) {
      TimerMode.amrap => AmrapSummaryData(
          mode: base.mode,
          totalElapsed: base.totalElapsed,
          config: base.config,
          roundLogs: base.roundLogs,
          isFromHistory: base.isFromHistory,
          sessionId: base.sessionId,
          savedRpe: base.savedRpe,
          savedCalories: base.savedCalories,
          savedHeartRate: base.savedHeartRate,
          savedName: base.savedName,
          savedNote: base.savedNote,
          completedAt: base.completedAt,
          roundCount: session.roundCount,
          averageRoundSeconds: session.avgRoundSeconds,
          fastestRound: _minSplit(logs),
          slowestRound: _maxSplit(logs),
        ),
      TimerMode.forTime => ForTimeSummaryData(
          mode: base.mode,
          totalElapsed: base.totalElapsed,
          config: base.config,
          roundLogs: base.roundLogs,
          isFromHistory: base.isFromHistory,
          sessionId: base.sessionId,
          savedRpe: base.savedRpe,
          savedCalories: base.savedCalories,
          savedHeartRate: base.savedHeartRate,
          savedName: base.savedName,
          savedNote: base.savedNote,
          completedAt: base.completedAt,
          roundCount: session.roundCount,
          averageRoundSeconds: session.avgRoundSeconds,
          timeCap: _extractTimeCap(config),
        ),
      TimerMode.emom => EmomSummaryData(
          mode: base.mode,
          totalElapsed: base.totalElapsed,
          config: base.config,
          roundLogs: base.roundLogs,
          isFromHistory: base.isFromHistory,
          sessionId: base.sessionId,
          savedRpe: base.savedRpe,
          savedCalories: base.savedCalories,
          savedHeartRate: base.savedHeartRate,
          savedName: base.savedName,
          savedNote: base.savedNote,
          completedAt: base.completedAt,
          completedRounds: logs.where((l) => !l.wasSkipped).length,
          totalPlannedRounds: _totalPlannedRounds(config),
          skippedRounds: logs.where((l) => l.wasSkipped).length,
          isDeathBy: config.isDeathBy,
        ),
      TimerMode.tabata => TabataSummaryData(
          mode: base.mode,
          totalElapsed: base.totalElapsed,
          config: base.config,
          roundLogs: base.roundLogs,
          isFromHistory: base.isFromHistory,
          sessionId: base.sessionId,
          savedRpe: base.savedRpe,
          savedCalories: base.savedCalories,
          savedHeartRate: base.savedHeartRate,
          savedName: base.savedName,
          savedNote: base.savedNote,
          completedAt: base.completedAt,
          totalWorkTime: _calcTotalWork(config),
          totalRestTime: _calcTotalRest(config),
          totalSets: config.blocks.length,
          roundsPerSet: config.blocks.isNotEmpty
              ? config.blocks.first.rounds
              : 0,
        ),
    };
  }

  /// [ActivityLogEntry]'den oluşturur (Aktivite Günlüğü → read-only).
  factory TimerSummaryData.fromActivityLog(
    dynamic /* ActivityLogEntry */ entry,
  ) {
    // ActivityLogEntry field'larını oku
    final String subtype = (entry as dynamic).activitySubtype as String;
    final Duration elapsed = (entry as dynamic).totalDuration as Duration;
    final int roundCount = (entry as dynamic).primaryMetric as int;
    final List<RoundLog> logs = (entry as dynamic).parsedRoundLogs as List<RoundLog>;
    final Map<String, dynamic> configRaw = (entry as dynamic).detailData as Map<String, dynamic>;
    final String? rpeKey = (entry as dynamic).rpeLevel as String?;
    final int calories = (entry as dynamic).estimatedCalories as int;
    final int? heartRate = (entry as dynamic).heartRateAvg as int?;
    final String displayName = (entry as dynamic).displayName as String;
    final String? workoutNotes = (entry as dynamic).workoutNotes as String?;
    final DateTime completedAt = (entry as dynamic).completedAt as DateTime;
    final String entryId = (entry as dynamic).id as String;

    // ActivitySubtype → TimerMode
    final mode = switch (subtype) {
      'amrap' => TimerMode.amrap,
      'forTime' => TimerMode.forTime,
      'emom' => TimerMode.emom,
      'tabata' => TimerMode.tabata,
      _ => TimerMode.amrap,
    };

    final config = _rebuildConfig(mode, configRaw);
    final savedRpe = RpeLevel.fromKey(rpeKey);
    // Engine ile tutarlı hesaplama: split sürelerinin ortalaması
    final avgSeconds = logs.isNotEmpty
        ? logs.fold<int>(0, (sum, l) => sum + l.splitTime.inSeconds) / logs.length
        : 0.0;

    return switch (mode) {
      TimerMode.amrap => AmrapSummaryData(
          mode: mode,
          totalElapsed: elapsed,
          config: config,
          roundLogs: logs,
          isFromHistory: true,
          sessionId: entryId,
          savedRpe: savedRpe,
          savedCalories: calories > 0 ? calories : null,
          savedHeartRate: heartRate,
          savedName: displayName,
          savedNote: workoutNotes,
          completedAt: completedAt,
          roundCount: roundCount,
          averageRoundSeconds: avgSeconds,
          fastestRound: _minSplit(logs),
          slowestRound: _maxSplit(logs),
        ),
      TimerMode.forTime => ForTimeSummaryData(
          mode: mode,
          totalElapsed: elapsed,
          config: config,
          roundLogs: logs,
          isFromHistory: true,
          sessionId: entryId,
          savedRpe: savedRpe,
          savedCalories: calories > 0 ? calories : null,
          savedHeartRate: heartRate,
          savedName: displayName,
          savedNote: workoutNotes,
          completedAt: completedAt,
          roundCount: roundCount,
          averageRoundSeconds: avgSeconds,
          timeCap: _extractTimeCap(config),
        ),
      TimerMode.emom => EmomSummaryData(
          mode: mode,
          totalElapsed: elapsed,
          config: config,
          roundLogs: logs,
          isFromHistory: true,
          sessionId: entryId,
          savedRpe: savedRpe,
          savedCalories: calories > 0 ? calories : null,
          savedHeartRate: heartRate,
          savedName: displayName,
          savedNote: workoutNotes,
          completedAt: completedAt,
          completedRounds: logs.where((l) => !l.wasSkipped).length,
          totalPlannedRounds: _totalPlannedRounds(config),
          skippedRounds: logs.where((l) => l.wasSkipped).length,
          isDeathBy: config.isDeathBy,
        ),
      TimerMode.tabata => TabataSummaryData(
          mode: mode,
          totalElapsed: elapsed,
          config: config,
          roundLogs: logs,
          isFromHistory: true,
          sessionId: entryId,
          savedRpe: savedRpe,
          savedCalories: calories > 0 ? calories : null,
          savedHeartRate: heartRate,
          savedName: displayName,
          savedNote: workoutNotes,
          completedAt: completedAt,
          totalWorkTime: _calcTotalWork(config),
          totalRestTime: _calcTotalRest(config),
          totalSets: config.blocks.length,
          roundsPerSet: config.blocks.isNotEmpty
              ? config.blocks.first.rounds
              : 0,
        ),
    };
  }

  // ── Private Helpers ──

  /// Round log'larından en kısa split süresini bulur.
  static Duration? _minSplit(List<RoundLog> logs) {
    final valid = logs.where((l) => !l.wasSkipped).toList();
    if (valid.isEmpty) return null;
    return valid
        .map((l) => l.splitTime)
        .reduce((a, b) => a < b ? a : b);
  }

  /// Round log'larından en uzun split süresini bulur.
  static Duration? _maxSplit(List<RoundLog> logs) {
    final valid = logs.where((l) => !l.wasSkipped).toList();
    if (valid.isEmpty) return null;
    return valid
        .map((l) => l.splitTime)
        .reduce((a, b) => a > b ? a : b);
  }

  /// FOR TIME time cap'i — ilk bloğun workDuration'ı.
  /// Duration.zero ise sınırsız (null döner).
  static Duration? _extractTimeCap(TimerConfig config) {
    if (config.blocks.isEmpty) return null;
    final cap = config.blocks.first.workDuration;
    return cap > Duration.zero ? cap : null;
  }

  /// EMOM planlanan toplam tur sayısı.
  static int _totalPlannedRounds(TimerConfig config) {
    return config.blocks.fold<int>(0, (sum, b) => sum + b.rounds);
  }

  /// Toplam aktif çalışma süresi (tüm bloklardan).
  static Duration _calcTotalWork(TimerConfig config) {
    var total = Duration.zero;
    for (final b in config.blocks) {
      total += b.workDuration * b.rounds;
    }
    return total;
  }

  /// Toplam dinlenme süresi (tur arası + set arası).
  static Duration _calcTotalRest(TimerConfig config) {
    var total = Duration.zero;
    for (int i = 0; i < config.blocks.length; i++) {
      final b = config.blocks[i];
      // Tur arası dinlenme: (rounds - 1) × restDuration
      total += b.restDuration * (b.rounds > 0 ? b.rounds - 1 : 0);
      // Set arası dinlenme
      if (i > 0) total += config.restBetweenBlocks;
    }
    return total;
  }

  /// Serialized config map → TimerConfig (geçmiş kayıtlar için).
  static TimerConfig _rebuildConfig(
    TimerMode mode,
    Map<String, dynamic> raw,
  ) {
    final blocksRaw = raw['blocks'] as List<dynamic>? ?? [];
    final blocks = blocksRaw.map((b) {
      final m = b as Map<String, dynamic>;
      return TimerBlock(
        workDuration: Duration(seconds: m['work_seconds'] as int? ?? 0),
        restDuration: Duration(seconds: m['rest_seconds'] as int? ?? 0),
        rounds: m['rounds'] as int? ?? 1,
      );
    }).toList();

    return TimerConfig(
      mode: mode,
      blocks: blocks,
      restBetweenBlocks: Duration(
        seconds: raw['rest_between_blocks_seconds'] as int? ?? 0,
      ),
      isDeathBy: raw['is_death_by'] as bool? ?? false,
    );
  }
}

// ═══════════════════════════════════════════════════
// AMRAP — "As Many Rounds As Possible"
// Hero Metric: Tur Sayısı
// ═══════════════════════════════════════════════════

final class AmrapSummaryData extends TimerSummaryData {
  final int roundCount;
  final double averageRoundSeconds;
  final Duration? fastestRound;
  final Duration? slowestRound;

  const AmrapSummaryData({
    required super.mode,
    required super.totalElapsed,
    required super.config,
    required super.roundLogs,
    super.isFromHistory,
    super.sessionId,
    super.savedRpe,
    super.savedCalories,
    super.savedHeartRate,
    super.savedName,
    super.savedNote,
    super.completedAt,
    required this.roundCount,
    required this.averageRoundSeconds,
    this.fastestRound,
    this.slowestRound,
  });

  /// Formatlı ortalama tur süresi.
  String get formattedAvgRound =>
      '${averageRoundSeconds.toStringAsFixed(1)}s';

  /// Formatlı en hızlı tur.
  String? get formattedFastest => fastestRound != null
      ? _fmtSplit(fastestRound!)
      : null;

  /// Formatlı en yavaş tur.
  String? get formattedSlowest => slowestRound != null
      ? _fmtSplit(slowestRound!)
      : null;

  @override
  String get shareText =>
      'Just One+ ile AMRAP antrenmanını tamamladım! '
      '$roundCount Tur · Süre: $formattedDuration';
}

// ═══════════════════════════════════════════════════
// FOR TIME — "Hedefe Karşı Yarış"
// Hero Metric: Bitirme Süresi
// ═══════════════════════════════════════════════════

final class ForTimeSummaryData extends TimerSummaryData {
  final Duration? timeCap;
  final int roundCount;
  final double averageRoundSeconds;

  const ForTimeSummaryData({
    required super.mode,
    required super.totalElapsed,
    required super.config,
    required super.roundLogs,
    super.isFromHistory,
    super.sessionId,
    super.savedRpe,
    super.savedCalories,
    super.savedHeartRate,
    super.savedName,
    super.savedNote,
    super.completedAt,
    this.timeCap,
    required this.roundCount,
    required this.averageRoundSeconds,
  });

  /// Time cap var mı?
  bool get hasTimeCap => timeCap != null;

  /// Time cap kullanım yüzdesi (0.0 – 100.0).
  double? get timeCapUsagePercent {
    if (timeCap == null || timeCap! == Duration.zero) return null;
    return (totalElapsed.inSeconds / timeCap!.inSeconds * 100)
        .clamp(0.0, 100.0);
  }

  /// Kalan süre (time cap - gerçek süre).
  Duration? get remainingTime {
    if (timeCap == null) return null;
    final r = timeCap! - totalElapsed;
    return r.isNegative ? Duration.zero : r;
  }

  /// Formatlı kalan süre.
  String? get formattedRemaining =>
      remainingTime != null ? _fmtSplit(remainingTime!) : null;

  /// Formatlı ortalama tur süresi.
  String get formattedAvgRound =>
      '${averageRoundSeconds.toStringAsFixed(1)}s';

  @override
  String get shareText {
    final capInfo = hasTimeCap
        ? ' (Cap: ${_fmtDuration(timeCap!)})'
        : '';
    return 'Just One+ ile FOR TIME antrenmanını tamamladım! '
        '$formattedDuration$capInfo';
  }
}

// ═══════════════════════════════════════════════════
// EMOM — "Every Minute on the Minute"
// Hero Metric: Tamamlama Oranı
// ═══════════════════════════════════════════════════

final class EmomSummaryData extends TimerSummaryData {
  final int completedRounds;
  final int totalPlannedRounds;
  final int skippedRounds;
  final bool isDeathBy;

  const EmomSummaryData({
    required super.mode,
    required super.totalElapsed,
    required super.config,
    required super.roundLogs,
    super.isFromHistory,
    super.sessionId,
    super.savedRpe,
    super.savedCalories,
    super.savedHeartRate,
    super.savedName,
    super.savedNote,
    super.completedAt,
    required this.completedRounds,
    required this.totalPlannedRounds,
    required this.skippedRounds,
    required this.isDeathBy,
  });

  /// Tamamlama oranı (0.0 – 1.0).
  double get completionRatio {
    if (totalPlannedRounds == 0) return 0.0;
    return (completedRounds / totalPlannedRounds).clamp(0.0, 1.0);
  }

  /// Tamamlama yüzdesi (0 – 100).
  int get completionPercent => (completionRatio * 100).round();

  /// Formatlı tamamlama metni: "10/10" veya "∞ mod".
  String get formattedCompletion =>
      isDeathBy ? '$completedRounds (∞)' : '$completedRounds/$totalPlannedRounds';

  @override
  String get shareText =>
      'Just One+ ile EMOM antrenmanını tamamladım! '
      '$formattedCompletion Tur · Süre: $formattedDuration';
}

// ═══════════════════════════════════════════════════
// TABATA — "Aralıklı Antrenman"
// Hero Metric: Work/Rest Oranı
// ═══════════════════════════════════════════════════

final class TabataSummaryData extends TimerSummaryData {
  final Duration totalWorkTime;
  final Duration totalRestTime;
  final int totalSets;
  final int roundsPerSet;

  const TabataSummaryData({
    required super.mode,
    required super.totalElapsed,
    required super.config,
    required super.roundLogs,
    super.isFromHistory,
    super.sessionId,
    super.savedRpe,
    super.savedCalories,
    super.savedHeartRate,
    super.savedName,
    super.savedNote,
    super.completedAt,
    required this.totalWorkTime,
    required this.totalRestTime,
    required this.totalSets,
    required this.roundsPerSet,
  });

  /// Çalışma oranı (0.0 – 1.0).
  double get workRatio {
    final total = totalWorkTime.inSeconds + totalRestTime.inSeconds;
    if (total == 0) return 0.0;
    return totalWorkTime.inSeconds / total;
  }

  /// Çalışma yüzdesi (0 – 100).
  int get workPercent => (workRatio * 100).round();

  /// Dinlenme yüzdesi (0 – 100).
  int get restPercent => 100 - workPercent;

  /// Formatlı set × tur metni: "8 × 1" veya "8 × 3".
  String get formattedSetsRounds =>
      totalSets > 1 ? '$roundsPerSet × $totalSets Set' : '$roundsPerSet Tur';

  /// Her bloğun work/rest süreleri (bar gösterimi için).
  String get formattedWorkRest {
    if (config.blocks.isEmpty) return '';
    final b = config.blocks.first;
    return '${b.workDuration.inSeconds}s Çalışma / ${b.restDuration.inSeconds}s Dinlenme';
  }

  @override
  String get shareText =>
      'Just One+ ile TABATA antrenmanını tamamladım! '
      '$formattedSetsRounds · %$workPercent Aktif · Süre: $formattedDuration';
}

// ═══════════════════════════════════════════════════
// YARDIMCI FONKSİYONLAR (dosya seviyesi)
// ═══════════════════════════════════════════════════

/// Split süresini okunabilir formata çevirir: "1dk 22s" veya "42s".
String _fmtSplit(Duration d) {
  final m = d.inMinutes.remainder(60);
  final s = d.inSeconds.remainder(60);
  return m > 0 ? '${m}dk ${s}s' : '${s}s';
}

/// Duration'ı MM:SS formatına çevirir.
String _fmtDuration(Duration d) {
  final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
  final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
  if (d.inHours > 0) {
    return '${d.inHours.toString().padLeft(2, '0')}:$m:$s';
  }
  return '$m:$s';
}
