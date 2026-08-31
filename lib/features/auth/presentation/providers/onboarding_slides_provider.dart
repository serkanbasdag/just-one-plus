// ─────────────────────────────────────────────────────
// Just One+ — Onboarding Slaytları Provider
// Supabase `app_settings` tablosundan dinamik slayt
// verilerini çeker. Hata/boş veri durumunda statik
// OnboardingConstants fallback'ini döner.
// ─────────────────────────────────────────────────────

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/onboarding_constants.dart';
import '../../domain/models/onboarding_model.dart';
import '../../../workout/presentation/providers/showcase_images_provider.dart';

/// Supabase `app_settings.key = 'onboarding.slides'` key sabiti.
const _kOnboardingSlidesKey = 'onboarding.slides';

/// Onboarding slaytlarını Supabase'den asenkron çeken provider.
///
/// Başarılı durumda `metadata->slides` JSON dizisini parse edip
/// `List<OnboardingModel>` döner. Hata veya boş veri durumunda
/// **exception fırlatmaz** — statik [OnboardingConstants.onboardingItems]
/// fallback listesini döner.
///
/// `keepAlive: true` ile provider dispose edilmez, cache'te kalır.
final onboardingSlidesProvider =
    FutureProvider<List<OnboardingModel>>((ref) async {
  // Cache — sekme geçişlerinde provider dispose edilmesin.
  ref.keepAlive();

  try {
    final repository = ref.read(appSettingsRepositoryProvider);
    final row = await repository.getSettingWithMetadata(_kOnboardingSlidesKey);

    // ── Satır bulunamadıysa fallback ──
    if (row == null) {
      debugPrint('[Onboarding] key bulunamadı → fallback kullanılıyor');
      return OnboardingConstants.onboardingItems;
    }

    // ── metadata sütununu oku ──
    final metadata = row['metadata'];
    if (metadata == null || metadata is! Map<String, dynamic>) {
      debugPrint('[Onboarding] metadata null/geçersiz → fallback');
      return OnboardingConstants.onboardingItems;
    }

    // ── slides dizisini parse et ──
    final slidesRaw = metadata['slides'];
    if (slidesRaw == null || slidesRaw is! List || slidesRaw.isEmpty) {
      debugPrint('[Onboarding] slides dizisi boş/geçersiz → fallback');
      return OnboardingConstants.onboardingItems;
    }

    final slides = slidesRaw
        .whereType<Map<String, dynamic>>()
        .map((json) => OnboardingModel.fromJson(json))
        .where((slide) => slide.imageUrl.isNotEmpty)
        .toList();

    if (slides.isEmpty) {
      debugPrint('[Onboarding] Parse sonrası 0 slayt → fallback');
      return OnboardingConstants.onboardingItems;
    }

    debugPrint('[Onboarding] ${slides.length} dinamik slayt yüklendi');
    return slides;
  } catch (e) {
    // ── Ağ hatası, parse hatası vb. — UI'ı yorma ──
    debugPrint('[Onboarding] Hata: $e → fallback kullanılıyor');
    return OnboardingConstants.onboardingItems;
  }
});
