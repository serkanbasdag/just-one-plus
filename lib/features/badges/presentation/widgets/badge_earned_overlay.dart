import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/theme/app_colors.dart';
import '../../data/models/badge_model.dart';

class BadgeEarnedOverlay extends StatefulWidget {
  final BadgeModel badge;

  const BadgeEarnedOverlay({
    super.key,
    required this.badge,
  });

  static Future<void> show(BuildContext context, BadgeModel badge) async {
    return showDialog(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black.withValues(alpha: 0.85),
      builder: (context) => BadgeEarnedOverlay(badge: badge),
    );
  }

  @override
  State<BadgeEarnedOverlay> createState() => _BadgeEarnedOverlayState();
}

class _BadgeEarnedOverlayState extends State<BadgeEarnedOverlay>
    with TickerProviderStateMixin {
  late AnimationController _scaleController;
  late Animation<double> _scaleAnimation;
  
  late AnimationController _shimmerController;

  @override
  void initState() {
    super.initState();
    
    // Scale-in animation
    _scaleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    
    _scaleAnimation = CurvedAnimation(
      parent: _scaleController,
      curve: Curves.elasticOut,
    );

    // Shimmer/Glow animation
    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _scaleController.forward();

    // Auto-dismiss after 5 seconds
    Future.delayed(const Duration(seconds: 5), () {
      if (mounted && Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
    });
  }

  @override
  void dispose() {
    _scaleController.dispose();
    _shimmerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Top "Yeni Rozet" Text
                Text(
                  'YENİ ROZET KAZANDIN!',
                  style: GoogleFonts.outfit(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 2,
                    color: widget.badge.rarity.color,
                  ),
                ),
                const SizedBox(height: 48),

                // Animated Badge Icon
                ScaleTransition(
                  scale: _scaleAnimation,
                  child: AnimatedBuilder(
                    animation: _shimmerController,
                    builder: (context, child) {
                      return Container(
                        width: 160,
                        height: 160,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: widget.badge.rarity.color.withValues(alpha: 0.1),
                          border: Border.all(
                            color: widget.badge.rarity.color.withValues(alpha: 0.5),
                            width: 3,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: widget.badge.rarity.color.withValues(alpha: 0.3 + (_shimmerController.value * 0.2)),
                              blurRadius: 30 + (_shimmerController.value * 20),
                              spreadRadius: 5 + (_shimmerController.value * 10),
                            ),
                          ],
                        ),
                        child: Center(
                          child: _buildIcon(widget.badge.iconName, widget.badge.rarity.color, 80),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 48),

                // Badge Name
                Text(
                  widget.badge.displayName,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.outfit(
                    fontSize: 32,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 12),

                // Rarity Label
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  decoration: BoxDecoration(
                    color: widget.badge.rarity.color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _getRarityText(widget.badge.rarity),
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: widget.badge.rarity.color,
                      letterSpacing: 1,
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Description
                Text(
                  widget.badge.description,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    color: Colors.white70,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 32),

                // Points earned
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.stars_rounded,
                      color: AppColors.primary,
                      size: 24,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '+${widget.badge.pointsReward} Puan',
                      style: GoogleFonts.outfit(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 48),

                // Dismiss Button
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.black,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: Text(
                      'Harika!',
                      style: GoogleFonts.outfit(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildIcon(String iconName, Color color, double size) {
    IconData iconData = Icons.emoji_events_rounded;
    switch (iconName.toLowerCase()) {
      case 'local_fire_department':
        iconData = Icons.local_fire_department_rounded;
        break;
      case 'timer':
        iconData = Icons.timer_rounded;
        break;
      case 'stars':
        iconData = Icons.stars_rounded;
        break;
      case 'fitness_center':
        iconData = Icons.fitness_center_rounded;
        break;
      case 'bolt':
        iconData = Icons.bolt_rounded;
        break;
      case 'workspace_premium':
        iconData = Icons.workspace_premium_rounded;
        break;
      case 'directions_run':
        iconData = Icons.directions_run_rounded;
        break;
    }
    return Icon(iconData, color: color, size: size);
  }

  String _getRarityText(BadgeRarity rarity) {
    switch (rarity) {
      case BadgeRarity.common: return 'YAYGIN';
      case BadgeRarity.rare: return 'NADİR';
      case BadgeRarity.epic: return 'DESTANSI';
      case BadgeRarity.legendary: return 'EFSANEVİ';
    }
  }
}
