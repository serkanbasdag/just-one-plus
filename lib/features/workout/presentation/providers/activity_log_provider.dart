// ─────────────────────────────────────────────────────
// Just One+ — Activity Log Providers
// Riverpod state management for Aktivite Günlüğüm.
// Filter state + paginated async notifier + stats.
// ─────────────────────────────────────────────────────

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/activity_log_model.dart';
import '../../data/repositories/activity_log_repository.dart';
import '../../../home/presentation/providers/daily_metrics_provider.dart';
import '../../../profile/data/profile_stats_repository.dart';
import '../../../league/data/repositories/league_repository.dart';

// ═══════════════════════════════════════════════════
// 1) FİLTRE STATE — Arama, tarih, tip
// ═══════════════════════════════════════════════════

class ActivityLogFilterState {
  final String searchQuery;
  final DateTime? dateFrom;
  final DateTime? dateTo;
  final String? activityType; // null = 'Tümü', 'timer', 'workout'

  const ActivityLogFilterState({
    this.searchQuery = '',
    this.dateFrom,
    this.dateTo,
    this.activityType,
  });

  bool get hasDateFilter => dateFrom != null && dateTo != null;
  bool get hasAnyFilter =>
      searchQuery.isNotEmpty || hasDateFilter || activityType != null;

  ActivityLogFilterState copyWith({
    String? searchQuery,
    DateTime? dateFrom,
    DateTime? dateTo,
    String? activityType,
    bool clearDateFilter = false,
    bool clearTypeFilter = false,
  }) {
    return ActivityLogFilterState(
      searchQuery: searchQuery ?? this.searchQuery,
      dateFrom: clearDateFilter ? null : (dateFrom ?? this.dateFrom),
      dateTo: clearDateFilter ? null : (dateTo ?? this.dateTo),
      activityType:
          clearTypeFilter ? null : (activityType ?? this.activityType),
    );
  }
}

class ActivityLogFilterNotifier extends StateNotifier<ActivityLogFilterState> {
  ActivityLogFilterNotifier() : super(const ActivityLogFilterState());

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void setDateRange(DateTime from, DateTime to) {
    state = state.copyWith(dateFrom: from, dateTo: to);
  }

  void clearDateRange() {
    state = state.copyWith(clearDateFilter: true);
  }

  void setActivityType(String? type) {
    if (type == state.activityType) return;
    state = ActivityLogFilterState(
      searchQuery: state.searchQuery,
      dateFrom: state.dateFrom,
      dateTo: state.dateTo,
      activityType: type,
    );
  }

  void clearAll() {
    state = const ActivityLogFilterState();
  }
}

final activityLogFilterProvider =
    StateNotifierProvider<ActivityLogFilterNotifier, ActivityLogFilterState>(
  (ref) => ActivityLogFilterNotifier(),
);

// ═══════════════════════════════════════════════════
// 2) SAYFALANMIŞ LOG LİSTESİ — AsyncNotifier
// ═══════════════════════════════════════════════════

class ActivityLogNotifier extends StateNotifier<AsyncValue<List<ActivityLogEntry>>> {
  final ActivityLogRepository _repo;
  final Ref _ref;

  List<ActivityLogEntry> _entries = [];
  int _offset = 0;
  bool _hasMore = true;
  bool _isFetchingMore = false;

  ActivityLogNotifier(this._repo, this._ref)
      : super(const AsyncValue.loading()) {
    // Filtre değişikliklerini dinle → otomatik yenile
    _ref.listen<ActivityLogFilterState>(activityLogFilterProvider, (_, __) {
      refresh();
    });
    // İlk yükleme
    _fetchInitial();
  }

  bool get hasMore => _hasMore;
  bool get isFetchingMore => _isFetchingMore;

  Future<void> _fetchInitial() async {
    state = const AsyncValue.loading();
    try {
      _offset = 0;
      _hasMore = true;
      _entries = [];

      final filter = _ref.read(activityLogFilterProvider);
      final results = await _repo.fetchLogs(
        searchQuery: filter.searchQuery,
        dateFrom: filter.dateFrom,
        dateTo: filter.dateTo,
        activityType: filter.activityType,
        offset: 0,
      );

      _entries = results;
      _offset = results.length;
      _hasMore = results.length >= ActivityLogRepository.pageSize;
      state = AsyncValue.data(List.unmodifiable(_entries));
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  /// Sonraki sayfayı yükle (infinite scroll).
  Future<void> loadMore() async {
    if (!_hasMore || _isFetchingMore) return;
    _isFetchingMore = true;

    try {
      final filter = _ref.read(activityLogFilterProvider);
      final results = await _repo.fetchLogs(
        searchQuery: filter.searchQuery,
        dateFrom: filter.dateFrom,
        dateTo: filter.dateTo,
        activityType: filter.activityType,
        offset: _offset,
      );

      _entries = [..._entries, ...results];
      _offset += results.length;
      _hasMore = results.length >= ActivityLogRepository.pageSize;
      state = AsyncValue.data(List.unmodifiable(_entries));
    } catch (e) {
      // Sayfa yüklemede hata — mevcut listeyi koru
    }
    _isFetchingMore = false;
  }

  /// Tam yenileme (pull-to-refresh veya filtre değişikliği).
  Future<void> refresh() async {
    await _fetchInitial();
  }

  /// Tekil kayıt silme.
  Future<bool> deleteEntry(ActivityLogEntry entry) async {
    final success = await _repo.deleteEntry(entry);
    if (success) {
      _entries = _entries.where((e) => e.id != entry.id).toList();
      state = AsyncValue.data(List.unmodifiable(_entries));
      // Stats otomatik güncellenir (derived provider)

      // ── HOME SCREEN: Dairesel grafik (kalori / süre / su) ──
      // Silme sonrası Ana Sayfa ring chart'ının güncel kalması için
      // haftalık metrikleri sıfırla → otomatik yeniden fetch.
      _ref.invalidate(weeklyMetricsProvider);

      // ── PROFILE SCREEN: İstatistik kartları ──
      // Profil sayfasındaki toplam antrenman/kalori/süre kartlarını güncelle.
      _ref.invalidate(profileStatsProvider);
      // Lig/gamification senkronizasyonu
      _ref.invalidate(leagueStatusProvider);
      _ref.invalidate(weeklyScoreProvider);
    }
    return success;
  }
}

final activityLogNotifierProvider = StateNotifierProvider<ActivityLogNotifier,
    AsyncValue<List<ActivityLogEntry>>>((ref) {
  final repo = ref.read(activityLogRepositoryProvider);
  return ActivityLogNotifier(repo, ref);
});

// ═══════════════════════════════════════════════════
// 3) ÖZET İSTATİSTİKLER — Filtrelenmiş listeden türetilir
// ═══════════════════════════════════════════════════

/// Stats'ı DB'den ayrıca çekmek yerine, halihazırda yüklenmiş
/// (ve filtrelenmiş) log listesi üzerinden anlık hesaplar.
/// Filtre, arama, tarih aralığı, silme veya sayfalama her
/// değiştiğinde otomatik olarak güncellenir.
final activityLogStatsProvider = Provider<AsyncValue<ActivityLogStats>>((ref) {
  final logsAsync = ref.watch(activityLogNotifierProvider);

  return logsAsync.when(
    data: (entries) {
      final totalSessions = entries.length;
      final totalDuration = entries.fold<int>(
        0,
        (sum, e) => sum + e.totalDurationSeconds,
      );
      final totalCalories = entries.fold<int>(
        0,
        (sum, e) => sum + e.estimatedCalories,
      );

      return AsyncValue.data(ActivityLogStats(
        totalSessions: totalSessions,
        totalDurationSeconds: totalDuration,
        totalCalories: totalCalories,
      ));
    },
    loading: () => const AsyncValue.loading(),
    error: (e, st) => AsyncValue.error(e, st),
  );
});
