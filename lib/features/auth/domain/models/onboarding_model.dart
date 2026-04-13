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
}
