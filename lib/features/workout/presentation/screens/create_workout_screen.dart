// ─────────────────────────────────────────────────────
// Just One+ — Antrenman Oluşturucu (Multi-Step Wizard)
// Adım 1: Metadata form (İsim, Tip, Etiketler)
// Adım 2: Egzersiz dizilimi (ReorderableListView)
// Tek StatefulWidget, iki adım — state korunur.
// Akıllı PopScope: Adım 2 → Adım 1, Adım 1 → Dirty check.
// Pure Black/White/Silver premium tasarım dili.
// ─────────────────────────────────────────────────────

import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/presentation/widgets/custom_confirm_dialog.dart';
import '../../data/repositories/workout_repository.dart';
import '../../domain/models/exercise_model.dart';
import '../widgets/data_entry_drawer.dart';
import '../widgets/rest_entry_drawer.dart';
import 'exercise_library_screen.dart';
import '../../../../shared/widgets/unified_exercise_card.dart';
import '../../../../core/providers/unit_preference_provider.dart';

/// Antrenman metadata modeli — Supabase'e gönderilmeye hazır.
class WorkoutMetadata {
  final String name;
  final String description;
  final int workoutType;
  final String? seviye;
  final Set<String> odakBolge;
  final String? hedef;
  final String? kategori;
  final int? sure;

  const WorkoutMetadata({
    required this.name,
    required this.description,
    required this.workoutType,
    this.seviye,
    required this.odakBolge,
    this.hedef,
    this.kategori,
    this.sure,
  });
}

/// Builder liste öğeleri
abstract class WorkoutBuilderItem {
  String get uniqueKey;
}

class ExerciseItem extends WorkoutBuilderItem {
  final ExerciseModel exercise;
  final ExerciseEntryResult entryData;
  final String _key;

  ExerciseItem({required this.exercise, required this.entryData})
      : _key = '${exercise.id}_${DateTime.now().microsecondsSinceEpoch}';

  @override
  String get uniqueKey => _key;

  String get summary => entryData.summaryText;
}

class RestItem extends WorkoutBuilderItem {
  final int seconds;
  final String _key;

  RestItem({required this.seconds})
      : _key = 'rest_${DateTime.now().microsecondsSinceEpoch}';

  @override
  String get uniqueKey => _key;
}

class CreateWorkoutScreen extends ConsumerStatefulWidget {
  final bool isEditMode;
  final Map<String, dynamic>? existingWorkout;
  const CreateWorkoutScreen({super.key, this.isEditMode = false, this.existingWorkout});

  @override
  ConsumerState<CreateWorkoutScreen> createState() => _CreateWorkoutScreenState();
}

class _CreateWorkoutScreenState extends ConsumerState<CreateWorkoutScreen> {
  // ── Wizard adımı ──
  int _currentStep = 1;
  bool _isDirty = false;

  // ── Adım 1: Form alanları ──
  late final TextEditingController _nameController;
  final TextEditingController _descController = TextEditingController();
  int _workoutType = 0;

  // ── Etiketler (varsayılan seçili) ──
  String _selectedSeviye = 'Başlangıç';
  final Set<String> _selectedOdakBolge = {'Göğüs'};
  String _selectedHedef = 'Kilo Vermek';
  String _selectedKategori = 'Kuvvet';
  int _selectedSure = 10;

  // ── Adım 2: Egzersiz listesi ──
  final List<WorkoutBuilderItem> _items = [];

  // ── Sabit veriler ──
  static const _seviyeler = ['Başlangıç', 'Orta', 'İleri'];
  static const _odakBolgeleri = [
    'Göğüs', 'Sırt', 'Bacak & Kalça', 'Omuz',
    'Kol', 'Karın', 'Üst Vücut', 'Alt Vücut', 'Tüm Vücut',
  ];
  static const _hedefler = [
    'Kilo Vermek', 'Kas Kazanmak', 'Formumu Korumak',
    'Enerjik ve Sağlıklı', 'Dayanıklılık', 'Stres Atmak',
  ];
  static const _kategoriler = [
    'Kuvvet', 'Kardiyo', 'Sağlık', 'Pilates',
    'Esneklik', 'HIIT', 'Yoga', 'Cycle', 'Dans',
  ];
  static const _sureler = [10, 20, 30, 40, 50, 60, 90, 120];

  @override
  void initState() {
    super.initState();
    final existing = widget.existingWorkout;
    if (existing != null) {
      _nameController = TextEditingController(text: existing['name'] as String? ?? '');
      _descController.text = existing['description'] as String? ?? '';
      final wt = existing['workoutType'];
      _workoutType = (wt is int) ? wt : 0;
      _selectedSeviye = existing['seviye'] as String? ?? 'Başlangıç';
      final odak = existing['odakBolge'];
      if (odak is List) {
        _selectedOdakBolge
          ..clear()
          ..addAll(odak.cast<String>());
      }
      _selectedHedef = existing['hedef'] as String? ?? 'Kilo Vermek';
      _selectedKategori = existing['kategori'] as String? ?? 'Kuvvet';
      _selectedSure = existing['sure'] as int? ?? 10;

      // ── Egzersiz listesini yükle ──
      final exercises = existing['exercises'] as List<dynamic>?;
      if (exercises != null) {
        for (final e in exercises) {
          final map = e as Map<String, dynamic>;
          if (map['type'] == 'exercise') {
            final exercise = ExerciseModel(
              id: map['exerciseId'] as String? ?? '',
              name: map['exerciseName'] as String? ?? '',
              target: map['target'] as String? ?? '',
              equipment: map['equipment'] as String? ?? '',
              thumbnailUrl: ExerciseModel.resolveImageUrlFromMap(map),
            );
            final entryTypeIdx = map['entryType'] as int? ?? 0;
            _items.add(ExerciseItem(
              exercise: exercise,
              entryData: ExerciseEntryResult(
                type: ExerciseInputType.values[entryTypeIdx.clamp(0, 2)],
                sets: map['sets'] as int? ?? 3,
                primaryValue: map['primaryValue'] as int? ?? 12,
                weight: (map['weight'] as num?)?.toDouble() ?? 20,
              ),
            ));
          } else if (map['type'] == 'rest') {
            _items.add(RestItem(seconds: map['duration'] as int? ?? 30));
          }
        }
      }

    } else {
      _nameController = TextEditingController(
        text: 'Antrenmanım_${DateFormat('ddMMyyyy').format(DateTime.now())}',
      );
    }

    // Name field değiştiğinde validasyon state'ini güncelle
    _nameController.addListener(_onNameChanged);
  }

  @override
  void dispose() {
    _nameController.removeListener(_onNameChanged);
    _nameController.dispose();
    _descController.dispose();
    super.dispose();
  }

  void _onNameChanged() {
    // Her keystroke'da butonun aktif/pasif durumunu güncelle
    setState(() {});
  }

  void _markDirty() {
    if (!_isDirty) setState(() => _isDirty = true);
  }

  bool get _isFormValid =>
      _nameController.text.trim().isNotEmpty && _selectedOdakBolge.isNotEmpty;

  // ═══════════════════════════════════════════════════
  // GERİ TUŞU — Akıllı PopScope
  // ═══════════════════════════════════════════════════

  void _handleBack() {
    if (_currentStep == 2) {
      // Adım 2 → Adım 1'e geri dön (state korunur)
      setState(() => _currentStep = 1);
    } else {
      // Adım 1 → Dirty check
      if (!_isDirty) {
        Navigator.of(context).pop();
      } else {
        _showExitConfirmDialog();
      }
    }
  }

  Future<void> _showExitConfirmDialog() async {
    await showCustomConfirmDialog(
      context: context,
      title: 'Emin misin?',
      subtitle: 'Çıkış yaparsan girdiğin bilgiler\nkaydedilmeyecektir.',
      primaryButtonText: 'KAYDETMEDEN ÇIK',
      onPrimaryPressed: () => Navigator.of(context).pop(),
    );
  }

  // ═══════════════════════════════════════════════════
  // ADIM GEÇİŞLERİ
  // ═══════════════════════════════════════════════════

  void _goToStep2() {
    if (!_isFormValid) return;
    setState(() => _currentStep = 2);
  }

  // ═══════════════════════════════════════════════════
  // ADIM 2 — AKSİYONLAR
  // ═══════════════════════════════════════════════════

  Future<void> _addExercise() async {
    final result = await Navigator.of(context).push<Map<String, dynamic>>(
      MaterialPageRoute(
        builder: (_) => const ExerciseLibraryScreen(isSelectionMode: true),
      ),
    );
    if (result != null && mounted) {
      final exercise = result['exercise'] as ExerciseModel;
      final entry = result['entry'] as ExerciseEntryResult;
      setState(() => _items.add(ExerciseItem(exercise: exercise, entryData: entry)));
      _markDirty();
    }
  }

  Future<void> _addRest() async {
    final result = await showRestEntryDrawer(context);
    if (result != null && mounted) {
      setState(() => _items.add(RestItem(seconds: result.seconds)));
      _markDirty();
    }
  }

  void _duplicateItem(int index) {
    final item = _items[index];
    setState(() {
      if (item is ExerciseItem) {
        _items.insert(index + 1, ExerciseItem(exercise: item.exercise, entryData: item.entryData));
      } else if (item is RestItem) {
        _items.insert(index + 1, RestItem(seconds: item.seconds));
      }
    });
    _markDirty();
  }

  void _removeItem(int index) {
    setState(() => _items.removeAt(index));
    _markDirty();
  }

  void _onReorderItem(int oldIndex, int newIndex) {
    setState(() {
      final item = _items.removeAt(oldIndex);
      _items.insert(newIndex, item);
    });
    _markDirty();
  }

  bool _isSaving = false;

  Future<void> _save() async {
    if (_items.isEmpty || _isSaving) return;

    setState(() => _isSaving = true);

    final name = _nameController.text.trim();
    final description = _descController.text.trim();

    // Egzersiz dizilimini Supabase formatına dönüştür
    final exercises = _items.map((item) {
      if (item is ExerciseItem) {
        return {
          'exerciseId': item.exercise.id,
          'itemType': 'exercise',
          'sets': item.entryData.sets,
          'reps': item.entryData.primaryValue,
          'weightKg': item.entryData.weight,
          'restSeconds': 0,
          'entryType': item.entryData.type.index,
          'primaryValue': item.entryData.primaryValue,
        };
      } else if (item is RestItem) {
        return {
          'exerciseId': null,
          'itemType': 'rest',
          'sets': 0,
          'reps': 0,
          'weightKg': 0.0,
          'restSeconds': item.seconds,
          'entryType': 0,
          'primaryValue': item.seconds,
        };
      }
      return null;
    }).whereType<Map<String, dynamic>>().toList();

    try {
      final repository = ref.read(workoutRepositoryProvider);

      if (widget.isEditMode && widget.existingWorkout != null) {
        // Supabase UPDATE — RPC ile tek transaction
        final existingId = widget.existingWorkout!['id'] as String?;
        if (existingId == null || existingId.isEmpty) {
          debugPrint('[CreateWorkout] Edit mode — id bulunamadı, güncelleme iptal');
          if (mounted) setState(() => _isSaving = false);
          return;
        }

        final success = await repository.updateUserWorkout(
          workoutId: existingId,
          name: name,
          description: description.isNotEmpty ? description : null,
          workoutType: _workoutType,
          level: _selectedSeviye,
          targetArea: _selectedOdakBolge.toList(),
          goal: _selectedHedef,
          category: _selectedKategori,
          durationMinutes: _selectedSure,
          exercises: exercises,
        );

        if (!success) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Antrenman güncellenemedi. Lütfen tekrar dene.',
                    style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.w500)),
                backgroundColor: Colors.red[800],
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                duration: const Duration(seconds: 3),
              ),
            );
            setState(() => _isSaving = false);
          }
          return;
        }

        // Güncellenen antrenmanın egzersiz provider'ını invalidate et
        ref.invalidate(userWorkoutExercisesProvider(existingId));
      } else {
        // Supabase INSERT — yeni antrenman
        final workoutId = await repository.createUserWorkout(
          name: name,
          description: description.isNotEmpty ? description : null,
          workoutType: _workoutType,
          level: _selectedSeviye,
          targetArea: _selectedOdakBolge.toList(),
          goal: _selectedHedef,
          category: _selectedKategori,
          durationMinutes: _selectedSure,
          exercises: exercises,
        );

        if (workoutId == null) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Antrenman kaydedilemedi. Lütfen tekrar dene.',
                    style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.w500)),
                backgroundColor: Colors.red[800],
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                duration: const Duration(seconds: 3),
              ),
            );
            setState(() => _isSaving = false);
          }
          return;
        }
      }

      // Başarı — myWorkoutsProvider'ı invalidate et (listeyi yenile)
      ref.invalidate(myWorkoutsProvider);

      // Başarı bildirimi
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(widget.isEditMode ? '$name güncellendi!' : '$name oluşturuldu!',
                style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.w500)),
            backgroundColor: Colors.black,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            duration: const Duration(seconds: 2),
          ),
        );

        // Edit modunda güncellenmiş verileri geri döndür
        if (widget.isEditMode) {
          Navigator.of(context).pop(<String, dynamic>{
            'name': name,
            'description': description.isNotEmpty ? description : '',
            'workoutType': _workoutType,
            'seviye': _selectedSeviye,
            'odakBolge': _selectedOdakBolge.toList(),
            'hedef': _selectedHedef,
            'kategori': _selectedKategori,
            'sure': _selectedSure,
          });
        } else {
          Navigator.of(context).pop();
        }
      }
    } catch (e) {
      debugPrint('[CreateWorkout] Save error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Hata: $e',
                style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.w500)),
            backgroundColor: Colors.red[800],
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            duration: const Duration(seconds: 3),
          ),
        );
        setState(() => _isSaving = false);
      }
    }
  }

  // ═══════════════════════════════════════════════════
  // BUILD — PopScope ile sarılı, tek widget iki adım
  // ═══════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    // Adım 2'deyken veya Adım 1 + isDirty → pop engelle
    final canPop = _currentStep == 1 && !_isDirty;

    return PopScope(
      canPop: canPop,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack();
      },
      child: Listener(
        onPointerDown: (_) {
          final currentFocus = FocusScope.of(context);
          if (!currentFocus.hasPrimaryFocus && currentFocus.focusedChild != null) {
            currentFocus.unfocus();
          }
        },
        child: Scaffold(
          backgroundColor: Colors.black,
          body: SafeArea(
            child: Column(
              children: [
                _buildHeader(),
                const SizedBox(height: 12),
                Expanded(
                  child: _currentStep == 1 ? _buildStep1() : _buildStep2(),
                ),
              ],
            ),
          ),
          bottomNavigationBar: _currentStep == 1
              ? _buildContinueButton()
              : _buildSaveButton(),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // HEADER — Her iki adım için ortak
  // ═══════════════════════════════════════════════════

  Widget _buildHeader() {
    final title = _currentStep == 1
        ? (widget.isEditMode ? 'Antrenmanı Düzenle' : 'Antrenman Oluştur')
        : 'Egzersiz Dizilimi';
    final subtitle = _currentStep == 2 ? _nameController.text.trim() : null;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Row(
        children: [
          GestureDetector(
            onTap: _handleBack,
            child: Container(
              width: 38, height: 38,
              decoration: BoxDecoration(
                color: AppColors.surfaceHigh, borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 16),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(title,
                    style: GoogleFonts.outfit(fontSize: 22, fontWeight: FontWeight.w700, color: Colors.white)),
                if (subtitle != null)
                  Text(subtitle,
                      style: GoogleFonts.inter(fontSize: 12, color: AppColors.primary.withValues(alpha: 0.5)),
                      maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          // Adım göstergesi
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.surfaceHigh, borderRadius: BorderRadius.circular(8)),
            child: Text('$_currentStep/2',
                style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600,
                    color: AppColors.primary.withValues(alpha: 0.5))),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════
  //  █████  ██████  ██ ███    ███      ██
  // ██   ██ ██   ██ ██ ████  ████     ███
  // ███████ ██   ██ ██ ██ ████ ██      ██
  // ██   ██ ██   ██ ██ ██  ██  ██      ██
  // ██   ██ ██████  ██ ██      ██      ██
  // ═══════════════════════════════════════════════════════

  Widget _buildStep1() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionTitle('ANTRENMAN BİLGİLERİ'),
          const SizedBox(height: 10),
          _buildNameField(),
          const SizedBox(height: 12),
          _buildDescField(),
          const SizedBox(height: 24),
          _buildSectionTitle('ETİKETLER'),
          const SizedBox(height: 10),
          _buildTagAccordion(),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(title,
        style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700,
            color: AppColors.primary.withValues(alpha: 0.4), letterSpacing: 1.5));
  }

  Widget _buildNameField() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: TextField(
          controller: _nameController,
          onChanged: (_) { _markDirty(); setState(() {}); },
          style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.white),
          decoration: InputDecoration(
            hintText: 'Antrenman İsmi',
            hintStyle: GoogleFonts.inter(fontSize: 15, color: Colors.white38),
            filled: true, fillColor: Colors.grey[900]!.withValues(alpha: 0.55),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.08))),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.08))),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.5), width: 1.2)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
        ),
      ),
    );
  }

  Widget _buildDescField() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: TextField(
          controller: _descController, onChanged: (_) => _markDirty(), maxLines: 3,
          style: GoogleFonts.inter(fontSize: 14, color: Colors.white),
          decoration: InputDecoration(
            hintText: 'Açıklama (opsiyonel)',
            hintStyle: GoogleFonts.inter(fontSize: 14, color: Colors.white38),
            filled: true, fillColor: Colors.grey[900]!.withValues(alpha: 0.55),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.08))),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.08))),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.5), width: 1.2)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
        ),
      ),
    );
  }



  // ── Etiket accordion ──

  Widget _buildTagAccordion() {
    return Column(
      children: [
          _buildSingleGridTile('SEVİYE', _seviyeler, _selectedSeviye,
              (v) => setState(() { _selectedSeviye = v; _markDirty(); })),
          _divider(),
          _buildMultiGridTile('ODAK BÖLGE', _odakBolgeleri, _selectedOdakBolge,
              (v) { setState(() { _selectedOdakBolge.contains(v) ? (_selectedOdakBolge.length > 1 ? _selectedOdakBolge.remove(v) : null) : _selectedOdakBolge.add(v); }); _markDirty(); }),
          _divider(),
          _buildSingleGridTile('HEDEF', _hedefler, _selectedHedef,
              (v) => setState(() { _selectedHedef = v; _markDirty(); })),
          _divider(),
          _buildSingleGridTile('KATEGORİ', _kategoriler, _selectedKategori,
              (v) => setState(() { _selectedKategori = v; _markDirty(); })),
          _divider(),
          _buildDurationGridTile(),
      ],
    );
  }

  Widget _divider() => Divider(height: 1, thickness: 0.4, color: Colors.white.withValues(alpha: 0.06));

  Widget _buildSingleGridTile(String title, List<String> options, String selected, void Function(String) onSelect) {
    return Theme(
      data: ThemeData(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        title: Row(children: [
          Text(title, style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white)),
          const Spacer(),
          Text(selected, style: GoogleFonts.inter(fontSize: 12, color: AppColors.primary.withValues(alpha: 0.5))),
        ]),
        iconColor: AppColors.primary.withValues(alpha: 0.4),
        collapsedIconColor: AppColors.primary.withValues(alpha: 0.3),
        children: [_buildFixedGrid(options, (o) => selected == o, onSelect)],
      ),
    );
  }

  Widget _buildMultiGridTile(String title, List<String> options, Set<String> selected, void Function(String) onToggle) {
    return Theme(
      data: ThemeData(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        title: Row(children: [
          Text(title, style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              selected.join(', '),
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.end,
              style: GoogleFonts.inter(fontSize: 12, color: AppColors.primary.withValues(alpha: 0.5)),
            ),
          ),
        ]),
        iconColor: AppColors.primary.withValues(alpha: 0.4),
        collapsedIconColor: AppColors.primary.withValues(alpha: 0.3),
        children: [_buildFixedGrid(options, (o) => selected.contains(o), onToggle)],
      ),
    );
  }

  Widget _buildDurationGridTile() {
    return Theme(
      data: ThemeData(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        title: Row(children: [
          Text('SÜRE', style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white)),
          const Spacer(),
          Text('$_selectedSure dk', style: GoogleFonts.inter(fontSize: 12, color: AppColors.primary.withValues(alpha: 0.5))),
        ]),
        iconColor: AppColors.primary.withValues(alpha: 0.4),
        collapsedIconColor: AppColors.primary.withValues(alpha: 0.3),
        children: [
          _buildFixedGrid(
            _sureler.map((dk) => '$dk dk').toList(),
            (o) => o == '$_selectedSure dk',
            (o) { final v = int.tryParse(o.replaceAll(' dk', '')); if (v != null) setState(() { _selectedSure = v; _markDirty(); }); },
          ),
        ],
      ),
    );
  }

  Widget _buildFixedGrid(List<String> items, bool Function(String) isSelected, void Function(String) onTap) {
    const cols = 3;
    final rows = <Widget>[];
    for (var i = 0; i < items.length; i += cols) {
      final r = <Widget>[];
      for (var j = 0; j < cols; j++) {
        if (i + j < items.length) {
          final o = items[i + j];
          final s = isSelected(o);
          r.add(Expanded(child: GestureDetector(
            onTap: () => onTap(o),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150), height: 38,
              decoration: BoxDecoration(
                color: s ? Colors.white : Colors.white.withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(8),
                border: s ? null : Border.all(color: Colors.white.withValues(alpha: 0.08))),
              child: Center(child: Text(o, textAlign: TextAlign.center,
                  style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w500,
                      color: s ? Colors.black : Colors.white70))),
            ),
          )));
          if (j < cols - 1) r.add(const SizedBox(width: 8));
        } else {
          r.add(const Expanded(child: SizedBox()));
          if (j < cols - 1) r.add(const SizedBox(width: 8));
        }
      }
      rows.add(Row(children: r));
      if (i + cols < items.length) rows.add(const SizedBox(height: 8));
    }
    return Column(children: rows);
  }

  Widget _buildContinueButton() {
    final active = _isFormValid;
    return SafeArea(top: false, child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: SizedBox(width: double.infinity, height: 54, child: ElevatedButton(
        onPressed: active ? _goToStep2 : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: active ? Colors.white : AppColors.surfaceHigh,
          foregroundColor: active ? Colors.black : Colors.grey.shade600,
          disabledBackgroundColor: AppColors.surfaceHigh,
          disabledForegroundColor: Colors.grey.shade600,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), elevation: 0),
        child: Text('DEVAM ET', style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.w700, letterSpacing: 1.5)),
      )),
    ));
  }

  // ═══════════════════════════════════════════════════════
  //  █████  ██████  ██ ███    ███     ██████
  // ██   ██ ██   ██ ██ ████  ████          ██
  // ███████ ██   ██ ██ ██ ████ ██      █████
  // ██   ██ ██   ██ ██ ██  ██  ██     ██
  // ██   ██ ██████  ██ ██      ██     ███████
  // ═══════════════════════════════════════════════════════

  Widget _buildStep2() {
    return Column(
      children: [
        _buildActionButtons(),
        const SizedBox(height: 16),
        Expanded(child: _buildItemList()),
      ],
    );
  }

  Widget _buildActionButtons() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(children: [
        Expanded(child: GestureDetector(
          onTap: _addExercise,
          child: Container(height: 50,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withValues(alpha: 0.12))),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Icon(Icons.fitness_center_rounded, color: Colors.white, size: 18),
              const SizedBox(width: 8),
              Text('Egzersiz Ekle', style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white)),
            ])),
        )),
        const SizedBox(width: 12),
        Expanded(child: GestureDetector(
          onTap: _addRest,
          child: Container(height: 50,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withValues(alpha: 0.1))),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.timer_rounded, color: Colors.white.withValues(alpha: 0.7), size: 18),
              const SizedBox(width: 8),
              Text('Dinlenme Ekle', style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white70)),
            ])),
        )),
      ]),
    );
  }

  Widget _buildItemList() {
    if (_items.isEmpty) {
      return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.add_circle_outline_rounded, size: 64, color: AppColors.primary.withValues(alpha: 0.15)),
        const SizedBox(height: 16),
        Text('Egzersiz veya dinlenme ekleyerek\nantrenmanını oluştur',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(fontSize: 14, color: AppColors.primary.withValues(alpha: 0.4), height: 1.5)),
      ]));
    }

    return ReorderableListView.builder(
      buildDefaultDragHandles: false,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      itemCount: _items.length, onReorderItem: _onReorderItem,
      proxyDecorator: (child, _, __) => Material(color: Colors.transparent, child: Transform.scale(scale: 1.03, child: child)),
      itemBuilder: (context, index) {
        final item = _items[index];
        return Padding(
          key: ValueKey(item.uniqueKey), padding: const EdgeInsets.only(bottom: 10),
          child: _buildDismissibleItem(item, index),
        );
      },
    );
  }

  Widget _buildDismissibleItem(WorkoutBuilderItem item, int index) {
    return Dismissible(
      key: ValueKey('dismiss_${item.uniqueKey}'),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => _removeItem(index),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        decoration: BoxDecoration(
          color: Colors.red[800],
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Icon(Icons.delete_outline_rounded, color: Colors.white, size: 24),
      ),
      child: item is ExerciseItem ? _buildExerciseCard(item, index) : _buildRestCard(item as RestItem, index),
    );
  }

  Widget _buildExerciseCard(ExerciseItem item, int index) {
    return GestureDetector(
      onTap: () async {
        final result = await showDataEntryDrawer(
          context,
          exerciseName: item.exercise.name,
          currentData: item.entryData,
          weightUnit: ref.read(weightUnitProvider),
          distanceUnit: ref.read(distanceUnitProvider),
        );
        if (result != null && mounted) {
          setState(() {
            _items[index] = ExerciseItem(exercise: item.exercise, entryData: result);
          });
          _markDirty();
        }
      },
      child: UnifiedExerciseCard(
        exerciseName: item.exercise.name,
        targetKey: item.exercise.target,
        subtitle: UnifiedExerciseCard.formatSubtitle(
          sets: item.entryData.sets,
          reps: item.entryData.primaryValue,
          weight: item.entryData.weight,
        ),
        imageUrl: item.exercise.safeImageUrl,
        exerciseId: item.exercise.id,
        showDragHandle: true,
        showCopyButton: true,
        showInfoButton: true,
        dragIndex: index,
        onCopy: () => _duplicateItem(index),
      ),
    );
  }

  Widget _buildRestCard(RestItem item, int index) {
    return GestureDetector(
      onTap: () async {
        final result = await showRestEntryDrawer(context, initialSeconds: item.seconds);
        if (result != null && mounted) {
          setState(() {
            _items[index] = RestItem(seconds: result.seconds);
          });
          _markDirty();
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.surfaceHigh,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withValues(alpha: 0.06))),
        child: Row(children: [
          ReorderableDragStartListener(
            index: index,
            child: const Padding(
              padding: EdgeInsets.only(right: 10),
              child: Icon(Icons.menu_rounded, color: Colors.white24, size: 20),
            ),
          ),
          Container(width: 36, height: 36,
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.06), borderRadius: BorderRadius.circular(8)),
            child: const Icon(Icons.timer_rounded, color: Colors.white70, size: 18)),
          const SizedBox(width: 12),
          Expanded(child: Text('${item.seconds} sn dinlen',
              style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white))),
          GestureDetector(onTap: () => _duplicateItem(index),
              child: const Padding(padding: EdgeInsets.all(6), child: Icon(Icons.copy_rounded, size: 18, color: Colors.white24))),
        ]),
      ),
    );
  }

  Widget _buildSaveButton() {
    final active = _items.isNotEmpty && !_isSaving;
    return SafeArea(top: false, child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: SizedBox(width: double.infinity, height: 54, child: ElevatedButton(
        onPressed: active ? _save : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: active ? Colors.white : AppColors.surfaceHigh,
          foregroundColor: active ? Colors.black : Colors.grey.shade600,
          disabledBackgroundColor: AppColors.surfaceHigh,
          disabledForegroundColor: Colors.grey.shade600,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), elevation: 0),
        child: _isSaving
            ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
            : Text(widget.isEditMode ? 'GÜNCELLE' : 'KAYDET',
                style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.w700, letterSpacing: 1.5)),
      )),
    ));
  }
}
