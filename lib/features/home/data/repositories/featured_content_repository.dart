// ─────────────────────────────────────────────────────
// Just One+ — Featured Content Repository
// Faz 12.1: Supabase'den öne çıkan içerikleri çeker.
// Mock fallback desteği ile hibrit mimari.
// ─────────────────────────────────────────────────────

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/featured_content_model.dart';

/// Featured Content servis sınıfı.
/// Supabase'den `featured_contents` tablosunu sorgular.
/// Bağlantı hatası durumunda mock veriye fallback yapar.
class FeaturedContentRepository {
  final SupabaseClient _client;

  FeaturedContentRepository(this._client);

  /// Aktif ve sıralı öne çıkan içerikleri getirir.
  Future<List<FeaturedContent>> getActiveFeaturedContents() async {
    try {
      final response = await _client
          .from('featured_contents')
          .select()
          .eq('is_active', true)
          .order('order_index', ascending: true);

      return (response as List)
          .map((json) => FeaturedContent.fromMap(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      // Supabase bağlantısı yoksa veya tablo henüz oluşturulmadıysa
      // mock veriye fallback yap.
      return _mockFeaturedContents;
    }
  }

  /// Mock/fallback verisi — Supabase bağlantısı yokken kullanılır.
  static final List<FeaturedContent> _mockFeaturedContents = [
    const FeaturedContent(
      id: 'a1b2c3d4-e5f6-7890-abcd-ef1234567890',
      title: 'Beslenmede Doğru Bilinen Yanlışlar',
      contentType: FeaturedContentType.article,
      thumbnailUrl: 'https://images.unsplash.com/photo-1490645935967-10de6ba17061?w=800',
      durationText: '5 dk okuma',
      isActive: true,
      orderIndex: 1,
    ),
    const FeaturedContent(
      id: 'b2c3d4e5-f6a7-8901-bcde-f12345678901',
      title: 'Esneklik İçin 10 Dakikalık Rutin',
      contentType: FeaturedContentType.externalLink,
      thumbnailUrl: 'https://images.unsplash.com/photo-1544367567-0f2fcb009e0b?w=800',
      durationText: '10 dk',
      externalUrl: 'https://www.youtube.com/watch?v=example1',
      isActive: true,
      orderIndex: 2,
    ),
    const FeaturedContent(
      id: 'c3d4e5f6-a7b8-9012-cdef-123456789012',
      title: 'Uyku Kaliteni Artırmanın 7 Yolu',
      contentType: FeaturedContentType.article,
      thumbnailUrl: 'https://images.unsplash.com/photo-1541781774459-bb2af2f05b55?w=800',
      durationText: '4 dk okuma',
      isActive: true,
      orderIndex: 3,
    ),
    const FeaturedContent(
      id: 'd4e5f6a7-b8c9-0123-defa-234567890123',
      title: 'Tam Vücut HIIT Antrenmanı',
      contentType: FeaturedContentType.workout,
      thumbnailUrl: 'https://images.unsplash.com/photo-1534438327276-14e5300c3a48?w=800',
      durationText: 'Orta Seviye',
      targetId: 'e5f6a7b8-c9d0-1234-efab-345678901234',
      isActive: true,
      orderIndex: 4,
    ),
  ];
}

/// Riverpod Provider — Repository singleton.
final featuredContentRepositoryProvider = Provider<FeaturedContentRepository>((ref) {
  return FeaturedContentRepository(Supabase.instance.client);
});

/// Riverpod FutureProvider — Aktif öne çıkan içerikler.
final featuredContentsProvider = FutureProvider<List<FeaturedContent>>((ref) {
  final repository = ref.read(featuredContentRepositoryProvider);
  return repository.getActiveFeaturedContents();
});
