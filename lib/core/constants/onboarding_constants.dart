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
      imageUrl:
          'https://images.unsplash.com/photo-1534438327276-14e5300c3a48?w=800&q=80',
    ),

    // ── Sayfa 2: Güçlü Topluluk ──
    OnboardingModel(
      title: 'Güçlü Topluluk',
      description:
          'Aynı tutkuyu paylaşan sporcularla tanış, birlikte büyü.',
      imageUrl:
          'https://images.unsplash.com/photo-1571019614242-c5c5dee9f50b?w=800&q=80',
    ),

    // ── Sayfa 3: Premium Deneyim ──
    OnboardingModel(
      title: 'Premium Deneyim',
      description:
          'Sınırsız erişim, özel programlar ve ayrıcalıklı üyelik avantajları.',
      imageUrl:
          'https://images.unsplash.com/photo-1605296867424-35fc25c9212a?w=800&q=80',
    ),
  ];
}
