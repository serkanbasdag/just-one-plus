// ─────────────────────────────────────────────────────
// Just One+ — Onboarding Sabitleri
// 3 sayfalık premium onboarding içeriği.
// Görseller daha sonra gerçek asset'lerle değiştirilecek.
// ─────────────────────────────────────────────────────

import '../../features/auth/domain/models/onboarding_model.dart';

/// Onboarding ekranında gösterilecek sayfa verileri.
abstract final class OnboardingConstants {
  /// 3 sayfalık premium onboarding listesi.
  static const List<OnboardingModel> onboardingItems = [
    // ── Sayfa 1: Kişisel Antrenman ──
    OnboardingModel(
      title: 'Kişisel Antrenman',
      description:
          'Uzman eğitmenlerle birebir çalış, hedeflerine en kısa yoldan ulaş.',
      imageUrl: 'assets/images/bg1.jpg',
    ),

    // ── Sayfa 2: Güçlü Topluluk ──
    OnboardingModel(
      title: 'Güçlü Topluluk',
      description:
          'Aynı tutkuyu paylaşan sporcularla tanış, birlikte büyü.',
      imageUrl: 'assets/images/bg2.jpg',
    ),

    // ── Sayfa 3: Premium Deneyim ──
    OnboardingModel(
      title: 'Premium Deneyim',
      description:
          'Sınırsız erişim, özel programlar ve ayrıcalıklı üyelik avantajları.',
      imageUrl: 'assets/images/bg3.jpg',
    ),
  ];
}
