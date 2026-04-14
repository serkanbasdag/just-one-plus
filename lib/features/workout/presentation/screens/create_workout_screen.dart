// ─────────────────────────────────────────────────────
// Just One+ — Antrenman Oluşturucu (Workout Builder)
// Metadata form + Dinamik etiketler + Karma liste.
// DRY: Egzersiz seçimi ExerciseLibraryScreen üzerinden.
// Dirty check + PopScope çıkış onayı.
// Pure Black/White/Silver premium tasarım dili.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../domain/models/exercise_model.dart';
import '../widgets/data_entry_drawer.dart';
import '../widgets/rest_entry_drawer.dart';
import 'exercise_library_screen.dart';

/// Karma liste öğesi — Egzersiz veya Dinlenme.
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

class CreateWorkoutScreen extends StatefulWidget {
  final bool isEditMode;
  const CreateWorkoutScreen({super.key, this.isEditMode = false});

  @override
  State<CreateWorkoutScreen> createState() => _CreateWorkoutScreenState();
}

class _CreateWorkoutScreenState extends State<CreateWorkoutScreen> {
  final List<WorkoutBuilderItem> _items = [];
  bool _isDirty = false;

  // ── Form alanları ──
  late final TextEditingController _nameController;
  final TextEditingController _descController = TextEditingController();

  // ── Antrenman tipi ──
  int _workoutType = 0; // 0 = Liste, 1 = Sıralı

  // ── Dinamik etiketler ──
  String? _selectedSeviye;
  final Set<String> _selectedOdakBolge = {};
  String? _selectedHedef;
  String? _selectedKategori;
  int? _selectedSure;

  // ── Etiket verileri ──
  static const _seviyeler = ['Başlangıç', 'Orta', 'İleri'];
  static const _odakBolgeleri = [
    'Göğüs', 'Sırt', 'Bacak & Kalça', 'Omuz',
    'Kol', 'Karın', 'Üst Vücut', 'Alt Vücut', 'Tüm Vücut',
  ];
  static const _hedefler = [
    'Kilo Vermek', 'Kas Kazanmak', 'Formumu Korumak',
    'Daha Enerjik ve Sağlıklı', 'Dayanıklılığı Artırmak', 'Stres Atmak',
  ];
  static const _kategoriler = [
    'Kuvvet', 'Kardiyo', 'Sağlık', 'Pilates',
    'Esneklik', 'HIIT', 'Yoga', 'Cycle', 'Dans',
  ];
  static const _sureler = [10, 20, 30, 40, 50, 60, 90, 120];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final defaultName = 'Antrenmanım_${DateFormat('ddMMyyyy').format(now)}';
    _nameController = TextEditingController(text: defaultName);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    super.dispose();
  }

  void _markDirty() {
    if (!_isDirty) setState(() => _isDirty = true);
  }

  // ═══════════════════════════════════════════════════
  // AKSİYONLAR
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

  void _onReorder(int oldIndex, int newIndex) {
    setState(() {
      if (newIndex > oldIndex) newIndex -= 1;
      final item = _items.removeAt(oldIndex);
      _items.insert(newIndex, item);
    });
    _markDirty();
  }

  void _save() {
    if (_items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('En az bir egzersiz veya dinlenme ekleyin.',
              style: GoogleFonts.inter(color: Colors.white)),
          backgroundColor: Colors.black,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
      return;
    }
    Navigator.of(context).pop(_items);
  }

  // ═══════════════════════════════════════════════════
  // GERİ / ÇIKIŞ ONAYI
  // ═══════════════════════════════════════════════════

  Future<void> _handleBackPress() async {
    if (!_isDirty) { Navigator.of(context).pop(); return; }
    await _showExitConfirmDialog();
  }

  Future<void> _showExitConfirmDialog() async {
    final saveLabel = widget.isEditMode ? 'GÜNCELLE' : 'KAYDET';
    final exitLabel = widget.isEditMode ? 'GÜNCELLEMEDEN ÇIK' : 'KAYDETMEDEN ÇIK';

    await showDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.5),
      builder: (ctx) => Dialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Emin misin?',
                  style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.black)),
              const SizedBox(height: 10),
              Text('Çıkış yaparsan antrenman kaydedilmeyecektir.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(fontSize: 14, color: Colors.grey.shade600, height: 1.4)),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity, height: 48,
                child: ElevatedButton(
                  onPressed: () { Navigator.of(ctx).pop(); _save(); },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.black, foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), elevation: 0),
                  child: Text(saveLabel, style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.w700, letterSpacing: 1.2)),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity, height: 48,
                child: OutlinedButton(
                  onPressed: () { Navigator.of(ctx).pop(); Navigator.of(context).pop(); },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.black,
                    side: BorderSide(color: AppColors.primary.withOpacity(0.4)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                  child: Text(exitLabel, style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.w600, letterSpacing: 0.8)),
                ),
              ),
              const SizedBox(height: 6),
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text('Vazgeç',
                    style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w400,
                        color: Colors.grey.shade500, decoration: TextDecoration.underline,
                        decorationColor: Colors.grey.shade400)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // BUILD
  // ═══════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isDirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _showExitConfirmDialog();
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              const SizedBox(height: 12),
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ── Form alanları ──
                      _buildSectionTitle('ANTRENMAN BİLGİLERİ'),
                      const SizedBox(height: 10),
                      _buildNameField(),
                      const SizedBox(height: 12),
                      _buildDescField(),
                      const SizedBox(height: 24),

                      // ── Tip seçici ──
                      _buildSectionTitle('ANTRENMAN TİPİ'),
                      const SizedBox(height: 10),
                      _buildTypeSelector(),
                      const SizedBox(height: 24),

                      // ── Etiketler ──
                      _buildSectionTitle('ETİKETLER'),
                      const SizedBox(height: 10),
                      _buildTagAccordion(),
                      const SizedBox(height: 24),

                      // ── Aksiyon butonları ──
                      _buildActionButtons(),
                      const SizedBox(height: 16),

                      // ── Karma liste ──
                      _buildItemListInline(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: _buildSaveButton(),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // HEADER
  // ═══════════════════════════════════════════════════

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Row(
        children: [
          GestureDetector(
            onTap: _handleBackPress,
            child: Container(
              width: 38, height: 38,
              decoration: BoxDecoration(
                color: AppColors.surfaceHigh,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 16),
            ),
          ),
          const SizedBox(width: 14),
          Text(
            widget.isEditMode ? 'Antrenmanı Düzenle' : 'Antrenman Oluştur',
            style: GoogleFonts.outfit(fontSize: 22, fontWeight: FontWeight.w700, color: Colors.white),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // BÖLÜM BAŞLIĞI
  // ═══════════════════════════════════════════════════

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: GoogleFonts.inter(
        fontSize: 11, fontWeight: FontWeight.w700,
        color: AppColors.primary.withOpacity(0.4), letterSpacing: 1.5,
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // ANTRENMAN İSMİ
  // ═══════════════════════════════════════════════════

  Widget _buildNameField() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white, borderRadius: BorderRadius.circular(12),
      ),
      child: TextField(
        controller: _nameController,
        onChanged: (_) => _markDirty(),
        style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.black),
        decoration: InputDecoration(
          hintText: 'Antrenman İsmi',
          hintStyle: GoogleFonts.inter(fontSize: 15, color: Colors.grey.shade400),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // AÇIKLAMA
  // ═══════════════════════════════════════════════════

  Widget _buildDescField() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white, borderRadius: BorderRadius.circular(12),
      ),
      child: TextField(
        controller: _descController,
        onChanged: (_) => _markDirty(),
        maxLines: 3,
        style: GoogleFonts.inter(fontSize: 14, color: Colors.black87),
        decoration: InputDecoration(
          hintText: 'Açıklama (opsiyonel)',
          hintStyle: GoogleFonts.inter(fontSize: 14, color: Colors.grey.shade400),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // TİP SEÇİCİ — Liste / Sıralı
  // ═══════════════════════════════════════════════════

  Widget _buildTypeSelector() {
    return Row(
      children: [
        Expanded(child: _buildTypeButton('Liste', 0)),
        const SizedBox(width: 12),
        Expanded(child: _buildTypeButton('Sıralı', 1)),
      ],
    );
  }

  Widget _buildTypeButton(String label, int index) {
    final isSelected = _workoutType == index;
    return GestureDetector(
      onTap: () {
        setState(() => _workoutType = index);
        _markDirty();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: 46,
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: isSelected ? null : Border.all(color: AppColors.primary.withOpacity(0.3)),
        ),
        child: Center(
          child: Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 14, fontWeight: FontWeight.w600,
              color: isSelected ? Colors.black : Colors.white,
            ),
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // DİNAMİK ETİKET ACCORDION
  // ═══════════════════════════════════════════════════

  Widget _buildTagAccordion() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceHigh,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          _buildSingleSelectTile(
            title: 'SEVİYE',
            options: _seviyeler,
            selected: _selectedSeviye,
            onSelect: (v) => setState(() { _selectedSeviye = v; _markDirty(); }),
          ),
          _divider(),
          _buildMultiSelectTile(
            title: 'ODAK BÖLGE',
            options: _odakBolgeleri,
            selected: _selectedOdakBolge,
            onToggle: (v) {
              setState(() {
                _selectedOdakBolge.contains(v)
                    ? _selectedOdakBolge.remove(v)
                    : _selectedOdakBolge.add(v);
              });
              _markDirty();
            },
          ),
          _divider(),
          _buildSingleSelectTile(
            title: 'HEDEF',
            options: _hedefler,
            selected: _selectedHedef,
            onSelect: (v) => setState(() { _selectedHedef = v; _markDirty(); }),
          ),
          _divider(),
          _buildSingleSelectTile(
            title: 'KATEGORİ',
            options: _kategoriler,
            selected: _selectedKategori,
            onSelect: (v) => setState(() { _selectedKategori = v; _markDirty(); }),
          ),
          _divider(),
          _buildDurationTile(),
        ],
      ),
    );
  }

  Widget _divider() {
    return Divider(height: 1, color: AppColors.primary.withOpacity(0.08), indent: 16, endIndent: 16);
  }

  // ── Tekli seçim ExpansionTile ──
  Widget _buildSingleSelectTile({
    required String title,
    required List<String> options,
    required String? selected,
    required void Function(String) onSelect,
  }) {
    return Theme(
      data: ThemeData(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        title: Row(
          children: [
            Text(title,
                style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white)),
            const Spacer(),
            if (selected != null)
              Text(selected,
                  style: GoogleFonts.inter(fontSize: 12, color: AppColors.primary.withOpacity(0.5))),
          ],
        ),
        iconColor: AppColors.primary.withOpacity(0.4),
        collapsedIconColor: AppColors.primary.withOpacity(0.3),
        children: [
          Wrap(
            spacing: 8, runSpacing: 8,
            children: options.map((opt) {
              final isSelected = selected == opt;
              return GestureDetector(
                onTap: () => onSelect(opt),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: isSelected ? Colors.white : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                    border: isSelected ? null : Border.all(color: AppColors.primary.withOpacity(0.25)),
                  ),
                  child: Text(opt,
                      style: GoogleFonts.inter(
                        fontSize: 12, fontWeight: FontWeight.w500,
                        color: isSelected ? Colors.black : AppColors.primary.withOpacity(0.7),
                      )),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // ── Çoklu seçim ExpansionTile ──
  Widget _buildMultiSelectTile({
    required String title,
    required List<String> options,
    required Set<String> selected,
    required void Function(String) onToggle,
  }) {
    final summary = selected.isEmpty ? null : selected.join(', ');
    return Theme(
      data: ThemeData(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        title: Row(
          children: [
            Text(title,
                style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white)),
            const Spacer(),
            if (summary != null)
              Flexible(
                child: Text(summary,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(fontSize: 12, color: AppColors.primary.withOpacity(0.5))),
              ),
          ],
        ),
        iconColor: AppColors.primary.withOpacity(0.4),
        collapsedIconColor: AppColors.primary.withOpacity(0.3),
        children: [
          Wrap(
            spacing: 8, runSpacing: 8,
            children: options.map((opt) {
              final isSelected = selected.contains(opt);
              return GestureDetector(
                onTap: () => onToggle(opt),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: isSelected ? Colors.white : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                    border: isSelected ? null : Border.all(color: AppColors.primary.withOpacity(0.25)),
                  ),
                  child: Text(opt,
                      style: GoogleFonts.inter(
                        fontSize: 12, fontWeight: FontWeight.w500,
                        color: isSelected ? Colors.black : AppColors.primary.withOpacity(0.7),
                      )),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // ── Süre seçim tile ──
  Widget _buildDurationTile() {
    final summary = _selectedSure != null ? '$_selectedSure dk' : null;
    return Theme(
      data: ThemeData(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        title: Row(
          children: [
            Text('SÜRE',
                style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white)),
            const Spacer(),
            if (summary != null)
              Text(summary,
                  style: GoogleFonts.inter(fontSize: 12, color: AppColors.primary.withOpacity(0.5))),
          ],
        ),
        iconColor: AppColors.primary.withOpacity(0.4),
        collapsedIconColor: AppColors.primary.withOpacity(0.3),
        children: [
          Wrap(
            spacing: 8, runSpacing: 8,
            children: _sureler.map((dk) {
              final isSelected = _selectedSure == dk;
              return GestureDetector(
                onTap: () => setState(() { _selectedSure = dk; _markDirty(); }),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: isSelected ? Colors.white : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                    border: isSelected ? null : Border.all(color: AppColors.primary.withOpacity(0.25)),
                  ),
                  child: Text('$dk dk',
                      style: GoogleFonts.inter(
                        fontSize: 12, fontWeight: FontWeight.w500,
                        color: isSelected ? Colors.black : AppColors.primary.withOpacity(0.7),
                      )),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // AKSİYON BUTONLARI — Beyaz zemin
  // ═══════════════════════════════════════════════════

  Widget _buildActionButtons() {
    return Row(
      children: [
        Expanded(
          child: GestureDetector(
            onTap: _addExercise,
            child: Container(
              height: 50,
              decoration: BoxDecoration(
                color: Colors.white, borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.fitness_center_rounded, color: Colors.black, size: 18),
                  const SizedBox(width: 8),
                  Text('Egzersiz Ekle',
                      style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black)),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: GestureDetector(
            onTap: _addRest,
            child: Container(
              height: 50,
              decoration: BoxDecoration(
                color: Colors.white, borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.timer_rounded, color: Colors.black, size: 18),
                  const SizedBox(width: 8),
                  Text('Dinlenme Ekle',
                      style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black)),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════
  // KARMA LİSTE — shrinkWrap + NeverScroll
  // ═══════════════════════════════════════════════════

  Widget _buildItemListInline() {
    if (_items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 32),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.add_circle_outline_rounded, size: 48,
                  color: AppColors.primary.withOpacity(0.15)),
              const SizedBox(height: 12),
              Text('Egzersiz veya dinlenme ekleyerek\nantrenmanını oluştur',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(fontSize: 13,
                      color: AppColors.primary.withOpacity(0.4), height: 1.5)),
            ],
          ),
        ),
      );
    }

    return ReorderableListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _items.length,
      onReorder: _onReorder,
      proxyDecorator: (child, index, anim) => Material(
        color: Colors.transparent,
        child: Transform.scale(scale: 1.03, child: child),
      ),
      itemBuilder: (context, index) {
        final item = _items[index];
        return Padding(
          key: ValueKey(item.uniqueKey),
          padding: const EdgeInsets.only(bottom: 10),
          child: item is ExerciseItem
              ? _buildExerciseCard(item, index)
              : _buildRestCard(item as RestItem, index),
        );
      },
    );
  }

  // ═══════════════════════════════════════════════════
  // EGZERSİZ KARTI
  // ═══════════════════════════════════════════════════

  Widget _buildExerciseCard(ExerciseItem item, int index) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          Icon(Icons.drag_handle_rounded, color: Colors.grey.shade300, size: 22),
          const SizedBox(width: 10),
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(
              color: Colors.grey.shade100, borderRadius: BorderRadius.circular(10)),
            child: item.exercise.imageUrl != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.network(item.exercise.imageUrl!, fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Icon(Icons.fitness_center_rounded,
                            color: Colors.grey.shade400, size: 20)))
                : Icon(Icons.fitness_center_rounded, color: Colors.grey.shade400, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.exercise.name,
                    style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.black),
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                Text(item.summary,
                    style: GoogleFonts.inter(fontSize: 12, color: Colors.grey.shade500)),
              ],
            ),
          ),
          GestureDetector(
            onTap: () => _duplicateItem(index),
            child: Padding(padding: const EdgeInsets.all(6),
                child: Icon(Icons.copy_rounded, size: 18, color: Colors.grey.shade400)),
          ),
          const SizedBox(width: 4),
          GestureDetector(
            onTap: () => _removeItem(index),
            child: Padding(padding: const EdgeInsets.all(6),
                child: Icon(Icons.delete_outline_rounded, size: 20, color: Colors.red.shade300)),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // DİNLENME KARTI
  // ═══════════════════════════════════════════════════

  Widget _buildRestCard(RestItem item, int index) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          Icon(Icons.drag_handle_rounded, color: Colors.grey.shade300, size: 22),
          const SizedBox(width: 10),
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(8)),
            child: Icon(Icons.timer_rounded, color: Colors.blue.shade400, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text('${item.seconds} sn dinlen',
                style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.black87)),
          ),
          GestureDetector(
            onTap: () => _duplicateItem(index),
            child: Padding(padding: const EdgeInsets.all(6),
                child: Icon(Icons.copy_rounded, size: 18, color: Colors.grey.shade400)),
          ),
          const SizedBox(width: 4),
          GestureDetector(
            onTap: () => _removeItem(index),
            child: Padding(padding: const EdgeInsets.all(6),
                child: Icon(Icons.delete_outline_rounded, size: 20, color: Colors.red.shade300)),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // KAYDET BUTONU
  // ═══════════════════════════════════════════════════

  Widget _buildSaveButton() {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        child: SizedBox(
          width: double.infinity, height: 54,
          child: ElevatedButton(
            onPressed: _save,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white, foregroundColor: Colors.black,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              elevation: 0),
            child: Text(widget.isEditMode ? 'GÜNCELLE' : 'KAYDET',
                style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.w700, letterSpacing: 1.5)),
          ),
        ),
      ),
    );
  }
}
