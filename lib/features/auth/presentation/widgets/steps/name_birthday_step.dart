// ─────────────────────────────────────────────────────
// Just One+ — Adım 2: İsim & Doğum Tarihi
// ─────────────────────────────────────────────────────

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../../app/theme/app_colors.dart';

/// İsim, soyisim ve doğum tarihi toplama adımı.
class NameBirthdayStep extends StatefulWidget {
  final String? initialFirstName;
  final String? initialLastName;
  final DateTime? initialDate;
  final ValueChanged<({String firstName, String lastName, DateTime dob})>
      onChanged;
  final ValueChanged<bool> onValidChanged;

  const NameBirthdayStep({
    super.key,
    this.initialFirstName,
    this.initialLastName,
    this.initialDate,
    required this.onChanged,
    required this.onValidChanged,
  });

  @override
  State<NameBirthdayStep> createState() => _NameBirthdayStepState();
}

class _NameBirthdayStepState extends State<NameBirthdayStep>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  late final TextEditingController _firstNameController;
  late final TextEditingController _lastNameController;
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    _firstNameController =
        TextEditingController(text: widget.initialFirstName ?? '');
    _lastNameController =
        TextEditingController(text: widget.initialLastName ?? '');
    _selectedDate =
        widget.initialDate ?? DateTime(2000, 1, 1);
    _firstNameController.addListener(_validate);
    _lastNameController.addListener(_validate);
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    super.dispose();
  }

  void _validate() {
    final firstName = _firstNameController.text.trim();
    final lastName = _lastNameController.text.trim();
    final isValid = firstName.isNotEmpty && lastName.isNotEmpty;

    widget.onValidChanged(isValid);

    if (isValid) {
      widget.onChanged((
        firstName: firstName,
        lastName: lastName,
        dob: _selectedDate,
      ));
    }
  }

  void _showDatePicker() {
    showCupertinoModalPopup<void>(
      context: context,
      builder: (context) => Container(
        height: 280,
        decoration: const BoxDecoration(
          color: AppColors.surfaceHighest,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            // ── Üst bar ──
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    child: Text(
                      'İptal',
                      style: GoogleFonts.inter(
                        color: Colors.white.withValues(alpha: 0.6),
                        fontSize: 15,
                      ),
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    child: Text(
                      'Tamam',
                      style: GoogleFonts.inter(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onPressed: () {
                      _validate();
                      Navigator.pop(context);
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
                ),
                child: CupertinoDatePicker(
                  mode: CupertinoDatePickerMode.date,
                  initialDateTime: _selectedDate,
                  minimumDate: DateTime(1940),
                  maximumDate: DateTime(
                    DateTime.now().year - 14,
                    DateTime.now().month,
                    DateTime.now().day,
                  ),
                  onDateTimeChanged: (date) {
                    setState(() => _selectedDate = date);
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 40),

          Text(
            'Seni Tanıyalım',
            style: GoogleFonts.outfit(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Kişiselleştirilmiş deneyim için temel bilgilerini gir.',
            style: GoogleFonts.inter(
              fontSize: 15,
              color: Colors.white.withValues(alpha: 0.6),
              height: 1.5,
            ),
          ),
          const SizedBox(height: 36),

          // ── Ad ──
          _buildField(
            controller: _firstNameController,
            hint: 'Adın',
            icon: Icons.person_outline_rounded,
          ),
          const SizedBox(height: 16),

          // ── Soyad ──
          _buildField(
            controller: _lastNameController,
            hint: 'Soyadın',
            icon: Icons.person_outline_rounded,
          ),
          const SizedBox(height: 16),

          // ── Doğum Tarihi ──
          GestureDetector(
            onTap: _showDatePicker,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.cake_outlined,
                    color: Colors.white.withValues(alpha: 0.4),
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '${_selectedDate.day.toString().padLeft(2, '0')}.'
                    '${_selectedDate.month.toString().padLeft(2, '0')}.'
                    '${_selectedDate.year}',
                    style: GoogleFonts.inter(
                      fontSize: 15,
                      color: Colors.white,
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: Colors.white.withValues(alpha: 0.4),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
  }) {
    return TextField(
      controller: controller,
      textCapitalization: TextCapitalization.words,
      style: GoogleFonts.inter(fontSize: 15, color: Colors.white),
      cursorColor: AppColors.primary,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.inter(
          fontSize: 15,
          color: Colors.white.withValues(alpha: 0.35),
        ),
        prefixIcon: Icon(icon, color: Colors.white.withValues(alpha: 0.4), size: 20),
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.07),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
      ),
    );
  }
}
