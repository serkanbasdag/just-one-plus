// ─────────────────────────────────────────────────────
// Just One+ — Aktivite Günlüğüm (Activity Log)
// Geçmiş antrenmanları listeleyen premium dark ekran.
// WorkoutRoutineCard shared widget'ını kullanır.
// Arama + Premium tarih aralığı filtresi + Infinite Scroll.
// ─────────────────────────────────────────────────────

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/router.dart';
import '../../../../shared/widgets/workout_routine_card.dart';
import '../../data/mock_workout_data.dart';
import '../../domain/models/workout_session_model.dart';
import '../screens/workout_summary_screen.dart';

class ActivityLogScreen extends StatefulWidget {
  const ActivityLogScreen({super.key});

  @override
  State<ActivityLogScreen> createState() => _ActivityLogScreenState();
}

class _ActivityLogScreenState extends State<ActivityLogScreen> {
  // ── Arama State ──
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  // ── Tarih Filtresi State ──
  DateTime? _dateFrom;
  DateTime? _dateTo;

  // ── Infinite Scroll / Pagination State ──
  final ScrollController _scrollController = ScrollController();
  List<Map<String, dynamic>> _displayedLogs = [];
  bool _isLoadingMore = false;
  final int _pageSize = 20;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
    _scrollController.addListener(_onScroll);
    // İlk sayfa verisi
    _loadInitialData();
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    setState(() => _searchQuery = _searchController.text);
    // Filtre değişince tekrar ilk sayfadan başla
    _loadInitialData();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - 200 &&
        !_isLoadingMore) {
      _fetchMoreData();
    }
  }

  bool get _hasDateFilter => _dateFrom != null && _dateTo != null;

  // ── Tüm veriden filtrelenmiş kaynak ──
  List<Map<String, dynamic>> get _allFilteredHistory {
    final all = MockWorkoutData.activityHistory;
    final query = _searchQuery.toLowerCase();

    return all.where((entry) {
      final workout = entry['workout'] as WorkoutSessionModel;
      final date = entry['date'] as DateTime;

      // Metin filtresi
      if (query.isNotEmpty &&
          !workout.title.toLowerCase().contains(query)) {
        return false;
      }

      // Tarih filtresi
      if (_hasDateFilter) {
        final dayStart =
            DateTime(_dateFrom!.year, _dateFrom!.month, _dateFrom!.day);
        final dayEnd = DateTime(
            _dateTo!.year, _dateTo!.month, _dateTo!.day, 23, 59, 59);
        if (date.isBefore(dayStart) || date.isAfter(dayEnd)) {
          return false;
        }
      }

      return true;
    }).toList();
  }

  // ── İlk sayfa yükleme ──
  void _loadInitialData() {
    final all = _allFilteredHistory;
    setState(() {
      _displayedLogs = all.take(_pageSize).toList();
    });
  }

  // ── Sahte pagination: sıradaki 20 kaydı ekle ──
  Future<void> _fetchMoreData() async {
    final all = _allFilteredHistory;
    // Tüm filtrelenmiş veri zaten gösterilmiş → yükleme yapma
    if (_displayedLogs.length >= all.length) return;

    setState(() => _isLoadingMore = true);

    // Ağ gecikmesi simülasyonu
    await Future.delayed(const Duration(seconds: 1));

    if (!mounted) return;

    final nextBatch =
        all.skip(_displayedLogs.length).take(_pageSize).toList();

    setState(() {
      _displayedLogs.addAll(nextBatch);
      _isLoadingMore = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            // ── AppBar ──
            _buildHeader(),
            const SizedBox(height: 12),
            // ── Arama + Takvim ──
            _buildSearchRow(),
            // ── Aktif Filtre Chip ──
            if (_hasDateFilter) _buildActiveFilterChip(),
            const SizedBox(height: 8),
            // ── Liste ──
            Expanded(
              child: _displayedLogs.isEmpty && !_isLoadingMore
                  ? _buildEmptyState()
                  : ListView.builder(
                      controller: _scrollController,
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                      itemCount:
                          _displayedLogs.length + (_isLoadingMore ? 1 : 0),
                      itemBuilder: (context, index) {
                        // ── Loading indicator (son eleman) ──
                        if (index == _displayedLogs.length) {
                          return _buildLoadingIndicator();
                        }
                        return _buildHistoryCard(
                            _displayedLogs[index], index);
                      },
                    ),
            ),
          ],
        ),
      ),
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
            color: const Color(0xFFE53935).withOpacity(0.7),
          ),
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
            style: GoogleFonts.outfit(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: Colors.white,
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
          // ── Arama Alanı (~85%) ──
          Expanded(
            child: Container(
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.surfaceHigh,
                borderRadius: BorderRadius.circular(12),
              ),
              child: TextField(
                controller: _searchController,
                style: GoogleFonts.inter(
                    fontSize: 14,
                    color: Colors.white,
                    fontWeight: FontWeight.w400),
                cursorColor: AppColors.primary,
                decoration: InputDecoration(
                  hintText: 'Antrenman Ara...',
                  hintStyle: GoogleFonts.inter(
                      fontSize: 14,
                      color: AppColors.primary.withOpacity(0.35)),
                  prefixIcon: Icon(Icons.search_rounded,
                      color: AppColors.primary.withOpacity(0.4), size: 22),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? GestureDetector(
                          onTap: () => _searchController.clear(),
                          child: Icon(Icons.close_rounded,
                              color: AppColors.primary.withOpacity(0.5),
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
                        : AppColors.primary.withOpacity(0.5),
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
  // AKTİF FİLTRE CHİP — Tarih aralığı gösterimi
  // ═══════════════════════════════════════════════════

  Widget _buildActiveFilterChip() {
    final fromStr = _formatShortDate(_dateFrom!);
    final toStr = _formatShortDate(_dateTo!);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
      child: Row(
        children: [
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFE53935).withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                  color: const Color(0xFFE53935).withOpacity(0.2)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.date_range_rounded,
                    size: 14, color: Color(0xFFE53935)),
                const SizedBox(width: 6),
                Text(
                  '$fromStr – $toStr',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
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
                    _loadInitialData();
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
  // PREMİUM TARİH SEÇİCİ BOTTOM SHEET
  // ═══════════════════════════════════════════════════

  void _showDateRangePicker() {
    DateTime tempFrom =
        _dateFrom ?? DateTime.now().subtract(const Duration(days: 7));
    DateTime tempTo = _dateTo ?? DateTime.now();

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Container(
              padding: const EdgeInsets.only(top: 12, bottom: 8),
              decoration: const BoxDecoration(
                color: Color(0xFF0C0C0C),
                borderRadius:
                    BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // ── Drag Handle ──
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 14),
                  // ── Başlık ──
                  Text(
                    'Tarih Aralığı Seç',
                    style: GoogleFonts.outfit(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ── Tarih Seçiciler — tamamen sabit yükseklik ──
                  SizedBox(
                    height: 220,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // ── Başlangıç ──
                          Expanded(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'BAŞLANGIÇ',
                                  style: GoogleFonts.inter(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white.withOpacity(0.3),
                                    letterSpacing: 1.5,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _formatShortDate(tempFrom),
                                  style: GoogleFonts.outfit(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFFE53935),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                SizedBox(
                                  height: 170,
                                  child: CupertinoTheme(
                                    data: const CupertinoThemeData(
                                      brightness: Brightness.dark,
                                      textTheme: CupertinoTextThemeData(
                                        dateTimePickerTextStyle: TextStyle(
                                          color: Colors.white,
                                          fontSize: 17,
                                        ),
                                      ),
                                    ),
                                    child: CupertinoDatePicker(
                                      mode: CupertinoDatePickerMode.date,
                                      initialDateTime: tempFrom,
                                      maximumDate: DateTime.now(),
                                      minimumDate: DateTime(2024),
                                      use24hFormat: true,
                                      onDateTimeChanged: (d) =>
                                          setSheetState(() => tempFrom = d),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // ── Ayırıcı ──
                          Container(
                            width: 1,
                            height: 200,
                            margin: const EdgeInsets.symmetric(horizontal: 12),
                            color: Colors.white.withOpacity(0.06),
                          ),
                          // ── Bitiş ──
                          Expanded(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'BİTİŞ',
                                  style: GoogleFonts.inter(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white.withOpacity(0.3),
                                    letterSpacing: 1.5,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _formatShortDate(tempTo),
                                  style: GoogleFonts.outfit(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFFE53935),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                SizedBox(
                                  height: 170,
                                  child: CupertinoTheme(
                                    data: const CupertinoThemeData(
                                      brightness: Brightness.dark,
                                      textTheme: CupertinoTextThemeData(
                                        dateTimePickerTextStyle: TextStyle(
                                          color: Colors.white,
                                          fontSize: 17,
                                        ),
                                      ),
                                    ),
                                    child: CupertinoDatePicker(
                                      mode: CupertinoDatePickerMode.date,
                                      initialDateTime: tempTo,
                                      maximumDate: DateTime.now(),
                                      minimumDate: DateTime(2024),
                                      use24hFormat: true,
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

                  // ── Aksiyon Butonları ──
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                    child: SafeArea(
                      top: false,
                      child: Row(
                        children: [
                          // ── Temizle ──
                          TextButton(
                            onPressed: () {
                              setState(() {
                                _dateFrom = null;
                                _dateTo = null;
                              });
                              _loadInitialData();
                              Navigator.of(ctx).pop();
                            },
                            child: Text(
                              'Temizle',
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: Colors.white.withOpacity(0.4),
                              ),
                            ),
                          ),
                          const Spacer(),
                          // ── Uygula ──
                          SizedBox(
                            height: 46,
                            child: ElevatedButton(
                              onPressed: () {
                                final orderedFrom =
                                    tempFrom.isBefore(tempTo)
                                        ? tempFrom
                                        : tempTo;
                                final orderedTo =
                                    tempFrom.isBefore(tempTo)
                                        ? tempTo
                                        : tempFrom;

                                setState(() {
                                  _dateFrom = orderedFrom;
                                  _dateTo = orderedTo;
                                });
                                _loadInitialData();
                                Navigator.of(ctx).pop();
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor:
                                    const Color(0xFFE53935),
                                foregroundColor: Colors.white,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 32),
                                shape: RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.circular(12),
                                ),
                              ),
                              child: Text(
                                'UYGULA',
                                style: GoogleFonts.outfit(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.5,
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
  // EMPTY STATE
  // ═══════════════════════════════════════════════════

  Widget _buildEmptyState() {
    final hasFilters = _searchQuery.isNotEmpty || _hasDateFilter;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            hasFilters ? Icons.search_off_rounded : Icons.history_rounded,
            size: 64,
            color: AppColors.primary.withOpacity(0.12),
          ),
          const SizedBox(height: 20),
          Text(
            hasFilters
                ? 'Filtreye uygun antrenman bulunamadı.'
                : 'Henüz bir antrenman kaydın yok.',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 15,
              color: AppColors.primary.withOpacity(0.4),
              fontWeight: FontWeight.w400,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // GEÇMİŞ ANTRENMAN KARTI
  // ═══════════════════════════════════════════════════

  Widget _buildHistoryCard(Map<String, dynamic> entry, int index) {
    final workout = entry['workout'] as WorkoutSessionModel;
    final date = entry['date'] as DateTime;
    final elapsed = entry['elapsed'] as Duration;
    final source = entry['source'] as String? ?? '';

    // Arka plan görseli — sıralı döngü
    final bgImages = [
      'assets/images/bg1.jpg',
      'assets/images/bg2.jpg',
      'assets/images/bg3.jpg'
    ];
    final bgImage =
        (workout.imageAsset != null && workout.imageAsset!.isNotEmpty)
            ? workout.imageAsset!
            : bgImages[index % bgImages.length];

    // Tarih formatı: "15 Nisan Salı • 42 Dk"
    final subtitle = _formatHistorySubtitle(date, elapsed, source);

    // Egzersiz sayısı
    final exerciseCount = workout.exercises.length;

    return WorkoutRoutineCard(
      title: workout.title,
      backgroundImage: bgImage,
      durationMinutes: workout.estimatedMinutes,
      difficulty: workout.difficulty,
      exerciseCount: exerciseCount > 0 ? exerciseCount : null,
      typeLabel: source.isNotEmpty ? source.toUpperCase() : 'ANTRENMAN',
      typeIcon: _sourceIcon(source),
      isFavorited: false,
      showFavoriteButton: false,
      subtitle: subtitle,
      onTap: () {
        // Tüm egzersiz ID'lerini "tamamlanmış" olarak işaretle
        final completedIds =
            workout.exercises.map((ews) => ews.exercise.id).toSet();

        final summaryData = WorkoutSummaryData(
          workout: workout,
          elapsed: elapsed,
          completedExerciseIds: completedIds,
          exerciseData: const {},
          isFromHistory: true,
        );
        context.push(AppRoutes.workoutSummary, extra: summaryData);
      },
    );
  }

  // ═══════════════════════════════════════════════════
  // YARDIMCI FONKSIYONLAR
  // ═══════════════════════════════════════════════════

  /// Tarih + süre formatı: "15 Nisan Salı • 42 Dk"
  String _formatHistorySubtitle(
      DateTime date, Duration elapsed, String source) {
    const dayNames = [
      'Pazartesi', 'Salı', 'Çarşamba', 'Perşembe',
      'Cuma', 'Cumartesi', 'Pazar'
    ];
    const monthNames = [
      'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran',
      'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık'
    ];

    final dayName = dayNames[date.weekday - 1];
    final monthName = monthNames[date.month - 1];
    final elapsedMin = elapsed.inMinutes;

    return '${date.day} $monthName $dayName • $elapsedMin Dk';
  }

  /// Kısa tarih formatı: "15.04.2026"
  String _formatShortDate(DateTime d) {
    return '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';
  }

  /// Antrenman kaynağına göre ikon
  IconData _sourceIcon(String source) {
    switch (source) {
      case 'Kendi Rutinim':
        return Icons.person_rounded;
      case 'Serbest Antrenman':
        return Icons.flash_on_rounded;
      case 'Eğitmen Programı':
        return Icons.school_rounded;
      default:
        return Icons.fitness_center_rounded;
    }
  }
}
