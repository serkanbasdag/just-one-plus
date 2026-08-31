// ─────────────────────────────────────────────────────
// Just One+ — Aktivite Günlüğüm (Activity Log)
// SaaS-style dashboard: At-a-glance stats, filter chips,
// arama, tarih aralığı filtresi, infinite scroll,
// expandable tree-structured cards.
// Riverpod + Supabase Full-Stack entegrasyonu.
// ─────────────────────────────────────────────────────

import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/theme/app_text_styles.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/router.dart';
import '../../data/models/activity_log_model.dart';
import '../../domain/models/workout_session_model.dart';
import '../../domain/models/workout_set_model.dart';
import '../../domain/models/exercise_model.dart';
import '../../data/repositories/workout_session_repository.dart';
import '../providers/activity_log_provider.dart';
import '../widgets/activity_log_card.dart';
import '../widgets/data_entry_drawer.dart';
import 'workout_summary_screen.dart';
import 'package:go_router/go_router.dart';
import '../../../timer/domain/models/timer_summary_data.dart';

class ActivityLogScreen extends ConsumerStatefulWidget {
  const ActivityLogScreen({super.key});

  @override
  ConsumerState<ActivityLogScreen> createState() => _ActivityLogScreenState();
}

class _ActivityLogScreenState extends ConsumerState<ActivityLogScreen> {
  // ── Arama State ──
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;

  // ── Tarih Filtresi State (UI için) ──
  DateTime? _dateFrom;
  DateTime? _dateTo;

  // ── Infinite Scroll ──
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    _debounce?.cancel();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      ref
          .read(activityLogFilterProvider.notifier)
          .setSearchQuery(_searchController.text);
    });
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      ref.read(activityLogNotifierProvider.notifier).loadMore();
    }
  }

  bool get _hasDateFilter => _dateFrom != null && _dateTo != null;

  @override
  Widget build(BuildContext context) {
    final logsAsync = ref.watch(activityLogNotifierProvider);
    final statsAsync = ref.watch(activityLogStatsProvider);
    final filter = ref.watch(activityLogFilterProvider);

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            // ── AppBar ──
            _buildHeader(),
            const SizedBox(height: 12),

            // ── At-a-Glance Stats ──
            statsAsync.when(
              data: (stats) => _buildStatsBar(stats),
              loading: () => const SizedBox(height: 72),
              error: (_, __) => const SizedBox(height: 72),
            ),

            // ── Arama + Takvim ──
            _buildSearchRow(),
            const SizedBox(height: 16),

            // ── Tip Filtre Chip'leri ──
            _buildFilterChips(filter),

            // ── Aktif Tarih Filtre Chip ──
            if (_hasDateFilter) _buildActiveFilterChip(),

            const SizedBox(height: 8),

            // ── Liste ──
            Expanded(
              child: logsAsync.when(
                data: (logs) => logs.isEmpty
                    ? _buildEmptyState(filter.hasAnyFilter)
                    : _buildLogList(logs),
                loading: () => const Center(
                  child: CupertinoActivityIndicator(color: Colors.white),
                ),
                error: (e, _) => Center(
                  child: Text(
                    'Bir hata oluştu.',
                    style: AppTextStyles.inter14w400.copyWith(
                      color: Colors.white.withValues(alpha: 0.4),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // HEADER — Geri + Başlık
  // ═══════════════════════════════════════════════════

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.surfaceHigh,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.arrow_back_ios_new_rounded,
                  color: Colors.white, size: 16),
            ),
          ),
          const SizedBox(width: 14),
          Text(
            'Aktivite Günlüğüm',
            style: AppTextStyles.outfit22w700,
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // AT-A-GLANCE STATS BAR
  // ═══════════════════════════════════════════════════

  Widget _buildStatsBar(ActivityLogStats stats) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Row(
        children: [
          _buildStatItem(
            icon: CupertinoIcons.flame,
            label: 'Antrenman',
            value: '${stats.totalSessions}',
            color: const Color(0xFFFF6B35),
          ),
          Container(
            width: 1,
            height: 32,
            color: Colors.white.withValues(alpha: 0.08),
          ),
          _buildStatItem(
            icon: CupertinoIcons.timer,
            label: 'Toplam Süre',
            value: stats.formattedTotalDuration,
            color: const Color(0xFF2196F3),
          ),
          Container(
            width: 1,
            height: 32,
            color: Colors.white.withValues(alpha: 0.08),
          ),
          _buildStatItem(
            icon: CupertinoIcons.bolt_fill,
            label: 'Kalori',
            value: _formatCalories(stats.totalCalories),
            color: const Color(0xFF4CAF50),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Expanded(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 16),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: AppTextStyles.outfit16w700.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  label,
                  style: AppTextStyles.inter10w500.copyWith(
                    fontWeight: FontWeight.w400,
                    color: Colors.white.withValues(alpha: 0.4),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // ARAMA SATIRI — TextField + Takvim İkonu
  // ═══════════════════════════════════════════════════

  Widget _buildSearchRow() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
      child: Row(
        children: [
          // ── Arama Alanı ──
          Expanded(
            child: Container(
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.surfaceHigh,
                borderRadius: BorderRadius.circular(12),
              ),
              child: TextField(
                controller: _searchController,
                style: AppTextStyles.inter14w400,
                cursorColor: AppColors.primary,
                decoration: InputDecoration(
                  hintText: 'Antrenman Ara...',
                  hintStyle: AppTextStyles.inter14w400.copyWith(
                      color: AppColors.primary.withValues(alpha: 0.35)),
                  prefixIcon: Icon(Icons.search_rounded,
                      color: AppColors.primary.withValues(alpha: 0.4), size: 22),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? GestureDetector(
                          onTap: () {
                            _searchController.clear();
                            ref
                                .read(activityLogFilterProvider.notifier)
                                .setSearchQuery('');
                          },
                          child: Icon(Icons.close_rounded,
                              color: AppColors.primary.withValues(alpha: 0.5),
                              size: 20),
                        )
                      : null,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          // ── Takvim İkonu ──
          GestureDetector(
            onTap: () => _showDateRangePicker(),
            child: Stack(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceHigh,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.date_range_rounded,
                    color: _hasDateFilter
                        ? const Color(0xFFE53935)
                        : AppColors.primary.withValues(alpha: 0.5),
                    size: 22,
                  ),
                ),
                // ── Aktif filtre badge ──
                if (_hasDateFilter)
                  Positioned(
                    top: 6,
                    right: 6,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Color(0xFFE53935),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // FİLTRE CHİP'LERİ — Horizontal Scroll
  // ═══════════════════════════════════════════════════

  Widget _buildFilterChips(ActivityLogFilterState filter) {
    final chips = <_FilterChipData>[
      const _FilterChipData(label: 'Tümü', type: null, color: Colors.white),
      const _FilterChipData(
          label: 'Serbest',
          type: 'workout',
          color: Color(0xFFE53935)),
      const _FilterChipData(
          label: 'Timer', type: 'timer', color: Color(0xFF2196F3)),
    ];

    return SizedBox(
      height: 48,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        scrollDirection: Axis.horizontal,
        itemCount: chips.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (ctx, i) {
          final chip = chips[i];
          final isActive = filter.activityType == chip.type;

          return GestureDetector(
            onTap: () => ref
                .read(activityLogFilterProvider.notifier)
                .setActivityType(chip.type),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: isActive
                    ? chip.color.withValues(alpha: 0.15)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color:
                      isActive ? chip.color : Colors.white.withValues(alpha: 0.1),
                  width: 1,
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                chip.label,
                style: (isActive
                        ? AppTextStyles.inter13w700
                        : AppTextStyles.inter13w500)
                    .copyWith(
                  color: isActive
                      ? chip.color
                      : Colors.white.withValues(alpha: 0.5),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // AKTİF TARİH FİLTRE CHİP — Tarih aralığı gösterimi
  // ═══════════════════════════════════════════════════

  Widget _buildActiveFilterChip() {
    final fromStr = _formatShortDate(_dateFrom!);
    final toStr = _formatShortDate(_dateTo!);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFE53935).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                  color: const Color(0xFFE53935).withValues(alpha: 0.2)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.date_range_rounded,
                    size: 14, color: Color(0xFFE53935)),
                const SizedBox(width: 6),
                Text(
                  '$fromStr – $toStr',
                  style: AppTextStyles.inter12w600.copyWith(
                    color: const Color(0xFFE53935),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () {
                    setState(() {
                      _dateFrom = null;
                      _dateTo = null;
                    });
                    ref
                        .read(activityLogFilterProvider.notifier)
                        .clearDateRange();
                  },
                  child: const Icon(Icons.close_rounded,
                      size: 16, color: Color(0xFFE53935)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // PREMİUM TARİH SEÇİCİ — Custom Cupertino BottomSheet
  // ═══════════════════════════════════════════════════

  void _showDateRangePicker() {
    DateTime tempFrom =
        _dateFrom ?? DateTime.now().subtract(const Duration(days: 7));
    DateTime tempTo = _dateTo ?? DateTime.now();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Container(
              height: 450,
              decoration: BoxDecoration(
                color: Colors.grey[900],
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                children: [
                  // ── Drag Handle ──
                  Container(
                    margin: const EdgeInsets.only(top: 12),
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ── Başlık ──
                  Text(
                    'Tarih Aralığı Seç',
                    style: AppTextStyles.outfit20w700,
                  ),
                  const SizedBox(height: 20),

                  // ── İki CupertinoDatePicker yan yana ──
                  Localizations.override(
                    context: ctx,
                    locale: const Locale('tr', 'TR'),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // ── Başlangıç ──
                          Expanded(
                            child: Column(
                              children: [
                                Text(
                                  'Başlangıç',
                                  style: AppTextStyles.inter12w600.copyWith(
                                    color: Colors.white.withValues(alpha: 0.4),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                SizedBox(
                                  height: 200,
                                  child: CupertinoTheme(
                                    data: const CupertinoThemeData(
                                      brightness: Brightness.dark,
                                      textTheme: CupertinoTextThemeData(
                                        dateTimePickerTextStyle: TextStyle(
                                          color: Colors.white,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                    child: CupertinoDatePicker(
                                      mode: CupertinoDatePickerMode.date,
                                      dateOrder: DatePickerDateOrder.dmy,
                                      initialDateTime: tempFrom,
                                      maximumDate: DateTime.now(),
                                      minimumDate: DateTime(2024),
                                      onDateTimeChanged: (d) =>
                                          setSheetState(() => tempFrom = d),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // ── Dikey Ayırıcı ──
                          Container(
                            width: 1,
                            height: 220,
                            margin:
                                const EdgeInsets.symmetric(horizontal: 8),
                            color: Colors.white.withValues(alpha: 0.06),
                          ),
                          // ── Bitiş ──
                          Expanded(
                            child: Column(
                              children: [
                                Text(
                                  'Bitiş',
                                  style: AppTextStyles.inter12w600.copyWith(
                                    color: Colors.white.withValues(alpha: 0.4),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                SizedBox(
                                  height: 200,
                                  child: CupertinoTheme(
                                    data: const CupertinoThemeData(
                                      brightness: Brightness.dark,
                                      textTheme: CupertinoTextThemeData(
                                        dateTimePickerTextStyle: TextStyle(
                                          color: Colors.white,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                    child: CupertinoDatePicker(
                                      mode: CupertinoDatePickerMode.date,
                                      dateOrder: DatePickerDateOrder.dmy,
                                      initialDateTime: tempTo,
                                      maximumDate: DateTime.now(),
                                      minimumDate: DateTime(2024),
                                      onDateTimeChanged: (d) =>
                                          setSheetState(() => tempTo = d),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const Spacer(),

                  // ── UYGULA Butonu ──
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                    child: SafeArea(
                      top: false,
                      child: Row(
                        children: [
                          // Temizle
                          TextButton(
                            onPressed: () {
                              setState(() {
                                _dateFrom = null;
                                _dateTo = null;
                              });
                              ref
                                  .read(activityLogFilterProvider.notifier)
                                  .clearDateRange();
                              Navigator.of(ctx).pop();
                            },
                            child: Text(
                              'Temizle',
                              style: AppTextStyles.inter14w500.copyWith(
                                color: Colors.white.withValues(alpha: 0.4),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          // Uygula
                          Expanded(
                            child: SizedBox(
                              height: 50,
                              child: ElevatedButton(
                                onPressed: () {
                                  final from = tempFrom.isBefore(tempTo)
                                      ? tempFrom
                                      : tempTo;
                                  final to = tempFrom.isBefore(tempTo)
                                      ? tempTo
                                      : tempFrom;
                                  setState(() {
                                    _dateFrom = from;
                                    _dateTo = to;
                                  });
                                  ref
                                      .read(
                                          activityLogFilterProvider.notifier)
                                      .setDateRange(from, to);
                                  Navigator.of(ctx).pop();
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFFE53935),
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                child: Text(
                                  'UYGULA',
                                  style: AppTextStyles.outfit15w700.copyWith(
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // ═══════════════════════════════════════════════════
  // LOG LİSTESİ — Infinite Scroll
  // ═══════════════════════════════════════════════════

  Widget _buildLogList(List<ActivityLogEntry> logs) {
    final notifier = ref.read(activityLogNotifierProvider.notifier);
    final showLoading = notifier.isFetchingMore;

    return RefreshIndicator(
      color: const Color(0xFFE53935),
      backgroundColor: AppColors.surface,
      onRefresh: () async {
        await notifier.refresh();
      },
      child: ListView.builder(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        itemCount: logs.length + (showLoading ? 1 : 0),
        itemBuilder: (context, index) {
          // Loading indicator (son eleman)
          if (index == logs.length) {
            return _buildLoadingIndicator();
          }

          final entry = logs[index];
          // Defensive: Tek bir hatalı kayıt tüm listeyi çökertmesin
          try {
            return ActivityLogCard(
              entry: entry,
              onDelete: () => notifier.deleteEntry(entry),
              onTap: () => _navigateToSummary(entry),
            );
          } catch (e) {
            debugPrint('❌ Activity log card render error [${entry.id}]: $e');
            return _buildErrorCard(entry);
          }
        },
      ),
    );
  }

  /// Render hatası olan kayıt için görselleri bozmayan fallback kart.
  Widget _buildErrorCard(ActivityLogEntry entry) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE53935).withValues(alpha: 0.15)),
      ),
      child: Row(children: [
        Icon(Icons.warning_amber_rounded, size: 20,
          color: const Color(0xFFE53935).withValues(alpha: 0.5)),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            'Bu kayıt görüntülenemiyor',
            style: AppTextStyles.inter13w500.copyWith(
              fontWeight: FontWeight.w400,
              color: Colors.white.withValues(alpha: 0.35)),
          ),
        ),
      ]),
    );
  }

  // ═══════════════════════════════════════════════════
  // LOADING INDICATOR — Sonsuz kaydırma spinner
  // ═══════════════════════════════════════════════════

  Widget _buildLoadingIndicator() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Center(
        child: SizedBox(
          width: 28,
          height: 28,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            color: const Color(0xFFE53935).withValues(alpha: 0.7),
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // EMPTY STATE
  // ═══════════════════════════════════════════════════

  Widget _buildEmptyState(bool hasFilters) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            hasFilters ? Icons.search_off_rounded : Icons.history_rounded,
            size: 64,
            color: AppColors.primary.withValues(alpha: 0.12),
          ),
          const SizedBox(height: 20),
          Text(
            hasFilters
                ? 'Filtreye uygun antrenman bulunamadı.'
                : 'Henüz bir antrenman kaydın yok.',
            textAlign: TextAlign.center,
            style: AppTextStyles.inter15w600.copyWith(
              fontWeight: FontWeight.w400,
              color: AppColors.primary.withValues(alpha: 0.4),
              height: 1.5,
            ),
          ),
          if (!hasFilters) ...[
            const SizedBox(height: 8),
            Text(
              'İlk antrenmanını tamamladığında\nburada görünecek.',
              textAlign: TextAlign.center,
              style: AppTextStyles.inter13w500.copyWith(
                fontWeight: FontWeight.w400,
                color: Colors.white.withValues(alpha: 0.2),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // YARDIMCI FONKSİYONLAR
  // ═══════════════════════════════════════════════════

  /// Kısa tarih formatı: "15.04.2026"
  String _formatShortDate(DateTime d) {
    return '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';
  }

  /// Kalori formatı: "1.2K" veya "350"
  String _formatCalories(int cal) {
    if (cal >= 1000) {
      return '${(cal / 1000).toStringAsFixed(1)}K';
    }
    return '$cal';
  }

  // ═══════════════════════════════════════════════════
  // NAVİGASYON — ActivityLogEntry → Summary Screen
  // ═══════════════════════════════════════════════════

  /// Aktivite günlüğü kaydını ilgili özet ekranına yönlendirir.
  void _navigateToSummary(ActivityLogEntry entry) {
    try {
      // Timer tipi antrenmanlar → TimerSummaryScreen'e yönlendir
      if (entry.isTimer) {
        final summaryData = TimerSummaryData.fromActivityLog(entry);
        context.push(AppRoutes.timerSummary, extra: summaryData);
        return;
      }

      // ── Egzersizleri parse et ──
      final exerciseList = <ExerciseWithSets>[];
      final exerciseDataMap = <String, ExerciseEntryResult>{};
      final completedIds = <String>{};
      final skippedIds = <String>{};

      for (final raw in entry.detailLogs) {
        if (raw is! Map<String, dynamic>) continue;
        final exData = raw;
        final exerciseMap = exData['exercise'];
        if (exerciseMap is! Map<String, dynamic>) continue;
        final exerciseId = exerciseMap['id']?.toString() ?? '';
        final setsRaw = exData['sets'];
        final sets = setsRaw is List ? setsRaw : <dynamic>[];
        final isSkipped = exData['is_skipped'] == true;

        if (exerciseId.isEmpty) continue;

        // ExerciseModel oluştur
        final exercise = ExerciseModel.fromJson(exerciseMap);

        // WorkoutSetModel listesi oluştur
        final setModels = <WorkoutSetModel>[];
        for (int si = 0; si < sets.length; si++) {
          if (sets[si] is! Map<String, dynamic>) continue;
          final sm = sets[si] as Map<String, dynamic>;
          setModels.add(WorkoutSetModel(
            id: '${exerciseId}_s$si',
            setNumber: si + 1,
            reps: sm['reps'] is int ? sm['reps'] as int : (sm['reps'] as num?)?.toInt(),
            weight: (sm['weight'] as num?)?.toDouble(),
            isCompleted: !isSkipped,
          ));
        }

        exerciseList.add(ExerciseWithSets(
          exercise: exercise,
          sets: setModels,
        ));

        // Atlanan egzersizleri ayrı set'e ekle
        if (isSkipped) {
          skippedIds.add(exerciseId);
        } else {
          completedIds.add(exerciseId);

          // exercise_results'tan tip bilgisini oku (DB izolasyonu)
          final exerciseResults = entry.detailData;
          final resultEntry = exerciseResults[exerciseId] as Map<String, dynamic>?;
          final typeIndex = resultEntry?['type'] as int? ?? 0;
          final entryType = ExerciseInputType.values[typeIndex.clamp(0, ExerciseInputType.values.length - 1)];

          // ExerciseEntryResult oluştur — tip-aware (duration/distance için weight=0)
          if (entryType == ExerciseInputType.reps) {
            final totalReps = setModels.fold<int>(0, (sum, s) => sum + (s.reps ?? 0));
            final avgWeight = setModels.isNotEmpty
                ? setModels.fold<double>(0, (sum, s) => sum + (s.weight ?? 0)) / setModels.length
                : 0.0;
            exerciseDataMap[exerciseId] = ExerciseEntryResult(
              type: ExerciseInputType.reps,
              sets: setModels.length,
              primaryValue: setModels.isNotEmpty ? (totalReps / setModels.length).round() : 0,
              weight: avgWeight,
            );
          } else {
            // Duration/Distance — ağırlık gösterilmez
            final primaryVal = resultEntry?['primary_value'] as int? ?? 0;
            final savedSets = resultEntry?['sets'] as int? ?? setModels.length;
            exerciseDataMap[exerciseId] = ExerciseEntryResult(
              type: entryType,
              sets: savedSets,
              primaryValue: primaryVal,
              weight: 0,
            );
          }
        }
      }

      // ── RPE parse et ──
      RpeLevel? savedRpe;
      final rpeKey = entry.rpeLevel;
      if (rpeKey != null) {
        savedRpe = RpeLevel.values.where((r) => r.key == rpeKey).firstOrNull;
      }

      // ── Kalori ve Nabız ──
      final savedCalories = entry.estimatedCalories;
      final savedHeartRate = entry.heartRateAvg;

      // ── WorkoutSessionModel oluştur ──
      final workout = WorkoutSessionModel(
        id: entry.id,
        title: entry.displayName,
        subtitle: entry.workoutNotes,
        totalVolume: entry.totalVolume,
        difficulty: entry.difficulty ?? 'Orta Seviye',
        exercises: exerciseList,
      );

      // ── WorkoutSummaryData oluştur ──
      final summaryData = WorkoutSummaryData(
        workout: workout,
        elapsed: entry.totalDuration,
        completedExerciseIds: completedIds,
        exerciseData: exerciseDataMap,
        isFromHistory: true,
        skippedExerciseIds: skippedIds,
        savedRpe: savedRpe,
        savedCalories: savedCalories > 0 ? savedCalories : null,
        savedHeartRate: savedHeartRate,
        completedAt: entry.completedAt,
      );

      context.push(AppRoutes.workoutSummary, extra: summaryData);
    } catch (e, st) {
      debugPrint('❌ Navigate to summary error [${entry.id}]: $e\n$st');
      // Crash yerine kullanıcıya SnackBar göster
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Bu antrenman detayı açılamıyor.',
              style: AppTextStyles.inter14w400,
            ),
            backgroundColor: const Color(0xFFE53935),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }
}

/// Filtre chip veri sınıfı.
class _FilterChipData {
  final String label;
  final String? type;
  final Color color;
  const _FilterChipData(
      {required this.label, required this.type, required this.color});
}
