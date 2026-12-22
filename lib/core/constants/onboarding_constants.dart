// ─────────────────────────────────────────────────────
// Just One+ — Onboarding Sabitleri (Fallback)
// Dinamik veri Supabase `app_settings` tablosundan çekilir.
// key = 'onboarding.slides', metadata->slides JSON dizisi.
// Bu statik liste YALNIZCA ağ hatası veya boş veri
// durumlarında fallback olarak kullanılır.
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
      imageUrl: '', // Dinamik görsel Supabase'den çekilir; boş = fallback UI
    ),

    // ── Sayfa 2: Güçlü Topluluk ──
    OnboardingModel(
      title: 'Güçlü Topluluk',
      description:
          'Aynı tutkuyu paylaşan sporcularla tanış, birlikte büyü.',
      imageUrl: '', // Dinamik görsel Supabase'den çekilir; boş = fallback UI
    ),

    // ── Sayfa 3: Premium Deneyim ──
    OnboardingModel(
      title: 'Premium Deneyim',
      description:
          'Sınırsız erişim, özel programlar ve ayrıcalıklı üyelik avantajları.',
      imageUrl: '', // Dinamik görsel Supabase'den çekilir; boş = fallback UI
    ),
  ];
}
