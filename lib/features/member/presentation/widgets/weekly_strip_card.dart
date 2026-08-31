// ─────────────────────────────────────────────────────
// Just One+ — Weekly Strip Card
// PageView.builder tabanlı sonsuz haftalık takvim şeridi.
// Üstte "Ay Yıl ⌄" butonu — CupertinoDatePicker tetikleyici.
// Micro-dot'lar veritabanı verisine göre parlak/sönük.
// ─────────────────────────────────────────────────────

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../home/data/models/daily_metrics_model.dart';
import '../../../home/presentation/providers/daily_metrics_provider.dart';

/// Sonsuz kaydırmalı haftalık takvim şeridi.
///
/// - PageView ile haftalık navigasyon
/// - "Mayıs 2026 ⌄" butonu → aylık takvim picker
/// - Micro-dot'lar → veritabanı verisi ile renklendirilir
class WeeklyStripCard extends ConsumerStatefulWidget {
  const WeeklyStripCard({super.key});

  @override
  ConsumerState<WeeklyStripCard> createState() => _WeeklyStripCardState();
}

class _WeeklyStripCardState extends ConsumerState<WeeklyStripCard> {
  // ── Merkez sayfa: "bu hafta" ──
  static const int _centerPage = 5200;

  late final PageController _pageController;

  /// Şu an görüntülenen sayfanın haftasının Pazartesi günü.
  late DateTime _displayedMonday;

  /// Kullanıcı mevcut haftada mı? "Bugün" butonunun görünürlüğünü kontrol eder.
  bool _isCurrentWeek = true;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _centerPage);
    _displayedMonday = _mondayOfToday();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  /// Bugünün haftasının Pazartesi günü.
  DateTime _mondayOfToday() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1));
  }

  /// Sayfa index'inden o haftanın Pazartesi gününü hesapla.
  DateTime _mondayForPage(int pageIndex) {
    final offset = pageIndex - _centerPage;
    return _mondayOfToday().add(Duration(days: offset * 7));
  }

  /// Belirli bir tarihin hangi sayfada olduğunu hesapla.
  int _pageForDate(DateTime date) {
    final targetMonday = DateTime(date.year, date.month, date.day)
        .subtract(Duration(days: date.weekday - 1));
    final todayMonday = _mondayOfToday();
    final diff = targetMonday.difference(todayMonday).inDays ~/ 7;
    return _centerPage + diff;
  }

  /// Türkçe ay isimleri.
  static const _months = [
    '', 'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran',
    'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık',
  ];

  /// Türkçe kısa gün harfleri (Pzt→P, Sal→S, Çar→Ç, Per→P, Cum→C, Cts→C, Paz→P).
  static const _dayLabels = ['P', 'S', 'Ç', 'P', 'C', 'C', 'P'];

  @override
  Widget build(BuildContext context) {
    final selectedDate = ref.watch(selectedDateProvider);
    final metricsMap = ref.watch(weeklyMetricsMapProvider);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.04),
          width: 0.5,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Ay Yıl Butonu ──
          _buildMonthYearButton(),

          // ── PageView — Haftalık Şerit ──
          SizedBox(
            height: 88,
            child: PageView.builder(
              controller: _pageController,
              onPageChanged: (page) {
                final monday = _mondayForPage(page);
                setState(() {
                  _displayedMonday = monday;
                  _isCurrentWeek = page == _centerPage;
                });

                // Eğer yeni haftaya geçildiyse ve seçili gün bu haftada
                // değilse → haftanın ilk gününü seç
                final sel = ref.read(selectedDateProvider);
                final selMonday = DateTime(sel.year, sel.month, sel.day)
                    .subtract(Duration(days: sel.weekday - 1));
                if (selMonday != monday) {
                  ref.read(selectedDateProvider.notifier).state = monday;
                }
              },
              itemBuilder: (context, pageIndex) {
                final monday = _mondayForPage(pageIndex);
                return Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: List.generate(7, (i) {
                      final day = monday.add(Duration(days: i));
                      final isSelected = day.year == selectedDate.year &&
                          day.month == selectedDate.month &&
                          day.day == selectedDate.day;
                      final isToday = _isToday(day);

                      // Micro-dot verisi
                      final key =
                          '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
                      final metrics = metricsMap[key];

                      return _DayCell(
                        label: _dayLabels[i],
                        date: day.day,
                        isSelected: isSelected,
                        isToday: isToday,
                        metrics: metrics,
                        onTap: () {
                          ref.read(selectedDateProvider.notifier).state = day;
                        },
                      );
                    }),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  /// Üstteki "Mayıs 2026 ⌄" butonu + koşullu "Bugün" pill.
  Widget _buildMonthYearButton() {
    final monthName = _months[_displayedMonday.month];
    final year = _displayedMonday.year;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Row(
        children: [
          // ── Sol: Ay Yıl Tetikleyici ──
          GestureDetector(
            onTap: _showMonthPicker,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$monthName $year',
                  style: GoogleFonts.outfit(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.white.withValues(alpha: 0.7),
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  CupertinoIcons.chevron_down,
                  size: 12,
                  color: Colors.white.withValues(alpha: 0.4),
                ),
              ],
            ),
          ),

          const Spacer(),

          // ── Sağ: "Bugün" Pill Butonu (koşullu) ──
          AnimatedOpacity(
            opacity: _isCurrentWeek ? 0.0 : 1.0,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
            child: IgnorePointer(
              ignoring: _isCurrentWeek,
              child: GestureDetector(
                onTap: _jumpToToday,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF00E5BF).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: const Color(0xFF00E5BF).withValues(alpha: 0.25),
                      width: 0.5,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        CupertinoIcons.arrow_counterclockwise,
                        size: 11,
                        color: Color(0xFF00E5BF),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Bugün',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF00E5BF),
                          letterSpacing: 0.3,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Mevcut haftaya yumuşak animasyonla geri dön.
  void _jumpToToday() {
    if (!_pageController.hasClients) return;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    // Sayfa animasyonu — easeInOut ile akıcı geçiş
    _pageController.animateToPage(
      _centerPage,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeInOut,
    );

    // State güncellemesi
    ref.read(selectedDateProvider.notifier).state = today;
    setState(() {
      _displayedMonday = _mondayOfToday();
      _isCurrentWeek = true;
    });
  }

  /// iOS-native tarih seçici — aylık takvim.
  void _showMonthPicker() {
    DateTime tempDate = ref.read(selectedDateProvider);

    showCupertinoModalPopup(
      context: context,
      builder: (ctx) => Container(
        height: 300,
        decoration: const BoxDecoration(
          color: AppColors.surfaceHighest,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            // ── Toolbar ──
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              height: 48,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    child: Text(
                      'İptal',
                      style: GoogleFonts.inter(
                        fontSize: 15,
                        color: Colors.white.withValues(alpha: 0.5),
                      ),
                    ),
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    child: Text(
                      'Seç',
                      style: GoogleFonts.inter(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF00E5BF),
                      ),
                    ),
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      // Seçilen tarihe ait haftaya atla
                      ref.read(selectedDateProvider.notifier).state = tempDate;
                      final targetPage = _pageForDate(tempDate);
                      _pageController.jumpToPage(targetPage);
                      setState(() {
                        _displayedMonday = _mondayForPage(targetPage);
                      });
                    },
                  ),
                ],
              ),
            ),

            // ── Date Picker ──
            Expanded(
              child: CupertinoTheme(
                data: const CupertinoThemeData(
                  brightness: Brightness.dark,
                  textTheme: CupertinoTextThemeData(
                    dateTimePickerTextStyle: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                    ),
                  ),
                ),
                child: CupertinoDatePicker(
                  mode: CupertinoDatePickerMode.date,
                  initialDateTime: tempDate,
                  minimumDate: DateTime(2024, 1, 1),
                  maximumDate: DateTime.now().add(const Duration(days: 365)),
                  onDateTimeChanged: (date) {
                    tempDate = date;
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool _isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }
}

// ═══════════════════════════════════════════════════
// _DayCell — Tek Gün Hücresi
// ═══════════════════════════════════════════════════

class _DayCell extends StatelessWidget {
  final String label;
  final int date;
  final bool isSelected;
  final bool isToday;
  final DailyUserMetrics? metrics;
  final VoidCallback onTap;

  const _DayCell({
    required this.label,
    required this.date,
    required this.isSelected,
    required this.isToday,
    required this.metrics,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        width: 42,
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        decoration: BoxDecoration(
          color: isSelected
              ? Colors.white.withValues(alpha: 0.10)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          border: isToday && !isSelected
              ? Border.all(
                  color: Colors.white.withValues(alpha: 0.08),
                  width: 0.5,
                )
              : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Gün harfi ──
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: isSelected
                    ? Colors.white
                    : Colors.white.withValues(alpha: 0.35),
              ),
            ),
            const SizedBox(height: 6),

            // ── Gün rakamı ──
            Text(
              '$date',
              style: GoogleFonts.outfit(
                fontSize: 16,
                fontWeight:
                    isSelected || isToday ? FontWeight.w700 : FontWeight.w500,
                color: isSelected
                    ? Colors.white
                    : isToday
                        ? Colors.white.withValues(alpha: 0.9)
                        : Colors.white.withValues(alpha: 0.6),
              ),
            ),
            const SizedBox(height: 6),

            // ── Micro-Dots ──
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _MicroDot(
                  activeColor: const Color(0xFFFF2D55),
                  isActive: metrics != null && metrics!.workoutMinutes > 0,
                ),
                const SizedBox(width: 3),
                _MicroDot(
                  activeColor: const Color(0xFF00E5BF),
                  isActive: metrics != null && metrics!.caloriesBurned > 0,
                ),
                const SizedBox(width: 3),
                _MicroDot(
                  activeColor: const Color(0xFF007AFF),
                  isActive: metrics != null && metrics!.waterLiters > 0,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════
// _MicroDot — Aktivite İndikatörü
// ═══════════════════════════════════════════════════

class _MicroDot extends StatelessWidget {
  final Color activeColor;
  final bool isActive;

  const _MicroDot({
    required this.activeColor,
    required this.isActive,
  });

  @override
  Widget build(BuildContext context) {
    final color = isActive ? activeColor : Colors.white.withValues(alpha: 0.08);
    return Container(
      width: 5,
      height: 5,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: isActive
            ? [
                BoxShadow(
                  color: activeColor.withValues(alpha: 0.6),
                  blurRadius: 4,
                  spreadRadius: 1,
                ),
              ]
            : null,
      ),
    );
  }
}
