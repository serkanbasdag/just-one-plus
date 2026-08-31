// ─────────────────────────────────────────────────────
// Just One+ — Water Screen
// Faz 9.20: Neon Mavi Animasyonlu Su Tüketimi Ekranı
// Zero-Friction UX + Premium Dark Mode + Haptic Feedback
// ─────────────────────────────────────────────────────

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/theme/app_colors.dart';
import '../../services/water_service.dart';
import '../../../home/presentation/providers/daily_metrics_provider.dart';
import '../../../league/data/repositories/league_repository.dart';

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

    // ── 1) Mevcut state'i yedekle (rollback için) ──
    final oldData = _waterData;
    final oldProgress = _waterData.progress;

    // ── 2) Optimistic UI: Hemen güncelle ──
    final optimisticEntry = WaterEntry(
      id: 'temp_${DateTime.now().millisecondsSinceEpoch}',
      amount: amount,
      time: DateTime.now(),
      label: label,
    );

    final optimisticData = WaterData(
      dailyTarget: _waterData.dailyTarget,
      totalConsumed: _waterData.totalConsumed + amount,
      entries: [optimisticEntry, ..._waterData.entries],
    );

    setState(() => _waterData = optimisticData);
    _animateRingTo(oldProgress, optimisticData.progress);

    // ── 3) Backend isteği (arka planda) ──
    final service = ref.read(waterServiceProvider);
    final success = await service.addWater(amount, label: label);

    if (!mounted) return;

    if (success) {
      // Backend başarılı — gerçek veriyi çek (entries gerçek ID'lerle güncellensin)
      final freshData = await service.getWaterData();
      if (!mounted) return;
      final currentProgress = _waterData.progress;
      setState(() => _waterData = freshData);
      _animateRingTo(currentProgress, freshData.progress);

      // Ana sayfa activity ring senkronizasyonu
      ref.invalidate(weeklyMetricsProvider);
    } else {
      // Backend başarısız — rollback
      setState(() => _waterData = oldData);
      _animateRingTo(optimisticData.progress, oldData.progress);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Su ekleme başarısız oldu'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _deleteEntry(String id) async {
    HapticFeedback.lightImpact();

    // ── 1) Mevcut state'i yedekle (rollback için) ──
    final oldData = _waterData;
    final oldProgress = _waterData.progress;

    // ── 2) Optimistic UI: Hemen güncelle ──
    final deletedEntry = _waterData.entries.firstWhere(
      (e) => e.id == id,
      orElse: () => _waterData.entries.first,
    );

    final optimisticData = WaterData(
      dailyTarget: _waterData.dailyTarget,
      totalConsumed: (_waterData.totalConsumed - deletedEntry.amount).clamp(0, 999999),
      entries: _waterData.entries.where((e) => e.id != id).toList(),
    );

    setState(() => _waterData = optimisticData);
    _animateRingTo(oldProgress, optimisticData.progress);

    // ── 3) Backend isteği (arka planda) ──
    final service = ref.read(waterServiceProvider);
    final success = await service.deleteWater(id);

    if (!mounted) return;

    if (success) {
      // Backend başarılı — gerçek veriyi çek
      final freshData = await service.getWaterData();
      if (!mounted) return;
      final currentProgress = _waterData.progress;
      setState(() => _waterData = freshData);
      _animateRingTo(currentProgress, freshData.progress);

      // Ana sayfa activity ring senkronizasyonu
      ref.invalidate(weeklyMetricsProvider);
      // Lig/gamification senkronizasyonu
      ref.invalidate(leagueStatusProvider);
      ref.invalidate(weeklyScoreProvider);
    } else {
      // Backend başarısız — rollback
      setState(() => _waterData = oldData);
      _animateRingTo(optimisticData.progress, oldData.progress);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Su kaydı silinemedi'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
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

      // Ana sayfa activity ring senkronizasyonu
      ref.invalidate(weeklyMetricsProvider);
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
          // ── Su Analiz Dashboard Butonu ──
          IconButton(
            icon: const Icon(Icons.bar_chart_rounded,
                color: Color(0xFF00E5FF), size: 24),
            tooltip: 'Su Analiz Raporu',
            onPressed: () => context.push('/water/report'),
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
                        color: Color.fromRGBO(0, 229, 255, (0.15 * _glowAnimation.value).clamp(0.0, 1.0)),
                        blurRadius: 60,
                        spreadRadius: 10,
                      ),
                      BoxShadow(
                        color: Color.fromRGBO(0, 188, 212, (0.08 * _glowAnimation.value).clamp(0.0, 1.0)),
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
                      color: Color.fromRGBO(0, 229, 255, (0.6 + 0.4 * _glowAnimation.value).clamp(0.0, 1.0)),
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
                        color: const Color(0xFF00E5FF).withValues(alpha: 0.7),
                        letterSpacing: 2,
                      ),
                    ),
                    const SizedBox(height: 8),

                    // ── Kalan bilgisi ──
                    Text(
                      _waterData.remaining > 0
                          ? '${_waterData.remaining} ml kaldı'
                          : 'Hedefine ulaştın!',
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
        splashColor: const Color(0xFF00E5FF).withValues(alpha: 0.1),
        highlightColor: const Color(0xFF00E5FF).withValues(alpha: 0.05),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 8),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: const Color(0xFF00E5FF).withValues(alpha: 0.12),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF00E5FF).withValues(alpha: 0.04),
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
                  color: const Color(0xFF00E5FF).withValues(alpha: 0.08),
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
                  color: const Color(0xFF00E5FF).withValues(alpha: 0.7),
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
          child: Opacity(opacity: value.clamp(0.0, 1.0), child: child),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: const Color(0xFF00E5FF).withValues(alpha: 0.06),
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
              color: const Color(0xFF00E5FF).withValues(alpha: 0.08),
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
              color: AppColors.error.withValues(alpha: 0.6),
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
      ..color = const Color(0xFF1A2A3A).withValues(alpha: 0.3)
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
          const Color.fromRGBO(0, 229, 255, 0.0),
          Color.fromRGBO(0, 229, 255, (0.3 * glowIntensity).clamp(0.0, 1.0)),
          Color.fromRGBO(0, 188, 212, (0.4 * glowIntensity).clamp(0.0, 1.0)),
          Color.fromRGBO(0, 229, 255, (0.3 * glowIntensity).clamp(0.0, 1.0)),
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
      ..color = Color.fromRGBO(0, 229, 255, (0.8 * glowIntensity).clamp(0.0, 1.0))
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
                color: const Color(0xFF00E5FF).withValues(alpha: 0.1),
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
                    color: const Color(0xFF00E5FF).withValues(alpha: 0.2),
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(
                    color: const Color(0xFF00E5FF).withValues(alpha: 0.15),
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
                    backgroundColor: const Color(0xFF00E5FF).withValues(alpha: 0.08),
                    side: BorderSide(
                      color: const Color(0xFF00E5FF).withValues(alpha: 0.2),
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

