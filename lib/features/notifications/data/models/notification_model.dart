// ─────────────────────────────────────────────────────
// Just One+ — Notification Data Model
// Supabase `notifications` tablosuyla senkronize.
// Flutter'ın built-in Notification widget'ıyla çakışmaması
// için "App" prefix'i kullanılır.
// ─────────────────────────────────────────────────────

import 'package:flutter/material.dart';

/// Bildirim türleri — Supabase `type` alanıyla eşleşir.
enum NotificationType {
  system,
  workout,
  achievement,
  content,
  social,
  reminder;

  /// DB'deki string değeri enum'a çevir.
  static NotificationType fromString(String value) {
    switch (value) {
      case 'system':
        return NotificationType.system;
      case 'workout':
        return NotificationType.workout;
      case 'achievement':
        return NotificationType.achievement;
      case 'content':
        return NotificationType.content;
      case 'social':
        return NotificationType.social;
      case 'reminder':
        return NotificationType.reminder;
      default:
        return NotificationType.system;
    }
  }

  /// Enum'u DB string formatına çevir.
  String toDbString() => name;

  /// Her tür için ikon.
  IconData get icon {
    switch (this) {
      case NotificationType.system:
        return Icons.info_outline_rounded;
      case NotificationType.workout:
        return Icons.fitness_center_rounded;
      case NotificationType.achievement:
        return Icons.emoji_events_outlined;
      case NotificationType.content:
        return Icons.article_outlined;
      case NotificationType.social:
        return Icons.people_outline_rounded;
      case NotificationType.reminder:
        return Icons.alarm_rounded;
    }
  }

  /// Her tür için vurgu rengi.
  Color get color {
    switch (this) {
      case NotificationType.system:
        return const Color(0xFF3498DB); // Mavi
      case NotificationType.workout:
        return const Color(0xFFFF2D55); // Kırmızı-pembe
      case NotificationType.achievement:
        return const Color(0xFFF39C12); // Altın
      case NotificationType.content:
        return const Color(0xFF9B59B6); // Mor
      case NotificationType.social:
        return const Color(0xFF00E5BF); // Neon yeşil
      case NotificationType.reminder:
        return const Color(0xFFE67E22); // Turuncu
    }
  }

  /// Kullanıcıya gösterilecek Türkçe etiket.
  String get displayLabel {
    switch (this) {
      case NotificationType.system:
        return 'Sistem';
      case NotificationType.workout:
        return 'Antrenman';
      case NotificationType.achievement:
        return 'Başarım';
      case NotificationType.content:
        return 'İçerik';
      case NotificationType.social:
        return 'Topluluk';
      case NotificationType.reminder:
        return 'Hatırlatıcı';
    }
  }
}

/// Supabase `notifications` tablosunun Dart modeli.
/// "App" prefix'i Flutter'ın built-in [Notification] widget'ıyla
/// isim çakışmasını önler.
class AppNotification {
  final String id;
  final String userId;
  final String title;
  final String message;
  final NotificationType type;
  final String? actionRoute;
  final bool isRead;
  final DateTime createdAt;

  const AppNotification({
    required this.id,
    required this.userId,
    required this.title,
    required this.message,
    required this.type,
    this.actionRoute,
    required this.isRead,
    required this.createdAt,
  });

  /// Supabase JSON → AppNotification
  factory AppNotification.fromMap(Map<String, dynamic> map) {
    return AppNotification(
      id: map['id'] as String,
      userId: map['user_id'] as String,
      title: map['title'] as String,
      message: map['message'] as String,
      type: NotificationType.fromString(map['type'] as String? ?? 'system'),
      actionRoute: map['action_route'] as String?,
      isRead: map['is_read'] as bool? ?? false,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  /// AppNotification → Supabase JSON
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'title': title,
      'message': message,
      'type': type.toDbString(),
      'action_route': actionRoute,
      'is_read': isRead,
      'created_at': createdAt.toIso8601String(),
    };
  }

  /// Okundu durumunu tersine çevirilmiş kopya.
  AppNotification copyWith({bool? isRead}) {
    return AppNotification(
      id: id,
      userId: userId,
      title: title,
      message: message,
      type: type,
      actionRoute: actionRoute,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt,
    );
  }

  /// Türkçe "ne zaman" metni — "Az önce", "5dk önce", "2 saat önce", "Dün" vb.
  String get timeAgo {
    final now = DateTime.now();
    final diff = now.difference(createdAt);

    if (diff.inSeconds < 60) return 'Az önce';
    if (diff.inMinutes < 60) return '${diff.inMinutes}dk önce';
    if (diff.inHours < 24) return '${diff.inHours} saat önce';
    if (diff.inDays == 1) return 'Dün';
    if (diff.inDays < 7) return '${diff.inDays} gün önce';
    if (diff.inDays < 30) return '${(diff.inDays / 7).floor()} hafta önce';
    return '${(diff.inDays / 30).floor()} ay önce';
  }

  @override
  String toString() =>
      'AppNotification(id: $id, title: $title, type: ${type.toDbString()}, isRead: $isRead)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppNotification &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}
