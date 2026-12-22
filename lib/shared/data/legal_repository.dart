// ─────────────────────────────────────────────────────
// Just One+ — Legal Document Repository
// Supabase `legal_documents` tablosundan hukuki
// metinleri çeker. RLS ile anon erişime açıktır.
// ─────────────────────────────────────────────────────

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// ─────────────────────────────────────────────────────
// MODEL
// ─────────────────────────────────────────────────────

/// Supabase `legal_documents` tablosundaki tek satır.
class LegalDocument {
  final String id;
  final String documentType;
  final String title;
  final String content; // Markdown formatında
  final String version;
  final DateTime updatedAt;

  const LegalDocument({
    required this.id,
    required this.documentType,
    required this.title,
    required this.content,
    required this.version,
    required this.updatedAt,
  });

  factory LegalDocument.fromMap(Map<String, dynamic> map) {
    return LegalDocument(
      id: map['id'] as String,
      documentType: map['document_type'] as String,
      title: map['title'] as String,
      content: map['content'] as String,
      version: map['version'] as String? ?? '1.0',
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }
}

// ─────────────────────────────────────────────────────
// DOCUMENT TYPE SABİTLERİ
// ─────────────────────────────────────────────────────

/// Supabase `document_type` sütun değerleri.
abstract final class LegalDocType {
  static const termsOfService = 'terms_of_service';
  static const privacyPolicy = 'privacy_policy';
  static const explicitConsent = 'explicit_consent';
}

// ─────────────────────────────────────────────────────
// REPOSITORY
// ─────────────────────────────────────────────────────

/// Legal documents repository provider — singleton.
final legalRepositoryProvider = Provider<LegalRepository>((ref) {
  return LegalRepository(Supabase.instance.client);
});

/// Supabase `legal_documents` tablosundan hukuki metinleri çeker.
///
/// Auth guard gerekmez — RLS anon erişime açıktır.
/// Kayıt ekranında kullanıcı henüz oturum açmamış olabilir.
class LegalRepository {
  final SupabaseClient _client;

  LegalRepository(this._client);

  static const _table = 'legal_documents';

  /// Belirtilen `documentType` için tek satır çeker.
  ///
  /// Bulunamazsa veya hata olursa exception fırlatır.
  Future<LegalDocument> fetchByType(String documentType) async {
    try {
      final response = await _client
          .from(_table)
          .select()
          .eq('document_type', documentType)
          .single();

      return LegalDocument.fromMap(response);
    } catch (e, stack) {
      debugPrint('[LegalRepository] fetchByType($documentType) hatası: $e');
      debugPrint('[LegalRepository] Stack: $stack');
      rethrow;
    }
  }

  /// Tüm hukuki metinleri tek sorguda çeker (preload için).
  Future<List<LegalDocument>> fetchAll() async {
    try {
      final response = await _client
          .from(_table)
          .select()
          .order('document_type');

      return (response as List)
          .map((json) => LegalDocument.fromMap(json as Map<String, dynamic>))
          .toList();
    } catch (e, stack) {
      debugPrint('[LegalRepository] fetchAll hatası: $e');
      debugPrint('[LegalRepository] Stack: $stack');
      rethrow;
    }
  }
}

// ─────────────────────────────────────────────────────
// RIVERPOD PROVIDERS — Cache Katmanı
// ─────────────────────────────────────────────────────

/// Tekil belge provider — `documentType` ile cache.
///
/// İlk çağrıda Supabase'den çeker, sonra hafızada tutar.
/// `ref.invalidate(legalDocumentProvider(type))` ile yenilenebilir.
final legalDocumentProvider =
    FutureProvider.family<LegalDocument, String>((ref, documentType) async {
  final repository = ref.read(legalRepositoryProvider);
  return repository.fetchByType(documentType);
});

/// Tüm hukuki metinleri ön-yükler (preload).
///
/// Splash Screen'de tetiklenir. Her belgeyi paralel olarak
/// `legalDocumentProvider` cache'ine yerleştirir.
final preloadLegalDocsProvider = FutureProvider<void>((ref) async {
  try {
    // Her family provider'ı paralel tetikle → cache'e yerleşir
    await Future.wait([
      ref.read(legalDocumentProvider(LegalDocType.termsOfService).future),
      ref.read(legalDocumentProvider(LegalDocType.privacyPolicy).future),
      ref.read(legalDocumentProvider(LegalDocType.explicitConsent).future),
    ]);

    debugPrint('✅ [LegalPreload] 3 hukuki metin ön-yüklendi.');
  } catch (e) {
    // Preload başarısız olsa bile uygulama çalışmaya devam eder.
    // Metinler lazy olarak ilk tıklamada çekilir.
    debugPrint('⚠️ [LegalPreload] Ön-yükleme başarısız: $e');
  }
});
