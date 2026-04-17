// ─────────────────────────────────────────────────────
// Just One+ — Ölçümlerim Ekranı
// Premium dark mode, form grupları, ExpansionTile,
// Just One+ — Ölçüm Ekleme Ekranı (Form)
// ─────────────────────────────────────────────────────

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../data/measurement_service.dart';

class MeasurementAddScreen extends ConsumerStatefulWidget {
  const MeasurementAddScreen({super.key});

  @override
  ConsumerState<MeasurementAddScreen> createState() =>
      _MeasurementAddScreenState();
}

class _MeasurementAddScreenState extends ConsumerState<MeasurementAddScreen> {
  // ── KVKK & Loading State ──
  bool _kvkkAccepted = false;
  bool _isSaving = false;

  // ── Validasyon Hata Takibi ──
  final Set<String> _fieldErrors = {};

  /// Zorunlu alanlar: boy ve kilo.
  bool get _hasRequiredFields =>
      _boyController.text.trim().isNotEmpty &&
      _kiloController.text.trim().isNotEmpty;

  /// Form geçerli mi? Hata yok, zorunlu alanlar dolu VE KVKK onaylı.
  bool get _isFormValid =>
      _fieldErrors.isEmpty && _hasRequiredFields && _kvkkAccepted && !_isSaving;

  void _onFieldValidationChanged(String fieldKey, bool hasError) {
    setState(() {
      if (hasError) {
        _fieldErrors.add(fieldKey);
      } else {
        _fieldErrors.remove(fieldKey);
      }
    });
  }

  // ── Temel Ölçümler ──
  final _boyController = TextEditingController();
  final _kiloController = TextEditingController();
  final _boyunController = TextEditingController();
  final _belController = TextEditingController();
  final _kalcaController = TextEditingController();

  // ── Üst Vücut ──
  final _gogusController = TextEditingController();
  final _omuzController = TextEditingController();
  final _sagKolController = TextEditingController();
  final _solKolController = TextEditingController();
  final _sagBilekController = TextEditingController();
  final _solBilekController = TextEditingController();

  // ── Alt Vücut ──
  final _sagUstBacakController = TextEditingController();
  final _solUstBacakController = TextEditingController();
  final _sagKalfController = TextEditingController();
  final _solKalfController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Zorunlu alanlar değiştiğinde buton durumunu güncelle
    _boyController.addListener(_onRequiredFieldChanged);
    _kiloController.addListener(_onRequiredFieldChanged);
  }

  void _onRequiredFieldChanged() => setState(() {});

  @override
  void dispose() {
    _boyController.removeListener(_onRequiredFieldChanged);
    _kiloController.removeListener(_onRequiredFieldChanged);
    _boyController.dispose();
    _kiloController.dispose();
    _boyunController.dispose();
    _belController.dispose();
    _kalcaController.dispose();
    _gogusController.dispose();
    _omuzController.dispose();
    _sagKolController.dispose();
    _solKolController.dispose();
    _sagBilekController.dispose();
    _solBilekController.dispose();
    _sagUstBacakController.dispose();
    _solUstBacakController.dispose();
    _sagKalfController.dispose();
    _solKalfController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: Colors.white, size: 20),
        ),
        title: Text(
          'Ölçümlerim',
          style: GoogleFonts.outfit(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          20,
          8,
          20,
          40 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Grup 1: Temel Ölçümler ──
            _buildSectionTitle('TEMEL ÖLÇÜMLER'),
            const SizedBox(height: 12),
            _CustomMeasurementField(
              title: 'Boy *',
              hintText: '100 - 250',
              suffixText: 'cm',
              controller: _boyController,
              minValue: 100,
              maxValue: 250,
              fieldKey: 'boy',
              isRequired: true,
              onValidationChanged: _onFieldValidationChanged,
            ),
            _CustomMeasurementField(
              title: 'Kilo *',
              hintText: '20.0 - 250.0',
              suffixText: 'kg',
              controller: _kiloController,
              minValue: 20,
              maxValue: 250,
              fieldKey: 'kilo',
              isRequired: true,
              onValidationChanged: _onFieldValidationChanged,
            ),
            _CustomMeasurementField(
              title: 'Boyun Çevresi',
              hintText: '20.0 - 60.0',
              suffixText: 'cm',
              controller: _boyunController,
              minValue: 20,
              maxValue: 60,
              fieldKey: 'boyun',
              onValidationChanged: _onFieldValidationChanged,
            ),
            _CustomMeasurementField(
              title: 'Bel Çevresi',
              hintText: '40.0 - 200.0',
              suffixText: 'cm',
              controller: _belController,
              minValue: 40,
              maxValue: 200,
              fieldKey: 'bel',
              onValidationChanged: _onFieldValidationChanged,
            ),
            _CustomMeasurementField(
              title: 'Kalça Çevresi',
              hintText: '50.0 - 200.0',
              suffixText: 'cm',
              controller: _kalcaController,
              minValue: 50,
              maxValue: 200,
              fieldKey: 'kalca',
              onValidationChanged: _onFieldValidationChanged,
            ),
            const SizedBox(height: 24),

            // ── Grup 2: Üst Vücut (ExpansionTile) ──
            _buildBodyGroupAccordion(
              title: 'ÜST VÜCUT MEZURA BİLGİLERİ',
              icon: Icons.fitness_center_rounded,
              fields: [
                _CustomMeasurementField(
                  title: 'Göğüs',
                  hintText: '50.0 - 180.0',
                  suffixText: 'cm',
                  controller: _gogusController,
                  minValue: 50,
                  maxValue: 180,
                  fieldKey: 'gogus',
                  onValidationChanged: _onFieldValidationChanged,
                ),
                _CustomMeasurementField(
                  title: 'Omuz',
                  hintText: '60.0 - 180.0',
                  suffixText: 'cm',
                  controller: _omuzController,
                  minValue: 60,
                  maxValue: 180,
                  fieldKey: 'omuz',
                  onValidationChanged: _onFieldValidationChanged,
                ),
                _CustomMeasurementField(
                  title: 'Sağ Kol',
                  hintText: '15.0 - 60.0',
                  suffixText: 'cm',
                  controller: _sagKolController,
                  minValue: 15,
                  maxValue: 60,
                  fieldKey: 'sagKol',
                  onValidationChanged: _onFieldValidationChanged,
                ),
                _CustomMeasurementField(
                  title: 'Sol Kol',
                  hintText: '15.0 - 60.0',
                  suffixText: 'cm',
                  controller: _solKolController,
                  minValue: 15,
                  maxValue: 60,
                  fieldKey: 'solKol',
                  onValidationChanged: _onFieldValidationChanged,
                ),
                _CustomMeasurementField(
                  title: 'Sağ Bilek',
                  hintText: '10.0 - 30.0',
                  suffixText: 'cm',
                  controller: _sagBilekController,
                  minValue: 10,
                  maxValue: 30,
                  fieldKey: 'sagBilek',
                  onValidationChanged: _onFieldValidationChanged,
                ),
                _CustomMeasurementField(
                  title: 'Sol Bilek',
                  hintText: '10.0 - 30.0',
                  suffixText: 'cm',
                  controller: _solBilekController,
                  minValue: 10,
                  maxValue: 30,
                  fieldKey: 'solBilek',
                  onValidationChanged: _onFieldValidationChanged,
                ),
              ],
            ),
            const SizedBox(height: 10),

            // ── Grup 3: Alt Vücut (ExpansionTile) ──
            _buildBodyGroupAccordion(
              title: 'ALT VÜCUT MEZURA BİLGİLERİ',
              icon: Icons.directions_run_rounded,
              fields: [
                _CustomMeasurementField(
                  title: 'Sağ Üst Bacak',
                  hintText: '30.0 - 90.0',
                  suffixText: 'cm',
                  controller: _sagUstBacakController,
                  minValue: 30,
                  maxValue: 90,
                  fieldKey: 'sagUstBacak',
                  onValidationChanged: _onFieldValidationChanged,
                ),
                _CustomMeasurementField(
                  title: 'Sol Üst Bacak',
                  hintText: '30.0 - 90.0',
                  suffixText: 'cm',
                  controller: _solUstBacakController,
                  minValue: 30,
                  maxValue: 90,
                  fieldKey: 'solUstBacak',
                  onValidationChanged: _onFieldValidationChanged,
                ),
                _CustomMeasurementField(
                  title: 'Sağ Kalf',
                  hintText: '20.0 - 60.0',
                  suffixText: 'cm',
                  controller: _sagKalfController,
                  minValue: 20,
                  maxValue: 60,
                  fieldKey: 'sagKalf',
                  onValidationChanged: _onFieldValidationChanged,
                ),
                _CustomMeasurementField(
                  title: 'Sol Kalf',
                  hintText: '20.0 - 60.0',
                  suffixText: 'cm',
                  controller: _solKalfController,
                  minValue: 20,
                  maxValue: 60,
                  fieldKey: 'solKalf',
                  onValidationChanged: _onFieldValidationChanged,
                ),
              ],
            ),
            const SizedBox(height: 32),

            // ── KVKK Onay ──
            _buildKvkkConsent(),
            const SizedBox(height: 16),

            // ── Kaydet Butonu ──
            _buildSaveButton(),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // SECTION TITLE
  // ═══════════════════════════════════════════════════

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: GoogleFonts.outfit(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: Colors.grey[600],
        letterSpacing: 1.5,
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // BODY GROUP ACCORDION
  // ═══════════════════════════════════════════════════

  Widget _buildBodyGroupAccordion({
    required String title,
    required IconData icon,
    required List<Widget> fields,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey[900],
        borderRadius: BorderRadius.circular(16),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(
          dividerColor: Colors.transparent,
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
        ),
        child: ExpansionTile(
          shape: const Border(),
          collapsedShape: const Border(),
          tilePadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          leading: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Colors.grey[800],
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: Colors.white70),
          ),
          title: Text(
            title,
            style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Colors.grey[500],
              letterSpacing: 1.0,
            ),
          ),
          iconColor: Colors.grey[600],
          collapsedIconColor: Colors.grey[600],
          children: fields,
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // KVKK ONAY
  // ═══════════════════════════════════════════════════

  Widget _buildKvkkConsent() {
    final normalStyle = GoogleFonts.inter(
      fontSize: 12,
      fontWeight: FontWeight.w400,
      color: Colors.grey[500],
      height: 1.6,
    );
    final linkStyle = GoogleFonts.inter(
      fontSize: 12,
      fontWeight: FontWeight.w600,
      color: Colors.white.withOpacity(0.85),
      height: 1.6,
      decoration: TextDecoration.underline,
      decorationColor: Colors.white.withOpacity(0.5),
    );

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.grey[900],
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: _kvkkAccepted
              ? const Color(0xFF4CAF50).withOpacity(0.3)
              : Colors.grey[800]!,
          width: 0.5,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Checkbox ──
          SizedBox(
            width: 24,
            height: 24,
            child: Checkbox(
              value: _kvkkAccepted,
              onChanged: (val) =>
                  setState(() => _kvkkAccepted = val ?? false),
              activeColor: const Color(0xFF4CAF50),
              checkColor: Colors.white,
              side: BorderSide(
                color: _kvkkAccepted
                    ? const Color(0xFF4CAF50)
                    : Colors.grey[600]!,
                width: 1.5,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // ── RichText ──
          Expanded(
            child: RichText(
              text: TextSpan(
                children: [
                  TextSpan(
                    text: 'Aydınlatma Metni',
                    style: linkStyle,
                    recognizer: TapGestureRecognizer()
                      ..onTap = () =>
                          _showLegalBottomSheet('aydinlatma'),
                  ),
                  TextSpan(
                    text: ' kapsamında ölçüm verilerimin '
                        'işlenmesine ',
                    style: normalStyle,
                  ),
                  TextSpan(
                    text: 'açık rıza',
                    style: linkStyle,
                    recognizer: TapGestureRecognizer()
                      ..onTap = () =>
                          _showLegalBottomSheet('riza'),
                  ),
                  TextSpan(
                    text: ' veriyorum.',
                    style: normalStyle,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // SÖZLEŞME MODALİ (BottomSheet)
  // ═══════════════════════════════════════════════════

  void _showLegalBottomSheet(String documentType) {
    final title = documentType == 'aydinlatma'
        ? 'Aydınlatma Metni'
        : 'Açık Rıza Metni';

    final futureText = ref
        .read(measurementServiceProvider)
        .fetchLegalText(documentType);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        height: MediaQuery.of(context).size.height * 0.85,
        decoration: BoxDecoration(
          color: Colors.grey[900],
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(24),
          ),
        ),
        child: Column(
          children: [
            // ── Handle Bar ──
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[700],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            // ── Header ──
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.outfit(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    icon: Icon(
                      Icons.close_rounded,
                      color: Colors.grey[500],
                      size: 24,
                    ),
                  ),
                ],
              ),
            ),
            Divider(color: Colors.grey[800], height: 1),
            // ── Content ──
            Expanded(
              child: FutureBuilder<String>(
                future: futureText,
                builder: (context, snapshot) {
                  if (snapshot.connectionState ==
                      ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: Color(0xFF4CAF50),
                        strokeWidth: 2.5,
                      ),
                    );
                  }
                  return SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      snapshot.data ?? 'Metin yüklenemedi.',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                        color: Colors.grey[400],
                        height: 1.7,
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // KAYDET BUTONU
  // ═══════════════════════════════════════════════════

  Widget _buildSaveButton() {
    final isActive = _isFormValid;

    return GestureDetector(
      onTap: isActive ? _onSave : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        width: double.infinity,
        height: 52,
        decoration: BoxDecoration(
          color: isActive
              ? const Color(0xFF4CAF50)
              : Colors.grey[800]?.withOpacity(0.5),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Center(
          child: _isSaving
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    valueColor:
                        AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                )
              : Text(
                  'KAYDET',
                  style: GoogleFonts.outfit(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color:
                        _kvkkAccepted ? Colors.white : Colors.grey[600],
                    letterSpacing: 1.5,
                  ),
                ),
        ),
      ),
    );
  }

  Future<void> _onSave() async {
    // ── Form verilerini Map'e topla ──
    final data = <String, dynamic>{
      'boy': _boyController.text,
      'kilo': _kiloController.text,
      'boyun': _boyunController.text,
      'bel': _belController.text,
      'kalca': _kalcaController.text,
      'gogus': _gogusController.text,
      'omuz': _omuzController.text,
      'sagKol': _sagKolController.text,
      'solKol': _solKolController.text,
      'sagBilek': _sagBilekController.text,
      'solBilek': _solBilekController.text,
      'sagUstBacak': _sagUstBacakController.text,
      'solUstBacak': _solUstBacakController.text,
      'sagKalf': _sagKalfController.text,
      'solKalf': _solKalfController.text,
    };

    setState(() => _isSaving = true);
    FocusScope.of(context).unfocus();

    final success = await ref
        .read(measurementServiceProvider)
        .saveMeasurements(data);

    if (!mounted) return;
    setState(() => _isSaving = false);

    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              success
                  ? Icons.check_circle_rounded
                  : Icons.error_outline_rounded,
              color: success
                  ? const Color(0xFF4CAF50)
                  : AppColors.error,
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                success
                    ? 'Ölçümleriniz başarıyla kaydedildi'
                    : 'Bir hata oluştu, tekrar deneyin',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: Colors.grey[850],
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        duration: const Duration(seconds: 2),
        elevation: 0,
      ),
    );

    if (success) context.pop();
  }
}

// ═══════════════════════════════════════════════════
// CUSTOM MEASUREMENT FIELD — Validasyonlu
// ═══════════════════════════════════════════════════

/// Tekrar kullanılabilir ölçüm input alanı.
/// Dark mode'a uygun, çerçevesiz, sadece focus'ta border'lı.
/// Min/max validasyon + Red State UI.
class _CustomMeasurementField extends StatefulWidget {
  final String title;
  final String hintText;
  final String suffixText;
  final TextEditingController controller;
  final double? minValue;
  final double? maxValue;
  final String fieldKey;
  final bool isRequired;
  final void Function(String fieldKey, bool hasError)? onValidationChanged;

  const _CustomMeasurementField({
    required this.title,
    required this.hintText,
    required this.suffixText,
    required this.controller,
    this.minValue,
    this.maxValue,
    this.fieldKey = '',
    this.isRequired = false,
    this.onValidationChanged,
  });

  @override
  State<_CustomMeasurementField> createState() =>
      _CustomMeasurementFieldState();
}

class _CustomMeasurementFieldState extends State<_CustomMeasurementField> {
  bool _hasError = false;
  String _errorMessage = '';

  void _validate(String value) {
    if (value.isEmpty) {
      if (widget.isRequired) {
        _errorMessage = 'Bu alan boş bırakılamaz.';
        _setError(true);
      } else {
        _setError(false);
      }
      return;
    }
    final parsed = double.tryParse(value);
    if (parsed == null) {
      _errorMessage = 'Geçerli bir sayı giriniz.';
      _setError(true);
      return;
    }
    final min = widget.minValue;
    final max = widget.maxValue;
    final outOfRange =
        (min != null && parsed < min) || (max != null && parsed > max);
    if (outOfRange) {
      _errorMessage = 'Girilen değer belirtilen aralıkta olmalıdır.';
    }
    _setError(outOfRange);
  }

  void _setError(bool hasError) {
    if (_hasError != hasError) {
      setState(() => _hasError = hasError);
      widget.onValidationChanged?.call(widget.fieldKey, hasError);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: widget.controller,
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
            ],
            onChanged: _validate,
            style: GoogleFonts.inter(
              fontSize: 15,
              fontWeight: FontWeight.w500,
              color: Colors.white.withOpacity(0.9),
            ),
            cursorColor: const Color(0xFF4CAF50),
            decoration: InputDecoration(
              labelText: widget.title,
              labelStyle: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: _hasError ? Colors.red[400] : Colors.grey[500],
              ),
              hintText: widget.hintText,
              hintStyle: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w400,
                color: Colors.grey[700],
              ),
              suffixText: widget.suffixText,
              suffixStyle: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.grey[500],
              ),
              filled: true,
              fillColor: Colors.grey[850] ?? const Color(0xFF252525),
              contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: _hasError
                    ? const BorderSide(color: Colors.red, width: 1.0)
                    : BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: _hasError ? Colors.red : Colors.grey[600]!,
                  width: _hasError ? 1.0 : 0.5,
                ),
              ),
            ),
          ),
          // ── Red State Hata Mesajı ──
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeInOut,
            child: _hasError
                ? Padding(
                    padding:
                        const EdgeInsets.only(left: 8, top: 4, bottom: 4),
                    child: Row(
                      children: [
                        const Icon(Icons.error_outline,
                            size: 14, color: Colors.red),
                        const SizedBox(width: 6),
                        Text(
                          _errorMessage,
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: Colors.red[400],
                          ),
                        ),
                      ],
                    ),
                  )
                : const SizedBox(height: 6),
          ),
        ],
      ),
    );
  }
}

