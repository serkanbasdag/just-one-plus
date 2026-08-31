// ─────────────────────────────────────────────────────
// Just One+ — Featured Content Repository
// Supabase'den öne çıkan içerikleri çeker.
// Gerçek backend — mock veri kaldırıldı.
// ─────────────────────────────────────────────────────

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/featured_content_model.dart';

/// Featured Content servis sınıfı.
/// Supabase'den `featured_contents` tablosunu sorgular.
class FeaturedContentRepository {
  final SupabaseClient _client;

  FeaturedContentRepository(this._client);

  /// Aktif ve sıralı öne çıkan içerikleri getirir.
  /// Hata durumunda boş liste döner ve hatayı loglar.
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
    } catch (e, stack) {
      debugPrint('[FeaturedContentRepository] Supabase fetch hatası: $e');
      debugPrint('[FeaturedContentRepository] Stack: $stack');
      return [];
    }
  }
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
