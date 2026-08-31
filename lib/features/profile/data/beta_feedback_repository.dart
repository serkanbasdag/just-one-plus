// ─────────────────────────────────────────────────────
// Just One+ — Beta Feedback Repository
// Ekran görüntüsü yükleme + feedback kaydetme servisi.
//
// Storage: beta_screenshots bucket (PRIVATE)
// DB: beta_feedbacks tablosu
//
// NOT: Veritabanına signed URL DEĞİL, kalıcı storage
// path kaydedilir (ör: userId/uuid.png).
// Okuma sırasında createSignedUrl() ile geçici URL üretilir.
// ─────────────────────────────────────────────────────

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/network/supabase_client_provider.dart';

/// Beta feedback servisi — screenshot upload + feedback insert.
class BetaFeedbackRepository {
  final SupabaseClient _client;

  const BetaFeedbackRepository(this._client);

  /// Ekran görüntüsünü Storage'a yükler.
  ///
  /// Döndürülen değer: Kalıcı storage path (ör: `userId/uuid.png`).
  /// Signed URL DEĞİL — süresi dolmaz.
  ///
  /// Giriş yapmamış kullanıcılar için `anonymous/` klasörü kullanılır.
  Future<String?> uploadScreenshot(Uint8List bytes) async {
    try {
      final userId = _client.auth.currentUser?.id ?? 'anonymous';

      // Dosya adı: userId/timestamp_feedback.png
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final fileName = '$userId/${timestamp}_feedback.png';

      await _client.storage
          .from('beta_screenshots')
          .uploadBinary(
            fileName,
            bytes,
            fileOptions: const FileOptions(
              contentType: 'image/png',
              upsert: false,
            ),
          );

      debugPrint('✅ [BetaFeedback] Screenshot yüklendi: $fileName');
      return fileName; // Kalıcı path döndür
    } catch (e) {
      debugPrint('❌ [BetaFeedback] Screenshot yükleme hatası: $e');
      return null;
    }
  }

  /// Feedback kaydını veritabanına ekler.
  ///
  /// [message]: Kullanıcının yazdığı açıklama.
  /// [screenshotPath]: Storage path (nullable — screenshot olmayabilir).
  ///
  /// Giriş yapmamış kullanıcılar → user_id NULL olarak kaydedilir.
  Future<bool> submitFeedback({
    required String message,
    String? screenshotPath,
  }) async {
    try {
      final userId = _client.auth.currentUser?.id;

      await _client.from('beta_feedbacks').insert({
        'user_id': userId, // NULL olabilir (anonymous feedback)
        'message': message,
        'screenshot_path': screenshotPath,
        // status: 'new' (DB default)
      });

      final label = userId != null ? 'authenticated' : 'anonymous';
      debugPrint('✅ [BetaFeedback] Feedback kaydedildi ($label): ${message.substring(0, message.length.clamp(0, 50))}...');
      return true;
    } catch (e) {
      debugPrint('❌ [BetaFeedback] Feedback kaydetme hatası: $e');
      return false;
    }
  }

  /// Screenshot için geçici signed URL üretir (okuma amaçlı).
  ///
  /// [storagePath]: Veritabanındaki kalıcı path (ör: `userId/uuid.png`).
  /// [expiresIn]: URL geçerlilik süresi (default: 1 saat).
  Future<String?> getSignedScreenshotUrl(
    String storagePath, {
    int expiresIn = 3600,
  }) async {
    try {
      final url = await _client.storage
          .from('beta_screenshots')
          .createSignedUrl(storagePath, expiresIn);
      return url;
    } catch (e) {
      debugPrint('❌ [BetaFeedback] Signed URL hatası: $e');
      return null;
    }
  }
}

// ═══════════════════════════════════════════════════
// RIVERPOD PROVIDER
// ═══════════════════════════════════════════════════

/// BetaFeedbackRepository provider.
final betaFeedbackRepositoryProvider = Provider<BetaFeedbackRepository>((ref) {
  final client = ref.read(supabaseClientProvider);
  return BetaFeedbackRepository(client);
});
