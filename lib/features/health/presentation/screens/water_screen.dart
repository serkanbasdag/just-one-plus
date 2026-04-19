// ─────────────────────────────────────────────────────
// Just One+ — Water Screen
// Faz 9.20: Neon Mavi Animasyonlu Su Tüketimi Ekranı
// Zero-Friction UX + Premium Dark Mode + Haptic Feedback
// ─────────────────────────────────────────────────────

import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/theme/app_colors.dart';
import '../../services/water_service.dart';

class WaterScreen extends ConsumerStatefulWidget {
  const WaterScreen({super.key});

  @override
  ConsumerState<WaterScreen> createState() => _WaterScreenState();
}

class _WaterScreenState extends ConsumerState<WaterScreen>
    with TickerProviderStateMixin {
  // ── State ──
  bool _isLoading = true;
  WaterData _waterData = const WaterData(
    dailyTarget: 3000,
    totalConsumed: 0,
    entries: [],
  );

  // ── Animasyonlar ──
  late AnimationController _ringController;
  late Animation<double> _ringAnimation;

  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  late AnimationController _glowController;
  late Animation<double> _glowAnimation;

  @override
  void initState() {
    super.initState();

    // ── 1) Halka ilerleme animasyonu ──
    _ringController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );
    _ringAnimation = Tween<double>(begin: 0.0, end: 0.0).animate(
      CurvedAnimation(parent: _ringController, curve: Curves.easeOutCubic),
    );

    // ── 2) Pulse animasyonu (su ekleme efekti) ──
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.08).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // ── 3) Neon glow animasyonu (sürekli) ──
    _glowController = AnimationController(
      duration: const Duration(milliseconds: 2500),
      vsync: this,
    )..repeat(reverse: true);
    _glowAnimation = Tween<double>(begin: 0.4, end: 1.0).animate(
      CurvedAnimation(parent: _glowController, curve: Curves.easeInOut),
    );

    _loadData();
  }

  @override
  void dispose() {
    _ringController.dispose();
    _pulseController.dispose();
    _glowController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final service = ref.read(waterServiceProvider);
    final data = await service.getWaterData();
    if (!mounted) return;
    setState(() {
      _waterData = data;
      _isLoading = false;
    });
    _animateRing();
  }

  void _animateRing() {
    final target = _waterData.progress;
    _ringAnimation = Tween<double>(
      begin: 0.0,
      end: target,
    ).animate(
      CurvedAnimation(parent: _ringController, curve: Curves.easeOutCubic),
    );
    _ringController.forward(from: 0.0);
  }

  void _animateRingTo(double oldProgress, double newProgress) {
    _ringAnimation = Tween<double>(
      begin: oldProgress,
      end: newProgress,
    ).animate(
      CurvedAnimation(parent: _ringController, curve: Curves.easeOutCubic),
    );
    _ringController.forward(from: 0.0);
  }

  Future<void> _addWater(int amount, String label) async {
    HapticFeedback.lightImpact();

    // Pulse efekti
    _pulseController.forward().then((_) => _pulseController.reverse());

    final service = ref.read(waterServiceProvider);
    final oldProgress = _waterData.progress;
    final success = await service.addWater(amount, label: label);
    if (!success || !mounted) return;

    final data = await service.getWaterData();
    if (!mounted) return;
    setState(() => _waterData = data);
    _animateRingTo(oldProgress, data.progress);
  }

  Future<void> _deleteEntry(String id) async {
    HapticFeedback.lightImpact();

    final service = ref.read(waterServiceProvider);
    final oldProgress = _waterData.progress;
    final success = await service.deleteWater(id);
    if (!success || !mounted) return;

    final data = await service.getWaterData();
    if (!mounted) return;
    setState(() => _waterData = data);
    _animateRingTo(oldProgress, data.progress);
  }

  Future<void> _showTargetDialog() async {
    final controller = TextEditingController(
      text: _waterData.dailyTarget.toString(),
    );

    final result = await showDialog<int>(
      context: context,
      barrierColor: Colors.black87,
      builder: (ctx) => _TargetDialog(controller: controller),
    );

    if (result != null && result > 0 && mounted) {
      HapticFeedback.mediumImpact();
      final service = ref.read(waterServiceProvider);
      final oldProgress = _waterData.progress;
      await service.updateWaterTarget(result);
      final data = await service.getWaterData();
      if (!mounted) return;
      setState(() => _waterData = data);
      _animateRingTo(oldProgress, data.progress);
    }
  }

  // ═══════════════════════════════════════════════════
  // HAFTALIK SU RAPORU MODALI
  // ═══════════════════════════════════════════════════

  Future<void> _showWeeklyReportModal(BuildContext ctx) async {
    HapticFeedback.lightImpact();

    // Veriyi önceden çek
    final service = ref.read(waterServiceProvider);
    final stats = await service.getWeeklyWaterStats();
    if (!mounted) return;

    if (ctx.mounted) {
      showModalBottomSheet(
        context: ctx,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        barrierColor: Colors.black87,
        builder: (_) => _WeeklyReportSheet(stats: stats),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: Colors.white, size: 20),
          onPressed: () => context.pop(),
        ),
        title: Text(
          'Su Tüketimi',
          style: GoogleFonts.outfit(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
        actions: [
          // ── Haftalık Rapor Butonu ──
          IconButton(
            icon: const Icon(Icons.bar_chart_rounded,
                color: Color(0xFF00E5FF), size: 24),
            tooltip: 'Haftalık Rapor',
            onPressed: () => _showWeeklyReportModal(context),
          ),
          // ── Hedef Belirleme Butonu ──
          IconButton(
            icon: const Icon(Icons.track_changes_rounded,
                color: Color(0xFF00E5FF), size: 24),
            tooltip: 'Hedef Belirle',
            onPressed: _showTargetDialog,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                color: Color(0xFF00E5FF),
                strokeWidth: 2,
              ),
            )
          : SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [
                  const SizedBox(height: 24),

                  // ── Neon Halka ──
                  _buildNeonRing(),

                  const SizedBox(height: 36),

                  // ── Hızlı Ekleme Butonları ──
                  _buildQuickAddButtons(),

                  const SizedBox(height: 32),

                  // ── Geçmiş Listesi ──
                  _buildHistorySection(),

                  const SizedBox(height: 32),
                ],
              ),
            ),
    );
  }

  // ═══════════════════════════════════════════════════
  // NEON HALKA — CustomPainter + Glow + Pulse
  // ═══════════════════════════════════════════════════

  Widget _buildNeonRing() {
    return AnimatedBuilder(
      animation: Listenable.merge([
        _ringAnimation,
        _pulseAnimation,
        _glowAnimation,
      ]),
      builder: (context, _) {
        return Transform.scale(
          scale: _pulseAnimation.value,
          child: SizedBox(
            width: 260,
            height: 260,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // ── Neon Glow Arka Plan ──
                Container(
                  width: 260,
                  height: 260,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF00E5FF)
                            .withOpacity(0.15 * _glowAnimation.value),
                        blurRadius: 60,
                        spreadRadius: 10,
                      ),
                      BoxShadow(
                        color: const Color(0xFF00BCD4)
                            .withOpacity(0.08 * _glowAnimation.value),
                        blurRadius: 100,
                        spreadRadius: 20,
                      ),
                    ],
                  ),
                ),

                // ── CustomPainter Halka ──
                CustomPaint(
                  size: const Size(240, 240),
                  painter: _NeonRingPainter(
                    progress: _ringAnimation.value,
                    glowIntensity: _glowAnimation.value,
                  ),
                ),

                // ── Merkez Metin ──
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // ── Su damlası ikonu ──
                    Icon(
                      Icons.water_drop_rounded,
                      color: const Color(0xFF00E5FF)
                          .withOpacity(0.6 + 0.4 * _glowAnimation.value),
                      size: 28,
                    ),
                    const SizedBox(height: 8),

                    // ── Toplam / Hedef ──
                    RichText(
                      textAlign: TextAlign.center,
                      text: TextSpan(
                        children: [
                          TextSpan(
                            text: '${_waterData.totalConsumed}',
                            style: GoogleFonts.outfit(
                              fontSize: 42,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              height: 1.0,
                            ),
                          ),
                          TextSpan(
                            text: ' / ${_waterData.dailyTarget}',
                            style: GoogleFonts.outfit(
                              fontSize: 18,
                              fontWeight: FontWeight.w400,
                              color: AppColors.onBackgroundSubtle,
                              height: 1.0,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'ml',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFF00E5FF).withOpacity(0.7),
                        letterSpacing: 2,
                      ),
                    ),
                    const SizedBox(height: 8),

                    // ── Kalan bilgisi ──
                    Text(
                      _waterData.remaining > 0
                          ? '${_waterData.remaining} ml kaldı'
                          : '🎉 Hedefine ulaştın!',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        color: _waterData.remaining > 0
                            ? AppColors.onBackgroundMuted
                            : const Color(0xFF00E5FF),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ═══════════════════════════════════════════════════
  // HIZLI EKLEME BUTONLARI
  // ═══════════════════════════════════════════════════

  Widget _buildQuickAddButtons() {
    final items = [
      const _QuickAddItem(
        icon: Icons.local_drink_rounded,
        label: 'Bardak',
        amount: 250,
        subtitle: '+250 ml',
      ),
      const _QuickAddItem(
        icon: Icons.water_drop_outlined,
        label: 'Şişe',
        amount: 500,
        subtitle: '+500 ml',
      ),
      const _QuickAddItem(
        icon: Icons.sports_bar_rounded,
        label: 'Matara',
        amount: 1000,
        subtitle: '+1000 ml',
      ),
    ];

    return Row(
      children: items.map((item) {
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(
              left: item == items.first ? 0 : 6,
              right: item == items.last ? 0 : 6,
            ),
            child: _buildQuickAddCard(item),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildQuickAddCard(_QuickAddItem item) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _addWater(item.amount, item.label),
        borderRadius: BorderRadius.circular(16),
        splashColor: const Color(0xFF00E5FF).withOpacity(0.1),
        highlightColor: const Color(0xFF00E5FF).withOpacity(0.05),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 8),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: const Color(0xFF00E5FF).withOpacity(0.12),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF00E5FF).withOpacity(0.04),
                blurRadius: 20,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ── İkon ──
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: const Color(0xFF00E5FF).withOpacity(0.08),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  item.icon,
                  color: const Color(0xFF00E5FF),
                  size: 22,
                ),
              ),
              const SizedBox(height: 10),

              // ── Etiket ──
              Text(
                item.label,
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),

              // ── Miktar ──
              Text(
                item.subtitle,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF00E5FF).withOpacity(0.7),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // GEÇMİŞ LİSTESİ
  // ═══════════════════════════════════════════════════

  Widget _buildHistorySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Başlık ──
        Row(
          children: [
            Container(
              width: 4,
              height: 18,
              decoration: BoxDecoration(
                color: const Color(0xFF00E5FF),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              'BUGÜN',
              style: GoogleFonts.outfit(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.onBackgroundSubtle,
                letterSpacing: 1.5,
              ),
            ),
            const Spacer(),
            Text(
              '${_waterData.entries.length} kayıt',
              style: GoogleFonts.inter(
                fontSize: 12,
                color: AppColors.onBackgroundMuted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // ── Liste ──
        if (_waterData.entries.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 40),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.border,
                width: 1,
              ),
            ),
            child: Column(
              children: [
                const Icon(
                  Icons.water_drop_outlined,
                  color: AppColors.onBackgroundMuted,
                  size: 40,
                ),
                const SizedBox(height: 12),
                Text(
                  'Henüz su eklemedin',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    color: AppColors.onBackgroundMuted,
                  ),
                ),
              ],
            ),
          )
        else
          ...List.generate(_waterData.entries.length, (index) {
            final entry = _waterData.entries[index];
            return _buildEntryTile(entry, index);
          }),
      ],
    );
  }

  Widget _buildEntryTile(WaterEntry entry, int index) {
    return TweenAnimationBuilder<double>(
      duration: Duration(milliseconds: 300 + index * 80),
      tween: Tween(begin: 0.0, end: 1.0),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Transform.translate(
          offset: Offset(0, 20 * (1 - value)),
          child: Opacity(opacity: value, child: child),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: const Color(0xFF00E5FF).withOpacity(0.06),
            width: 1,
          ),
        ),
        child: ListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          leading: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: const Color(0xFF00E5FF).withOpacity(0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.water_drop_rounded,
              color: Color(0xFF00E5FF),
              size: 20,
            ),
          ),
          title: Text(
            '${entry.amount} ml',
            style: GoogleFonts.outfit(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
          subtitle: Text(
            '${entry.label} • ${entry.formattedTime}',
            style: GoogleFonts.inter(
              fontSize: 12,
              color: AppColors.onBackgroundMuted,
            ),
          ),
          trailing: IconButton(
            icon: Icon(
              Icons.delete_outline_rounded,
              color: AppColors.error.withOpacity(0.6),
              size: 20,
            ),
            onPressed: () => _deleteEntry(entry.id),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════
// NEON RING PAINTER — CustomPainter
// ═══════════════════════════════════════════════════

class _NeonRingPainter extends CustomPainter {
  final double progress; // 0.0 - 1.0
  final double glowIntensity; // 0.0 - 1.0

  _NeonRingPainter({
    required this.progress,
    required this.glowIntensity,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 16;
    const strokeWidth = 8.0;

    // ── Arka plan halkası (koyu) ──
    final bgPaint = Paint()
      ..color = const Color(0xFF1A2A3A).withOpacity(0.3)
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, bgPaint);

    if (progress <= 0) return;

    // ── İlerleme sweep açısı ──
    final sweepAngle = 2 * math.pi * progress;
    const startAngle = -math.pi / 2; // Üstten başla

    // ── Dış glow katmanı ──
    final glowPaint = Paint()
      ..shader = SweepGradient(
        startAngle: startAngle,
        endAngle: startAngle + sweepAngle,
        colors: [
          const Color(0xFF00E5FF).withOpacity(0.0),
          const Color(0xFF00E5FF).withOpacity(0.3 * glowIntensity),
          const Color(0xFF00BCD4).withOpacity(0.4 * glowIntensity),
          const Color(0xFF00E5FF).withOpacity(0.3 * glowIntensity),
        ],
        stops: const [0.0, 0.3, 0.7, 1.0],
        // ignore: prefer_const_constructors
        transform: GradientRotation(startAngle),
      ).createShader(Rect.fromCircle(center: center, radius: radius))
      ..strokeWidth = strokeWidth + 12
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle,
      false,
      glowPaint,
    );

    // ── Ana ilerleme halkası (Neon Gradient) ──
    final progressPaint = Paint()
      ..shader = SweepGradient(
        startAngle: startAngle,
        endAngle: startAngle + sweepAngle,
        colors: const [
          Color(0xFF00BCD4), // Turkuaz
          Color(0xFF00E5FF), // Neon Cyan
          Color(0xFF40C4FF), // Açık Mavi
          Color(0xFF00E5FF), // Neon Cyan
        ],
        stops: const [0.0, 0.33, 0.66, 1.0],
        // ignore: prefer_const_constructors
        transform: GradientRotation(startAngle),
      ).createShader(Rect.fromCircle(center: center, radius: radius))
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle,
      false,
      progressPaint,
    );

    // ── Uç nokta parıltısı ──
    final tipX = center.dx + radius * math.cos(startAngle + sweepAngle);
    final tipY = center.dy + radius * math.sin(startAngle + sweepAngle);
    final tipGlow = Paint()
      ..color = const Color(0xFF00E5FF).withOpacity(0.8 * glowIntensity)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    canvas.drawCircle(Offset(tipX, tipY), 6, tipGlow);

    final tipDot = Paint()..color = Colors.white;
    canvas.drawCircle(Offset(tipX, tipY), 3, tipDot);
  }

  @override
  bool shouldRepaint(_NeonRingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.glowIntensity != glowIntensity;
}

// ═══════════════════════════════════════════════════
// HEDEF BELİRLEME DİALOG
// ═══════════════════════════════════════════════════

class _TargetDialog extends StatelessWidget {
  final TextEditingController controller;

  const _TargetDialog({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.surfaceHighest,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── İkon ──
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: const Color(0xFF00E5FF).withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.track_changes_rounded,
                color: Color(0xFF00E5FF),
                size: 28,
              ),
            ),
            const SizedBox(height: 16),

            // ── Başlık ──
            Text(
              'Günlük Hedef',
              style: GoogleFonts.outfit(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Günlük su tüketim hedefini belirle',
              style: GoogleFonts.inter(
                fontSize: 13,
                color: AppColors.onBackgroundMuted,
              ),
            ),
            const SizedBox(height: 24),

            // ── Input ──
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                fontSize: 32,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(5),
              ],
              decoration: InputDecoration(
                suffixText: 'ml',
                suffixStyle: GoogleFonts.inter(
                  fontSize: 16,
                  color: AppColors.onBackgroundSubtle,
                ),
                filled: true,
                fillColor: AppColors.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(
                    color: const Color(0xFF00E5FF).withOpacity(0.2),
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(
                    color: const Color(0xFF00E5FF).withOpacity(0.15),
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(
                    color: Color(0xFF00E5FF),
                    width: 1.5,
                  ),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 16,
                ),
              ),
            ),
            const SizedBox(height: 8),

            // ── Hızlı seçim ──
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [2000, 2500, 3000, 3500].map((v) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ActionChip(
                    label: Text(
                      '${v ~/ 1000}.${(v % 1000) ~/ 100}L',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFF00E5FF),
                      ),
                    ),
                    backgroundColor: const Color(0xFF00E5FF).withOpacity(0.08),
                    side: BorderSide(
                      color: const Color(0xFF00E5FF).withOpacity(0.2),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    onPressed: () {
                      controller.text = v.toString();
                    },
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 24),

            // ── Butonlar ──
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      'İptal',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: AppColors.onBackgroundSubtle,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      final text = controller.text.trim();
                      if (text.isEmpty) return;
                      final value = int.tryParse(text);
                      if (value != null && value > 0) {
                        Navigator.pop(context, value);
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00E5FF),
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      'Kaydet',
                      style: GoogleFonts.outfit(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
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
// HIZLI EKLEME VERİ MODELİ
// ═══════════════════════════════════════════════════

class _QuickAddItem {
  final IconData icon;
  final String label;
  final int amount;
  final String subtitle;

  const _QuickAddItem({
    required this.icon,
    required this.label,
    required this.amount,
    required this.subtitle,
  });
}

// ═══════════════════════════════════════════════════
// HAFTALIK RAPOR BOTTOM SHEET
// ═══════════════════════════════════════════════════

class _WeeklyReportSheet extends StatelessWidget {
  final List<DailyWaterStat> stats;

  const _WeeklyReportSheet({required this.stats});

  @override
  Widget build(BuildContext context) {
    // ── Hesaplamalar ──
    final totalConsumed = stats.fold<int>(0, (s, e) => s + e.consumed);
    final weeklyAvg = stats.isNotEmpty ? (totalConsumed / stats.length).round() : 0;
    final daysReached = stats.where((s) => s.targetReached).length;
    final maxConsumed = stats.isNotEmpty
        ? stats.map((s) => s.consumed).reduce((a, b) => a > b ? a : b)
        : 3000;
    // Y ekseni üst sınırı (yuvarla)
    final yMax = ((maxConsumed / 1000).ceil() * 1000).toDouble();

    return FractionallySizedBox(
      heightFactor: 0.60,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.grey[900],
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            // ── Handle ──
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),

            // ── Başlık ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: const Color(0xFF00E5FF).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.bar_chart_rounded,
                      color: Color(0xFF00E5FF),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Haftalık Su Raporu',
                    style: GoogleFonts.outfit(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.08),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.close_rounded,
                        color: Colors.white70,
                        size: 18,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // ── Grafik ──
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: stats.isEmpty
                    ? Center(
                        child: Text(
                          'Henüz veri yok',
                          style: GoogleFonts.inter(
                            color: Colors.white38,
                            fontSize: 14,
                          ),
                        ),
                      )
                    : BarChart(
                        BarChartData(
                          alignment: BarChartAlignment.spaceAround,
                          maxY: yMax,
                          minY: 0,
                          barTouchData: BarTouchData(
                            enabled: true,
                            touchTooltipData: BarTouchTooltipData(
                              tooltipRoundedRadius: 10,
                              tooltipPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                                final stat = stats[group.x.toInt()];
                                return BarTooltipItem(
                                  '${stat.consumed} ml',
                                  GoogleFonts.inter(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                );
                              },
                            ),
                          ),
                          titlesData: FlTitlesData(
                            show: true,
                            // ── X Ekseni (Günler) ──
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 32,
                                getTitlesWidget: (value, meta) {
                                  final idx = value.toInt();
                                  if (idx < 0 || idx >= stats.length) {
                                    return const SizedBox.shrink();
                                  }
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 8),
                                    child: Text(
                                      stats[idx].dayLabel,
                                      style: GoogleFonts.inter(
                                        color: Colors.white54,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                            // ── Y Ekseni (ml) ──
                            leftTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 42,
                                interval: yMax / 4,
                                getTitlesWidget: (value, meta) {
                                  if (value == 0) {
                                    return const SizedBox.shrink();
                                  }
                                  return Text(
                                    '${(value / 1000).toStringAsFixed(1)}L',
                                    style: GoogleFonts.inter(
                                      color: Colors.white30,
                                      fontSize: 10,
                                    ),
                                  );
                                },
                              ),
                            ),
                            topTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            rightTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                          ),
                          gridData: FlGridData(
                            show: true,
                            drawVerticalLine: false,
                            horizontalInterval: yMax / 4,
                            getDrawingHorizontalLine: (value) => FlLine(
                              color: Colors.white.withOpacity(0.05),
                              strokeWidth: 1,
                            ),
                          ),
                          borderData: FlBorderData(show: false),
                          barGroups: List.generate(stats.length, (i) {
                            final stat = stats[i];
                            final isReached = stat.targetReached;
                            return BarChartGroupData(
                              x: i,
                              barRods: [
                                BarChartRodData(
                                  toY: stat.consumed.toDouble(),
                                  width: 22,
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(6),
                                  ),
                                  gradient: isReached
                                      ? const LinearGradient(
                                          begin: Alignment.bottomCenter,
                                          end: Alignment.topCenter,
                                          colors: [
                                            Color(0xFF00BCD4),
                                            Color(0xFF00E5FF),
                                          ],
                                        )
                                      : LinearGradient(
                                          begin: Alignment.bottomCenter,
                                          end: Alignment.topCenter,
                                          colors: [
                                            Colors.grey[700]!,
                                            Colors.grey[500]!,
                                          ],
                                        ),
                                  backDrawRodData: BackgroundBarChartRodData(
                                    show: true,
                                    toY: yMax,
                                    color: Colors.white.withOpacity(0.03),
                                  ),
                                ),
                              ],
                            );
                          }),
                        ),
                        swapAnimationDuration:
                            const Duration(milliseconds: 600),
                        swapAnimationCurve: Curves.easeOutCubic,
                      ),
              ),
            ),
            const SizedBox(height: 20),

            // ── Özet İstatistik Kartları ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Expanded(
                    child: _buildStatCard(
                      icon: Icons.water_drop_outlined,
                      title: 'Haftalık Ortalama',
                      value: '$weeklyAvg ml',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildStatCard(
                      icon: Icons.emoji_events_outlined,
                      title: 'Hedefe Ulaşılan',
                      value: '$daysReached/7 Gün',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFF00E5FF).withOpacity(0.1),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: const Color(0xFF00E5FF), size: 20),
          const SizedBox(height: 10),
          Text(
            title,
            style: GoogleFonts.inter(
              fontSize: 11,
              color: Colors.white54,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: GoogleFonts.outfit(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
