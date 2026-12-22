// ─────────────────────────────────────────────────────
// Just One+ — Bildirim Tercih Modeli
// Minimalist: sadece 2 master toggle
// ─────────────────────────────────────────────────────

class NotificationPreferencesModel {
  /// Push bildirimleri (tüm uygulama) — master switch
  final bool pushEnabled;

  /// Oyunlaştırma in-app bildirimleri (lig, rozet, rival alert)
  final bool inAppGamificationEnabled;

  const NotificationPreferencesModel({
    this.pushEnabled = true,
    this.inAppGamificationEnabled = true,
  });

  factory NotificationPreferencesModel.fromJson(Map<String, dynamic> json) {
    return NotificationPreferencesModel(
      pushEnabled: json['push_enabled'] as bool? ?? true,
      inAppGamificationEnabled:
          json['in_app_gamification_enabled'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'push_enabled': pushEnabled,
      'in_app_gamification_enabled': inAppGamificationEnabled,
    };
  }

  NotificationPreferencesModel copyWith({
    bool? pushEnabled,
    bool? inAppGamificationEnabled,
  }) {
    return NotificationPreferencesModel(
      pushEnabled: pushEnabled ?? this.pushEnabled,
      inAppGamificationEnabled:
          inAppGamificationEnabled ?? this.inAppGamificationEnabled,
    );
  }
}
