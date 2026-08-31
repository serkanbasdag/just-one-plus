// ─────────────────────────────────────────────────────
// Just One+ — Hedeflerim (Goals Screen)
// Athletic Luxury dark tema — Premium slider & input.
// Antrenman, Kalori ve Su hedeflerini yönetir.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/theme/app_colors.dart';
import '../../data/goals_repository.dart';
import '../providers/goals_provider.dart';
import '../../../home/presentation/providers/daily_metrics_provider.dart';

class GoalsScreen extends ConsumerStatefulWidget {
  const GoalsScreen({super.key});

  @override
  ConsumerState<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends ConsumerState<GoalsScreen> {
  late double _workoutMinutes;
  late double _waterMl;
  late TextEditingController _calorieController;
  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _workoutMinutes = 60;
    _waterMl = 3000;
    _calorieController = TextEditingController(text: '500');
    _loadGoals();
  }

  Future<void> _loadGoals() async {
    final goals = await ref.read(goalsRepositoryProvider).fetchGoals();
    if (!mounted) return;
    setState(() {
      _workoutMinutes = goals.workoutTargetMinutes.toDouble();
      _waterMl = goals.waterTargetMl.toDouble();
      _calorieController.text = goals.calorieTargetKcal.toString();
      _isLoading = false;
    });
  }

  Future<void> _saveGoals() async {
    if (_isSaving) return;

    final calText = _calorieController.text.trim();
    final calorie = int.tryParse(calText);
    if (calorie == null || calorie < 100 || calorie > 5000) {
      _showSnack('Kalori hedefi 100 – 5000 kcal arasında olmalıdır.', isError: true);
      return;
    }

    setState(() => _isSaving = true);

    final goals = UserGoals(
      workoutTargetMinutes: _workoutMinutes.round(),
      calorieTargetKcal: calorie,
      waterTargetMl: _waterMl.round(),
    );

    final success = await ref.read(goalsRepositoryProvider).updateGoals(goals);

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (success) {
      // Provider'ları invalidate et → ana sayfa senkron olsun
      ref.invalidate(goalsProvider);
      ref.invalidate(weeklyMetricsProvider);
      _showSnack('Hedefler güncellendi ✓');
      Navigator.of(context).pop();
    } else {
      _showSnack('Bir hata oluştu. Tekrar deneyin.', isError: true);
    }
  }

  void _showSnack(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        backgroundColor: isError ? AppColors.error : Colors.grey[850],
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        duration: const Duration(seconds: 2),
        elevation: 0,
      ),
    );
  }

  @override
  void dispose() {
    _calorieController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded, size: 20),
          color: Colors.white,
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Hedeflerim',
          style: GoogleFonts.outfit(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Colors.white24),
            )
          : GestureDetector(
              onTap: () => FocusScope.of(context).unfocus(),
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Info Banner ──
                    _buildInfoBanner(),
                    const SizedBox(height: 28),

                    // ── Antrenman Hedefi ──
                    _buildSectionTitle('ANTRENMAN HEDEFİ'),
                    const SizedBox(height: 12),
                    _buildWorkoutSlider(),
                    const SizedBox(height: 32),

                    // ── Kalori Hedefi ──
                    _buildSectionTitle('KALORİ HEDEFİ'),
                    const SizedBox(height: 12),
                    _buildCalorieInput(),
                    const SizedBox(height: 32),

                    // ── Su Hedefi ──
                    _buildSectionTitle('SU HEDEFİ'),
                    const SizedBox(height: 12),
                    _buildWaterSlider(),
                    const SizedBox(height: 40),

                    // ── Kaydet Butonu ──
                    _buildSaveButton(),
                  ],
                ),
              ),
            ),
    );
  }

  // ═══════════════════════════════════════════════════
  // INFO BANNER
  // ═══════════════════════════════════════════════════

  Widget _buildInfoBanner() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF00E5BF).withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFF00E5BF).withValues(alpha: 0.12),
          width: 0.5,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: const Color(0xFF00E5BF).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.track_changes_rounded,
              color: Color(0xFF00E5BF),
              size: 20,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              'Hedeflerini ayarla, ana sayfadaki aktivite halkalarını kişiselleştir.',
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w400,
                color: Colors.white.withValues(alpha: 0.6),
                height: 1.4,
              ),
            ),
          ),
        ],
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
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: Colors.grey[500],
        letterSpacing: 1.5,
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // ANTRENMAN HEDEFİ — Slider (15 – 120 dk, 15 adım)
  // ═══════════════════════════════════════════════════

  Widget _buildWorkoutSlider() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
      child: Column(
        children: [
          // ── Büyük değer gösterimi ──
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              const Icon(
                Icons.timer_outlined,
                color: Color(0xFFFF2D55),
                size: 24,
              ),
              const SizedBox(width: 10),
              Text(
                '${_workoutMinutes.round()}',
                style: GoogleFonts.outfit(
                  fontSize: 48,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  height: 1.0,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                'dk',
                style: GoogleFonts.inter(
                  fontSize: 18,
                  fontWeight: FontWeight.w400,
                  color: Colors.white.withValues(alpha: 0.4),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // ── Slider ──
          SliderTheme(
            data: SliderThemeData(
              activeTrackColor: const Color(0xFFFF2D55),
              inactiveTrackColor: Colors.white.withValues(alpha: 0.06),
              thumbColor: Colors.white,
              overlayColor: const Color(0xFFFF2D55).withValues(alpha: 0.15),
              trackHeight: 6,
              thumbShape: const RoundSliderThumbShape(
                enabledThumbRadius: 12,
                elevation: 4,
              ),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 22),
            ),
            child: Slider(
              value: _workoutMinutes,
              min: 15,
              max: 120,
              divisions: 21, // (120-15)/5 = 21
              onChanged: (val) {
                setState(() {
                  _workoutMinutes = val;
                });
                HapticFeedback.selectionClick();
              },
            ),
          ),

          // ── Alt etiketler ──
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '15 dk',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    color: Colors.white.withValues(alpha: 0.3),
                  ),
                ),
                Text(
                  '120 dk',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    color: Colors.white.withValues(alpha: 0.3),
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
  // KALORİ HEDEFİ — Serbest metin girişi
  // ═══════════════════════════════════════════════════

  Widget _buildCalorieInput() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
      child: Row(
        children: [
          // ── İkon ──
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFF00E5BF).withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.local_fire_department_rounded,
              color: Color(0xFF00E5BF),
              size: 22,
            ),
          ),
          const SizedBox(width: 16),

          // ── Input ──
          Expanded(
            child: TextFormField(
              controller: _calorieController,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(4),
              ],
              onChanged: (_) => setState(() {}),
              style: GoogleFonts.outfit(
                fontSize: 32,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText: '500',
                hintStyle: GoogleFonts.outfit(
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  color: Colors.white.withValues(alpha: 0.15),
                ),
                contentPadding: EdgeInsets.zero,
                isDense: true,
              ),
            ),
          ),

          // ── Birim ──
          Text(
            'kcal',
            style: GoogleFonts.inter(
              fontSize: 16,
              fontWeight: FontWeight.w400,
              color: Colors.white.withValues(alpha: 0.4),
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // SU HEDEFİ — Slider (1500 – 4000 ml, 250 adım)
  // ═══════════════════════════════════════════════════

  Widget _buildWaterSlider() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
      child: Column(
        children: [
          // ── Büyük değer gösterimi (sadece ml) ──
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              const Icon(
                Icons.water_drop_outlined,
                color: Color(0xFF007AFF),
                size: 24,
              ),
              const SizedBox(width: 10),
              Text(
                '${_waterMl.round()}',
                style: GoogleFonts.outfit(
                  fontSize: 48,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  height: 1.0,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                'ml',
                style: GoogleFonts.inter(
                  fontSize: 18,
                  fontWeight: FontWeight.w400,
                  color: Colors.white.withValues(alpha: 0.4),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // ── Slider ──
          SliderTheme(
            data: SliderThemeData(
              activeTrackColor: const Color(0xFF007AFF),
              inactiveTrackColor: Colors.white.withValues(alpha: 0.06),
              thumbColor: Colors.white,
              overlayColor: const Color(0xFF007AFF).withValues(alpha: 0.15),
              trackHeight: 6,
              thumbShape: const RoundSliderThumbShape(
                enabledThumbRadius: 12,
                elevation: 4,
              ),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 22),
            ),
            child: Slider(
              value: _waterMl,
              min: 500,
              max: 6000,
              divisions: 110, // (6000-500)/50 = 110
              onChanged: (val) {
                setState(() {
                  _waterMl = val;
                });
                HapticFeedback.selectionClick();
              },
            ),
          ),

          // ── Alt etiketler ──
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '500 ml',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    color: Colors.white.withValues(alpha: 0.3),
                  ),
                ),
                Text(
                  '6000 ml',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    color: Colors.white.withValues(alpha: 0.3),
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
  // KAYDET BUTONU
  // ═══════════════════════════════════════════════════

  Widget _buildSaveButton() {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        onPressed: _isSaving ? null : _saveGoals,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: Colors.black,
          disabledBackgroundColor: Colors.white.withValues(alpha: 0.3),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: _isSaving
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: Colors.black,
                ),
              )
            : Text(
                'HEDEFLERİ KAYDET',
                style: GoogleFonts.outfit(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.0,
                ),
              ),
      ),
    );
  }
}
