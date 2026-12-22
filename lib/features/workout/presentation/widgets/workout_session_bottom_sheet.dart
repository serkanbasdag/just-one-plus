// ─────────────────────────────────────────────────────
// Just One+ — Workout Session Bottom Sheet
// İki sekmeli modal: "Değer Gir" + "Alternatif Seç"
// KAYDET → pop + lokal state güncelleme
// Alternatif seçimi → pop + egzersiz swap
// ─────────────────────────────────────────────────────

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/utils/unit_converter.dart';
import '../../../../core/extensions/string_extensions.dart';

import '../../../../core/presentation/widgets/cached_image.dart';

import '../../domain/models/exercise_model.dart';
import '../../domain/models/workout_session_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/workout_repository.dart';
import '../widgets/data_entry_drawer.dart';
import '../screens/exercise_detail_screen.dart';

/// BottomSheet sonucu — ya değer girişi ya da alternatif seçimi.
class WorkoutSessionSheetResult {
  /// Girilen veri (Değer Gir sekmesi).
  final ExerciseEntryResult? entryResult;

  /// Seçilen alternatif egzersiz (Alternatif Seç sekmesi).
  final ExerciseModel? alternativeExercise;

  const WorkoutSessionSheetResult({
    this.entryResult,
    this.alternativeExercise,
  });

  bool get isAlternative => alternativeExercise != null;
  bool get isEntry => entryResult != null;
}

/// Workout session bottom sheet'ini açar.
///
/// [exerciseWithSets] mevcut egzersiz bilgisi.
/// [currentData] daha önce girilmiş veri (opsiyonel).
/// Pop edildiğinde [WorkoutSessionSheetResult] döner.
Future<WorkoutSessionSheetResult?> showWorkoutSessionBottomSheet(
  BuildContext context, {
  required ExerciseWithSets exerciseWithSets,
  ExerciseEntryResult? currentData,
  required String weightUnit,
  required String distanceUnit,
}) {
  return showModalBottomSheet<WorkoutSessionSheetResult>(
    context: context,
    isScrollControlled: true,
    showDragHandle: false,
    enableDrag: false,
    backgroundColor: Colors.transparent,
    builder: (_) => _WorkoutSessionSheet(
      exerciseWithSets: exerciseWithSets,
      initialData: currentData,
      weightUnit: weightUnit,
      distanceUnit: distanceUnit,
    ),
  );
}

class _WorkoutSessionSheet extends ConsumerStatefulWidget {
  final ExerciseWithSets exerciseWithSets;
  final ExerciseEntryResult? initialData;
  final String weightUnit;
  final String distanceUnit;

  const _WorkoutSessionSheet({
    required this.exerciseWithSets,
    this.initialData,
    required this.weightUnit,
    required this.distanceUnit,
  });

  @override
  ConsumerState<_WorkoutSessionSheet> createState() => _WorkoutSessionSheetState();
}

class _WorkoutSessionSheetState extends ConsumerState<_WorkoutSessionSheet>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  // ── Değer Gir state'leri ──
  late int _sets;
  late int _reps;
  late double _weight;

  // ── Text Controllers ──
  late final TextEditingController _setsController;
  late final TextEditingController _repsController;
  late final TextEditingController _weightController;

  // ── FocusNodes — next/done geçişi + ağırlık sanitize ──
  late final FocusNode _setsFocusNode;
  late final FocusNode _repsFocusNode;
  late final FocusNode _weightFocusNode;

  ExerciseModel get _exercise => widget.exerciseWithSets.exercise;

  // ── Alternatif Seç: Paginated State ──
  final TextEditingController _searchController = TextEditingController();
  final List<ExerciseModel> _alternativesList = [];
  bool _isLoadingAlternatives = false;
  bool _isLoadingMore = false;
  bool _hasMoreData = true;
  int _offset = 0;
  String _searchQuery = '';
  Timer? _debounceTimer;
  static const int _pageSize = 15;

  // ── DraggableScrollableSheet State ──
  late final DraggableScrollableController _sheetController;
  late final FocusNode _searchFocusNode;
  int _activeTabIndex = 0;
  bool _isClosing = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    final ews = widget.exerciseWithSets;
    final plannedSets = ews.sets.length;
    final plannedReps = ews.sets.isNotEmpty ? ews.sets.first.reps ?? 10 : 10;
    final plannedWeight = ews.sets.isNotEmpty ? (ews.sets.first.weight ?? 0.0) : 0.0;
    _sets = widget.initialData?.sets ?? plannedSets;
    _reps = widget.initialData?.primaryValue ?? plannedReps;
    _weight = widget.initialData?.weight ?? plannedWeight;
    // kg → display birimine çevir
    _weight = widget.weightUnit == 'lbs'
        ? _snapToStep(UnitConverter.kgToLbs(_weight), UnitConverter.weightStep(widget.weightUnit))
        : _weight;

    _setsController = TextEditingController(text: '$_sets');
    _repsController = TextEditingController(text: '$_reps');
    _weightController = TextEditingController(text: _weight.toStringAsFixed(1));

    _setsFocusNode = FocusNode();
    _repsFocusNode = FocusNode();
    _weightFocusNode = FocusNode();
    _weightFocusNode.addListener(_onWeightFocusChange);

    // ── DraggableScrollableSheet controller'ları ──
    _sheetController = DraggableScrollableController();
    _sheetController.addListener(_onSheetSizeChange);
    _searchFocusNode = FocusNode();
    _searchFocusNode.addListener(_onSearchFocusChange);
    _tabController.addListener(_onTabChanged);

    // Alternatif sekmesi: ilk yükleme
    _loadAlternatives();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _setsController.dispose();
    _repsController.dispose();
    _weightController.dispose();
    _setsFocusNode.dispose();
    _repsFocusNode.dispose();
    _weightFocusNode.removeListener(_onWeightFocusChange);
    _weightFocusNode.dispose();
    _searchController.dispose();
    _searchFocusNode.removeListener(_onSearchFocusChange);
    _searchFocusNode.dispose();
    _sheetController.removeListener(_onSheetSizeChange);
    _sheetController.dispose();
    _debounceTimer?.cancel();
    super.dispose();
  }

  /// Ağırlık alanı focus kaybettiğinde sondaki noktayı düzeltir.
  void _onWeightFocusChange() {
    if (!_weightFocusNode.hasFocus) {
      _sanitizeWeightInput();
    }
  }

  /// Ağırlık input'unu sanitize eder: sondaki "." → ".0", geçersiz → eski değer.
  void _sanitizeWeightInput() {
    var text = _weightController.text.trim();
    if (text.isEmpty) {
      _weightController.text = _weight.toStringAsFixed(1);
      return;
    }
    if (text.endsWith('.')) {
      text = '${text}0';
    }
    final parsed = double.tryParse(text);
    if (parsed != null) {
      setState(() => _weight = parsed.clamp(0, UnitConverter.weightMax(widget.weightUnit)));
      _weightController.text = _weight.toStringAsFixed(1);
    } else {
      _weightController.text = _weight.toStringAsFixed(1);
    }
  }

  /// Değeri en yakın step katına yuvarlar.
  double _snapToStep(double value, double step) {
    if (step <= 0) return value;
    return (value / step).round() * step;
  }

  void _showLimitWarning() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Maksimum limite ulaşıldı',
          style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w500),
        ),
        backgroundColor: Colors.red.shade600,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _save() {
    // Klavyeyi kapat
    FocusScope.of(context).unfocus();
    // Kaydetmeden önce ağırlık değerini sanitize et
    _sanitizeWeightInput();

    // Weight: ensure kg
    final weightInKg = widget.weightUnit == 'lbs'
        ? UnitConverter.lbsToKg(_weight)
        : _weight;

    Navigator.of(context).pop(
      WorkoutSessionSheetResult(
        entryResult: ExerciseEntryResult(
          type: ExerciseInputType.reps,
          sets: _sets,
          primaryValue: _reps,
          weight: weightInKg,
        ),
      ),
    );
  }

  void _selectAlternative(ExerciseModel exercise) {
    Navigator.of(context).pop(
      WorkoutSessionSheetResult(
        alternativeExercise: exercise,
      ),
    );
  }

  // ── Alternatif: Pagination & Arama ──
  Future<void> _loadAlternatives({bool reset = false}) async {
    if ((_isLoadingAlternatives || _isLoadingMore) && !reset) return;

    if (reset) {
      _offset = 0;
      _alternativesList.clear();
      _hasMoreData = true;
    }

    if (!_hasMoreData && !reset) return;

    setState(() {
      if (_offset == 0) {
        _isLoadingAlternatives = true;
      } else {
        _isLoadingMore = true;
      }
    });

    final repo = ref.read(workoutRepositoryProvider);
    final results = await repo.getAlternativeExercises(
      _exercise.target,
      _exercise.id,
      offset: _offset,
      limit: _pageSize,
      searchQuery: _searchQuery.isEmpty ? null : _searchQuery,
    );

    if (!mounted) return;

    setState(() {
      _alternativesList.addAll(results);
      _offset += results.length;
      _hasMoreData = results.length >= _pageSize;
      _isLoadingAlternatives = false;
      _isLoadingMore = false;
    });
  }

  void _onSearchChanged(String value) {
    setState(() {}); // suffixIcon güncelleme
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 500), () {
      if (_searchQuery != value) {
        _searchQuery = value;
        _loadAlternatives(reset: true);
      }
    });
  }

  /// Güvenli kapanma: birden fazla pop'u engeller.
  void _dismiss() {
    if (_isClosing || !mounted) return;
    _isClosing = true;
    Navigator.of(context).pop();
  }

  /// Sheet boyutu minChildSize'a ulaştığında otomatik kapatır.
  void _onSheetSizeChange() {
    if (!_sheetController.isAttached) return;
    if (_sheetController.size <= 0.36) {
      _dismiss();
    }
  }

  /// Arama alanına focus geldiğinde drawer'ı maxChildSize'a genişletir.
  void _onSearchFocusChange() {
    if (_isClosing) return;
    if (_searchFocusNode.hasFocus && _sheetController.isAttached) {
      _sheetController.animateTo(
        0.92,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    }
  }

  /// Tab değişiminde aktif tab index'ini günceller.
  /// "Değer Gir" sekmesine dönülürken panel küçültülür.
  void _onTabChanged() {
    if (!mounted || _tabController.index == _activeTabIndex) return;
    // Klavyeyi kapat — tab geçişinde layout sıçramasını önler
    FocusScope.of(context).unfocus();
    final newIndex = _tabController.index;

    if (newIndex == 0 &&
        _sheetController.isAttached &&
        _sheetController.size > 0.56) {
      // Tab 1'den tab 0'a geçiş: önce animasyonla küçült,
      // sonra maxChildSize'ı kilitle (animasyon sırasında max hâlâ 0.92).
      _sheetController
          .animateTo(0.55,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic)
          .whenComplete(() {
        if (mounted) setState(() => _activeTabIndex = newIndex);
      });
    } else {
      setState(() => _activeTabIndex = newIndex);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final screenH = MediaQuery.of(context).size.height;
    final isAltTab = _activeTabIndex == 1;

    // ── Klavye-farkındalıklı dinamik boyutlandırma ──
    // Değer Gir sekmesinde klavye açıkken:
    //   1. Padding(bottom: bottomInset) → sheet fiziksel olarak yukarı kayar
    //   2. Fraksiyon telafisi → sheet'in görsel yüksekliği sabit kalır
    //      compensated = 0.55 * screenH / (screenH - bottomInset)
    final bool keyboardOpen = bottomInset > 0 && !isAltTab;
    final double maxSize;
    final double minSize;
    final List<double> snaps;

    if (isAltTab) {
      maxSize = 0.92;
      minSize = 0.35;
      snaps = const [0.55, 0.92];
    } else if (keyboardOpen) {
      final availableH = screenH - bottomInset;
      final compensated = (0.55 * screenH / availableH).clamp(0.55, 0.95);
      maxSize = compensated;
      minSize = compensated;
      snaps = <double>[compensated];
    } else {
      maxSize = 0.55;
      minSize = 0.35;
      snaps = const <double>[0.55];
    }

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Padding(
        padding: EdgeInsets.only(bottom: keyboardOpen ? bottomInset : 0),
        child: DraggableScrollableSheet(
        controller: _sheetController,
        initialChildSize: 0.55,
        minChildSize: minSize,
        maxChildSize: maxSize,
        snap: true,
        snapSizes: snaps,
        shouldCloseOnMinExtent: false,
        expand: false,
        builder: (context, scrollController) {
          return Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              children: [
                // ── Header: drag destekli (tutamaç + başlık + tab bar) ──
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onVerticalDragUpdate: (details) {
                    if (_isClosing || !mounted || !_sheetController.isAttached) return;
                    final screenH = MediaQuery.of(context).size.height;
                    final delta = (details.primaryDelta ?? 0) / screenH;
                    final newSize =
                        (_sheetController.size - delta).clamp(0.35, maxSize);
                    _sheetController.jumpTo(newSize);
                  },
                  onVerticalDragEnd: (details) {
                    if (_isClosing || !mounted || !_sheetController.isAttached) return;
                    final vel = details.primaryVelocity ?? 0;
                    final size = _sheetController.size;

                    // ── Dismiss koşulları ──
                    if ((vel > 600 && size < 0.65) || size < 0.45) {
                      _dismiss();
                      return;
                    }

                    // ── Snap noktasına oturt ──
                    if (isAltTab) {
                      double target;
                      if (vel < -600) {
                        target = 0.92;
                      } else if (vel > 200) {
                        target = 0.55;
                      } else {
                        const mid = (0.55 + 0.92) / 2;
                        target = size > mid ? 0.92 : 0.55;
                      }
                      _sheetController.animateTo(target,
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeOutCubic);
                    } else if (size < 0.55) {
                      _sheetController.animateTo(0.55,
                          duration: const Duration(milliseconds: 200),
                          curve: Curves.easeOutCubic);
                    }
                  },
                  child: Column(
                    children: [
                      // ── Tutamaç ──
                      Center(
                        child: Container(
                          margin: const EdgeInsets.only(top: 10, bottom: 6),
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),

                      // ── Üst Bar: Başlık + Kapat ──
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 2, 14, 0),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                _exercise.name.toTitleCase,
                                style: GoogleFonts.outfit(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.black,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            GestureDetector(
                              onTap: () => _dismiss(),
                              child: Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.06),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(
                                  Icons.close_rounded,
                                  color: Colors.black.withValues(alpha: 0.5),
                                  size: 18,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),

                      // ── Tab Bar ──
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 20),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: TabBar(
                          controller: _tabController,
                          indicator: BoxDecoration(
                            color: Colors.black,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          indicatorSize: TabBarIndicatorSize.tab,
                          dividerHeight: 0,
                          labelColor: Colors.white,
                          unselectedLabelColor: Colors.black54,
                          labelStyle: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                          unselectedLabelStyle: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                          tabs: const [
                            Tab(text: 'Değer Gir'),
                            Tab(text: 'Alternatif Seç'),
                          ],
                        ),
                      ),
                      const SizedBox(height: 4),
                    ],
                  ),
                ),

                // ── Tab İçerikleri ──
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildValueEntryTab(
                        scrollController: _activeTabIndex == 0
                            ? scrollController
                            : null,
                      ),
                      _buildAlternativeTab(
                        scrollController: _activeTabIndex == 1
                            ? scrollController
                            : null,
                        bottomInset: bottomInset,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // SEKME 1: DEĞER GİR
  // ═══════════════════════════════════════════════════

  Widget _buildValueEntryTab({
    ScrollController? scrollController,
  }) {
    final weightStep = UnitConverter.weightStep(widget.weightUnit);
    final maxWeight = UnitConverter.weightMax(widget.weightUnit);

    return SingleChildScrollView(
      controller: scrollController,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: Column(
        children: [
          // ── Set Sayısı — Editable Stepper ──
          _buildEditableStepperRow(
            label: 'SET SAYISI',
            controller: _setsController,
            focusNode: _setsFocusNode,
            nextFocusNode: _repsFocusNode,
            isDecimal: false,
            textInputAction: TextInputAction.next,
            onDecrement: () {
              FocusScope.of(context).unfocus();
              final newVal = (_sets - 1).clamp(1, 20);
              setState(() => _sets = newVal);
              _setsController.text = '$_sets';
            },
            onIncrement: () {
              FocusScope.of(context).unfocus();
              final newVal = _sets + 1;
              if (newVal > 20) {
                _showLimitWarning();
                return;
              }
              setState(() => _sets = newVal.clamp(1, 20));
              _setsController.text = '$_sets';
            },
            onChanged: (value) {
              if (value.isEmpty) return;
              final parsed = int.tryParse(value);
              if (parsed != null) {
                setState(() => _sets = parsed.clamp(1, 20));
              }
            },
          ),
          const SizedBox(height: 16),

          // ── Tekrar Sayısı — Editable Stepper ──
          _buildEditableStepperRow(
            label: 'TEKRAR SAYISI',
            controller: _repsController,
            focusNode: _repsFocusNode,
            nextFocusNode: _weightFocusNode,
            isDecimal: false,
            textInputAction: TextInputAction.next,
            onDecrement: () {
              FocusScope.of(context).unfocus();
              final newVal = (_reps - 1).clamp(1, 100);
              setState(() => _reps = newVal);
              _repsController.text = '$_reps';
            },
            onIncrement: () {
              FocusScope.of(context).unfocus();
              final newVal = _reps + 1;
              if (newVal > 100) {
                _showLimitWarning();
                return;
              }
              setState(() => _reps = newVal.clamp(1, 100));
              _repsController.text = '$_reps';
            },
            onChanged: (value) {
              if (value.isEmpty) return;
              final parsed = int.tryParse(value);
              if (parsed != null) {
                setState(() => _reps = parsed.clamp(1, 100));
              }
            },
          ),
          const SizedBox(height: 16),

          // ── Ağırlık — Editable Stepper ──
          _buildEditableStepperRow(
            label: 'AĞIRLIK (${widget.weightUnit.toUpperCase()})',
            controller: _weightController,
            focusNode: _weightFocusNode,
            isDecimal: true,
            textInputAction: TextInputAction.done,
            onDecrement: () {
              FocusScope.of(context).unfocus();
              final snapped = _snapToStep(_weight, weightStep);
              final target = snapped >= _weight ? snapped - weightStep : snapped;
              setState(() => _weight = target.clamp(0, maxWeight));
              _weightController.text = _weight.toStringAsFixed(1);
            },
            onIncrement: () {
              FocusScope.of(context).unfocus();
              final snapped = _snapToStep(_weight, weightStep);
              final target = snapped <= _weight ? snapped + weightStep : snapped;
              if (target > maxWeight) {
                _showLimitWarning();
                return;
              }
              setState(() => _weight = target.clamp(0, maxWeight));
              _weightController.text = _weight.toStringAsFixed(1);
            },
            onChanged: (value) {
              if (value.isEmpty) return;
              final parsed = double.tryParse(value);
              if (parsed != null) {
                setState(() => _weight = parsed.clamp(0, maxWeight));
              }
            },
          ),
          const SizedBox(height: 20),

          // ── KAYDET Butonu ──
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: _save,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.black,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: Text(
                'KAYDET',
                style: GoogleFonts.outfit(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // SEKME 2: ALTERNATİF SEÇ
  // ═══════════════════════════════════════════════════

  Widget _buildAlternativeTab({
    ScrollController? scrollController,
    required double bottomInset,
  }) {
    return Column(
      children: [
        // ── Sticky Search Bar ──
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
          child: TextField(
            controller: _searchController,
            focusNode: _searchFocusNode,
            onChanged: _onSearchChanged,
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: Colors.black87,
            ),
            decoration: InputDecoration(
              hintText: 'Egzersiz ara...',
              hintStyle: GoogleFonts.inter(
                fontSize: 14,
                color: Colors.grey.shade400,
              ),
              prefixIcon: Icon(
                Icons.search_rounded,
                color: Colors.grey.shade400,
                size: 20,
              ),
              suffixIcon: _searchController.text.isNotEmpty
                  ? GestureDetector(
                      onTap: () {
                        _searchController.clear();
                        _onSearchChanged('');
                      },
                      child: Icon(
                        Icons.close_rounded,
                        color: Colors.grey.shade400,
                        size: 18,
                      ),
                    )
                  : null,
              filled: true,
              fillColor: Colors.grey.shade100,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 10,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: Colors.black.withValues(alpha: 0.15),
                  width: 1.5,
                ),
              ),
            ),
          ),
        ),

        // ── İçerik ──
        Expanded(
          child: _isLoadingAlternatives
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(40),
                    child: CircularProgressIndicator(
                      color: Colors.black,
                      strokeWidth: 2.5,
                    ),
                  ),
                )
              : _alternativesList.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(40),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.swap_horiz_rounded,
                              size: 48,
                              color: Colors.grey.shade300,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _searchQuery.isNotEmpty
                                  ? 'Aramayla eşleşen egzersiz bulunamadı'
                                  : 'Alternatif egzersiz bulunamadı',
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                color: Colors.grey.shade400,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    )
                  : NotificationListener<ScrollNotification>(
                      onNotification: (notification) {
                        if (notification.metrics.pixels >=
                            notification.metrics.maxScrollExtent - 200) {
                          if (!_isLoadingMore &&
                              _hasMoreData &&
                              !_isLoadingAlternatives) {
                            _loadAlternatives();
                          }
                        }
                        return false;
                      },
                      child: ListView.separated(
                        controller: scrollController,
                        padding: EdgeInsets.fromLTRB(
                            24, 8, 24, 24 + bottomInset),
                        itemCount: _alternativesList.length +
                            (_isLoadingMore ? 1 : 0),
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: 8),
                        itemBuilder: (_, i) {
                          if (i == _alternativesList.length) {
                            return const Padding(
                              padding: EdgeInsets.symmetric(vertical: 16),
                              child: Center(
                                child: SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    color: Colors.black54,
                                    strokeWidth: 2,
                                  ),
                                ),
                              ),
                            );
                          }
                          return _buildAlternativeItem(
                              _alternativesList[i]);
                        },
                      ),
                    ),
        ),
      ],
    );
  }

  Widget _buildAlternativeItem(ExerciseModel alt) {
    final hasImage = alt.safeImageUrl != null;
    return GestureDetector(
      onTap: () => _selectAlternative(alt),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Row(
          children: [
            // Görsel
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Container(
                width: 44,
                height: 44,
                color: Colors.black.withValues(alpha: 0.05),
                child: hasImage
                    ? CachedImage(
                        imageUrl: alt.safeImageUrl!,
                        width: 44,
                        height: 44,
                        fit: BoxFit.cover,
                        errorWidget: Icon(
                          Icons.fitness_center_rounded,
                          color: Colors.black.withValues(alpha: 0.2),
                          size: 18,
                        ),
                      )
                    : Icon(
                        Icons.fitness_center_rounded,
                        color: Colors.black.withValues(alpha: 0.2),
                        size: 18,
                      ),
              ),
            ),
            const SizedBox(width: 12),

            // İsim + Ekipman
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    alt.name.toTitleCase,
                    style: GoogleFonts.outfit(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Colors.black,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade200,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      alt.equipment.toTitleCase,
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Info ikonu
            GestureDetector(
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ExerciseDetailScreen(
                      exerciseId: alt.id,
                      initialExercise: alt,
                    ),
                  ),
                );
              },
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Icon(
                  Icons.info_outline_rounded,
                  color: Colors.grey.shade400,
                  size: 20,
                ),
              ),
            ),
            const SizedBox(width: 2),

            // Swap ikonu
            GestureDetector(
              onTap: () => _selectAlternative(alt),
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Icon(
                  Icons.swap_horiz_rounded,
                  color: Colors.grey.shade400,
                  size: 22,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // EDITABLE STEPPER ROW — TextField entegreli
  // ═══════════════════════════════════════════════════

  Widget _buildEditableStepperRow({
    required String label,
    required TextEditingController controller,
    required bool isDecimal,
    required VoidCallback onDecrement,
    required VoidCallback onIncrement,
    required ValueChanged<String> onChanged,
    required TextInputAction textInputAction,
    FocusNode? focusNode,
    FocusNode? nextFocusNode,
  }) {
    return Column(
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: Colors.black.withValues(alpha: 0.4),
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // ── (-) butonu ──
            _buildRoundButton(
              icon: Icons.remove_rounded,
              onTap: onDecrement,
              color: Colors.red.shade600,
            ),
            const SizedBox(width: 24),

            // ── Düzenlenebilir Değer (TextField) ──
            SizedBox(
              width: 100,
              child: TextField(
                controller: controller,
                focusNode: focusNode,
                textAlign: TextAlign.center,
                textInputAction: textInputAction,
                keyboardType: isDecimal
                    ? const TextInputType.numberWithOptions(decimal: true)
                    : TextInputType.number,
                inputFormatters: isDecimal
                    ? [_DecimalTextInputFormatter()]
                    : [_IntegerTextInputFormatter()],
                onChanged: onChanged,
                onSubmitted: (_) {
                  if (nextFocusNode != null) {
                    nextFocusNode.requestFocus();
                  } else {
                    FocusScope.of(context).unfocus();
                  }
                },
                style: GoogleFonts.outfit(
                  fontSize: 36,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                  letterSpacing: -1,
                ),
                cursorColor: Colors.black,
                decoration: InputDecoration(
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                  isDense: true,
                  hintStyle: TextStyle(
                    color: Colors.black.withValues(alpha: 0.3),
                    fontSize: 36,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 24),

            // ── (+) butonu ──
            _buildRoundButton(
              icon: Icons.add_rounded,
              onTap: onIncrement,
              color: Colors.black,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildRoundButton({
    required IconData icon,
    required VoidCallback onTap,
    required Color color,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.3),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Icon(icon, color: Colors.white, size: 24),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════
// DECIMAL TEXT INPUT FORMATTER
// Virgülden önce max 3 basamak, sonra max 1 basamak (999.9)
// ═══════════════════════════════════════════════════

class _DecimalTextInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;
    if (text.isEmpty) return newValue;

    final normalized = text.replaceAll(',', '.');
    final regex = RegExp(r'^\d{0,3}\.?\d{0,1}$');

    if (regex.hasMatch(normalized)) {
      if (normalized != text) {
        return TextEditingValue(
          text: normalized,
          selection: TextSelection.collapsed(offset: normalized.length),
        );
      }
      return newValue;
    }
    return oldValue;
  }
}

// ═══════════════════════════════════════════════════
// INTEGER TEXT INPUT FORMATTER
// Sadece tam sayı, max 3 basamak (999)
// ═══════════════════════════════════════════════════

class _IntegerTextInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;
    if (text.isEmpty) return newValue;

    final regex = RegExp(r'^\d{0,3}$');
    if (regex.hasMatch(text)) return newValue;
    return oldValue;
  }
}
