// ─────────────────────────────────────────────────────
// Just One+ — Antrenman Oluşturucu Adım 1
// Metadata form: İsim, Açıklama, Tip, Etiketler.
// Sabit 3 sütunlu grid chip seçiciler.
// Default seçimler + Zorunlu validasyon.
// DEVAM ET → Adım 2'ye geçiş.
// Pure Black/White/Silver premium tasarım dili.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import 'workout_builder_screen.dart';

/// Antrenman metadata modeli — iki adım arasında taşınır.
class WorkoutMetadata {
  final String name;
  final String description;
  final int workoutType; // 0 = Liste, 1 = Sıralı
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

class CreateWorkoutScreen extends StatefulWidget {
  final bool isEditMode;
  const CreateWorkoutScreen({super.key, this.isEditMode = false});

  @override
  State<CreateWorkoutScreen> createState() => _CreateWorkoutScreenState();
}

class _CreateWorkoutScreenState extends State<CreateWorkoutScreen> {
  bool _isDirty = false;

  // ── Form alanları ──
  late final TextEditingController _nameController;
  final TextEditingController _descController = TextEditingController();

  // ── Antrenman tipi ──
  int _workoutType = 0;

  // ── Etiketler — Varsayılan olarak ilk eleman seçili ──
  String _selectedSeviye = 'Başlangıç';
  final Set<String> _selectedOdakBolge = {'Göğüs'};
  String _selectedHedef = 'Kilo Vermek';
  String _selectedKategori = 'Kuvvet';
  int _selectedSure = 10;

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
    final now = DateTime.now();
    _nameController = TextEditingController(
      text: 'Antrenmanım_${DateFormat('ddMMyyyy').format(now)}',
    );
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

  /// Form geçerli mi? İsim dolu + tüm tekli seçimler dolu + odak bölge en az 1
  bool get _isFormValid {
    return _nameController.text.trim().isNotEmpty &&
        _selectedOdakBolge.isNotEmpty;
  }

  // ═══════════════════════════════════════════════════
  // DEVAM ET → Adım 2'ye geçiş
  // ═══════════════════════════════════════════════════

  void _goToBuilder() {
    if (!_isFormValid) return;

    final metadata = WorkoutMetadata(
      name: _nameController.text.trim(),
      description: _descController.text.trim(),
      workoutType: _workoutType,
      seviye: _selectedSeviye,
      odakBolge: Set.from(_selectedOdakBolge),
      hedef: _selectedHedef,
      kategori: _selectedKategori,
      sure: _selectedSure,
    );

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => WorkoutBuilderScreen(
          metadata: metadata,
          isEditMode: widget.isEditMode,
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // GERİ / ÇIKIŞ ONAYI
  // ═══════════════════════════════════════════════════

  Future<void> _handleBackPress() async {
    if (!_isDirty) { Navigator.of(context).pop(); return; }
    await _showExitConfirmDialog();
  }

  Future<void> _showExitConfirmDialog() async {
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
              Text('Çıkış yaparsan girdiğin bilgiler kaydedilmeyecektir.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(fontSize: 14, color: Colors.grey.shade600, height: 1.4)),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity, height: 48,
                child: OutlinedButton(
                  onPressed: () { Navigator.of(ctx).pop(); Navigator.of(context).pop(); },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.black,
                    side: BorderSide(color: AppColors.primary.withOpacity(0.4)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                  child: Text('KAYDETMEDEN ÇIK',
                      style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.w600, letterSpacing: 0.8)),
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
                      _buildSectionTitle('ANTRENMAN BİLGİLERİ'),
                      const SizedBox(height: 10),
                      _buildNameField(),
                      const SizedBox(height: 12),
                      _buildDescField(),
                      const SizedBox(height: 24),
                      _buildSectionTitle('ANTRENMAN TİPİ'),
                      const SizedBox(height: 10),
                      _buildTypeSelector(),
                      const SizedBox(height: 24),
                      _buildSectionTitle('ETİKETLER'),
                      const SizedBox(height: 10),
                      _buildTagAccordion(),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: _buildContinueButton(),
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
                color: AppColors.surfaceHigh, borderRadius: BorderRadius.circular(10)),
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
    return Text(title,
        style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700,
            color: AppColors.primary.withOpacity(0.4), letterSpacing: 1.5));
  }

  // ═══════════════════════════════════════════════════
  // TEXT INPUTS — Beyaz arka plan, siyah metin
  // ═══════════════════════════════════════════════════

  Widget _buildNameField() {
    return TextField(
      controller: _nameController,
      onChanged: (_) { _markDirty(); setState(() {}); },
      style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.black),
      decoration: InputDecoration(
        hintText: 'Antrenman İsmi',
        hintStyle: GoogleFonts.inter(fontSize: 15, color: Colors.grey.shade400),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade200)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade200)),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.black54)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
    );
  }

  Widget _buildDescField() {
    return TextField(
      controller: _descController, onChanged: (_) => _markDirty(), maxLines: 3,
      style: GoogleFonts.inter(fontSize: 14, color: Colors.black),
      decoration: InputDecoration(
        hintText: 'Açıklama (opsiyonel)',
        hintStyle: GoogleFonts.inter(fontSize: 14, color: Colors.grey.shade400),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade200)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade200)),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.black54)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // TİP SEÇİCİ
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
      onTap: () { setState(() => _workoutType = index); _markDirty(); },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: 46,
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: isSelected ? null : Border.all(color: AppColors.primary.withOpacity(0.3)),
        ),
        child: Center(
          child: Text(label,
              style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600,
                  color: isSelected ? Colors.black : Colors.white)),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // ETİKET ACCORDION — 3 sütunlu grid'ler
  // ═══════════════════════════════════════════════════

  Widget _buildTagAccordion() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceHigh, borderRadius: BorderRadius.circular(14)),
      child: Column(
        children: [
          _buildSingleGridTile(
            title: 'SEVİYE', options: _seviyeler,
            selected: _selectedSeviye,
            onSelect: (v) => setState(() { _selectedSeviye = v; _markDirty(); }),
          ),
          _divider(),
          _buildMultiGridTile(
            title: 'ODAK BÖLGE', options: _odakBolgeleri,
            selected: _selectedOdakBolge,
            onToggle: (v) {
              setState(() {
                if (_selectedOdakBolge.contains(v)) {
                  // En az 1 seçim kalmalı
                  if (_selectedOdakBolge.length > 1) _selectedOdakBolge.remove(v);
                } else {
                  _selectedOdakBolge.add(v);
                }
              });
              _markDirty();
            },
          ),
          _divider(),
          _buildSingleGridTile(
            title: 'HEDEF', options: _hedefler,
            selected: _selectedHedef,
            onSelect: (v) => setState(() { _selectedHedef = v; _markDirty(); }),
          ),
          _divider(),
          _buildSingleGridTile(
            title: 'KATEGORİ', options: _kategoriler,
            selected: _selectedKategori,
            onSelect: (v) => setState(() { _selectedKategori = v; _markDirty(); }),
          ),
          _divider(),
          _buildDurationGridTile(),
        ],
      ),
    );
  }

  Widget _divider() => Divider(height: 1, color: AppColors.primary.withOpacity(0.08), indent: 16, endIndent: 16);

  // ── Tekli seçim grid tile ──
  Widget _buildSingleGridTile({
    required String title, required List<String> options,
    required String selected, required void Function(String) onSelect,
  }) {
    return Theme(
      data: ThemeData(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        title: Row(children: [
          Text(title, style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white)),
          const Spacer(),
          Text(selected, style: GoogleFonts.inter(fontSize: 12, color: AppColors.primary.withOpacity(0.5))),
        ]),
        iconColor: AppColors.primary.withOpacity(0.4),
        collapsedIconColor: AppColors.primary.withOpacity(0.3),
        children: [
          _buildFixedGrid(items: options,
            isSelected: (opt) => selected == opt, onTap: onSelect),
        ],
      ),
    );
  }

  // ── Çoklu seçim grid tile ──
  Widget _buildMultiGridTile({
    required String title, required List<String> options,
    required Set<String> selected, required void Function(String) onToggle,
  }) {
    final summary = selected.join(', ');
    return Theme(
      data: ThemeData(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        title: Row(children: [
          Text(title, style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white)),
          const Spacer(),
          Flexible(
            child: Text(summary, overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(fontSize: 12, color: AppColors.primary.withOpacity(0.5))),
          ),
        ]),
        iconColor: AppColors.primary.withOpacity(0.4),
        collapsedIconColor: AppColors.primary.withOpacity(0.3),
        children: [
          _buildFixedGrid(items: options,
            isSelected: (opt) => selected.contains(opt), onTap: onToggle),
        ],
      ),
    );
  }

  // ── Süre tile ──
  Widget _buildDurationGridTile() {
    return Theme(
      data: ThemeData(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        title: Row(children: [
          Text('SÜRE', style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white)),
          const Spacer(),
          Text('$_selectedSure dk', style: GoogleFonts.inter(fontSize: 12, color: AppColors.primary.withOpacity(0.5))),
        ]),
        iconColor: AppColors.primary.withOpacity(0.4),
        collapsedIconColor: AppColors.primary.withOpacity(0.3),
        children: [
          _buildFixedGrid(
            items: _sureler.map((dk) => '$dk dk').toList(),
            isSelected: (opt) => opt == '$_selectedSure dk',
            onTap: (opt) {
              final val = int.tryParse(opt.replaceAll(' dk', ''));
              if (val != null) setState(() { _selectedSure = val; _markDirty(); });
            },
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // SABİT 3 SÜTUNLU GRID BUILDER
  // ═══════════════════════════════════════════════════

  Widget _buildFixedGrid({
    required List<String> items,
    required bool Function(String) isSelected,
    required void Function(String) onTap,
  }) {
    const columns = 3;
    final rows = <Widget>[];
    for (var i = 0; i < items.length; i += columns) {
      final rowItems = <Widget>[];
      for (var j = 0; j < columns; j++) {
        if (i + j < items.length) {
          final opt = items[i + j];
          final sel = isSelected(opt);
          rowItems.add(
            Expanded(
              child: GestureDetector(
                onTap: () => onTap(opt),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  height: 38,
                  decoration: BoxDecoration(
                    color: sel ? Colors.white : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                    border: sel ? null : Border.all(color: AppColors.primary.withOpacity(0.25)),
                  ),
                  child: Center(
                    child: Text(opt, textAlign: TextAlign.center,
                        style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w500,
                            color: sel ? Colors.black : AppColors.primary.withOpacity(0.7))),
                  ),
                ),
              ),
            ),
          );
          if (j < columns - 1) rowItems.add(const SizedBox(width: 8));
        } else {
          rowItems.add(const Expanded(child: SizedBox()));
          if (j < columns - 1) rowItems.add(const SizedBox(width: 8));
        }
      }
      rows.add(Row(children: rowItems));
      if (i + columns < items.length) rows.add(const SizedBox(height: 8));
    }
    return Column(children: rows);
  }

  // ═══════════════════════════════════════════════════
  // DEVAM ET BUTONU — Validasyonlu
  // ═══════════════════════════════════════════════════

  Widget _buildContinueButton() {
    final isActive = _isFormValid;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        child: SizedBox(
          width: double.infinity, height: 54,
          child: ElevatedButton(
            onPressed: isActive ? _goToBuilder : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: isActive ? Colors.white : AppColors.surfaceHigh,
              foregroundColor: isActive ? Colors.black : Colors.grey.shade600,
              disabledBackgroundColor: AppColors.surfaceHigh,
              disabledForegroundColor: Colors.grey.shade600,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              elevation: 0),
            child: Text('DEVAM ET',
                style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.w700, letterSpacing: 1.5)),
          ),
        ),
      ),
    );
  }
}
