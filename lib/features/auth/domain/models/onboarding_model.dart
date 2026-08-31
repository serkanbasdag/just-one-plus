// ─────────────────────────────────────────────────────
// Just One+ — Onboarding Veri Modeli
// İmmutable veri sınıfı — Her onboarding sayfasını temsil eder.
// ─────────────────────────────────────────────────────

/// Tek bir onboarding sayfasının verisini taşıyan model.
/// [title] — Sayfa başlığı (ör. "Kişisel Antrenman")
/// [description] — Kısa açıklama metni
/// [imageUrl] — Arka plan görseli URL'i (network image)
class OnboardingModel {
  final String title;
  final String description;
  final String imageUrl;

  const OnboardingModel({
    required this.title,
    required this.description,
    required this.imageUrl,
  });

  /// Supabase `metadata->slides` JSON dizisindeki bir elemandan oluşturur.
  ///
  /// Beklenen JSON formatı:
  /// ```json
  /// { "image_url": "https://...", "title": "...", "subtitle": "..." }
  /// ```
  factory OnboardingModel.fromJson(Map<String, dynamic> json) {
    return OnboardingModel(
      imageUrl: json['image_url'] as String? ?? '',
      title: json['title'] as String? ?? '',
      description: json['subtitle'] as String? ?? '',
    );
  }
}
