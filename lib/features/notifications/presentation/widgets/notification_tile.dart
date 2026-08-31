// ─────────────────────────────────────────────────────
// Just One+ — Notification Tile Widget
// Tek bildirim kartı — Athletic Luxury premium tasarım.
// Okunmamış göstergesi, swipe aksiyonları ve deep link.
// flutter_slidable paketi ile slide-to-action desteği.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/theme/app_colors.dart';
import '../../data/models/notification_model.dart';

/// Tek bildirim kartı widget'ı.
///
/// - Sol kenarda neon yeşil dot (okunmamış)
/// - Tür ikonlu renkli daire
/// - Swipe: Sola → Sil, Sağa → Okundu
/// - Tıklama: deep link navigasyon
class NotificationTile extends StatelessWidget {
  final AppNotification notification;
  final VoidCallback onTap;
  final VoidCallback onMarkAsRead;
  final VoidCallback onDelete;

  const NotificationTile({
    super.key,
    required this.notification,
    required this.onTap,
    required this.onMarkAsRead,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Slidable(
      key: ValueKey(notification.id),

      // ── Sağa kaydır → Okundu işaretle ──
      startActionPane: ActionPane(
        motion: const BehindMotion(),
        extentRatio: 0.25,
        children: [
          SlidableAction(
            onPressed: (_) => onMarkAsRead(),
            backgroundColor: AppColors.info,
            foregroundColor: Colors.white,
            icon: notification.isRead
                ? Icons.mark_email_unread_outlined
                : Icons.done_rounded,
            label: notification.isRead ? 'Okunmadı' : 'Okundu',
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(14),
              bottomLeft: Radius.circular(14),
            ),
          ),
        ],
      ),

      // ── Sola kaydır → Sil ──
      endActionPane: ActionPane(
        motion: const BehindMotion(),
        extentRatio: 0.25,
        children: [
          SlidableAction(
            onPressed: (_) => onDelete(),
            backgroundColor: AppColors.error,
            foregroundColor: Colors.white,
            icon: Icons.delete_outline_rounded,
            label: 'Sil',
            borderRadius: const BorderRadius.only(
              topRight: Radius.circular(14),
              bottomRight: Radius.circular(14),
            ),
          ),
        ],
      ),

      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: notification.isRead
                ? AppColors.surface.withValues(alpha: 0.5)
                : AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: notification.isRead
                  ? Colors.transparent
                  : Colors.white.withValues(alpha: 0.04),
              width: 0.5,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Okunmamış dot göstergesi ──
              _buildUnreadDot(),
              const SizedBox(width: 12),

              // ── Tür ikonu ──
              _buildTypeIcon(),
              const SizedBox(width: 14),

              // ── İçerik ──
              Expanded(child: _buildContent()),
            ],
          ),
        ),
      ),
    );
  }

  /// Sol kenardaki okunmamış gösterge noktası.
  Widget _buildUnreadDot() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      width: 4,
      height: 40,
      margin: const EdgeInsets.only(top: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(2),
        color: notification.isRead
            ? Colors.transparent
            : const Color(0xFF00E5BF),
        boxShadow: notification.isRead
            ? []
            : [
                BoxShadow(
                  color: const Color(0xFF00E5BF).withValues(alpha: 0.4),
                  blurRadius: 8,
                  spreadRadius: 0,
                ),
              ],
      ),
    );
  }

  /// Bildirim türüne göre renkli ikon.
  Widget _buildTypeIcon() {
    final typeColor = notification.type.color;
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: typeColor.withValues(alpha: 0.12),
        border: Border.all(
          color: typeColor.withValues(alpha: 0.20),
          width: 0.5,
        ),
      ),
      child: Icon(
        notification.type.icon,
        color: typeColor,
        size: 20,
      ),
    );
  }

  /// Başlık + mesaj + zaman metni.
  Widget _buildContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Başlık ──
        Text(
          notification.title,
          style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: notification.isRead ? FontWeight.w400 : FontWeight.w600,
            color: notification.isRead
                ? Colors.white.withValues(alpha: 0.6)
                : Colors.white.withValues(alpha: 0.92),
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 3),

        // ── Mesaj ──
        Text(
          notification.message,
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w400,
            color: notification.isRead
                ? Colors.white.withValues(alpha: 0.3)
                : Colors.white.withValues(alpha: 0.55),
            height: 1.4,
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 6),

        // ── Zaman + Tür etiketi ──
        Row(
          children: [
            Text(
              notification.timeAgo,
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w400,
                color: Colors.white.withValues(alpha: 0.25),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 3,
              height: 3,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.15),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              notification.type.displayLabel,
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: notification.type.color.withValues(alpha: 0.6),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
